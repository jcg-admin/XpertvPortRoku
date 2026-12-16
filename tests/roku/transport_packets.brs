' Prefijos de paquetes históricos completos con su relleno de 0xFF.
function padded_packet(prefix as Object) as Object
    while prefix.Count() < 188
        prefix.Push(255)
    end while
    return prefix
end function

function program_table() as Object
    return padded_packet([
        71, 64, 0, 16, 0, 0, 176, 13, 0, 1, 193, 0, 0, 0, 1, 240, 0
        42, 177, 4, 178
    ])
end function

function video_map() as Object
    return padded_packet([
        71, 80, 0, 16, 0, 2, 176, 18, 0, 1, 193, 0, 0, 225, 0, 240, 0
        2, 225, 0, 240, 0, 158, 139, 35, 209
    ])
end function

function forward_audio_map() as Object
    return padded_packet([
        71, 80, 0, 16, 0, 2, 176, 35, 0, 1, 193, 0, 0, 225, 1, 240, 0
        15, 225, 1, 240, 6, 10, 4, 115, 112, 97, 0
        15, 225, 7, 240, 6, 10, 4, 115, 112, 97, 0, 208, 0, 106, 55
    ])
end function

function reverse_audio_map() as Object
    return padded_packet([
        71, 80, 0, 16, 0, 2, 176, 35, 0, 1, 193, 0, 0, 225, 7, 240, 0
        15, 225, 7, 240, 6, 10, 4, 115, 112, 97, 0
        15, 225, 1, 240, 6, 10, 4, 115, 112, 97, 0, 233, 37, 76, 41
    ])
end function

function remaining_audio_map() as Object
    return padded_packet([
        71, 80, 0, 16, 0, 2, 176, 24, 0, 1, 193, 0, 0, 225, 7, 240, 0
        15, 225, 7, 240, 6, 10, 4, 115, 112, 97, 0, 81, 229, 179, 119
    ])
end function

' PMT de forward.ts remultiplexado con idiomas und y spa, sin recodificar.
function unknown_language_map() as Object
    return padded_packet([
        71, 80, 0, 16, 0, 2, 176, 35, 0, 1, 193, 0, 0, 225, 1, 240, 0
        15, 225, 1, 240, 6, 10, 4, 117, 110, 100, 0
        15, 225, 7, 240, 6, 10, 4, 115, 112, 97, 0, 158, 97, 82, 38
    ])
end function
