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
    check_value("Compact trace keeps first distinct boundary", "L:I1 i:I1 C:I1 W:I1 F:I1 B:I1 A:I1 G:L1 g:N? E:I1 T:_ M:N? K-", CatalogPageProbeSummary(trace, true))
    check_value("Compact trace distinguishes create boundary before transport", "L:I1 i:I1 C:_", CatalogPageProbeSummary({load:10001,identityOut:10001,create:170000}, true))
    check_value("Identity failure falls back to input stage", "L:I1 I:S?", CatalogPageProbeSummary({load:10001,identity:119999}, true))
    check_value("Compact trace preserves every negative ownership flag", "L:I1 O- V- G- K-", CatalogPageProbeSummary({load:10001,owner:false,bindingOwner:false,generation:false,context:false}, true))
    check_value("Compact trace does not spend space on positive flags", "L:I1 E:I1", CatalogPageProbeSummary({load:10001,childTerminal:10001,owner:true,bindingOwner:true,generation:true,context:true}, true))
    check_value("Full trace retains positive flags for console", "L:I1 E:I1 O+ V+ G+ K+", CatalogPageProbeSummary({load:10001,childTerminal:10001,owner:true,bindingOwner:true,generation:true,context:true}))
    forbidden = {load:"PRIVATE_PROBE_SENTINEL",owner:"PRIVATE_PROBE_SENTINEL",generation:{token:"PRIVATE_PROBE_SENTINEL"},context:1}
    check_value("Known fields reject arbitrary strings and nonboolean flags", "L:-", CatalogPageProbeSummary(forbidden))
    check_value("Known fields reject arbitrary nested values", "W:- G:-", CatalogPageProbeSummary({wire:{url:"PRIVATE_PROBE_SENTINEL"},getIn:["PRIVATE_PROBE_SENTINEL"]}))
    boxedCodeInt = CreateObject("roInt") : boxedCodeInt.SetInt(10001)
    boxedCodeLong = CreateObject("roLongInteger") : boxedCodeLong.SetLongInt(10001&)
    boxedCodeFloat = CreateObject("roFloat") : boxedCodeFloat.SetFloat(10001.0)
    boxedCodeDouble = CreateObject("roDouble") : boxedCodeDouble.SetDouble(10001#)
    boxedCodeFraction = CreateObject("roDouble") : boxedCodeFraction.SetDouble(10001.5#)
    boxedCodeOverflow = CreateObject("roLongInteger") : boxedCodeOverflow.SetLongInt(2147483648&)
    boxedCodeString = CreateObject("roString") : boxedCodeString.SetString("10001")
    codeCases = [
        {value:10001, expected:"I1", label:"integer"},
        {value:10001&, expected:"I1", label:"long integer"},
        {value:10001.0, expected:"I1", label:"float"},
        {value:10001#, expected:"I1", label:"double"},
        {value:boxedCodeInt, expected:"I1", label:"boxed integer"},
        {value:boxedCodeLong, expected:"I1", label:"boxed long"},
        {value:boxedCodeFloat, expected:"I1", label:"boxed float"},
        {value:boxedCodeDouble, expected:"I1", label:"boxed double"},
        {value:10001.5#, expected:"-", label:"fraction"},
        {value:boxedCodeFraction, expected:"-", label:"boxed fraction"},
        {value:boxedCodeOverflow, expected:"-", label:"boxed overflow"},
        {value:2147483648&, expected:"-", label:"overflow"},
        {value:"10001", expected:"-", label:"numeric text"},
        {value:boxedCodeString, expected:"-", label:"boxed numeric text"},
        {value:170000#, expected:"_", label:"double missing sentinel"},
        {value:170001#, expected:"-", label:"double outside range"}
    ]
    for each entry in codeCases
        check_value("Decode exact bounded diagnostic code: " + entry.label, entry.expected, CatalogPageProbeText(entry.value))
    end for
    boxedFalse = CreateObject("roBoolean") : boxedFalse.SetBoolean(false)
    boxedTrue = CreateObject("roBoolean") : boxedTrue.SetBoolean(true)
    wrappedTrace = {load:boxedCodeLong, childTerminal:boxedCodeDouble, owner:boxedTrue, bindingOwner:boxedFalse, generation:boxedTrue, context:boxedFalse}
    check_value("Full trace preserves boxed codes and boolean values", "L:I1 E:I1 O+ V- G+ K-", CatalogPageProbeSummary(wrappedTrace))
    check_value("Compact trace preserves only negative boxed flags", "L:I1 E:I1 V- K-", CatalogPageProbeSummary(wrappedTrace, true))
    check_value("Text and numeric impostors never become boolean flags", "L:I1", CatalogPageProbeSummary({load:boxedCodeLong,owner:"true",bindingOwner:1,generation:"false",context:0}))
    print "FAILURES="; m.failures
end sub
