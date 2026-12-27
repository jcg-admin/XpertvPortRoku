"""Ejercita las funciones del canal sin acceso a la red ni a un Roku."""
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

from roku.source_locator import current, revision_bytes

ROOT = Path(__file__).resolve().parents[2]
APP = "xupertv-roku/"
BASE = "69f16dbf8b92c69e951904a8552827864980c98d"
BRS = shutil.which("brs") or ROOT.parent / ".xpr/node_modules/.bin/brs"
SOURCES = {
    "components/17c82.brs": """
        LoadItemsForCurrentCategory GetCatId IsFavCat LoadVodPage OnVodPageResp OnVodPageError MaybeLoadMoreVod IsVodSection
        OnStart OnCategoriesResp SetGridError LoadCategoriesForSection
    """,
    "source/a7f19.brs": "Api_ParseOp Api_LicenseGone",
    "source/d29a3.brs": "SafeStr",
}
HARNESS = """
function Api_OpTask(op, args)
    if op = "columns"
        m.calls = m.calls + 1
    else
        m.pages = m.pages + args.page.ToStr()
    end if
    if m.unavailable then return invalid
    return {ObserveField: observe, IsSameNode: sameNode, id: m.pages + m.calls.ToStr()}
end function
function sameNode(src)
    return m.id = src.id
end function
sub observe(field, callback)
end sub
function getPayload()
    return m.payload
end function
function getSource()
    return m.src
end function
function fixture(payload, src)
    return {payload: payload, src: src, GetData: getPayload, GetRoSGNode: getSource}
end function
function scene()
    return m
end function
function v4a37(code)
    return code = "expired"
end function
function GRID_COLS()
    return 5
end function
sub RenderGrid()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub MaybeEnterPending()
end sub
sub ApplyVodFilter(keep)
    m.items = m.rawItems
end sub
sub Main()
    m.top = {GetScene: scene, sessionStale: false}
    m.calls = 0
    m.navIdx = 0
    m.nav = [{id:"vod", vodCol:1}]
    m.categories = [{id:1,tag:""}]
    m.catIdx = 0
    m.gridIdx = 0
    m.vodFilter = "all"
    for each mode in ["network", "malformed", "missing"]
        m.rawItems = []
        m.pages = ""
        m.unavailable = false
        LoadItemsForCurrentCategory()
        OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[1], totalSize:3}}), m.itemTask))
        previous = m.itemTask
        m.unavailable = mode = "missing"
        MaybeLoadMoreVod()
        if mode = "network"
            OnVodPageError(fixture("timeout", m.itemTask))
        else if mode = "malformed"
            OnVodPageResp(fixture("{}", m.itemTask))
        end if
        m.unavailable = false
        MaybeLoadMoreVod()
        MaybeLoadMoreVod()
        OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[2]}}), m.itemTask))
        MaybeLoadMoreVod()
        OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[3]}}), m.itemTask))
        print mode + " " + m.pages + " " + FormatJson(m.rawItems)
    end for
    m.rawItems = []
    LoadVodPage(1)
    OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[99]}}), previous))
    OnVodPageResp(fixture(FormatJson({returnCode:"0",data:{assetList:[1]}}), m.itemTask))
    print "stale " + FormatJson(m.rawItems)
    m.nav = [{id:"vivo",rootCol:1},{id:"settings"}]
    m.catCache = {}
    m.started = true
    for each mode in ["renew", "leave", "ordinary", "debug", "repeat"]
        m.navIdx = 0
        m.calls = 0
        m.top.sessionStale = false
        LoadCategoriesForSection()
        code = "expired"
        if mode = "ordinary" then code = "other"
        OnCategoriesResp(fixture(FormatJson({returnCode:code}), m.catTask))
        if mode = "leave" then m.navIdx = 1
        m.top.sessionRenewed = mode <> "debug"
        OnStart(fixture(true, invalid))
        if mode = "repeat"
            OnCategoriesResp(fixture(FormatJson({returnCode:code}), m.catTask))
            m.top.sessionRenewed = true
        end if
        OnStart(fixture(true, invalid))
        print mode + " " + m.calls.ToStr()
    end for
end sub
"""
EXPECTED = ["network 1223 [1,2,3]", "malformed 1223 [1,2,3]", "missing 1223 [1,2,3]",
            "stale [1]", "renew 2", "leave 1", "ordinary 1", "debug 1", "repeat 2"]


def run(revision):
    blocks = []
    for file, names in SOURCES.items():
        source = (revision_bytes(ROOT, revision, file).decode() if revision
                  else current(ROOT / APP, file).read_text())
        if "MergeVodPageRows(" in source:
            data_path = "source/VodCatalogPageData.brs"
            helper = (revision_bytes(ROOT, revision, data_path).decode() if revision
                      else current(ROOT / APP, data_path).read_text())
            blocks.append(helper)
        for name in names.split():
            match, = re.findall(rf"^(?:sub|function) {name}\(.*?^end (?:sub|function)\b",
                                source, re.M | re.S)
            blocks.append(match)
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "catalog.brs").write_text("\n".join(blocks + [HARNESS]))
        output = subprocess.check_output([BRS, "catalog.brs"], cwd=tmp, text=True, timeout=20)
    lines = output.strip().splitlines()
    print(revision or "Actual", *lines, sep="\n")
    return lines


if __name__ == "__main__":
    before = run(BASE)
    after = run(None)
    if before != ["network 1234 [1,2,3]", "malformed 1234 [1,2,3]", "missing 1234 [1,2,3]",
                  "stale [99,1]", "renew 1", "leave 1", "ordinary 1", "debug 1", "repeat 1"]:
        raise AssertionError(before)
    if after != EXPECTED:
        raise AssertionError(after)
