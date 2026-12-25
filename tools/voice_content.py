"""Build the closed English speech inventory from public content only."""
from pathlib import Path
import json,re
base=Path(__file__).resolve().parents[1]
game=base/'game'
MODEL = 'en_US-kristin-medium'
HASHES = {
    MODEL+'.onnx': '5849957f929cbf720c258f8458692d6103fff2f0e3d3b19c8259474bb06a18d4',
    MODEL+'.onnx.json': '5681426d4aead22195de70531eeeeddb46493cfaffc5764b2ea3db73428b651c',
    'MODEL_CARD': '8c181b1d5f7d8152b914faab941fcbe6b8f0495e63e5189d6f27b8c68c8393fc'
}

def read(name):return (game/(name+'.gd')).read_text(encoding='utf8')
def array(src,name):
    return json.JSONDecoder().raw_decode(re.split(r'const '+name+r'\s*=\s*',src)[1])[0]
def norm(s):
    return ' '.join(re.sub("[^a-z0-9_’']+",' ',s.lower().replace('’',"'")).split())
def inventory():
    items={}
    def add(s,kind='phrase',key=''):
        id=norm(s)
        if not id:return
        items.setdefault(id,dict(text=s.strip(' ,“”'),role="Narrator",kind=kind,key=key or id,speed=.95))
    for s in re.findall(r'talk\("([^"]+)"',read('main')):
        add(s.replace('\\n',' '),'conversation')
    cards=read('reading_cards')
    pages={}
    for k,route in enumerate(array(cards,'SCENES')):
        for i,row in enumerate(route):
            key=f'card.{k}.{i}'
            pages[key]=row[4]
    for group in ['SECOND','WITNESS']:
        for i,row in enumerate(array(cards,group)):
            for j,t in enumerate(row):pages[f'{group}.{i}.{j}']=t
    choices=[]
    for band,rows in enumerate(array(cards,'WORDS')):
        for i,(skill,t,*opts) in enumerate(rows):
            choices.extend(opts)
            if skill==2:t=t.lower()
            t={1:"Find the little partner for ",2:"Starts like ",5:"Rhymes with ",7:"Match the ending letters in "}.get(skill,'')+t
            if band==4:t+='\nWhat does “'+array(cards,'FOCUS')[i]+'” mean here?'
            pages[f'kite.{band}.{i}']=t
    for i,(_,text) in enumerate(array(read('story_props'),'SIGNS')):pages[f'sign.{i}']=text
    for key,t in pages.items():add(t,'page',key)
    for t in pages.values():
        for word in t.split():
            if word!='___':add(word,'word')
    for t in choices+sum([array(cards,n) for n in ('DOORS','FOODS','SAND','TOOLS','FRIENDS')],[]):add(t,'choice')
    for i in range(101):add(str(i),'number')
    for t in json.loads((base/'tools/phrases.json').read_text(encoding='utf8')):
        add(t)
    for author,events in array(read('dialogue'),'LINES').items():
        for event,variants in events.items():
            for i,t in enumerate(variants):
                add(t,'conversation',f'line.{author}.{event}.{i}')
    # Result blanks read identically either way round. Reuse the same render.
    for total in range(2,21):
        for a in range(1,total):
            for expr in [f'{a} plus {total-a}',f'{total} minus {a}']:
                add('What is '+expr+'?', 'math')
    for n in range(1,101):
        add(f'What is {n}', 'math')
        if n>=10:
            t,u=divmod(n,10)
            add(f"Which number has {t} {'ten' if t==1 else 'tens'} and {u} {'one' if u==1 else 'ones'}?", 'math')
    for total in range(2,11):
        for a in range(1,total):
            b=total-a
            for expr in (f'What number minus {a}',f'{total} minus what number'):
                add(f'{expr} equals {b}?','math')
                add(f'{b} equals {expr}?','math')
    for n in range(1,21):
        for op in ['plus','minus','equals']:
            add(f'{op} {n}', 'math')
    # An independent native recording at the slower reading pace.
    for id,d in list(items.items()):
        if d['kind']=='page':
            items['slow/'+id]={**d,'speed':.82,'key':'slow/'+d['key']}
    return items
