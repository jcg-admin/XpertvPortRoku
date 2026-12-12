"""Verifica cuerpos CIL y recursos CLR sin cargar los ejecutables."""
from hashlib import sha256
from struct import unpack_from


def digest(data):
    return sha256(data).hexdigest()


class ManagedImage:
    """Subconjunto PE/CLR limitado a las imágenes históricas asignadas."""

    def __init__(self, data):
        self.data = data
        self.pe = self.u32(0x3c)
        assert data[:2] == b'MZ' and data[self.pe:self.pe+4] == b'PE\0\0'
        opt = self.pe + 24
        assert self.u16(opt) == 0x10b, 'Se requiere PE32'
        start = opt + self.u16(self.pe + 20)
        self.sections = [unpack_from('<IIII', data, start + 40*i + 8)
                         for i in range(self.u16(self.pe + 6))]
        clr = self.offset(self.u32(opt + 96 + 14*8))
        self.resources = self.u32(clr + 24), self.u32(clr + 28)
        meta = self.offset(self.u32(clr + 8))
        assert data[meta:meta+4] == b'BSJB'
        pos = meta + 16 + self.u32(meta + 12)
        count = self.u16(pos + 2)
        pos += 4
        self.streams = {}
        for _ in range(count):
            offset, size = unpack_from('<II', data, pos)
            end = data.index(0, pos + 8)
            name = data[pos+8:end].decode('ascii')
            self.streams[name] = (meta + offset, size)
            pos = (end + 4) & ~3
        table, _ = self.streams['#~']
        heap = data[table+6]
        valid = self.u64(table+8)
        pos = table + 24
        self.rows = {}
        for i in range(64):
            if valid & (1 << i):
                self.rows[i] = self.u32(pos)
                pos += 4
        ix = lambda t: 4 if self.rows.get(t, 0) >= 65536 else 2
        coded = lambda bits, ts: (4 if max(self.rows.get(t, 0) for t in ts)
                                   >= (1 << (16-bits)) else 2)
        self.str_size = string = 4 if heap & 1 else 2
        guid = 4 if heap & 2 else 2
        blob = 4 if heap & 4 else 2
        sizes = {0:2+string+3*guid, 1:coded(2,[0,26,35,1])+2*string,
                 2:4+2*string+coded(2,[2,1,27])+ix(4)+ix(6),
                 3:ix(4), 4:2+string+blob, 5:ix(6)}
        self.method_start = pos + sum(self.rows.get(t,0)*s for t,s in sizes.items())
        self.method_size = 8+string+blob+ix(8)

    def u16(self, p):
        return unpack_from('<H', self.data, p)[0]

    def u32(self, p):
        return unpack_from('<I', self.data, p)[0]

    def u64(self, p):
        return unpack_from('<Q', self.data, p)[0]

    def offset(self, rva):
        for _, va, raw_size, raw in self.sections:
            if va <= rva < va + raw_size:
                return raw + rva - va
        raise ValueError(f'RVA fuera de secciones: {rva:x}')

    def method(self, token):
        rid = int(token, 16) & 0xffffff
        assert int(token, 16) >> 24 == 6 and 1 <= rid <= self.rows[6]
        row = self.method_start + (rid-1)*self.method_size
        rva = self.u32(row)
        name_ix = int.from_bytes(self.data[row+8:row+8+self.str_size], 'little')
        start, size = self.streams['#Strings']
        assert name_ix < size
        name = self.data[start+name_ix:self.data.index(0,start+name_ix)].decode()
        p = self.offset(rva)
        first = self.data[p]
        if first & 3 == 2:
            end = p + 1 + (first >> 2)
        elif first & 3 == 3:
            flags = self.u16(p)
            end = p + (flags >> 12)*4 + self.u32(p+4)
            if flags & 8:
                end = (end + 3) & ~3
                while True:
                    kind = self.data[end]
                    length = (int.from_bytes(self.data[end+1:end+4], 'little')
                              if kind & 0x40 else self.data[end+1])
                    assert length >= 4
                    end += length
                    if not kind & 0x80:
                        break
                    end = (end + 3) & ~3
        else:
            raise ValueError('Encabezado CIL no admitido')
        return {'rva':rva, 'name':name, 'body_sha256':digest(self.data[p:end]),
                'body_size':end-p}

    def single_resource(self):
        """Extrae el recurso único cuando ocupa el segmento CLR completo."""
        rva, size = self.resources
        assert self.rows.get(40) == 1 and size >= 4
        p = self.offset(rva)
        length = self.u32(p)
        assert 0 < length <= size-4
        assert not any(self.data[p+4+length:p+size])
        return self.data[p+4:p+4+length]
