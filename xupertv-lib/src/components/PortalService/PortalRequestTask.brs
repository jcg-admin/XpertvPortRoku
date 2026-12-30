sub init()
    m.top.functionName = "PortalRequestTask"
end sub
sub PortalRequestTask()
    cand = ReadPortalRequestCandidates(m.top.urls, m.top.url)
    if cand.Count() = 0
        m.top.error = "missing_url"
        return
    end if

    headers = m.top.headers
    body = m.top.body
    budget = PlanPortalAttemptBudget(cand.Count())
    timeoutMs = budget.timeoutMs
    lastErr = "no_response"

    for i = 0 to budget.attemptLimit - 1
        targetUrl = cand[i]
        req = CreateObject("roUrlTransfer")
        if req = invalid
            m.top.error = "transport_error"
            return
        end if
        req.SetUrl(targetUrl)
        if headers <> invalid
            for each k in headers
                req.AddHeader(k, headers[k])
            end for
        end if
        req.EnableEncodings(true)
        req.SetCertificatesFile("common:/certs/ca-bundle.crt")
        req.InitClientCertificates()
        port = CreateObject("roMessagePort")
        if port = invalid
            m.top.error = "transport_error"
            return
        end if
        req.SetMessagePort(port)
        attempt = RunPortalTransferAttempt(req, port, body, timeoutMs)
        if attempt.errorCode <> ""
            lastErr = attempt.errorCode
            if not attempt.mayRetry
                m.top.error = lastErr
                return
            end if
        else
            msg = attempt.message
            code = msg.GetResponseCode()
            if code = 200
                resp = msg.GetString()
                envelope = ClassifyPortalEnvelope(resp)
                if envelope.errorCode <> ""
                    m.top.error = envelope.errorCode
                    return
                end if
                if i > 0 and envelope.successful then XuperSaveHost(targetUrl)
                m.top.rawResp = resp
                return
            else
                failure = ClassifyPortalHttpFailure(code)
                lastErr = failure.errorCode
                if not failure.mayRetry
                    m.top.error = lastErr
                    return
                end if
            end if
        end if
    end for

    m.top.error = lastErr
end sub

function RunPortalTransferAttempt(req as Object, port as Object, body as Dynamic, timeoutMs as Integer) as Object
    if not req.AsyncPostFromString(body)
        return {errorCode: "async_request_failed", mayRetry: true}
    end if
    msg = wait(timeoutMs, port)
    if msg = invalid
        req.AsyncCancel()
        return {errorCode: PortalAttemptTimeoutError(timeoutMs), mayRetry: true}
    end if
    if type(msg) <> "roUrlEvent"
        req.AsyncCancel()
        return {errorCode: "unexpected_event", mayRetry: false}
    end if
    ' Un POST normal sólo entrega el evento final de su propia transferencia.
    if msg.GetSourceIdentity() <> req.GetIdentity() or msg.GetInt() <> 1
        req.AsyncCancel()
        return {errorCode: "unexpected_event", mayRetry: false}
    end if
    return {errorCode: "", message: msg}
end function

sub XuperSaveHost(targetUrl as String)
    s = targetUrl.Replace("https://", "").Replace("http://", "")
    sp = Instr(1, s, "/")
    if sp > 0 then s = Left(s, sp - 1)
    h = s.Trim()
    if h = "" then return
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return
    if reg.Exists("portal_host") and reg.Read("portal_host") = h then return
    reg.Write("portal_host", h)
    reg.Flush()
end sub
