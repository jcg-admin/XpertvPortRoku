function EventValue() as String
    return m.value
end function
function EventNode() as Object
    return m.src
end function
function MatchVideo(other as Object) as Boolean
    return m.id = other.id
end function
function FmtEvent(src as Object, value as String) as Object
    return {src:src,value:value,GetData:EventValue,GetRoSGNode:EventNode}
end function
sub Main()
    m.failures = 0
    m.bridgeUsed = false
    m.top = {detectedVideoFormat:"",detectedVideoCodec:"",detectedAudioFormat:""}
    m.video = {id:2,IsSameNode:MatchVideo,content:{},videoFormat:"avc",audioFormat:"aac"}
    retired = {id:1,IsSameNode:MatchVideo}
    OnVideoFormat(FmtEvent(retired,"avc"))
    check_value("A retired node cannot label Video", "", m.top.detectedVideoFormat)
    OnVideoFormat(FmtEvent(m.video,"hevc"))
    check_value("Queued format differing from Video cannot label current content", "", m.top.detectedVideoCodec)
    OnAudioFormat(FmtEvent(m.video,"ac3"))
    check_value("Queued audio cannot label current content", "", m.top.detectedAudioFormat)
    m.video.content = invalid
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Withdrawn content cannot acquire audio format", "", m.top.detectedAudioFormat)
    m.video.content = {}
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Current video retains codec projection", "H.264/AVC", m.top.detectedVideoCodec)
    check_value("Current audio retains format projection", "aac", m.top.detectedAudioFormat)
    m.osdMode = "vod"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.top.detectedVideoFormat = ""
    m.top.detectedVideoCodec = ""
    m.top.detectedAudioFormat = ""
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Old Video format cannot label replacement before installation", true, m.top.detectedVideoFormat = "" and m.top.detectedVideoCodec = "")
    check_value("Old audio cannot label replacement before installation", "", m.top.detectedAudioFormat)
    m.vodSourceInstalled = true
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("Installed replacement may publish matching formats", true, m.top.detectedVideoCodec = "H.264/AVC" and m.top.detectedAudioFormat = "aac")
    if CheckTerminalFormats() then CheckFormatAfterFailure()
    if CheckFinishedFormats() then CheckFormatAfterFinish()
    if CheckVodCodecCacheOwner() then CheckVodCodecCachePublication()
    print "FAILURES="; m.failures.ToStr()
end sub


sub CheckFormatAfterFailure()
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.video.videoFormat = "hevc"
    m.video.audioFormat = "eac3"
    OnVideoFormat(FmtEvent(m.video,"hevc"))
    OnAudioFormat(FmtEvent(m.video,"eac3"))
    check_value("Failed VOD preserves its previous codec and video evidence", true, m.top.detectedVideoCodec = "H.264/AVC" and m.top.detectedVideoFormat = "avc")
    check_value("Failed VOD preserves its previous audio evidence", "aac", m.top.detectedAudioFormat)
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    m.video.videoFormat = "h264"
    OnVideoFormat(FmtEvent(m.video,"h264"))
    check_value("Cancelled VOD rejects retained renderer format", "avc", m.top.detectedVideoFormat)

    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.videoFormat = "hevc"
    OnVideoFormat(FmtEvent(m.video,"hevc"))
    OnAudioFormat(FmtEvent(m.video,"eac3"))
    check_value("Replacement can publish fresh codec and audio evidence", true, m.top.detectedVideoCodec = "H.265/HEVC" and m.top.detectedAudioFormat = "eac3")
end sub

sub CheckFormatAfterFinish()
    ' Un fin normal conserva el contenido y su mismo renderer.
    m.vodPlaybackState = "PLAYBACK_FINISHED"
    m.video.videoFormat = ""
    m.video.audioFormat = ""
    OnVideoFormat(FmtEvent(m.video,""))
    OnAudioFormat(FmtEvent(m.video,""))
    check_value("Finished VOD keeps its last observed video format", "hevc", m.top.detectedVideoFormat)
    check_value("Finished VOD keeps its last observed audio format", "eac3", m.top.detectedAudioFormat)

    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.content = {}
    m.video.videoFormat = "avc"
    m.video.audioFormat = "aac"
    OnVideoFormat(FmtEvent(m.video,"avc"))
    OnAudioFormat(FmtEvent(m.video,"aac"))
    check_value("A later loading attempt still publishes its own formats", true, m.top.detectedVideoFormat = "avc" and m.top.detectedVideoCodec = "H.264/AVC" and m.top.detectedAudioFormat = "aac")
end sub

function CodecCache_Load(scoped = false as Boolean) as Object
    return {}
end function
function CurrentWatchScope() as Dynamic
    return m.scope
end function

sub CodecCache_Save(itemId as String, codec as String, scoped = false as Boolean)
    m.cacheWrites.Push([itemId,codec,scoped])
