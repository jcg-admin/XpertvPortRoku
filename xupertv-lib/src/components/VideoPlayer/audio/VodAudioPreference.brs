function AudioTokenPenalty(tok as String) as Integer
    t = LCase(tok).Trim()
    if t = "" then return 1000
    if Instr(1, t, "latino") > 0 or Instr(1, t, "latam") > 0 or Instr(1, t, "419") > 0 or Instr(1, t, "latin america") > 0 or t = "es-mx" or t = "es-la" then return 0
    if Instr(1, t, "castellano") > 0 or Instr(1, t, "espana") > 0 or Instr(1, t, "españa") > 0 or Instr(1, t, "es-es") > 0 then return 200
    if t = "es" or t = "spa" or t = "esp" or t = "esl" or Left(t, 3) = "es-" or Left(t, 3) = "spa" or Instr(1, t, "espa") > 0 or Instr(1, t, "spanish") > 0 or Instr(1, t, "espanol") > 0 then return 50
    if t = "en" or t = "eng" or Left(t, 3) = "en-" or Instr(1, t, "english") > 0 or Instr(1, t, "ingles") > 0 or Instr(1, t, "inglés") > 0 then return 800
    if t = "pt" or t = "por" or Left(t, 3) = "pt-" or Instr(1, t, "portug") > 0 or Instr(1, t, "brasil") > 0 or Instr(1, t, "brazil") > 0 then return 3000
    return 1000
end function
function VodAudioPenalty(audioText as String) as Integer
    a = LCase(audioText).Trim()
    if a = "" then return 0
    tokens = SplitVodAudioMetadata(a)
    best = 9999
    for each tk in tokens
        p = AudioTokenPenalty(tk)
        if p < best then best = p
    end for
    if best = 9999 then return AudioTokenPenalty(a)
    return best
end function
function SplitVodAudioMetadata(audioText as String) as Object
    normalized = audioText.Replace("/", ",").Replace("|", ",").Replace(";", ",")
    return normalized.Split(",")
end function
