function CurrentWatchScope() as Dynamic
    return m.scope
end function
function FirstImageUrl(row as Object) as String
    return ""
end function
sub RememberVodMetadataCache(key as Dynamic,data as Object)
    m.cacheAttempts++
end sub
sub RestoreVodEpisodeFocus(season as Object)
    m.focusRestores++
end sub
sub RenderVodDetail()
    m.renders++
end sub
sub Main()
    m.failures=0
    a="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope=a
    m.vodDetailSeries={contentId:"series"}
    m.vodDetailSeriesData={}
    m.cacheAttempts=0
    m.focusRestores=0
    m.renders=0
    own={contentId:"own",episodeNumber:2,_historyScope:a}
    plain={contentId:"plain",episodeNumber:1}
    foreign={contentId:"foreign",episodeNumber:3,_historyScope:b}
    contradictory={contentId:"wrong",episodeNumber:4,_historyScope:a,_homeContinueScope:b}
    malformed={contentId:"malformed",episodeNumber:5,_homeContinueScope:["invalid"]}
    protected={contentId:"protected",episodeNumber:6,restricted:"1",_historyScope:a}
    season={seasonId:"actual",episodes:[],loaded:false,failed:false}
    ApplyVodSeasonData(season,"actual",{contentId:"actual",simpleProgramList:[own,plain,foreign,contradictory,malformed,protected]},invalid,true,true)
    check_value("Confirmed season ID remains intact",true,season.seasonId="actual" and season.loaded=true)
    check_value("Season presentation only exposes current and ordinary provider episodes",true,season.episodes.Count()=2 and season.episodes[0].contentId="plain" and season.episodes[1].contentId="own")
    check_value("Valid episode group preserves normal focus restoration",1,m.focusRestores)
    season={seasonId:"actual",episodes:[],loaded:false,failed:false}
    ApplyVodSeasonData(season,"actual",{contentId:"actual",simpleProgramList:[foreign,contradictory,malformed]},invalid,true,true)
    check_value("Only contradictory nested rows cannot claim successful empty season",true,season.loaded=false and season.failed=true and season.episodes.Count()=0)
    season={seasonId:"actual",episodes:[],loaded:false,failed:false}
    ApplyVodSeasonData(season,"actual",{contentId:"actual",simpleProgramList:[protected]},invalid,true,true)
    check_value("Own protected episodes retain existing recognized-empty behavior",true,season.loaded=true and season.failed=false and season.episodes.Count()=0)
    season={seasonId:"actual",episodes:[],loaded:false,failed:false}
    ApplyVodSeasonData(season,"actual",{contentId:"different",simpleProgramList:[plain]},invalid,true,true)
    check_value("Mismatched season response cannot replace requested season",true,season.loaded=false and season.failed=true)
    groups=[]
    directory=[{contentId:"owned-season",seasonNumber:2,_historyScope:a},{contentId:"plain-season",seasonNumber:1},{contentId:"foreign-season",seasonNumber:3,_historyScope:b},{contentId:"locked-season",seasonNumber:4,restricted:"1",_historyScope:a}]
    MergeVodSeasonDirectory(groups,directory,"actual",HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Directory excludes foreign and protected season labels",true,groups.Count()=2 and groups[0].seasonId="owned-season" and groups[1].seasonId="plain-season")
    neighbor=ResolveVodEpisodeNeighbor({seasonId:"actual",loaded:true,episodes:[plain,foreign]},"plain","actual",1,HasPlayableEpisodeId,IsAvailableVodSeasonRow)
    check_value("Retained neighbor cannot navigate to foreign local ownership",invalid,neighbor)
    m.scope=invalid
    season={seasonId:"actual",episodes:[],loaded:false,failed:false}
    ApplyVodSeasonData(season,"actual",{contentId:"actual",simpleProgramList:[plain,own]},invalid,true,true)
    check_value("Markerless provider episodes remain available without local identity",true,season.loaded and season.episodes.Count()=1 and season.episodes[0].contentId="plain")
    print "FAILURES=";m.failures
end sub
