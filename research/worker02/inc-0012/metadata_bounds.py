"""Precondiciones de lectura de ManagedImage para los perfiles PE32 actuales.

No interpreta firmas, CIL ni referencias semánticas. Verifica el contenedor
antes de delegar la interpretación a ManagedImage. Los tamaños de filas son
los del subconjunto de tablas CLR ordinarias usado por los candidatos.
"""
import struct


def require(condition, message):
    if not condition:
        raise ValueError('PE/CLR: ' + message)


def widths(rows, heap):
    """Sólo tamaños de filas; no construye ni interpreta sus registros."""
    def ix(table):
        return 4 if rows.get(table, 0) >= 65536 else 2

    def coded(bits, tables):
        return 4 if max(rows.get(t, 0) for t in tables) >= 1 << (16-bits) else 2

    s, g, b = (4 if heap & mask else 2 for mask in (1, 2, 4))
    td = coded(2, [2, 1, 27])
    impl = coded(2, [38, 35, 39])
    return {
        0: 2+s+3*g, 1: coded(2, [0,26,35,1])+2*s,
        2: 4+2*s+td+ix(4)+ix(6), 3: ix(4), 4: 2+s+b,
        5: ix(6), 6: 8+s+b+ix(8), 7: ix(8), 8: 4+s,
        9: ix(2)+td, 10: coded(3, [2,1,26,6,27])+s+b,
        11: 2+coded(2, [4,8,23])+b,
        12: coded(5, [6,4,1,2,8,9,10,0,14,23,20,17,26,27,32,35,38,39,40,42,44,43])+coded(3,[6,10])+b,
        13: coded(1,[4,8])+b, 14: 2+coded(2,[2,6,32])+b,
        15: 6+ix(2), 16: 4+ix(4), 17: b, 18: ix(2)+ix(20),
        19: ix(20), 20: 2+s+td, 21: ix(2)+ix(23), 22: ix(23),
        23: 2+s+b, 24: 2+ix(6)+coded(1,[20,23]),
        25: ix(2)+2*coded(1,[6,10]), 26: s, 27: b,
        28: 2+coded(1,[4,6])+s+ix(26), 29: 4+ix(4),
        30: 8, 31: 4, 32: 16+b+2*s, 33: 4, 34: 12,
        35: 12+2*b+2*s, 36: 4+ix(35), 37: 12+ix(35),
        38: 4+s+b, 39: 8+2*s+impl, 40: 8+s+impl,
        41: 2*ix(2), 42: 4+coded(1,[2,6])+s,
        43: coded(1,[6,10])+b, 44: ix(42)+td,
    }


