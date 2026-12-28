sub Main()
    m.failures = 0
    initial = {label:"primary"}
    first = "primary-fixture"
    missing = BuildManifestProxyCandidates(first, initial, ["alternate"], [])
    check_value("A missing route context never inherits the primary map", true, missing.urls.Count() = 1 and missing.headers.Count() = 1)
    mixed = BuildManifestProxyCandidates(first, initial, ["wrong-shape","valid"], ["not-a-map",{label:"own"}])
    check_value("Malformed context is dropped without misaligning a later route", true, mixed.urls.Count() = 2 and mixed.urls[1] = "valid" and mixed.headers[1].label = "own")
    public = BuildManifestProxyCandidates(first, initial, ["alternate"], [{}])
    check_value("An explicitly empty context remains eligible", true, public.urls.Count() = 2 and public.headers[1].Count() = 0)
    primary = BuildManifestProxyCandidates(first, initial, [first], [{label:"unused"}])
    check_value("Primary URL stays unique and retains its own context", true, primary.urls.Count() = 1 and primary.headers[0].label = "primary")
    aligned = BuildManifestProxyCandidates(first, initial, ["one","two"], [{label:"one"},{label:"two"}])
    check_value("Aligned route order and contexts are unchanged", true, aligned.urls.Count() = 3 and aligned.urls.Join(",") = "primary-fixture,one,two" and aligned.headers[2].label = "two")
    print "FAILURES=";m.failures
end sub
