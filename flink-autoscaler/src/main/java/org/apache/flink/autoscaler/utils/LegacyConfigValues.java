/*
 * Licensed to the Apache Software Foundation (ASF) under one
 * or more contributor license agreements.  See the NOTICE file
 * distributed with this work for additional information
 * regarding copyright ownership.  The ASF licenses this file
 * to you under the Apache License, Version 2.0 (the
 * "License"); you may not use this file except in compliance
 * with the License.  You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

package org.apache.flink.autoscaler.utils;

import org.apache.flink.configuration.Configuration;
import org.apache.flink.util.TimeUtils;

import java.time.Duration;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Properties;
import java.util.stream.Collectors;

/** Flink 1.x wire format for cluster configuration and persisted autoscaler overrides. */
public final class LegacyConfigValues {
    private LegacyConfigValues() {}

    public static Map<String, String> toMap(Configuration configuration) {
        final Properties raw = new Properties();
        configuration.addAllToProperties(raw);
        final Map<String, String> result = new HashMap<>();
        raw.forEach((key, value) -> result.put(key.toString(), format(value)));
        return result;
    }

    public static String format(Object value) {
        if (value instanceof Duration duration) {
            return TimeUtils.formatWithHighestUnit(duration);
        }
        if (value instanceof List<?> list) {
            return list.stream()
                    .map(item -> quote(format(item), ';'))
                    .collect(Collectors.joining(";"));
        }
        if (value instanceof Map<?, ?> map) {
            return map.entrySet().stream()
                    .map(
                            entry ->
                                    quote(
                                            quote(entry.getKey().toString(), ':')
                                                    + ":"
                                                    + quote(entry.getValue().toString(), ':'),
                                            ','))
                    .collect(Collectors.joining(","));
        }
        return value.toString();
    }

    private static String quote(String text, char separator) {
        return text.indexOf(separator) >= 0 || text.contains("'") || text.contains("\"")
                ? "'" + text.replace("'", "''") + "'"
                : text;
    }
}
