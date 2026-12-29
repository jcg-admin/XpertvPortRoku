function ReadVideoBridgeHost() as String
    return PcBridge_LoadHost()
end function

function CreateVideoBridgeTask() as Dynamic
    return CreateObject("roSGNode", "BridgeTask")
end function
