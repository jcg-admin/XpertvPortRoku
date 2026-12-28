function MeasureLiveGuideWidth(entries as Object, heading as String, channels as Boolean) as Integer
    widest = 0
    for each entry in entries
        width = TextW(SafeStr(entry.name), 17)
        if width > widest then widest = width
    end for

    if channels
        width = widest + 196
        headingWidth = TextW(UCase(heading), 25) + 60
        if headingWidth > width then width = headingWidth
        if width < 460 then return 460
        if width > 650 then return 650
    else
        width = widest + 112
        if width < 390 then return 390
        if width > 540 then return 540
    end if
    return width
end function
