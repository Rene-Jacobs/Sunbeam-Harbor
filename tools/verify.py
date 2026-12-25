"""Local release gate. Python 3.14 standard library only."""
import base64
import hashlib
import json
import re
import struct
import sys
from compression import zstd
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
APPROVED = json.loads((ROOT / 'tools/approved.json').read_text())
PROJECT_LICENSE = 'Sunbeam Harbor License.txt'
PLAY = {'SunbeamHarbor.exe', PROJECT_LICENSE, 'Licenses.txt', 'Parents and updates.txt',
        'How to play.txt', 'Controller and keyboard guide.html'}
BLOCK = re.compile(rb'\.verifier|[a-z]:[\\/]+users[\\/]|-----BEGIN (?:RSA |OPENSSH )?PRIVATE KEY-----\s+[a-z0-9+/=]{16,}|github_pat_[A-Za-z0-9_]{20,}|\.jsonl\s*\Z', re.I)


def require(ok, message):
    if not ok:
        raise SystemExit('Release blocked. ' + message)


def scan(data):
    require(not BLOCK.search(data.replace(b'\0', b'')), 'Private reference or machine path')


def check_media():
    for subdir, key in [('gameplay', 'gameplay'), ('controls', 'images')]:
        folder = ROOT / 'media' / subdir
        require({p.name for p in folder.iterdir()} == set(APPROVED[key]), 'Unexpected media')
        for name, expected in APPROVED[key].items():
            p = folder / name
            require(p.is_file() and not p.is_symlink() and
                    hashlib.sha256(p.read_bytes()).hexdigest() == expected, 'Review image ' + name)
    template = (ROOT / 'tools/controls.html').read_bytes().replace(b'\r\n', b'\n')
    require(hashlib.sha256(template).hexdigest() == APPROVED['guide_template'], 'Review guide template')
    print('Reviewed screenshots, controller layouts and HTML template passed')


def check_source(root):
    check_media()
    actual = {p.name for p in root.iterdir() if p.name != '.godot'}
    require(actual == set(APPROVED['game']), 'Unexpected or missing input')
    for name, expected in APPROVED['game'].items():
        p = root / name
        require(p.is_file() and not p.is_symlink(), 'Invalid input')
        data = p.read_bytes()
        if name != 'speech.bank':
            data = data.replace(b'\r\n', b'\n')
        require(hashlib.sha256(data).hexdigest() == expected, 'Review changed input ' + name)
        scan(data)
        if name in ('speech.bank','speech.json'):
            continue
        for ref in re.findall(rb'res://([^"]+)"', data):
            require(ref.decode() in actual, 'Unapproved dependency')
    print('Approved game files and dependencies:', len(actual))


def check_exe(data):
    # Godot 4.8 Windows executable with a standard embedded, unencrypted PCK.
    require(data[-4:] == b'GDPC', 'Missing pack footer')
    start = len(data) - 12 - struct.unpack_from('<Q', data, len(data)-12)[0]
    header = struct.unpack_from('<4s5I2Q', data, start)
    require(start > 0 and header[:6] == (b'GDPC', 4, 4, 8, 0, 2), 'Unexpected pack format')
    base, pos = (start + n for n in header[-2:])
    expected = {'project.binary', 'main.tscn.remap', '.godot/global_script_class_cache.cfg',
                '.godot/uid_cache.bin', 'converted-scene', 'speech.bank', 'speech.json'}
    for name in APPROVED['game']:
        if name.endswith('.gd'):
            expected.update([name+'.remap', name+'c'])
    count = struct.unpack_from('<I', data, pos)[0]
    require(count == len(expected), 'Unexpected PCK size')
    pos += 4
    for _ in range(count):
        size = struct.unpack_from('<I', data, pos)[0]
        pos += 4
        name = data[pos:pos+size].rstrip(b'\0').decode()
        pos += size
        offset, length = struct.unpack_from('<QQ', data, pos)
        pos += 36
        logical = 'converted-scene' if re.fullmatch(
            r'\.godot/exported/\d+/export-[a-f0-9]+-main\.scn', name) else name
        require(logical in expected, 'Unapproved PCK entry')
        expected.remove(logical)
        content = data[base+offset:base+offset+length]
        require(len(content) == length, 'Truncated entry')
        if name in ('speech.bank','speech.json'):
            normalized = content if name == 'speech.bank' else content.replace(b'\r\n', b'\n')
            require(hashlib.sha256(normalized).hexdigest() == APPROVED['game'][name], 'Changed speech data')
        if name.endswith('.gdc'):
            require(content[:4] == b'GDSC', 'Unrecognized script')
            raw_size = struct.unpack_from('<I', content, 8)[0]
            content = zstd.decompress(content[12:]) if raw_size else content[12:]
        if name == 'project.binary':
            require(b'SunbeamHarborGame' in content and b'Sunbeam Harbor' in content,
                    'Wrong application identity')
        scan(content)
    require(not expected, 'Incomplete pack')
    scan(data)
    print('Approved embedded PCK entries:', count)


def check_license(folder):
    source = ROOT / 'LICENSE'
    copy = folder / PROJECT_LICENSE
    require(source.is_file() and not source.is_symlink(), 'Missing source license')
    require(copy.is_file() and not copy.is_symlink(), 'Missing packaged license')
    data = source.read_bytes()
    require(data.strip() and copy.read_bytes() == data, 'Empty or mismatched project license')


def check_play(folder):
    check_license(folder)
    require({p.name for p in folder.iterdir()} == PLAY, 'Unexpected player files')
    for name in PLAY:
        item = folder / name
        require(item.is_file() and not item.is_symlink(), 'Unexpected link')
        data = item.read_bytes()
        if name in APPROVED["guides"]:
            require(hashlib.sha256(data.replace(b'\r\n', b'\n')).hexdigest() == APPROVED["guides"][name],
                    'Unreviewed guide text')
        if name.endswith('.exe'):
            check_exe(data)
        else:
            scan(data)
        if name == 'Licenses.txt':
            require(data.startswith(b'Sunbeam Harbor  |  ') and b'Godot Engine contributors' in data
                    and b'en_US-kristin-medium' in data and b'AI-generated' in data,
                    'Missing game or engine credits')
        if name.endswith('.html'):
            images = re.findall(rb'data:image/png;base64,([a-zA-Z0-9+/=]+)', data)
            require(len(images) == 3, 'Guide images missing')
            hashes = [hashlib.sha256(base64.b64decode(i, validate=True)).hexdigest() for i in images]
            require(sorted(hashes) == sorted(APPROVED['images'].values()), 'Guide image changed')
    print('Reviewed guide images, project license and six player files passed')


def check_zip(path):
    with ZipFile(path) as z:
        require(sorted(z.namelist()) == sorted('Play/'+n for n in PLAY), 'ZIP file list')
        require(not z.comment and not any(e.comment for e in z.infolist()), 'Archive comments')
        for name in z.namelist():
            require(z.read(name) == (path.parent/name).read_bytes(), 'ZIP file changed')
    check_play(path.parent/'Play')
    print('Verified archive SHA-256', hashlib.sha256(path.read_bytes()).hexdigest())


if __name__ == '__main__':
    {'source':check_source, 'play':check_play, 'zip':check_zip}[sys.argv[1]](Path(sys.argv[2]))
