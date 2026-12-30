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
    if IncludeEpisodeArtwork() then CheckEpisodeArtwork()
    if IncludeNestedArtwork() then CheckNestedArtwork()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckEpisodeArtwork()
    picture = "https://fixture.invalid/images/chapter.png"
    alternate = "https://fixture.invalid/images/chapter-alt.png"
    check_value("Episode picture alias is a valid artwork candidate", picture, FirstImageUrl({picture:picture}))
    check_value("Episode pic alias is a valid artwork candidate", alternate, FirstImageUrl({pic:alternate}))
    check_value("Known poster retains priority and aliases are deduplicated", picture + "," + alternate, ImageUrlsForItem({posterUrl:picture,picture:picture,pic:alternate}).Join(","))
    check_value("Nontext artwork aliases never become URLs", 0, ImageUrlsForItem({picture:[],pic:{wrong:true}}).Count())
end sub

sub CheckNestedArtwork()
    cover = "https://fixture.invalid/public/cover.png"
    icon = "https://fixture.invalid/public/icon.png"
    rows = [{fileUrl:77,fileType:"icon"}, {fileUrl:true,fileType:"icon"}, {fileUrl:icon,fileType:"icon"}, {fileUrl:cover,fileType:"cover"}]
    check_value("Only textual nested file URLs may enter poster candidates", icon + "," + cover, ImageUrlsForItem({posterList:rows}).Join(","))
    rows = [{fileUrl:{bad:"value"}}, {fileUrl:["https://wrong.invalid/"]}, {fileUrl:cover,fileType:["icon"]}, {fileUrl:icon,fileType:"icon"}]
    check_value("Malformed nested metadata cannot abort or impersonate a candidate", icon + "," + cover, ImageUrlsForItem({posterList:rows}).Join(","))
end sub
