function FixtureHours() as Integer
    return m.hour
end function

function FixtureMinutes() as Integer
    return m.minute
end function

function ClockText(hour as Integer, minute as Integer) as String
    return FormatClock12h({hour: hour, minute: minute, GetHours: FixtureHours, GetMinutes: FixtureMinutes})
end function

sub Main()
    m.failures = 0
    check_value("Midnight shows twelve AM", "12:00 AM", ClockText(0, 0))
    check_value("Morning minutes are padded", "8:07 AM", ClockText(8, 7))
    check_value("Noon shows twelve PM", "12:00 PM", ClockText(12, 0))
    check_value("End of day shows eleven PM", "11:59 PM", ClockText(23, 59))
    expectedHours = ["12", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"]
    matchingMinutes = 0
    for hour = 0 to 23
        period = "AM"
        if hour >= 12 then period = "PM"
        for minute = 0 to 59
            minuteText = minute.ToStr()
            if minute < 10 then minuteText = "0" + minuteText
            expected = expectedHours[hour mod 12] + ":" + minuteText + " " + period
            if ClockText(hour, minute) = expected then matchingMinutes++
        end for
    end for
    check_value("All minutes match the display contract", 1440, matchingMinutes)
    print "FAILURES="; m.failures
end sub
