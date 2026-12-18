"""Build with Python 3 from the original PacificRift_Play_0.5.0.zip."""
import hashlib, pathlib, re, struct, sys, zipfile
from struct import pack, unpack_from
root = pathlib.Path(__file__).resolve().parent
archive = pathlib.Path(sys.argv[1])
if hashlib.sha256(archive.read_bytes()).hexdigest() != 'dc795b483036b275e673aadef7634e285a90bfd615257814c55b6a22c61e1404':
    raise ValueError('Expected the original PacificRift_Play_0.5.0.zip')
with zipfile.ZipFile(archive) as z:
    exe = z.read('PacificRift_0.5.0.exe')
size, magic = unpack_from('<Q4s',exe,len(exe)-12)
assert magic == b'GDPC'
data = exe[-size-12:-12]
base, pos = unpack_from('<QQ', data, 24)
files = {}
count, = unpack_from('<I', data, pos)
pos += 4
for _ in range(count):
    n, = unpack_from('<I', data, pos)
    pos += 4
    name = data[pos:pos+n].rstrip(b'\0').decode()
    pos += n
    offset, length, digest, flags = unpack_from('<QQ16sI', data, pos)
    pos += 36
    content = data[base+offset:base+offset+length]
    assert flags == 0 and hashlib.md5(content).digest() == digest
    files[name] = content
del files['main.tscn.remap']
for name in ['main.tscn','mobile.gd','touch_pad.gd']:
    files[name] = (root/name).read_bytes()
# Dispatch menu taps separately so movement never becomes a mouse shot.
cfg = bytearray(files['project.binary'])
struct.pack_into('<I',cfg,4,unpack_from('<I',cfg,4)[0]+1)
key = b'input_devices/pointing/emulate_mouse_from_touch'
cfg += pack('<I',len(key))+key+pack('<III',8,1,0)
files['project.binary'] = cfg
out = bytearray(data[:base])
directory = bytearray(pack('<I',len(files)))
for name, content in sorted(files.items()):
    key = name.encode()
    key += bytes(-len(key)%4)
    directory += pack('<I',len(key))+key+pack('<QQ16sI',len(out)-base,len(content),hashlib.md5(content).digest(),0)
    out += content
    out += bytes(-len(out)%16)
struct.pack_into('<Q',out,32,len(out))
out += directory
docs = root.parent/'docs'
(docs/'index.pck').write_bytes(out)
html = docs/'index.html'
html.write_text(re.sub(r'("index.pck":)\d+',lambda m:m[1]+str(len(out)),html.read_text()))
