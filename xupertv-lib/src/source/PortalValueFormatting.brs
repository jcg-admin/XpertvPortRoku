function JsonEsc(s as String) as String
    bs = Chr(92)
    out = s.Replace(bs, bs + bs)
    out = out.Replace(Chr(34), bs + Chr(34))
    out = out.Replace(Chr(13), " ")
    out = out.Replace(Chr(10), " ")
    out = out.Replace(Chr(9), " ")
    return out
end function
function CoerceInteger(v as Dynamic) as Integer
    if v = invalid then return 0
    if Type(v) = "String" or Type(v) = "roString" then return Int(Val(v))
    return Int(v)
end function
