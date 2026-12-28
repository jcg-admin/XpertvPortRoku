function FormatClock12h(dateTime = invalid as Dynamic) as String
    localTime = dateTime
    if localTime = invalid
        localTime = CreateObject("roDateTime")
        localTime.ToLocalTime()
    end if
    hour = localTime.GetHours()
    minute = localTime.GetMinutes()
    period = "AM"
    if hour >= 12 then period = "PM"
    displayHour = hour mod 12
    if displayHour = 0 then displayHour = 12
    return displayHour.ToStr() + ":" + Right("00" + minute.ToStr(), 2) + " " + period
end function
