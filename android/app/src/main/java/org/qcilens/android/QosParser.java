package org.qcilens.android;

import java.util.*;
import java.util.regex.*;

public final class QosParser {
    private QosParser() {}
    // Match only explicitly named QCI/5QI integer fields, never signal levels,
    // priorities, bit rates, APN names or inferred values.
    private static final Pattern FIELD = Pattern.compile(
        "(?i)(?<![\\p{Alnum}_])(?:\"|')?(qci|5qi)(?:\"|')?\\s*[:=]\\s*(?:\"|')?([0-9]{1,3})(?![\\p{Alnum}_.+-])");
    public static final class Observation {
        public final SortedSet<Integer> qci = new TreeSet<>();
        public final SortedSet<Integer> fiveQi = new TreeSet<>();
        public boolean isEmpty() { return qci.isEmpty() && fiveQi.isEmpty(); }
    }
    public static Observation parse(String text) {
        Observation result = new Observation();
        if (text == null) return result;
        Matcher m = FIELD.matcher(text);
        while (m.find()) {
            int value = Integer.parseInt(m.group(2));
            if (value < 1 || value > 255) continue;
            if (m.group(1).equalsIgnoreCase("qci")) result.qci.add(value);
            else result.fiveQi.add(value);
        }
        return result;
    }
}
