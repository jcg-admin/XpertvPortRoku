function FindNextDirectVodVariant(variants as Object, currentIndex as Integer, hardware as Object) as Integer
    ' Sólo descartar alternativas con incompatibilidad comprobada.
    for nextIndex = currentIndex + 1 to variants.Count() - 1
        candidate = variants[nextIndex]
        codec = SafeStr(candidate.codec)
        if Hardware_VariantSupported(hardware, codec, candidate.height) <> false then return nextIndex
    end for
    return -1
end function
