sub Main()
    m.failures = 0
    check_value("Colon in a relative path is not a scheme", "mp4", StreamFormatForUrl("catalog/name://fixture.mp4"))
    check_value("Scheme-relative authority without a media path remains opaque", "hls", StreamFormatForUrl("//synthetic.ts"))
    check_value("Scheme-relative manifest determines container", "dash", StreamFormatForUrl("//synthetic.example/media/main.mpd"))
    print "FAILURES=";m.failures.ToStr()
end sub
