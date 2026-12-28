sub Main()
    info = CreateObject("roAppInfo")
    screen = CreateObject("roSGScreen")
    m.port = CreateObject("roMessagePort")
    if screen = invalid or m.port = invalid then return
    screen.setMessagePort(m.port)
    scene = screen.CreateScene("BootstrapScene")
    if scene = invalid then return
    screen.show()
    while true
        msg = wait(0, m.port)
        if type(msg) = "roSGScreenEvent" and msg.isScreenClosed()
            exit while
        end if
    end while
end sub
