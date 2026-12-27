function ReadPortalRequestCandidates(rawCandidates as Dynamic, fallback as Dynamic) as Object
    cand = []
    if rawCandidates <> invalid and rawCandidates.Count() > 0
        for each u in rawCandidates
            if u <> invalid and Type(u) = "String" and u.Trim() <> "" then cand.Push(u)
        end for
    end if
    if cand.Count() = 0 and fallback <> invalid and fallback.Trim() <> ""
        cand.Push(fallback)
    end if
    return cand
end function
