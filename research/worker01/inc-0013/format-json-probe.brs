sub Main()
    inner = FormatJson([{idx: 0, lang: "spa", pid: 257}])
    print "@" + FormatJson({tracks: inner})
end sub
