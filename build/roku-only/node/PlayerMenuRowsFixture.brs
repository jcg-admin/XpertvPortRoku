function GetAudioChoices() as Object
    return m.audio
end function
function GetSubChoices() as Object
    if m.captionRows <> invalid then return m.captionRows
    return [{kind:"off",label:"Off",active:true},{label:"SRT"}]
end function
function GetQualityChoices() as Object
    if m.qualityRows <> invalid then return m.qualityRows
    return [{label:"720p"},{label:"1080p HDMI",shortLabel:"1080p",active:true}]
end function
function ScreenFormats() as Object
    return [{name:"Original"}]
end function
function SubSizeConfigs() as Object
    return [{name:"Normal"}]
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(flag as Boolean, yes as String, no as String) as String
    if flag then return yes
    return no
end function
sub Main()
    m.failures = 0
    m.audio = [{label:"English"},{label:"Español",active:true}]
    m.menuMode = "live"
    m.top = {isFavorite:true}
    m.screenModeIdx = 0
    m.subLangIdx = -1
    m.nativeSubTrack = ""
    rows = BuildPlayerMenuRows()
    check_value("Live keeps guide, favorites and exit without quality", true, rows.Count() = 6 and rows[0].id = "guide" and rows[4].id = "fav" and rows[5].id = "exit")
    check_value("Live rows summarize chosen audio and available captions", true, rows[1].val = "Español (2)" and rows[2].val = "Apagados (1 disp.)")
    check_value("Favorite state does not depend on a star glyph", "En Favoritos", rows[4].val)
    m.menuMode = "vod"
    m.video = {state:"paused"}
    m.subSizeIdx = 0
    m.subOffset = 0.5
    rows = BuildPlayerMenuRows()
    check_value("VOD begins with resume and quality while paused", true, rows.Count() = 7 and rows[0].id = "playpause" and rows[0].val = "Reanudar" and rows[1].id = "quality")
    check_value("Quality summary uses active short label and candidate count", "1080p (2 disp.)", rows[1].val)
    check_value("VOD exposes subtitle settings, screen layout and exit", true, rows[4].id = "subcfg" and rows[5].val = "Original" and rows[6].id = "exit")
    m.video.state = "playing"
    m.audio = []
    rows = BuildPlayerMenuRows()
    check_value("Playing exposes pause and default audio if no row is active", true, rows[0].val = "Pausar" and rows[2].val = "Por defecto")
    if m.checkEpisodeNavigation then CheckEpisodeNavigationMenu()
    if m.checkSummary then
        CheckVodAudioSummary()
    end if
    if m.checkCaptionSummary
        m.captionRows = [{kind:"off",label:"Apagados (Off)",active:false},{kind:"native",label:"Español (CC)",active:true}]
        rows = BuildPlayerMenuRows()
        check_value("System native track is reflected in the options summary", "Español (CC)", rows[3].val)
        m.nativeSubTrack = "remembered"
        m.captionRows = [{kind:"off",label:"Apagados (Off)",active:true},{kind:"native",label:"Español (CC)",active:false}]
        rows = BuildPlayerMenuRows()
        check_value("Disabled native captions summarize as Off despite local request", "Apagados (1 disp.)", rows[3].val)
        m.captionRows[0].active = false
        rows = BuildPlayerMenuRows()
        check_value("No effective selection is not reported as Off", "Sin selección confirmada", rows[3].val)
    end if
    if m.checkEffectiveSummary then CheckEffectiveAudioSummary()
    if m.checkDirectLiveMenu then CheckDirectLiveMenu()
    if m.checkQualitySingle then CheckSingleQualityMenu()
    print "FAILURES="; m.failures.ToStr()
end sub


sub ApplyVodCoverUrls(urls as Dynamic)
end sub
sub SyncVodDurationFromVideo()
end sub
function LangName(value as String) as String
    return value
end function
function SingleLangName(value as String) as String
    return value
end function
sub CheckVodAudioSummary()
    m.top = {channelCategory:"Películas", detectedVideoCodec:"H.264"}
    m.osdCategory = {}
    m.osdProgram = {}
    m.vodTopQualLbl = {}
    m.vodAudioPillLbl = {}
    m.vodDuration = 0
    m.vodVariants = [{audioInfo:"Español · English", quality:"1080p"}]
    m.vodVariantIdx = 0
    m.audio = [{kind:"none",label:"Por defecto",active:true}]
    UpdateVodOsdMeta()
    check_value("Provider audio inventory does not claim a current language", "Idioma no confirmado · 1080p", m.vodAudioPillLbl.text)
    m.vodVariants[0].audioInfo = ""
    m.audio = [{kind:"native",label:"Inglés",active:true}]
    UpdateVodOsdMeta()
    check_value("A confirmed renderer track does not require provider metadata", "Inglés · 1080p", m.vodAudioPillLbl.text)
    m.vodVariants[0].audioInfo = "Español · English"
    m.audio = [{kind:"pending",label:"Actualizando pistas…",active:false}]
    UpdateVodOsdMeta()
    check_value("A pending source still reports that tracks are updating", "Actualizando pistas… · 1080p", m.vodAudioPillLbl.text)
