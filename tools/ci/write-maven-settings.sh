#!/usr/bin/env bash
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

# Writes a CI-only Maven settings file that
#   * resolves Maven Central through Google's public mirror (avoids HTTP 429), and
#   * authenticates the "flink-github" repository (the Flink fork's GitHub Packages
#     registry, see the flink-github-release profile in the root pom.xml).
#
# Usage: FLINK_PACKAGES_USER=... FLINK_PACKAGES_TOKEN=... write-maven-settings.sh <output-file>
# The token is read from the environment only and is never echoed.
set -euo pipefail
set +x

out="${1:?usage: write-maven-settings.sh <output-file>}"
: "${FLINK_PACKAGES_USER:?FLINK_PACKAGES_USER is required}"
: "${FLINK_PACKAGES_TOKEN:?FLINK_PACKAGES_TOKEN is required}"

xml_escape() {
  local s="$1"
  s="${s//&/&amp;}"
  s="${s//</&lt;}"
  s="${s//>/&gt;}"
  printf '%s' "$s"
}

umask 077
{
  printf '<settings>\n'
  printf '  <mirrors>\n'
  printf '    <mirror>\n'
  printf '      <id>google-maven-central</id>\n'
  printf '      <url>https://maven-central.storage-download.googleapis.com/maven2/</url>\n'
  printf '      <mirrorOf>central</mirrorOf>\n'
  printf '    </mirror>\n'
  printf '  </mirrors>\n'
  printf '  <servers>\n'
  printf '    <server>\n'
  printf '      <id>flink-github</id>\n'
  printf '      <username>%s</username>\n' "$(xml_escape "$FLINK_PACKAGES_USER")"
  printf '      <password>%s</password>\n' "$(xml_escape "$FLINK_PACKAGES_TOKEN")"
  printf '    </server>\n'
  printf '  </servers>\n'
  printf '</settings>\n'
} > "$out"
echo "Wrote Maven settings to $out"
