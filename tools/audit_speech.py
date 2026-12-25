"""Run in the offline renderer environment on the actual shipping bank."""
from voice_content import *
import io,hashlib,sys
import numpy as np
import soundfile as sf
from collections import Counter
idx=json.loads((game/'speech.json').read_text(encoding='utf8'))
expected=inventory()
from render_speech import LEX, boot, phonemes

# Exercise the running frontend, then check what actually reached the bank.
assert LEX['locale']=='en-us'
voice=boot()
for word,alternate,probe in [
    ('read','ɹˈɛd','Yesterday I read a book.'),
    ('lead','lˈɛd','A lead pipe.'),
    ('wind','wˈaɪnd','Wind the clock.'),
    ('live','lˈaɪv','Live music.'),
    ('close','klˈoʊz','Close the door.'),
    ('bow','bˈoʊ','A hair bow.'),
    ('row','ɹˈaʊ','A noisy row.'),
    ('tear','tˈɛɹ','Tear it up.'),
]:
    assert phonemes(voice,word,False)==LEX['words'][word]!=alternate,word
    assert alternate in phonemes(voice,probe,True),probe
for key,sound in [('pip','pˈip'),('read','ɹˈiːid'),('z','zˈiː'),
                  ('find the little partner for z','zˈiː')]:
    assert sound in ' '.join(idx[key]['inputs']), key
for key in ['what is 15 minus 7','what is 8 plus 4','what number minus 3 equals 5',
            'which number has 4 tens and 2 ones']:
    assert idx[key]['kind']=='math' and len(idx[key]['inputs'])==1,key
assert set(idx)==set(expected)
data=(game/'speech.bank').read_bytes()
sha=lambda x:hashlib.sha256(x).hexdigest()
fingerprints={};duplicates=[];warnings=[]
peak=seconds=frames=0
last=0
for key,v in idx.items():
    assert all(v[k]==x for k,x in expected[key].items()),key
    assert v['role']=='Narrator' and v['model']==HASHES[MODEL+'.onnx'] and 'pulse' not in v
    assert len(v['recipe'])==64 and v['inputs']
    if 'shared_with' in v:
        original=idx[v['shared_with']]
        assert all(v[k]==original[k] for k in ('offset','size','sha256','role'))
    else:
        assert v['offset']==last
        last+=v['size']
    b=data[v['offset']:v['offset']+v['size']]
    assert b.startswith(b'OggS') and sha(b)==v['sha256']
    a,sr=sf.read(io.BytesIO(b))
    assert sr==22050 and len(a)>1200 and np.isfinite(a).all() and a.ndim==1
    assert abs(len(a)/sr-v['seconds'])<.0001 and abs(a).max()<.999
    starts=v['starts']
    assert starts and 0<=starts[0] and starts[-1]<len(a)/sr and starts==sorted(starts),key
    if v['kind'] in ('math','number'):
        assert len(v.get('cues', starts))==len(key.split()),key
    if v['kind']=='page':
        assert v['seconds']-starts[-1]>=.2449,key
        assert v['speed']==(.82 if key.startswith('slow/') else .95),key
        if not key.startswith('slow/'):
            assert idx['slow/'+key]['text']==v['text'],key
        words=[w for w in v['text'].split() if w!='___']
        for n,edge in v['sentences'].items():
            assert starts[int(n)-1]<edge<starts[int(n)] and words[int(n)-1].endswith(('.','?','!'))
        assert len(words)==len(starts) and len(set(starts))==len(starts),key
    voiced=np.flatnonzero(np.abs(a)>.003)
    assert len(voiced)>60 and np.std(a)>.006 and voiced[0]<.4*sr and len(a)-voiced[-1]<.65*sr,key
    fp=sha((a*32767).astype('int16').tobytes())
    if fp in fingerprints:
        assert 'shared_with' in v
        duplicates.append([key,v['shared_with']])
    fingerprints[fp]=key
    if re.search(r'\b(read|wind|live|lives|close|tear|present|record|object|lead|bow|row|toy|pip|figby|slyder|rudder|ripple|bloomie)\b',key,re.I):
        warnings.append([key,v['inputs']])
    peak=max(peak,float(abs(a).max()));seconds+=len(a)/sr;frames+=len(a)
assert last==len(data)
assert not any('DisplayServer.tts_' in f.read_text(encoding='utf8') for f in game.glob('*.gd'))
audit=dict(index_entries=len(idx),unique_renders=len(fingerprints),role_counts=Counter(v['role'] for v in idx.values()),categories=Counter(v['kind'] for v in idx.values()),shared_homophones=duplicates,bytes=len(data),raw_pcm_bytes=frames*2,seconds=seconds,peak_dbfs=float(20*np.log10(peak)),bank_sha256=sha(data),pronunciation_review=warnings)
print({k:v for k,v in audit.items() if k!='pronunciation_review'})
if len(sys.argv)>1:Path(sys.argv[1]).write_text(json.dumps(audit,ensure_ascii=False,indent=2),encoding='utf8')
