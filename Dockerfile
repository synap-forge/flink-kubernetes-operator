################################################################################
#  Licensed to the Apache Software Foundation (ASF) under one
#  or more contributor license agreements.  See the NOTICE file
#  distributed with this work for additional information
#  regarding copyright ownership.  The ASF licenses this file
#  to you under the Apache License, Version 2.0 (the
#  "License"); you may not use this file except in compliance
#  with the License.  You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
#  Unless required by applicable law or agreed to in writing, software
#  distributed under the License is distributed on an "AS IS" BASIS,
#  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#  See the License for the specific language governing permissions and
# limitations under the License.
################################################################################
# Build
ARG JAVA_VERSION=25
FROM scratch AS flink-artifacts

FROM maven:3.9.11-eclipse-temurin-${JAVA_VERSION} AS build
ARG SKIP_TESTS=true
ARG HTTP_CLIENT=okhttp
# Optional Maven settings file, relative to the build context (e.g. a CI mirror).
ARG MAVEN_SETTINGS=
# Published Flink release to build against (e.g. 2.3.0-jdk25.2). When set, the
# flink-github-release profile resolves it from the fork's GitHub Packages registry.
# Leave empty to use the pom's flink.version with artifacts from the flink-artifacts stage.
ARG FLINK_VERSION=

WORKDIR /app

COPY . .

# The optional "maven_settings" BuildKit secret (docker build --secret id=maven_settings,src=FILE)
# carries registry credentials; it takes precedence over MAVEN_SETTINGS and is never stored in a layer.
RUN --mount=type=bind,from=flink-artifacts,target=/opt/local-flink-artifacts \
    --mount=type=secret,id=maven_settings \
    --mount=type=cache,target=/root/.m2 \
    mkdir -p /root/.m2/repository/org/apache/flink && \
    cp -R /opt/local-flink-artifacts/. /root/.m2/repository/org/apache/flink/ && \
    SETTINGS="$MAVEN_SETTINGS"; \
    if [ -s /run/secrets/maven_settings ]; then SETTINGS=/run/secrets/maven_settings; fi; \
    mvn -ntp -nsu ${SETTINGS:+-s "$SETTINGS"} \
        ${FLINK_VERSION:+-Pflink-github-release -Dflink.version="$FLINK_VERSION"} \
        clean install -pl flink-kubernetes-webhook -am -DskipTests=$SKIP_TESTS -Dfabric8.httpclient.impl="$HTTP_CLIENT"

RUN cd /app/tools/license; mkdir jars; cd jars; \
    cp /app/flink-kubernetes-operator/target/flink-kubernetes-operator-*-shaded.jar . && \
    cp /app/flink-kubernetes-webhook/target/flink-kubernetes-webhook-*-shaded.jar . && \
    cp /app/flink-kubernetes-standalone/target/flink-kubernetes-standalone-*.jar . && \
    cp -r /app/flink-kubernetes-operator/target/plugins ./plugins && \
    cd ../ && ./collect_license_files.sh ./jars ./licenses-output

# stage
FROM eclipse-temurin:${JAVA_VERSION}-jre-jammy
ENV FLINK_HOME=/opt/flink
ENV FLINK_PLUGINS_DIR=$FLINK_HOME/plugins
ENV OPERATOR_VERSION=1.17-SNAPSHOT
ENV OPERATOR_JAR=flink-kubernetes-operator-$OPERATOR_VERSION-shaded.jar
ENV WEBHOOK_JAR=flink-kubernetes-webhook-$OPERATOR_VERSION-shaded.jar
ENV KUBERNETES_STANDALONE_JAR=flink-kubernetes-standalone-$OPERATOR_VERSION.jar

ENV OPERATOR_LIB=$FLINK_HOME/operator-lib
RUN mkdir -p $OPERATOR_LIB/log4j $OPERATOR_LIB/logback

WORKDIR /flink-kubernetes-operator
RUN groupadd --system --gid=9999 flink && \
    useradd --system --home-dir $FLINK_HOME --uid=9999 --gid=flink flink

RUN chown -R flink:flink $FLINK_HOME

COPY --chown=flink:flink --from=build /app/flink-kubernetes-operator/target/$OPERATOR_JAR .
COPY --chown=flink:flink --from=build /app/flink-kubernetes-webhook/target/$WEBHOOK_JAR .
COPY --chown=flink:flink --from=build /app/flink-kubernetes-standalone/target/$KUBERNETES_STANDALONE_JAR .
COPY --chown=flink:flink --from=build /app/flink-kubernetes-operator/target/plugins $FLINK_HOME/plugins
COPY --chown=flink:flink --from=build /app/flink-kubernetes-operator/target/log4j/ $OPERATOR_LIB/log4j/
COPY --chown=flink:flink --from=build /app/flink-kubernetes-operator/target/logback/ $OPERATOR_LIB/logback/
COPY --chown=flink:flink --from=build /app/tools/license/licenses-output/NOTICE .
COPY --chown=flink:flink --from=build /app/tools/license/licenses-output/licenses ./licenses
COPY --chown=flink:flink --from=build /app/LICENSE ./LICENSE
COPY --chown=flink:flink docker-entrypoint.sh /

ARG SKIP_OS_UPDATE=true

# Updating Debian
RUN if [ "$SKIP_OS_UPDATE" = "false" ]; then apt-get update; fi
RUN if [ "$SKIP_OS_UPDATE" = "false" ]; then apt-get upgrade -y; fi

ARG DISABLE_JEMALLOC=false
# Install jemalloc
RUN if [ "$DISABLE_JEMALLOC" = "false" ]; then \
  apt-get update; \
  apt-get -y install libjemalloc-dev; \
  rm -rf /var/lib/apt/lists/*; \
  fi

USER flink
ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["help"]
