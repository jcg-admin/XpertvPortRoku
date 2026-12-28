sub Main()
    m.failures = 0
    m.vodDetailSeasonIdx = 1
    m.vodDetailEpisodeIdx = 4
    episodes = [
        {id:"first", seasonNumber:2, season:"ignored"},
        {id:"second"},
        {id:"third", seasonNum:"2"},
        {id:"fourth", seriesNo:"1"},
        {id:"fifth", seasonNumber:""}
    ]
    BuildVodSeasons(episodes)
    seasons = m.vodDetailSeasons
    check_value("Interleaved episodes yield three groups", 3, seasons.Count())
    check_value("First observed season retains priority", "Temporada 2", seasons[0].name)
    check_value("Aliases share the same season", 2, seasons[0].episodes.Count())
    check_value("Episodes preserve first-to-last input order", "first:third", seasons[0].episodes[0].id + ":" + seasons[0].episodes[1].id)
    check_value("Missing season keeps Spanish fallback label", "Episodios", seasons[1].name)
    check_value("Missing and empty season values share the fallback", "second:fifth", seasons[1].episodes[0].id + ":" + seasons[1].episodes[1].id)
    check_value("Seasons are not sorted", "1", seasons[2].key)
    check_value("Valid season selection is preserved", 1, m.vodDetailSeasonIdx)
    check_value("Episode selection resets", 0, m.vodDetailEpisodeIdx)
    BuildVodSeasons([])
    check_value("Empty seasons reset selection", true, m.vodDetailSeasons.Count() = 0 and m.vodDetailSeasonIdx = 0)
    if IncludeProviderEpisodeCase() then CheckProviderEpisodeNumber()
    print "FAILURES="; m.failures
end sub

sub CheckProviderEpisodeNumber()
    check_value("The chapter exposes the number supplied by the catalog", "12", EpisodeNumberText({contentId:"one",seriesNumber:12}))
    check_value("The provider chapter label can retain leading zeroes", "003", EpisodeNumberText({contentId:"two",seriesNumber:"003"}))
    check_value("A previously supported explicit episode number keeps priority", "7", EpisodeNumberText({episodeNumber:7,seriesNumber:12}))
    check_value("No number is invented from the playback identity", "", EpisodeNumberText({contentId:"unrelated"}))
end sub
