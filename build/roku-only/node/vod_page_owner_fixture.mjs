/** Adapta los arneses de presentación al dueño de transporte CatalogScreen. */
import {readFileSync,appendFileSync,existsSync} from "node:fs";
export function addVodPageOwnerFixture(path,home,source) {
 const body=readFileSync(path,"utf8");
 if(!/\b(CurrentVodPageTicket|TakeVodPageOwner|RetireVodPageOwner|CreateVodPageRequestOwner|VodPageIdentityMatches)\(/.test(body)) return;
 const missing=name=>!new RegExp("^(sub|function) "+name+"\\(","mi").test(body);
 const extra=[];
 const probe=source+"/source/VodCatalogPageProbe.brs";
 if(source&&existsSync(probe)&&missing("CatalogPageProbeCode")) extra.push(readFileSync(probe,"utf8"));
 const pageNumber=source+"/source/VodCatalogPageNumber.brs";
 if(source&&existsSync(pageNumber)&&missing("PositiveVodCatalogInteger")) extra.push(readFileSync(pageNumber,"utf8"));
 for(const name of ["CurrentVodPageIdentity","VodPageIdentityMatches","TakeVodPageOwner","RetireVodPageOwner"]) {
   if(missing(name)) {
     const routine=home.match(new RegExp("^(sub|function) "+name+"\\([^\\n]*\\)[\\s\\S]*?^end \\1","m"));
     if(routine) extra.push(routine[0]);
   }
 }
 if(missing("CreateVodPageRequestOwner")) extra.push(`function CreateVodPageRequestOwner(ticket as Object) as Dynamic
    owner = Api_OpTask("filter",{columnId:ticket.columnId,tag:ticket.tag,page:ticket.page})
    if owner = invalid then return invalid
    owner.ticket=ticket
    owner.CallFunc=FixturePageOwnerCall
    return owner
end function
function FixturePageOwnerCall(name as String) as Dynamic
    if name = "StartCatalogPageRequest"
        m.control="RUN"
        return true
    end if
    return invalid
end function`);
 if(missing("CurrentVodPageTicket")) extra.push(`function CurrentVodPageTicket() as Dynamic
    if m.vodPageRequestOwner = invalid then return invalid
    return m.vodPageRequestOwner.ticket
end function`);
 if(missing("ReleaseVodPageRequestOwner")) extra.push(`sub ReleaseVodPageRequestOwner(owner as Object, completed = false as Boolean)
    if not completed then owner.control="STOP"
end sub`);
 if(missing("CurrentWatchScope")) extra.push("function CurrentWatchScope() as Dynamic\nreturn invalid\nend function");
 if(missing("CurrentPortalCatalogContext")) extra.push('function CurrentPortalCatalogContext() as Dynamic\nreturn "fixture"\nend function');
 if(missing("CurrentVodPageCacheKey")) extra.push("function CurrentVodPageCacheKey(identity = invalid as Dynamic) as Dynamic\nreturn invalid\nend function");
 if(missing("IsHomeShelf")) extra.push("function IsHomeShelf(name as String) as Boolean\nreturn false\nend function");
 if(missing("IsVodSection")) extra.push('function IsVodSection(name as String) as Boolean\nreturn name="vod" or name="anime" or name="home" or name="movies"\nend function');
 if(missing("FinishVodPageFailure")) extra.push("sub FinishVodPageFailure(detail as Dynamic)\nm.vodLoadingMore=false\nend sub");
 if(extra.length) appendFileSync(path,"\n"+extra.join("\n")+"\n");
}
