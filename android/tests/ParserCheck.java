package org.qcilens.android;
import java.util.Set;
public final class ParserCheck {
    private static int count;
    private static void check(String raw, Set<Integer> qci, Set<Integer> fiveQi) {
        var result = QosParser.parse(raw);
        if (!result.qci.equals(qci) || !result.fiveQi.equals(fiveQi))
            throw new AssertionError(raw + ": " + result.qci + " / " + result.fiveQi);
        count++;
    }
    public static void main(String[] args) {
        check("qci=6, 5qi:9", Set.of(6), Set.of(9));
        check("QCI=6 QCI=6 QCI=8", Set.of(6,8), Set.of());
        check("{\"5qi\": 85, \"qci\": 9}", Set.of(9), Set.of(85));
        check("RSRP=-95 priority=1 bandwidth=50000", Set.of(), Set.of());
        check("qci=0 qci=256 qci=1234 5qi=-1", Set.of(), Set.of());
        check("maxqci=7 qci=8.5 qci=9abc 5qi=7+1", Set.of(), Set.of());
        check(null, Set.of(), Set.of());
        check("qci=1\n5qi=255", Set.of(1), Set.of(255));
        System.out.println(count + " Android parser checks passed");
    }
}