end sub

sub CheckVodCodecCachePublication()
    m.cacheWrites = []
    m.vodCodecCache = {}
    m.scope = "v1:" + String(64,"a")
    m.vodPlaybackScope = m.scope
    m.lastVodPlaybackItem = {contentId:"movie",version:"current"}
    m.lastVodPlaybackSeriesId = ""
    m.activeVodCodecKey = VodCodecKey(m.lastVodPlaybackItem)
    m.player = {id:3,IsSameNode:MatchVideo,visible:true,vodContentId:"movie",vodSeriesContentId:"",
        detectedVideoCodec:"H.264/AVC",detectedVideoFormat:"avc",vodPlaybackState:"PLAYBACK_PLAYING"}
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Owned native format may update exact VOD cache", true, m.cacheWrites.Count() = 1 and m.cacheWrites[0][0] = VodCodecScopePrefix("movie") and m.cacheWrites[0][1] = "H.264/AVC" and m.cacheWrites[0][2] and m.vodCodecCache[m.activeVodCodecKey] = "H.264/AVC" and m.vodCodecCache[VodCodecScopePrefix("movie")] = "H.264/AVC")
    m.activeVodCodecKey = ""
    m.vodPlaybackScope = invalid
    m.livePreviewOwner = {item:{channelCode:"live"}}
    m.player.detectedVideoCodec = "H.265/HEVC"
    m.player.detectedVideoFormat = "hevc"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.265/HEVC"))
    check_value("Live renderer cannot overwrite the last VOD cache", 1, m.cacheWrites.Count())
    m.activeVodCodecKey = VodCodecKey(m.lastVodPlaybackItem)
    m.vodPlaybackScope = m.scope
    OnDetectedVideoCodec(FmtEvent(m.player,"H.265/HEVC"))
    check_value("Live ownership rejects publication even with retained VOD fields", 1, m.cacheWrites.Count())
    m.livePreviewOwner = invalid
    m.player.detectedVideoFormat = ""
    OnDetectedVideoCodec(FmtEvent(m.player,"H.265/HEVC"))
    check_value("Codec declaration without observed Video format is not cached as effective", 1, m.cacheWrites.Count())
    m.player.detectedVideoFormat = "avc"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.265/HEVC"))
    check_value("Contradictory observed format cannot substantiate codec declaration", 1, m.cacheWrites.Count())
    m.player.detectedVideoCodec = "H.264/AVC"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.265/HEVC"))
    check_value("Retired scalar cannot populate a successor cache", 1, m.cacheWrites.Count())
    m.player.vodContentId = "other"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Different title cannot publish to the last item cache", 1, m.cacheWrites.Count())
    m.player.vodContentId = "movie"
    m.player.vodSeriesContentId = "other-series"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Different series context cannot publish to the last item cache", 1, m.cacheWrites.Count())
    m.player.vodSeriesContentId = ""
    m.scope = "v1:" + String(64,"b")
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Retired provider scope cannot populate persistent codec cache", 1, m.cacheWrites.Count())
    m.scope = "v1:" + String(64,"a")
    m.lastVodPlaybackItem.version = "next"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Changed content version cannot publish to retired cache key", 1, m.cacheWrites.Count())
    m.lastVodPlaybackItem.version = "current"
    OnDetectedVideoCodec(FmtEvent({id:4,IsSameNode:MatchVideo},"H.264/AVC"))
    check_value("Different node cannot publish observed codec", 1, m.cacheWrites.Count())
    m.player.visible = false
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Closed player cannot repopulate persistent codec cache", 1, m.cacheWrites.Count())
    m.player.visible = true
    m.player.vodPlaybackState = "PLAYBACK_CANCELLED"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Cancelled VOD cannot publish a delayed codec", 1, m.cacheWrites.Count())
    m.player.vodPlaybackState = "PLAYBACK_PLAYING"
    before = m.cacheWrites.Count()
    OnDetectedVideoCodec(FmtEvent(m.player,"H.264/AVC"))
    check_value("Verified successor native format still updates current cache", before + 1, m.cacheWrites.Count())
    before = m.cacheWrites.Count()
    m.lastVodPlaybackSeriesMode = true
    m.lastVodPlaybackSeriesId = "series"
    m.player.vodSeriesContentId = "series"
    m.player.vodPlaybackState = "PLAYBACK_LOADING"
    m.player.detectedVideoFormat = "hevc"
    m.player.detectedVideoCodec = "H.265/HEVC"
    OnDetectedVideoCodec(FmtEvent(m.player,"H.265/HEVC"))
    check_value("Matching episodic owner may report a new format while loading", true, m.cacheWrites.Count() = before + 1 and m.vodCodecCache[m.activeVodCodecKey] = "H.265/HEVC")
end sub
