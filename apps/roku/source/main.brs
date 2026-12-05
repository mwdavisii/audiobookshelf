' Standard roSGScreen bootstrap. MainScene owns navigation and screen hosting.
Sub Main()
    screen = CreateObject("roSGScreen")
    m.port = CreateObject("roMessagePort")
    screen.SetMessagePort(m.port)
    screen.CreateScene("MainScene")
    screen.Show()

    while true
        msg = wait(0, m.port)
        if Type(msg) = "roSGScreenEvent" then
            if msg.IsScreenClosed() then return
        end if
    end while
End Sub
