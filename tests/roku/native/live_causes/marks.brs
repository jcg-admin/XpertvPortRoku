' Marcadores de ensayo: ningún objeto, origen, URL o cabecera del reproductor.
sub XprCause(phase as String, generation as Integer, attempt as Integer)
    row = XprCauseRow(phase, generation, attempt)
    if row <> invalid then print "XPR_NATIVE_CAUSE " + FormatJson(row)
end sub

function XprCauseRow(phase as String, generation as Integer, attempt as Integer) as Dynamic
    if generation < 0 or attempt < 0 then return invalid
    allowed = ["stop_channel_change", "stop_player_control", "stop_terminal_reset", "play_proxy_ready", "play_proxy_error_direct", "play_video_alternate", "arm_startup", "arm_buffering", "fire_startup", "fire_buffering", "queue_timeout_startup", "queue_timeout_buffering", "queue_codec", "queue_error", "queue_interrupted", "retry_channel", "advance_channel", "stop_recovery_exhausted", "stop_close_view"]
    for each value in allowed
        if phase = value then return {phase:phase, generation:generation, attempt:attempt}
    end for
    return invalid
end function
