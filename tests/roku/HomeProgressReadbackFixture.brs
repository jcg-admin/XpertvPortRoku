function CurrentWatchScope() as String
    return m.scope
end function
function Registry() as Object
    return m.reg
end function
function Exists(key as String) as Boolean
    return true
end function
function Read(key as String) as String
    return m.raw
end function
function Write(key as String, value as String) as Boolean
    if m.ignoreWrite <> true then m.raw = value
    return true
end function
function Flush() as Boolean
    if m.replaceOnFlush <> invalid
        m.raw = m.replaceOnFlush
        m.replaceOnFlush = invalid
    end if
    return true
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub Main()
    m.failures = 0
    m.scope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    owner = {scope:m.scope,contentId:"movie",seriesId:"",position:15}
    other = {scope:m.scope,contentId:"episode",seriesId:"season",position:42}
    original = FormatJson([owner,other])
    m.reg = {raw:original,Exists:Exists,Read:Read,Write:Write,Flush:Flush,ignoreWrite:true}
    result = RemoveHomeWatchProgress(owner)
    check_value("Ignored write cannot confirm removal", true, not result and m.reg.raw = original)
    m.reg.ignoreWrite = false
    m.reg.raw = original
    replacement = FormatJson([owner,{scope:m.scope,contentId:"episode",seriesId:"season",position:43}])
    m.reg.replaceOnFlush = replacement
    result = RemoveHomeWatchProgress(owner)
    check_value("Replacement is preserved without false success", true, not result and m.reg.raw = replacement)
    m.reg.raw = original
    result = RemoveHomeWatchProgress(owner)
    check_value("Verified removal preserves sibling record", true, result and m.reg.raw = FormatJson([other]))
    print "FAILURES=";m.failures
end sub
