"""Offline production renderer. Requires the pinned, external Piper environment."""
import hashlib, io, json, os, re, sys
from pathlib import Path
import numpy as np
import onnxruntime as rt
from piper_tts import PiperVoice, SynthesisConfig
import soundfile as sf
from voice_content import HASHES, MODEL, game, inventory, norm

RATE = 22050
sha = lambda data: hashlib.sha256(data).hexdigest()


def boot():
    folder = Path(os.environ['SUNBEAM_NARRATOR'])
    for name, digest in HASHES.items():
        if sha((folder/name).read_bytes()) != digest:
            raise ValueError('Unexpected narrator source '+name)
    factory = rt.SessionOptions
    options = factory()
    options.intra_op_num_threads = 2
    options.inter_op_num_threads = 1
    options.add_session_config_entry('session.intra_op.allow_spinning', '0')
    rt.SessionOptions = lambda: options
    try:
        voice = PiperVoice.load(folder/(MODEL+'.onnx'), include_alignments=True, download_dir=folder)
        voice.config.espeak_voice = LEX['locale']
        return voice
    finally:
        rt.SessionOptions = factory


LEX = json.loads(Path(__file__).with_name('pronunciation.json').read_text(encoding='utf8'))


def phonemes(voice, text, page):
    # The shipped model's default is generic English. Use American eSpeak
    # plus per-token corrections without losing punctuation or word indices.
    s = text.replace('___','blank').replace('’',"'").replace('“','').replace('”','').replace('…','...')
    s = s.replace('HIC!', 'Hick!').replace('QUACKS!', 'quacks!')
    letters = LEX['letters']
    letter = len(s)==1 and s.isalpha() or 'little partner for ' in s.lower()
    if letter:
        s = s[:-1] + {'a':'A','i':'eye','u':'you','z':'zee','y':'why','w':'W'}.get(s[-1].lower(),s[-1].upper())
    words = text.split()
    parts = ' '.join(''.join(g) for g in voice.phonemize(s)).split()
    if len(parts)!=len(words) and (page or any(norm(t) in LEX['words'] for t in words)):
        parts = [''.join(''.join(a) for a in voice.phonemize(w)).replace(' ','') for w in s.split()]
    if len(parts)==len(words):
        for i,word in enumerate(words):
            key = norm(word)
            value = LEX['words'].get(key)
            if letter and i==len(words)-1:
                value = letters.get(key)
            for token,pattern,variant in LEX['contexts']:
                if token==key and re.search(pattern,text,re.I):
                    value = variant
            if value:
                parts[i] = value + re.search(r'[,.?!]*$',parts[i])[0]
    if page:
        assert len(parts)==len(words), (text,parts)
    return ' '.join(parts).replace('ɚɹ','əɹ').replace('ɚ','əɹ').replace('ɾ','t')


def script(voice, d):
    for text in re.split(r'(?<=[.?!])\s+', d['text'].strip()):
        if not norm(text):
            continue
        p = phonemes(voice,text,d['kind']=='page')
        prefix = ''
        if len(text.split())==1:
            prefix = 'ðə lˈɛtəɹ ɪz ' if norm(text) in ('e','g','v','d') else 'ðə wˈɜːd ɪz... '
            p = prefix + p.rstrip('.!?') + '.'
        yield text,p,prefix


