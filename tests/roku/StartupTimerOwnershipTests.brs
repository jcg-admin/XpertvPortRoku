function FixtureSameNode(other as Object) as Boolean
    return m.serial = other.serial
end function
function ObserveFixture(field as String, callback as String) as Boolean
    m.observed = m.accepted and field = "fire" and callback = "OnIntroTimeout"
    return m.observed
end function
sub ReleaseFixture(field as String)
    if field = "fire"
        m.observed = false
        m.releases++
    end if
end sub
function FixtureTimer() as Dynamic
    return m.nextTimer
end function
function TimerFixture(serial as Integer, accepted=true as Boolean) as Object
    return {serial:serial, accepted:accepted, observed:false, releases:0, control:"",
        ObserveField:ObserveFixture, UnobserveField:ReleaseFixture, IsSameNode:FixtureSameNode}
end function
function EventSender() as Dynamic
    return m.sender
end function
function TimerEvent(sender as Dynamic) as Object
    return {sender:sender, GetRoSGNode:EventSender}
end function
sub ShowHome()
    m.homeShows++
end sub
sub ResetIntro(auth as Boolean)
    m.introDone = false
    m.authDone = auth
    m.introTimer = invalid
    m.introAudio = invalid
    m.enteredHome = false
    m.homeShows = 0
end sub
sub Main()
    m.failures = 0
    if AllocationOnly()
        ResetIntro(true)
        m.nextTimer = invalid
        PlayStartupIntro()
        check_value("Absent optional timer does not prevent cached Home", true, m.introDone and m.homeShows = 1)
        ResetIntro(false)
        m.nextTimer = invalid
        PlayStartupIntro()
        check_value("Absent optional timer cannot bypass authentication", true, m.introDone and m.homeShows = 0)
        print "FAILURES="; m.failures
        return
    end if
    ResetIntro(true)
    rejected = TimerFixture(1,false)
    m.nextTimer = rejected
    PlayStartupIntro()
    check_value("Rejected timer observer cannot stall cached Home", true, m.introDone and m.homeShows = 1)
    check_value("Unobserved timer cannot be started", false, rejected.control = "start")
    check_value("Rejected timer is not retained", true, m.introTimer = invalid)
    ResetIntro(false)
    m.nextTimer = TimerFixture(2,false)
    PlayStartupIntro()
    check_value("Rejected timer does not bypass Portal authentication", true, m.introDone and m.homeShows = 0)
    m.authDone = true
    TryEnterHome()
    check_value("After authentication Home opens without retrying the intro", 1, m.homeShows)

    ResetIntro(true)
    oldTimer = TimerFixture(3)
    current = TimerFixture(4)
    m.nextTimer = oldTimer
    PlayStartupIntro()
    m.nextTimer = current
    PlayStartupIntro()
    check_value("Superseded timer releases its observer", true, oldTimer.releases = 1 and oldTimer.control = "stop")
    OnIntroTimeout(TimerEvent(oldTimer))
    check_value("Retired timer cannot consume active startup", true, not m.introDone and m.introTimer <> invalid and m.homeShows = 0)
    OnIntroTimeout(TimerEvent(invalid))
    check_value("Missing event sender cannot finish startup", true, not m.introDone and m.introTimer <> invalid)
    OnIntroTimeout(TimerEvent(current))
    check_value("Current timer finishes cached startup once", true, m.introDone and m.homeShows = 1)
    check_value("Current completion stops and releases observer", true, m.introTimer = invalid and current.releases = 1 and current.control = "stop")
    OnIntroTimeout(TimerEvent(current))
    check_value("Duplicate completion cannot reopen Home", 1, m.homeShows)
    check_value("Duplicate completion cannot release current observer twice", 1, current.releases)

    ResetIntro(true)
    skipped = TimerFixture(5)
    m.nextTimer = skipped
    PlayStartupIntro()
    FinishIntro()
    check_value("Explicit skip releases pending timer", true, m.introDone and skipped.releases = 1 and skipped.control = "stop")
    OnIntroTimeout(TimerEvent(skipped))
    check_value("Late event after skip cannot reopen Home", 1, m.homeShows)
    print "FAILURES="; m.failures
end sub
