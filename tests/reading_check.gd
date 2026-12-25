extends SceneTree
const R=preload("res://reading.gd")
const C=R.Cards
const P=preload("res://progress.gd")
const IO=preload("res://portable.gd")
var checks=0
var failures=0

func check(ok,reason):
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",reason)

func _initialize():run.call_deferred()

func run():
	var counts={}
	var skills={}
	var results=[0,0,0,0,0]
	var unique={}
	var state=R.fresh()
	for k in 5:
		var coverage=[0,0,0,0,0]
		for id in C.count(k):
			var c=C.card(k,id)
			coverage[c.level-1]+=1
			results[c.level-1]+=1
			var key=str(k)+"/"+c.text
			check(not unique.has(key) and not c.text.strip_edges().is_empty() and c.text.length()<190,key)
			unique[key]=true
			check(c.skill in range(C.SKILLS.size()) and c.level in range(1,6),key)
			skills[c.skill]=true
			if k==4:
				check(c.choices.size()==3,key)
				for w in c.choices:check(w and c.choices.count(w)==1,key)
			else:
				check(c.answer in range(3) and c.next in range(-1,3),key)
				if k in [2,3]: check(c.next>=0 and C.passage(k,c,1),key)
				if k in [1,2]: check(c.answer!=c.next,key)
			var r=R.fresh()
			r.level=c.level
			var j=R.start(r,k)
			j.id=id
			j.step=1
			check(R.valid(r),"legal job")
			check(not R.submit(r,k,(c.answer+1)%3),"distractor")
			check(R.submit(r,k,c.answer),"correct")
			if c.next>=0:check(R.submit(r,k,c.next),"linked")
			check(R.finish(r,k) and not R.finish(r,k),"single credit")
			check(R.valid(r) and r.pages[k]==[id],"keepsake")
		print(C.TITLES[k]," ",coverage)
		for n in coverage:check(n>=3,"variants")
		counts[k]=coverage
	check(skills.size()==C.SKILLS.size(),"skill coverage")
	print("Levels ",results,"  Skills ",skills.size())
	for band in range(1,6):
		state.level=band
		state.auto=false
		for k in 5:
			var old=-1
			for n in 8:
				var j=R.start(state,k)
				var c=C.card(k,j.id)
				check(c.level==band and j.id!=old,"manual and recent")
				old=j.id
				state.jobs[k]={}
	for kind in ["hint","word","read","right","wrong"]:
		var r=R.fresh()
		r.level=3
		for n in 8:
			var j=R.start(r,4)
			if kind in ["hint","word","read"]:
				for i in 4:R.assist(r,4,kind)
				if kind=="hint":check(j.hint==3,"graduated")
			R.submit(r,4,int(kind=="wrong"))
			if kind=="wrong":R.submit(r,4,0)
			check(R.finish(r,4),"kite")
			if n<7:check(r.level==3,"no early movement")
		check(r.level=={"right":4,"wrong":2}.get(kind,3),"adaptive "+kind)
		check(R.valid(r),"level state")
		if kind in ["word","hint","read"]:check(not r.events[-2][10] and r.evidence.is_empty(),"no assisted mastery")
	var codec=IO.new()
	var p=P.new("")
	var old=p.data.duplicate(true)
	old.erase("reading")
	old.coins=27
	old.explorer.id="ripple"
	var legacy=codec.unpack_player(codec.pack_player("guest",old,""),"guest")
	check(legacy.data.reading==R.fresh() and legacy.data.explorer.id=="ripple" and legacy.data.coins==27,"A.1 upgrade")
	for damage in [{"auto":1},{"level":2.1},{"jobs":[null]},{"events":[[1]]},{"pages":[[999],[],[],[],[]]},{"version":2},{"focus":9},{"totals":[]},{"recent":[{},0,1,2,3]},{"extra":1}]:
		var d=p.data.duplicate(true)
		d.reading.merge(damage,true)
		check(not p._valid_snapshot(d) and not codec.pack_player("guest",d,""),"reject damaged record")
	for k in 5:
		var bad=R.fresh()
		var j=R.start(bad,k)
		j.id=C.count(k)
		check(not R.valid(bad),"missing target")
	print("Reading ",checks," checks, ",failures," failures")
	quit(int(failures>0))
