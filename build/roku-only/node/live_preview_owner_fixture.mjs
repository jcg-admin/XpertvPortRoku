/** Dobles del contrato LiveScreen para arneses que ejecutan sólo Home. */
import {readFileSync,appendFileSync} from "node:fs";

export function addLivePreviewOwnerFixture(path) {
    const body=readFileSync(path,"utf8");
    const extra=[];
    const missing=name=>body.includes(name+"(")&&!new RegExp("^(sub|function) "+name+"\\(","mi").test(body);
    if(missing("PublishLivePreviewOwner")) extra.push(`function PublishLivePreviewOwner(ticket as Object) as Boolean
    m.livePreviewOwner = ticket
    return true
end function`);
    if(missing("RetireLivePreviewOwner")) extra.push(`function RetireLivePreviewOwner() as Boolean
    m.livePreviewOwner = invalid
    return true
end function`);
    if(missing("LivePreviewSnapshot")) extra.push(`function LivePreviewSnapshot() as Dynamic
    return m.livePreviewOwner
end function`);
    if(missing("LivePreviewScope")) extra.push(`function LivePreviewScope() as Dynamic
    if m.livePreviewOwner = invalid then return invalid
    return m.livePreviewOwner.scope
end function`);
    if(missing("ResolveLivePreviewSelection")||missing("RestoreLivePreviewReturn")) extra.push(`function ResolveLivePreviewSelection() as Object
    owner = m.livePreviewOwner
    if owner = invalid or m.player = invalid then return {state:"stale",index:-1}
    code = SafeStr(m.player.channelCode)
    if SafeStr(owner.item.channelCode) <> code then return {state:"stale",index:-1}
    if owner.generation <> invalid and m.player.requestGeneration <> owner.generation then return {state:"stale",index:-1}
    originId = SafeStr(owner.item.id)
    if originId = "" then originId = code
    selected = -1
    for i=0 to m.items.Count()-1
        row=m.items[i]
        if SafeStr(row.channelCode)=code
            rowId=SafeStr(row.id)
            if rowId="" then rowId=code
            if selected>=0 or rowId<>originId then return {state:"ambiguous",index:-1}
            selected=i
        end if
    end for
    if selected<0 then return {state:"missing",index:-1}
    return {state:"matched",index:selected}
end function`);
    if(missing("RestoreLivePreviewReturn")) extra.push(`sub RestoreLivePreviewReturn()
    ' El regreso compuesto se verifica con el propietario real en su arnés.
end sub`);
    if(extra.length) appendFileSync(path,"\n"+extra.join("\n")+"\n");
}
