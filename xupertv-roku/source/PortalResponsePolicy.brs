function ClassifyPortalHttpFailure(code as Integer) as Object
    errorCode = "transport_error"
    if code > 0 then errorCode = "http_" + code.ToStr()
    ' Sólo fallas transitorias explícitas admiten otro origen.
    mayRetry = code <= 0 or code = 408 or code = 502 or code = 503 or code = 504
    return {errorCode: errorCode, mayRetry: mayRetry}
end function

function ClassifyPortalEnvelope(response as Dynamic) as Object
    parsed = invalid
    if response <> invalid then parsed = ParseJSON(response)
    if Type(parsed) <> "roAssociativeArray" then return {errorCode: "non_json_response", successful: false}
    resultCode = parsed.returnCode
    resultType = LCase(Type(resultCode))
    ' Sólo los sobres estructuralmente válidos llegan al consumidor.
    if resultCode = invalid or resultType = "roarray" or resultType = "roassociativearray"
        return {errorCode: "invalid_response", successful: false}
    end if
    successful = false
    if resultType = "string" or resultType = "rostring"
        successful = resultCode = "0"
    else if resultType = "integer" or resultType = "roint" or resultType = "longinteger"
        successful = resultCode = 0
    end if
    return {errorCode: "", successful: successful}
end function
