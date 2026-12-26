sub Main()
    m.failures = 0
    check_value("Optional backend flag is disabled", false, FixtureEnabled())
    status = FixtureStatus()
    check_value("Status preserves legacy compatibility mode", "legacy_compatible", status.mode)
    check_value("Status does not enable an optional backend", false, status.enabled)
    check_value("Status does not infer backend configuration", false, status.backendConfigured)
    status.enabled = true
    nextStatus = FixtureStatus()
    check_value("Status calls return independent snapshots", false, nextStatus.enabled)
    print "FAILURES=";m.failures
end sub
