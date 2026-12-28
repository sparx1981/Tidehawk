"""Normalize optional Vulkan flags produced as strings by Godot 4.7.2."""
import copy
import struct
import sys
import zipfile


def normalize(data):
    data = bytearray(data)
    def string(index):
        pool = 8
        strings = struct.unpack_from('<I',data,pool+20)[0]
        offset = struct.unpack_from('<I',data,pool+28+index*4)[0]
        begin = pool+strings+offset
        count = struct.unpack_from('<H',data,begin)[0]
        return data[begin+2:begin+2+2*count].decode('utf-16-le')

    pos = 8
    while pos < len(data):
        kind, header, length = struct.unpack_from('<HHI', data, pos)
        if length < 8:
            raise ValueError("Bad Android XML chunk")
        if kind == 0x180:
            ids = struct.unpack_from('<%dI' % ((length-header)//4),data,pos+header)
        if kind == 0x102:
            start, stride, count = struct.unpack_from('<HHH',data,pos+header+8)
            for i in range(count):
                attr = pos+header+start+i*stride
                name, raw, size, zero, typ, value = struct.unpack_from('<IIHBBI',data,attr+4)
                if name < len(ids) and ids[name] == 0x0101028e and typ == 3:
                    if string(value) != 'false':
                        raise ValueError('Unexpected required flag')
                    struct.pack_into('<BI',data,attr+15,0x12,0)
                if typ == 3 and string(name) == "version" and string(value) in ("1","0x401000"):
                    struct.pack_into('<BI',data,attr+15,0x10,int(string(value),0))
        pos += length
    return data


if __name__ == '__main__':
    with zipfile.ZipFile(sys.argv[1]) as src, zipfile.ZipFile(sys.argv[2],'w') as dst:
        for entry in src.infolist():
            data = src.read(entry)
            if entry.filename == 'AndroidManifest.xml':
                data = normalize(data)
            dst.writestr(copy.copy(entry),data)
        icon = 'res/mipmap-anydpi-v26/themed_icon.xml'
        if icon not in src.namelist():
            dst.writestr(icon,src.read('res/mipmap-anydpi-v26/icon.xml'))
