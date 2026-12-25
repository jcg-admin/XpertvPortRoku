' Repite E36–E38 sin transporte, a partir de destinos sintéticos.
sub Main()
    m.failures = 0
    m.workingImageHosts = ["working.invalid"]
    m.deadImageHosts = {"retired.invalid": true}
    urls = ExpandPosterFallbacks(["https://retired.invalid/public/synthetic.png"])
    check_value("E36 public poster origin ordering", "https://working.invalid/public/synthetic.png https://retired.invalid/public/synthetic.png", urls.Join(" "))
    urls = ExpandPosterFallbacks(["https://retired.invalid/private/synthetic.png"])
    check_value("E37 other poster paths do not change origin", "https://retired.invalid/private/synthetic.png", urls.Join(" "))
    urls = ExpandPosterFallbacks(["http://retired.invalid/public/synthetic.png", "http://retired.invalid/public/synthetic.png"])
    check_value("E38 poster scheme preserved and URLs deduplicated", "http://working.invalid/public/synthetic.png http://retired.invalid/public/synthetic.png", urls.Join(" "))
    print "FAILURES=";m.failures
end sub
