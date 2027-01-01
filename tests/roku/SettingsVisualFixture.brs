function SameSettingNode(other as Object) as Boolean
    return m.serial=other.serial
end function
function SettingEventNode() as Object
    return m.node
end function
sub Main()
    m.failures=0
    result=SettingsPreferenceRow(4,"Siguiente episodio: Automático · OK: Desactivar")
    check_value("Current value excludes successor action",true,result.title="Siguiente episodio" and result.value="Automático")
    result=SettingsPreferenceRow(11,"Calidad inicial VOD: 720p")
    check_value("Quality without action suffix is shown",true,result.title="Calidad inicial VOD" and result.value="720p")
    result=SettingsPreferenceRow(8,"Sincronía externa: -2 s · OK: -0.5 s")
    check_value("Decrease subtitle offset is distinct",true,result.title="Reducir sincronía externa" and result.value="-2 s")
    result=SettingsPreferenceRow(9,"Sincronía externa: +2 s · OK: +0.5 s")
    check_value("Increase subtitle offset is distinct",true,result.title="Aumentar sincronía externa" and result.value="+2 s")
    result=SettingsPreferenceRow(5,"Audio preferido: Español si disponible · OK: Inglés")
    check_value("Audio keeps compatibility qualifier",true,result.value="Español si disponible")
    check_value("Invalid label cannot invent current value",invalid,SettingsPreferenceRow(6,"Desconocido"))
    check_value("Destructive action has no invented current value",invalid,SettingsPreferenceRow(0,"Borrar todo el historial"))
    m.labels=[]
    for i=0 to 12
        m.labels.Push({serial:i,IsSameNode:SameSettingNode,text:""})
    end for
    m.preferenceRowTitles={"4":{}}
    m.preferenceRowValues={"4":{}}
    m.labels[4].text="Siguiente episodio: Automático · OK: Desactivar"
    PresentSettingsPreferenceRow(4)
    check_value("Rendered row preserves canonical text and current value",true,m.labels[4].opacity=0 and m.preferenceRowTitles["4"].text="Siguiente episodio" and m.preferenceRowValues["4"].text="Automático")
    m.labels[4].text="Siguiente episodio: Desactivado · OK: Automático"
    OnSettingsPreferenceText({node:m.labels[4],GetRoSGNode:SettingEventNode})
    check_value("Actual preference observer refreshes saved value",true,m.preferenceRowValues["4"].text="Desactivado")
    m.labels[4].text="Desconocido"
    OnSettingsPreferenceText({node:m.labels[4],GetRoSGNode:SettingEventNode})
    check_value("Invalid projection restores original label safely",true,m.labels[4].opacity=1 and not m.preferenceRowValues["4"].visible)
    print "FAILURES=";m.failures
end sub
