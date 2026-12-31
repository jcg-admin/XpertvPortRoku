function ReadPortalRequestCandidates(rawCandidates as Dynamic, fallback as Dynamic) as Object
    cand = []
    seen = {}
    seen.SetModeCaseSensitive()
    if rawCandidates <> invalid and rawCandidates.Count() > 0
        for each u in rawCandidates
            if u <> invalid and Type(u) = "String"
                candidate = u.Trim()
                if candidate <> "" and not seen.DoesExist(candidate)
                    cand.Push(candidate)
                    seen[candidate] = true
                end if
            end if
        end for
    end if
    if cand.Count() = 0 and fallback <> invalid and fallback.Trim() <> ""
        cand.Push(fallback.Trim())
    end if
    return cand
end function
