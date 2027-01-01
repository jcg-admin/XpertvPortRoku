function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function THEME_ACCENT() as String
    return "0x174D76FF"
end function
sub ActivateSetting()
    m.activated = m.idx
    m.activations++
end sub
sub Main()
    m.failures = 0
    m.labels = [{visible:true},{visible:true},{visible:true},{visible:true},{visible:true},{visible:true},{visible:true},{visible:true},{visible:true},{visible:true},{visible:true}]
    m.bgs = [{},{},{},{},{},{},{},{},{},{},{}]
    m.categoryLabels = [{},{},{},{},{},{},{},{}]
    m.categoryBgs = [{},{},{},{},{},{},{},{}]
    m.categoryPanels = [{},{},{},{},{},{},{},{}]
    m.categoryFrames = [{},{},{},{},{},{},{},{}]
    m.actionFrames = [{},{},{},{},{},{},{},{},{},{},{}]
    m.top = {action:"",visible:true}
    m.status = {text:""}
    m.idx = 0
    m.categoryIdx = 0
    m.settingsInActions = false
    m.activations = 0
    m.activated = -1
    HighlightSettings()
    check_value("Only reproduction panel visible initially", true, m.categoryPanels[0].visible = true and m.categoryPanels[1].visible = false)
    check_value("Initial focus is one rectangle on the sidebar", true, m.categoryFrames[0].visible = true and m.categoryFrames[1].visible = false and m.actionFrames[4].visible = false)
    onKeyEvent("OK",true)
    check_value("Focus moves from category to action rectangle", true, m.categoryFrames[0].visible = false and m.actionFrames[4].visible = true)
    check_value("Playback category enters explicit next episode action", true, m.settingsInActions and m.idx = 4 and m.activations = 0)
    onKeyEvent("down",true)
    check_value("Seek interval is the second action in Playback", true, m.idx = 6 and m.actionFrames[6].visible and not m.actionFrames[4].visible)
    onKeyEvent("down",true)
    check_value("Seek interval cannot move into the Audio category action", 6, m.idx)
    onKeyEvent("back",true)
    onKeyEvent("down",true)
    onKeyEvent("OK",true)
    check_value("Audio preference is reachable with explicit focus", true, m.settingsInActions and m.idx = 5 and m.actionFrames[5].visible and m.activations = 0)
    onKeyEvent("down",true)
    check_value("External subtitle size is a separate focus row", true, m.idx = 7 and m.actionFrames[7].visible and not m.actionFrames[5].visible)
    onKeyEvent("down",true)
    check_value("External subtitle decrement has explicit focus", true, m.idx = 8 and m.actionFrames[8].visible)
    onKeyEvent("down",true)
    check_value("External subtitle increment has explicit focus", true, m.idx = 9 and m.actionFrames[9].visible)
    onKeyEvent("down",true)
    check_value("Subtitle row cannot navigate into a different category", 9, m.idx)
    onKeyEvent("back",true)
    onKeyEvent("down",true)
    onKeyEvent("OK",true)
    check_value("Screen category enters its own explicit format action", true, m.settingsInActions and m.idx = 10 and m.actionFrames[10].visible and m.activations = 0)
    onKeyEvent("back",true)
    for i = 1 to 3
        onKeyEvent("down",true)
    end for
    check_value("Navigate to history and favorites without action", true, m.categoryIdx = 5 and m.categoryPanels[5].visible = true and not m.categoryPanels[0].visible and m.activations = 0)
    onKeyEvent("OK",true)
    check_value("OK enters actions without destructive invocation", true, m.settingsInActions and m.idx = 0 and m.activations = 0)
    onKeyEvent("down",true)
    check_value("Only favorites is next in history category", 1, m.idx)
    onKeyEvent("down",true)
    check_value("Action navigation cannot leave its category", 1, m.idx)
    onKeyEvent("OK",true)
    check_value("Existing favorites action is invoked by explicit OK", true, m.activations = 1 and m.activated = 1)
    onKeyEvent("left",true)
    onKeyEvent("down",true)
    onKeyEvent("right",true)
    check_value("Parental category routes existing PIN index", true, m.categoryIdx = 6 and m.idx = 2 and m.activations = 1)
    onKeyEvent("back",true)
    check_value("Back returns only the category focus rectangle", true, m.actionFrames[2].visible = false and m.categoryFrames[6].visible = true)
    check_value("Back from actions returns sidebar without closing", true, not m.settingsInActions and m.top.action = "")
    onKeyEvent("back",true)
    check_value("Back from sidebar closes Settings", "close", m.top.action)
    ' Las teclas pertenecen al diálogo mientras éste conserve su propiedad.
    m.top.action = ""
    m.categoryIdx = 0
    m.settingsInActions = false
    m.confirmDlg = {owner:"confirmation"}
    check_value("Confirmation receives sidebar down", false, onKeyEvent("down",true))
    check_value("Confirmation keeps sidebar category", 0, m.categoryIdx)
    check_value("Confirmation receives sidebar OK", false, onKeyEvent("OK",true))
    check_value("Confirmation cannot enter actions", false, m.settingsInActions)
    check_value("Confirmation receives sidebar Back", false, onKeyEvent("back",true))
    check_value("Confirmation cannot close settings", "", m.top.action)
    m.confirmDlg = invalid
    m.pinDlg = {owner:"pin"}
    m.settingsInActions = true
    m.idx = 4
    check_value("PIN receives action down", false, onKeyEvent("down",true))
    check_value("PIN preserves action index", 4, m.idx)
    check_value("PIN receives action OK", false, onKeyEvent("OK",true))
    check_value("PIN cannot activate settings", 1, m.activations)
    check_value("PIN receives action Back", false, onKeyEvent("back",true))
    check_value("PIN preserves action focus", true, m.settingsInActions)
    m.pinDlg = invalid
    check_value("Navigation resumes after modal closes", true, onKeyEvent("back",true))
    check_value("Back restores category after modal closes", false, m.settingsInActions)
    m.top.visible = false
    m.top.action = ""
    check_value("Hidden settings cannot consume Down", false, onKeyEvent("down",true))
    check_value("Hidden settings cannot change category", 0, m.categoryIdx)
    check_value("Hidden settings cannot enter actions", false, onKeyEvent("OK",true))
    check_value("Hidden settings cannot request closing", false, onKeyEvent("back",true))
    check_value("Hidden queued keys preserve action", "", m.top.action)
    m.top.visible = true
    m.categoryIdx = 1
    HighlightSettings()
    onKeyEvent("right",true)
    check_value("Return to Audio restores the prior subtitle action focus", true, m.idx = 9 and m.actionFrames[9].visible and not m.actionFrames[5].visible and m.activations = 1)
    onKeyEvent("back",true)
    m.categoryIdx = 5
    HighlightSettings()
    onKeyEvent("right",true)
    check_value("History category restores its own previous favorites focus", true, m.idx = 1 and m.actionFrames[1].visible and m.activations = 1)
    onKeyEvent("back",true)
    m.labels[1].visible = false
    onKeyEvent("right",true)
    check_value("A retired action cannot regain focus", true, m.idx = 0 and m.activations = 1)
    if IncludeMainRailTests()
        m.top.action=""
        onKeyEvent("left",true)
        check_value("Left from action returns to settings category first",true,not m.settingsInActions and m.top.action="")
        check_value("Left from category requests return to the existing main rail",true,onKeyEvent("left",true) and m.top.action="close")
        m.top.action="" : m.confirmDlg={owner:"confirm"}
        check_value("Left cannot close Settings over the owning confirmation",true,not onKeyEvent("left",true) and m.top.action="")
    end if
    if IncludePlaybackOrderTests()
        m.confirmDlg=invalid
        m.labels.Push({visible:true}) : m.labels.Push({visible:true}) : m.labels.Push({visible:true})
        m.bgs.Push({}) : m.bgs.Push({}) : m.bgs.Push({})
        m.actionFrames.Push({}) : m.actionFrames.Push({}) : m.actionFrames.Push({})
        m.categoryIdx=0 : m.settingsInActions=false : m.settingsActionFocus=invalid
        HighlightSettings()
        onKeyEvent("right",true)
        check_value("Playback starts with the actual resume preference",true,m.idx=12 and m.actionFrames[12].visible)
        onKeyEvent("down",true)
        check_value("Playback moves next to actual next episode mode",true,m.idx=4 and m.actionFrames[4].visible)
        onKeyEvent("down",true)
        check_value("Playback then reaches initial quality",true,m.idx=11 and m.actionFrames[11].visible)
        onKeyEvent("down",true)
        check_value("Playback ends at seek interval",true,m.idx=6 and m.actionFrames[6].visible)
        onKeyEvent("down",true)
        check_value("Down at final playback row stays within category",6,m.idx)
        onKeyEvent("up",true)
        onKeyEvent("left",true)
        onKeyEvent("right",true)
        check_value("Returning to Playback preserves the exact action identity",true,m.idx=11 and m.actionFrames[11].visible)
    end if
    print "FAILURES=";m.failures
end sub