def voiced_zee(x, start):
    # Kristin tends to devoice /z/ to /s/. Extend just the low harmonics
    # of this take's following vowel under the initial fricative.
    from scipy.signal import butter, sosfilt
    low = sosfilt(butter(4,680,fs=RATE,output='sos'),x)
    onset = np.flatnonzero(abs(low[start:])>abs(low[start:]).max()*.30)[0]
    stop = start+onset
    if 220<onset and stop+onset<=len(x):
        ramp = min(onset//3,450)
        env = np.ones(onset)
        env[:ramp] = np.linspace(0,1,ramp)
        env[-ramp:] = np.linspace(1,0,ramp)
        x[start:stop] = x[start:stop]*(1-.32*env)+.66*env*low[stop:stop+onset][::-1]


def record(voice, d, wav):
    page = d['kind']=='page'
    config = SynthesisConfig(length_scale=voice.config.length_scale/d['speed'], normalize_audio=False)
    signals, starts, sentences, inputs = [], [], {}, []
    pos = 0
    for text,p,prefix in script(voice,d):
        carrier = bool(prefix)
        inputs.append(p)
        # Feed the corrected phonemes to the same duration and waveform graph.
        original = voice.phonemize
        voice.phonemize = lambda _: [list(p)]
        try:
            settings = SynthesisConfig(length_scale=config.length_scale, noise_w_scale=.12,
                                       normalize_audio=False) if carrier or d['kind']=='math' or norm(text).endswith('for z') else config
            chunk, = voice.synthesize(text, syn_config=settings, include_alignments=True)
        finally:
            voice.phonemize = original
        x = chunk.audio_float_array
        assert np.isfinite(x).all() and len(x)>1200
        marks = []
        elapsed, boundary = 0, True
        for a in chunk.phoneme_alignments:
            if a.phoneme == ' ':
                boundary = True
            elif a.phoneme not in ('^','$','_') and boundary:
                marks.append(elapsed)
                boundary = False
            elapsed += int(a.num_samples)
        assert elapsed == len(x) and marks, (text,p,elapsed,len(x))
        if norm(text)=='z' or norm(text).endswith('for z'):
            voiced_zee(x,marks[-1])
        if carrier:
            marks = marks[len(prefix.split()):]
            end = marks[0]//110
            start = max(0,end-42)
            power = np.mean(x[:end*110].reshape(-1,110)**2,axis=1)
            gap = int(np.argmin(power[start:])+start)*110
            if prefix.endswith('ɪz '):
                gap = max(0,marks[0]-520)
            x = x[gap:]
            marks = [m-gap for m in marks]
        if page:
            words = text.split()
            assert len(marks)==len(words), (text,p,marks)
            marks = [v for v,w in zip(marks,words) if w!='___']
        e = np.mean(x[:len(x)//220*220].reshape(-1,220)**2,axis=1)
        voiced = np.flatnonzero(e>max(1e-10,e.max()*1e-6))
        cut = max(0,(int(voiced[0])-4)*220)
        tail = 4 if d['kind'] in ('math','number') else 7
        y = x[cut:(voiced[-1]+tail)*220].copy()
        y *= min(.085/np.sqrt(e[e>e.max()*.002].mean()),.76/abs(y).max())
        y[:72] *= np.linspace(0,1,72)
        y[-72:] *= np.linspace(1,0,72)
        if signals:
            pause = int(.235*RATE)
            sentences[str(len(starts))] = round((pos+pause/2)/RATE,4)
            signals.append(np.zeros(pause))
            pos += pause
        starts.extend(round((pos+max(0,min(len(y)-1,m-cut)))/RATE,4) for m in marks)
        signals.append(y)
        pos += len(y)
    samples = np.concatenate(signals)
    if page:
        # Reserve final visual dwell even for a single letter.
        extra = int((starts[-1]+.245)*RATE)-len(samples)
        if extra>0:
            samples = np.pad(samples,(0,extra))
    sf.write(wav,samples,RATE,subtype='FLOAT')
    buf = io.BytesIO()
    sf.write(buf,samples,RATE,format='OGG',subtype='VORBIS',compression_level=.45)
    b = buf.getvalue()
    v,s = sf.read(io.BytesIO(b))
    assert len(v)==len(samples) and s==RATE and abs(v).max()<.999 and np.std(v)>.006
    return b,dict(inputs=inputs,starts=starts,sentences=sentences,seconds=round(len(v)/RATE,5),
                  sha256=sha(b),peak=float(abs(v).max()),model=HASHES[MODEL+'.onnx'])


def main():
    cache = Path(os.environ['SUNBEAM_VOICE_CACHE'])
    cache.mkdir(parents=True,exist_ok=True)
    voice = boot()
    items = inventory()
    manifest, seen, bad = {}, {}, []
    packed = io.BytesIO()
    count = 0
    print('Inventory',len(items),flush=True)
    for i,(key,d) in enumerate(items.items()):
        if len(sys.argv)>2 and i%int(sys.argv[2])!=int(sys.argv[1]):
            continue
        inputs = [p for _,p,_ in script(voice,d)]
        version = 9 if key in ('z','find the little partner for z','slow/find the little partner for z') else 8
        recipe = sha(json.dumps([version,HASHES,d,inputs]).encode())
        audio,meta,wav = [cache/(recipe+ext) for ext in ('.ogg','.json','.wav')]
        info = json.loads(meta.read_text(encoding='utf8')) if meta.exists() else {}
        if info.get('inputs')!=inputs or not wav.exists() or not audio.exists() or sha(audio.read_bytes())!=info.get('sha256'):
            try:
                b,info = record(voice,d,wav)
            except Exception as error:
                print('ERROR',key,repr(error),flush=True)
                bad.append(key)
                continue
            audio.write_bytes(b)
            meta.write_text(json.dumps(info),encoding='utf8')
            count += 1
            if count%100==0:
                print(i,count,key,flush=True)
        if len(sys.argv)==1:
            b = audio.read_bytes()
            pcm = sha(sf.read(io.BytesIO(b),dtype='int16')[0].tobytes())
            entry = dict(**d,**info,recipe=recipe,offset=packed.tell(),size=len(b))
            # A two-digit numeral is one displayed token even when its
            # pronunciation contains two words. Keep the original alignment.
            if d['kind'] in ('math','number') and len(info['starts'])>len(key.split()):
                assert key.split()[-1].isdigit() and len(info['starts'])==len(key.split())+1
                entry['cues'] = info['starts'][:len(key.split())]
            if pcm in seen:
                entry.update(shared_with=seen[pcm])
                for field in ('offset','size','sha256'):
                    entry[field] = manifest[seen[pcm]][field]
            else:
                seen[pcm] = key
                packed.write(b)
            manifest[key] = entry
    if bad:
        raise ValueError(bad)
    print('Rendered',count)
    if len(sys.argv)==1:
        (game/'speech.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=1)+'\n',encoding='utf8')
        (game/'speech.bank').write_bytes(packed.getvalue())


if __name__=='__main__':
    main()
