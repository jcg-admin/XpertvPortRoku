sub Main()
    m.failures = 0
    cover = "https://fixture.invalid/public/cover.png"
    icon = "https://fixture.invalid/public/icon.png"
    backdrop = "https://fixture.invalid/public/backdrop.png"
    check_value("Known scalar artwork remains first", cover, FirstImageUrl({posterUrl:cover}))
    check_value("Malformed list cannot discard known scalar artwork", cover, FirstImageUrl({posterUrl:cover, posterList:17}))
    check_value("Malformed list without scalar artwork yields no image", 0, ImageUrlsForItem({posterList:"bad"}).Count())
    rows = [17, {fileUrl:backdrop,fileType:"background"}, invalid, {fileUrl:icon,fileType:"icon"}, {fileUrl:cover,fileType:"cover"}]
    actual = ImageUrlsForItem({posterUrl:cover,posterList:rows})
    check_value("Mixed row shapes keep valid images, icon priority and scalar deduplication", cover + "," + icon + "," + backdrop, actual.Join(","))
    check_value("A valid empty poster list does not produce a phantom image", "", FirstImageUrl({posterList:[]}))
    print "FAILURES="; m.failures.ToStr()
end sub