end sub

sub CheckEpisodeNavigationMenu()
    m.top.vodContentId = "child" : m.top.vodSeriesContentId = "season"
    m.top.episodeNavigation = {epoch:3,contentId:"child",seriesId:"season",previousId:"prior",nextId:""}
    m.vodSourceInstalled = true : m.vodIgnoreTerminal = false
    rows = BuildPlayerMenuRows()
    check_value("Only an actual available neighbor is offered", true, rows.Count() = 8 and rows[1].id = "previousEpisode" and rows[1].episode.targetId = "prior" and rows[1].episode.epoch = 3)
    m.vodSourceInstalled = false
    check_value("Loading source exposes no actionable neighbor", 7, BuildPlayerMenuRows().Count())
    m.vodSourceInstalled = true : m.top.episodeNavigation.nextId = "following"
    rows = BuildPlayerMenuRows()
    check_value("Both available episode routes carry their exact owner", true, rows.Count() = 9 and rows[1].id = "nextEpisode" and rows[1].episode.targetId = "following" and rows[1].episode.seriesId = "season" and rows[2].id = "previousEpisode" and rows[8].id = "exit")
    m.top.episodeNavigation.nextId = "child"
    m.top.episodeNavigation.nextSeriesId = "next-season"
    rows = BuildPlayerMenuRows()
    check_value("Cross-season menu carries distinct parent despite equal child", true, rows[1].episode.targetId = "child" and rows[1].episode.targetSeriesId = "next-season")
    m.top.episodeNavigation.nextId = ""
    m.top.episodeNavigation.nextPending = true
    rows = BuildPlayerMenuRows()
    check_value("Unloaded season exposes loading intent without fake child", true, rows[1].episode.targetId = "" and rows[1].episode.targetSeriesId = "next-season" and rows[1].episode.pending = true and rows[1].val = "Cargar episodios")
    m.top.vodContentId = "other"
    check_value("A retired origin cannot advertise a neighbor", 7, BuildPlayerMenuRows().Count())
end sub

sub CheckEffectiveAudioSummary()
    m.menuMode = "vod"
    m.audio = [{kind:"native",label:"Español"},{kind:"native",label:"Inglés"},{kind:"native",label:"Portugués"},{kind:"native",label:"Francés"}]
    rows = BuildPlayerMenuRows()
    check_value("Four available native tracks without effective ID are not a default", "Idioma no confirmado (4)", rows[2].val)
    m.audio = [{kind:"native",label:"Inglés"}]
    rows = BuildPlayerMenuRows()
    check_value("One available native track without effective ID remains unconfirmed", "Idioma no confirmado", rows[2].val)
    m.audio[0].active = true
    rows = BuildPlayerMenuRows()
    check_value("Effective audio still names its language", "Inglés", rows[2].val)
    m.audio = [{kind:"pending",label:"Actualizando pistas…",active:false}]
    rows = BuildPlayerMenuRows()
    check_value("Loading audio roster remains explicitly pending", "Actualizando pistas…", rows[2].val)
    m.menuMode = "live"
    m.audio = [{kind:"native",label:"Inglés"}]
    rows = BuildPlayerMenuRows()
    check_value("Live native inventory without an effective report is unconfirmed", "Idioma no confirmado", rows[1].val)
end sub

sub CheckDirectLiveMenu()
    m.menuMode="live-direct"
    rows=BuildPlayerMenuRows()
    ids=[]
    for each row in rows
        ids.Push(row.id)
    end for
    check_value("Direct Live exposes only implemented audio caption display favorite exit actions","audio,subs,screen,fav,exit",ids.Join(","))
    check_value("Direct Live exit returns to its origin instead of advertising guide",true,rows[rows.Count()-1].id="exit" and rows[rows.Count()-1].val="Volver" and rows.Count()=5)
end sub

sub CheckSingleQualityMenu()
    m.menuMode = "vod"
    m.qualityRows = [{kind:"variant",shortLabel:"720p",label:"720p (Única disponible)",active:true}]
    rows = BuildPlayerMenuRows()
    check_value("Singleton quality is informative rather than selectable", true, rows[1].val = "720p (Única disponible)" and not rows[1].hasSub)
    m.qualityRows = [{kind:"pending",label:"Actualizando calidad…",active:false}]
    rows = BuildPlayerMenuRows()
    check_value("Pending quality has no unsupported submenu", true, rows[1].val = "Actualizando calidad…" and not rows[1].hasSub)
    m.qualityRows = [{kind:"variant",shortLabel:"720p",active:true},{kind:"variant",shortLabel:"480p",active:false}]
    rows = BuildPlayerMenuRows()
    check_value("Multiple alternatives preserve the actual selection route", true, rows[1].val = "720p (2 disp.)" and rows[1].hasSub)
end sub