def validate(data):
    """Devuelve rangos y cardinalidades comprobados; no una admisión final."""
    def span(pos, size, limit, label):
        require(0 <= pos <= limit <= len(data) and 0 <= size <= limit-pos,
                label + ' fuera de límites')

    def read(fmt, pos, limit, label):
        span(pos, struct.calcsize(fmt), limit, label)
        return struct.unpack_from(fmt, data, pos)

    def u32(pos, limit, label):
        return read('<I', pos, limit, label)[0]

    file_end = len(data)
    span(0, 64, file_end, 'DOS')
    require(data[:2] == b'MZ', 'firma DOS')
    pe = u32(0x3c, file_end, 'e_lfanew')
    span(pe, 24, file_end, 'COFF')
    require(pe >= 64 and data[pe:pe+4] == b'PE\0\0', 'firma PE')
    sections = read('<H', pe+6, file_end, 'secciones')[0]
    opt_size = read('<H', pe+20, file_end, 'optional header')[0]
    opt = pe+24
    opt_end = opt+opt_size
    span(opt, opt_size, file_end, 'optional header')
    require(opt_size >= 216 and read('<H', opt, opt_end, 'magic')[0] == 0x10b,
            'se requiere PE32 con directorio CLR')
    dirs = u32(opt+92, opt_end, 'directorios')
    require(15 <= dirs <= (opt_size-96)//8, 'cantidad de directorios')
    header_size = u32(opt+60, opt_end, 'SizeOfHeaders')
    span(0, header_size, file_end, 'SizeOfHeaders')
    require(sections > 0, 'sin secciones')
    span(opt_end, sections*40, header_size, 'tabla de secciones')
    ranges = []
    for i in range(sections):
        _, va, size, raw = read('<IIII', opt_end+40*i+8, header_size, 'sección')
        if size:
            require(raw >= header_size and va+size <= 1 << 32, 'rango de sección')
            span(raw, size, file_end, 'datos de sección')
            ranges.append((va, va+size, raw, raw+size))
    for start, end in ((0,1), (2,3)):
        ordered = sorted(ranges, key=lambda r: r[start])
        require(all(a[end] <= b[start] for a,b in zip(ordered,ordered[1:])),
                'secciones superpuestas')

    def backed(rva, size, label):
        require(rva > 0 and size > 0 and rva+size <= 1 << 32, label+' inválido')
        matches = [raw+rva-va for va,end,raw,_ in ranges
                   if va <= rva and rva+size <= end]
        require(len(matches) == 1, label+' no respaldado por una sección')
        return matches[0]

    clr_rva, clr_size = read('<II', opt+96+14*8, opt_end, 'directorio CLR')
    require(clr_size >= 72, 'encabezado CLR truncado')
    clr = backed(clr_rva, clr_size, 'directorio CLR')
    cb = u32(clr, clr+clr_size, 'cb CLR')
    require(72 <= cb <= clr_size, 'cb CLR inválido')
    meta_rva, meta_size = read('<II', clr+8, clr+cb, 'directorio metadatos')
    meta = backed(meta_rva, meta_size, 'directorio metadatos')
    meta_end = meta+meta_size
    require(meta >= clr+clr_size or meta_end <= clr, 'metadatos superpuestos con CLR')
    span(meta, 16, meta_end, 'raíz de metadatos')
    require(data[meta:meta+4] == b'BSJB', 'firma BSJB')
    version_len = u32(meta+12, meta_end, 'longitud de versión')
    require(version_len > 0 and version_len % 4 == 0, 'longitud de versión inválida')
    span(meta+16, version_len, meta_end, 'versión')
    require(b'\0' in data[meta+16:meta+16+version_len], 'versión sin terminador')
    pos = meta+16+version_len
    flags, count = read('<HH', pos, meta_end, 'encabezados de streams')
    require(flags == 0 and 1 <= count <= 5, 'streams fuera del perfil')
    pos += 4
    streams = {}
    for _ in range(count):
        offset, length = read('<II', pos, meta_end, 'stream header')
        end = data.find(b'\0', pos+8, min(meta_end, pos+8+32))
        require(end >= pos+9, 'nombre de stream sin terminador')
        try:
            name = data[pos+8:end].decode('ascii')
        except UnicodeError as exc:
            raise ValueError('PE/CLR: nombre de stream no ASCII') from exc
        require(name in {'#~','#Strings','#US','#GUID','#Blob'}, 'stream no admitido')
        require(name not in streams, 'stream duplicado: '+name)
        require(offset % 4 == 0, 'offset de stream no alineado')
        span(meta+offset, length, meta_end, 'stream '+name)
        streams[name] = (meta+offset, length)
        pos = (end+4) & ~3
        span(pos, 0, meta_end, 'fin de encabezados de streams')
    ordered = sorted((start, start+size, name) for name,(start,size) in streams.items())
    require(all(start >= pos for start,_,_ in ordered), 'stream invade encabezados')
    require(all(a[1] <= b[0] for a,b in zip(ordered,ordered[1:])), 'streams superpuestos')
    require({'#~','#Strings','#Blob','#GUID'} <= streams.keys(), 'streams necesarios ausentes')
    for name in ('#Strings','#Blob'):
        start, size = streams[name]
        require(size > 0 and data[start] == 0, 'heap '+name+' inválido')
    require(streams['#GUID'][1] >= 16 and streams['#GUID'][1] % 16 == 0, 'heap GUID inválido')
    table, size = streams['#~']
    limit = table+size
    span(table, 24, limit, 'encabezado #~')
    reserved, major, minor, heap, reserved2, valid, _ = read('<IBBBBQQ',table,limit,'#~')
    require(reserved == 0 and (major,minor) == (2,0) and reserved2 == 1
            and heap & ~7 == 0, 'encabezado #~ fuera del perfil')
    require(valid >> 45 == 0, 'tabla CLR no admitida')
    row_ids = [i for i in range(45) if valid & (1 << i)]
    pos = table+24
    span(pos, 4*len(row_ids), limit, 'cardinalidades #~')
    rows = {i: u32(pos+4*j, limit, 'cardinalidad') for j,i in enumerate(row_ids)}
    require(all(rows.values()) and rows.get(0) == 1 and rows.get(32) == 1
            and rows.get(2,0) > 0 and rows.get(6,0) > 0, 'cardinalidades fuera del perfil')
    # Ambos perfiles sólo admiten cero o un recurso administrado.
    require(rows.get(40,0) <= 1, 'Se requiere exactamente un ManifestResource para Installer')
    row_start = pos+4*len(row_ids)
    table_widths = widths(rows, heap)
    required = sum(count*table_widths[i] for i,count in rows.items())
    span(row_start, required, limit, 'filas declaradas #~')
    return {'streams':streams, 'rows':rows, 'row_bytes':required,
            'table_bytes':size, 'metadata_bytes':meta_size}
