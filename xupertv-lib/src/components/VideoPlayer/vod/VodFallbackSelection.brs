function FindNextDirectVodVariant(variants as Object, currentIndex as Integer, hardware as Object) as Integer
    ' Mantener el orden dentro de cada clase y no repetir índices retirados.
    firstUnknown = -1
    for nextIndex = currentIndex + 1 to variants.Count() - 1
        candidate = variants[nextIndex]
        codec = SafeStr(candidate.codec)
        support = Hardware_VariantSupported(hardware, codec, candidate.height)
        if support = true then return nextIndex
        if support = invalid and firstUnknown < 0 then firstUnknown = nextIndex
    end for
    return firstUnknown
end function
