sub Main()
    m.failures = 0
    boxedInt = CreateObject("roInt") : boxedInt.SetInt(7)
    boxedLong = CreateObject("roLongInteger") : boxedLong.SetLongInt(7&)
    boxedFloat = CreateObject("roFloat") : boxedFloat.SetFloat(7.0)
    boxedDouble = CreateObject("roDouble") : boxedDouble.SetDouble(7#)
    boxedString = CreateObject("roString") : boxedString.SetString("PRIVATE_PROBE_SENTINEL")
    cases = [
        {value:1, expected:"I1"}, {value:1&, expected:"L1"},
        {value:1.0, expected:"F1"}, {value:1#, expected:"D1"},
        {value:boxedInt, expected:"i7"}, {value:boxedLong, expected:"l7"},
        {value:boxedFloat, expected:"f7"}, {value:boxedDouble, expected:"d7"},
        {value:boxedString, expected:"s?"}, {value:"PRIVATE_PROBE_SENTINEL", expected:"S?"},
        {value:invalid, expected:"N?"}, {value:true, expected:"B?"},
        {value:{token:"PRIVATE_PROBE_SENTINEL"}, expected:"O?"},
        {value:["PRIVATE_PROBE_SENTINEL"], expected:"O?"},
        {value:0, expected:"I0"}, {value:-1, expected:"I?"},
        {value:9998, expected:"I9998"}, {value:9999, expected:"I?"},
        {value:2147483647&, expected:"L?"}, {value:1.5#, expected:"D?"},
        {value:2147483648#, expected:"D?"}, {value:"123", expected:"S?"}
    ]
    for each entry in cases
        check_value("Probe fixed code for " + entry.expected, entry.expected, CatalogPageProbeText(CatalogPageProbeCode(entry.value)))
    end for
    check_value("Absent field differs from explicit invalid", "_", CatalogPageProbeText(CatalogPageProbeCode(invalid, false)))
    check_value("Absent field never borrows its argument", "_", CatalogPageProbeText(CatalogPageProbeCode(1, false)))
    check_value("Present invalid field stays explicit", "N?", CatalogPageProbeText(CatalogPageProbeCode(invalid, true)))
    check_value("Arbitrary external value never copied", "-", CatalogPageProbeText("PRIVATE_PROBE_SENTINEL"))
    check_value("Malformed encoded integer below range rejected", "-", CatalogPageProbeText(9999))
    check_value("Malformed encoded integer above range rejected", "-", CatalogPageProbeText(170001))
    check_value("Missing stage sentinel explicit", "_", CatalogPageProbeText(170000))
    check_value("Malformed input trace ignored", "", CatalogPageProbeSummary("PRIVATE_PROBE_SENTINEL"))
    check_value("Unexpected trace fields ignored", "", CatalogPageProbeSummary({provider:"PRIVATE_PROBE_SENTINEL",token:"PRIVATE_PROBE_SENTINEL",url:"PRIVATE_PROBE_SENTINEL"}))
    trace = {load:10001, identity:10001, identityOut:10001, create:10001, wire:10001, configure:10001, stored:10001, homeAppend:10001, getIn:40001, getOut:139999, childTerminal:10001, take:170000, match:139999, matchOut:invalid, response:invalid, owner:true, bindingOwner:true, generation:true, context:false}
    trace.unexpected = {scope:"PRIVATE_PROBE_SENTINEL", rawResp:"PRIVATE_PROBE_SENTINEL"}
    check_value("Full trace keeps fixed stages and boolean flags", "L:I1 I:I1 i:I1 C:I1 W:I1 F:I1 B:I1 A:I1 G:L1 g:N? E:I1 T:_ M:N? O+ V+ G+ K-", CatalogPageProbeSummary(trace))
    check_value("Compact trace keeps first distinct boundary", "L:I1 i:I1 W:I1 F:I1 B:I1 A:I1 G:L1 g:N? E:I1 T:_ M:N? K-", CatalogPageProbeSummary(trace, true))
    check_value("Identity failure falls back to input stage", "L:I1 I:S?", CatalogPageProbeSummary({load:10001,identity:119999}, true))
    check_value("Compact trace preserves every negative ownership flag", "L:I1 O- V- G- K-", CatalogPageProbeSummary({load:10001,owner:false,bindingOwner:false,generation:false,context:false}, true))
    check_value("Compact trace does not spend space on positive flags", "L:I1 E:I1", CatalogPageProbeSummary({load:10001,childTerminal:10001,owner:true,bindingOwner:true,generation:true,context:true}, true))
    check_value("Full trace retains positive flags for console", "L:I1 E:I1 O+ V+ G+ K+", CatalogPageProbeSummary({load:10001,childTerminal:10001,owner:true,bindingOwner:true,generation:true,context:true}))
    forbidden = {load:"PRIVATE_PROBE_SENTINEL",owner:"PRIVATE_PROBE_SENTINEL",generation:{token:"PRIVATE_PROBE_SENTINEL"},context:1}
    check_value("Known fields reject arbitrary strings and nonboolean flags", "L:-", CatalogPageProbeSummary(forbidden))
    check_value("Known fields reject arbitrary nested values", "W:- G:-", CatalogPageProbeSummary({wire:{url:"PRIVATE_PROBE_SENTINEL"},getIn:["PRIVATE_PROBE_SENTINEL"]}))
    print "FAILURES="; m.failures
end sub
