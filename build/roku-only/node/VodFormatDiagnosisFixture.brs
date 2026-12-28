function HasFixtureErrorInfo(name as String) as Boolean
    return name = "errorInfo" and m.errorInfo <> invalid
end function

function ReadFixtureErrorInfo(name as String) as Dynamic
    return m.errorInfo
end function

function ObservedFormatError(message as Dynamic, category as Dynamic) as Boolean
    info = invalid
    if category <> invalid then info = {category:category}
    m.video = {errorMsg:message, errorInfo:info, HasField:HasFixtureErrorInfo, GetField:ReadFixtureErrorInfo}
    return IsFormatError()
end function

sub Main()
    m.failures = 0
    check_value("HTTP rejection stays separate from format", false, ObservedFormatError("Unsupported media format", "HTTP"))
    check_value("DRM rejection cannot activate a format fallback", false, ObservedFormatError("Unsupported video codec", "drm"))
    check_value("A malformed response format is not codec evidence", false, ObservedFormatError("Invalid header format", invalid))
    check_value("Unsupported transport wording is not media evidence", false, ObservedFormatError("Unsupported protocol", invalid))
    check_value("Explicit unsupported stream format still qualifies", true, ObservedFormatError("Unsupported stream format", "mediaerror"))
    check_value("Known media category plus explicit rejected format is retained", true, ObservedFormatError("The format is not supported", "mediaerror"))
    check_value("Specific unsupported audio is still a media error", true, ObservedFormatError("Unsupported audio codec", invalid))
    check_value("Unknown media format stays a media error, not a codec label", true, ObservedFormatError("Unknown media format", invalid))
    check_value("An empty error is not evidence", false, ObservedFormatError(invalid, invalid))
    check_value("A broad media category alone is insufficient", false, ObservedFormatError("Stream data truncated", "mediaerror"))
    print "FAILURES="; m.failures
end sub
