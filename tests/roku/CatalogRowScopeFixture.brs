function CurrentWatchScope() as Dynamic
    return m.scope
end function
sub Main()
    m.failures=0
    a="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope=a
    plain={contentId:"plain",name:"Plain"}
    own={contentId:"own",name:"Owned",_historyScope:a,_homeContinueScope:a}
    foreign={contentId:"foreign",name:"Other private row",_historyScope:b}
    wrongContinue={contentId:"wrong",name:"Other continuation",_homeContinueScope:b}
    contradictory={contentId:"contradictory",name:"Contradictory",_historyScope:a,_homeContinueScope:b}
    malformed={contentId:"malformed",name:"Malformed",_historyScope:{owner:a}}
    incoming=[plain,own,foreign,wrongContinue,contradictory,malformed]
    rows=[]
    check_value("Mixed VOD page retains legitimate neighboring rows", "", VodPageValidationError({assetList:incoming},1))
    MergeVodPageRows(rows,incoming)
    check_value("VOD page admits only markerless or currently owned rows",true,rows.Count()=2 and rows[0].contentId="plain" and rows[1].contentId="own")
    check_value("Only foreign VOD rows are invalid, not an empty catalog page","invalid_list",VodPageValidationError({assetList:[foreign,wrongContinue,contradictory,malformed]},1))
    protected={contentId:"protected",name:"Other protected",restricted:"1",_historyScope:b}
    results=[]
    evidence={hasRestrictedRows:false}
    admitted=AppendSearchRows(results,{resourceList:incoming},"resourceList",evidence)
    check_value("Mixed search group retains legitimate neighboring titles",true,admitted and results.Count()=2 and results[0].contentId="plain" and results[1].contentId="own")
    result=AppendSearchRows(results,{seriesList:[foreign,protected]},"seriesList",evidence)
    check_value("Foreign search group is not valid or counted as current restricted titles",true,not result and not evidence.hasRestrictedRows and results.Count()=2)
    currentProtected={contentId:"owned-protected",restricted:"1",_historyScope:a}
    admitted=AppendSearchRows(results,{seriesList:[currentProtected]},"seriesList",evidence)
    check_value("Current protected search titles retain existing hidden pagination evidence",true,admitted and evidence.hasRestrictedRows and results.Count()=2)
    m.scope=invalid
    rows=[]
    MergeVodPageRows(rows,incoming)
    check_value("No local identity is required for markerless provider rows",true,rows.Count()=1 and rows[0].contentId="plain")
    results=[]
    evidence={hasRestrictedRows:false}
    admitted=AppendSearchRows(results,{resourceList:incoming},"resourceList",evidence)
    check_value("Unknown local scope denies explicit claims without rejecting direct access",true,admitted and results.Count()=1 and results[0].contentId="plain")
    m.scope=b
    rows=[]
    MergeVodPageRows(rows,incoming)
    check_value("Changing context permits only its own explicit scope",true,rows.Count()=3 and rows[0].contentId="plain" and rows[1].contentId="foreign" and rows[2].contentId="wrong")
    print "FAILURES=";m.failures
end sub
