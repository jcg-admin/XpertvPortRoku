/** Doble de frontera para pruebas focalizadas de la presentación Home. */
import {readFileSync,appendFileSync} from "node:fs";
export function addVodDetailOwnerFixture(path) {
 const body=readFileSync(path,"utf8");
 const routines=[];
 if(body.includes("CreateVodDetailRequestOwner(")&&!/^function CreateVodDetailRequestOwner\(/m.test(body)) routines.push(`function CreateVodDetailRequestOwner(contentId as String, itemType as String, requestKey as Dynamic, scope as Dynamic, catalogContext as Dynamic) as Dynamic
    owner = Api_OpTask("itemData",{contentId:contentId,itemType:itemType})
    if owner = invalid then return invalid
    owner.ticket = {contentId:contentId,itemType:itemType,requestKey:requestKey,scope:scope,catalogContext:catalogContext}
    owner.CallFunc = FixtureDetailRequestCall
    return owner
end function
function FixtureDetailRequestCall(name as String) as Dynamic
    if name = "GetDetailRequest" then return m.ticket
    if name = "StartDetailRequest"
        m.control = "RUN"
        return true
    end if
    return invalid
end function`);
 if(body.includes("CurrentVodDetailTicket(")&&!/^function CurrentVodDetailTicket\(/m.test(body)) routines.push(`function CurrentVodDetailTicket() as Dynamic
    if m.vodDetailRequestOwner = invalid then return invalid
    return m.vodDetailRequestOwner.CallFunc("GetDetailRequest")
end function`);
 if(body.includes("ReleaseVodDetailRequestOwner(")&&!/^sub ReleaseVodDetailRequestOwner\(/m.test(body)) routines.push(`sub ReleaseVodDetailRequestOwner(owner as Object)
    owner.control = "STOP"
end sub`);
 if(routines.length) appendFileSync(path,"\n"+routines.join("\n")+"\n");
}
