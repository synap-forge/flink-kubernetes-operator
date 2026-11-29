################################################################################
# Licensed to the Apache Software Foundation (ASF) under one or more
# contributor license agreements. See the NOTICE file distributed with
# this work for additional information regarding copyright ownership.
# The ASF licenses this file to You under the Apache License, Version 2.0
# (the "License"); you may not use this file except in compliance with
# the License. You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
################################################################################
FROM docker.io/library/flink:2.3.0-java17 AS launcher
FROM docker.io/library/eclipse-temurin:25-jre-noble
ENV FLINK_HOME=/opt/flink
ENV PATH="/opt/flink/bin:${PATH}"
ENV DISABLE_JEMALLOC=true
RUN groupadd -g 9999 flink && useradd -u 9999 -g flink -d /opt/flink flink
WORKDIR /opt/flink
COPY --from=launcher /docker-entrypoint.sh /
COPY --chown=flink:flink . /opt/flink/
USER flink
ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["help"]
