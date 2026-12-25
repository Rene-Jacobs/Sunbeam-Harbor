extends RefCounted
## PIN-gated view. Activity totals persist beyond the recent event list.
const R=preload("res://reading.gd")
const C=R.Cards
var tab=0

func draw(p):
	var r=p.data.reading
	for i in 4:
		p._btn(["Progress","History","Settings","Accuracy"][i],269+i*185,86,174,47,"literacy/"+str(i),p.TEAL if tab==i else p.FOAM)
	p._btn("Reading CSV",1020,86,215,47,"literacy/csv",p.MINT)
	match tab:
		0:summary(p,r)
		1:history(p,r)
		2:settings(p,r)
		3:accuracy(p,r)

func amount(n:int,one:String,many:="")->String:
	return str(n)+" "+(one if n==1 else (many if many else one+"s"))

func accuracy(p,r):
	var s=R.summary(r)
	p._txt("Reading decisions   /   Lifetime counts",273,151,938,40,24,p.INK,true)
	for i in 3:
		var right=[s.solo_correct,s.assisted_correct,s.resolved][i]
		var total=[s.solo_first,s.assisted_first,s.started][i]
		var y=205+55*i
		p._rect(270,y,960,50,p.WHITE)
		p._txt(["Independent correct / independent first tries","Assisted correct / assisted first tries","Eventually solved / decisions attempted"][i],284,y,666,50,19)
		var score="%d / %d    •    %d%%"%[right,total,roundi(100.*right/total)] if total else "No attempts"
		p._txt(score,950,y,260,50,19,p.TEAL,true,true)
	p._txt(amount(s.total_attempts,"attempt")+"   •   "+str(s.misses)+" incorrect   •   "+amount(s.retries,"retry","retries")+"   •   "+amount(s.hints,"hint")+"   •   "+amount(s.audio,"audio request"),276,373,951,45,19,p.INK,true)
	p._txt("Recent "+amount(r.events.size(),"event")+"   /   "+amount(s.recent_unique,"unique challenge")+"   •   "+amount(s.recent_read,"read-aloud")+"   •   "+amount(s.recent_word,"word")+"   •   "+amount(s.recent_nav,"route request"),276,423,951,41,17)
	p._txt("Recent activities     %d started    •    %d resumed    •    %d finished    •    %d exited"%[s.recent_start,s.recent_resume,s.recent_finish,s.recent_exit],276,470,950,42,18,p.TEAL)
	p._txt("Hearing a passage, word or choice counts as listening support. Hearing directions does not.",276,518,950,44,17,p.QUIET)
	p._txt("Only independent first choices on the first clue affect automatic progression.",276,580,946,43,18,p.INK)

func summary(p,r):
	var all=[0,0,0,0,0,0,0,0]
	var practiced=0
	for t in r.totals:
		for j in 8:all[j]+=t[j]
		if t[R.FIRST]>0:practiced+=1
	p._rect(269,155,966,91,p.NAVY)
	var acc="%d%%"%roundi(100.*all[R.RIGHT]/all[R.FIRST]) if all[R.FIRST] else "—"
	for i in 4:
		var x=291+237*i
		p._txt(["Level","Activities finished","First try (all)","Skills tried"][i],x,168,220,22,17,p.MINT,true)
		p._txt([str(r.level)+" of 5",str(r.done.reduce(func(a,b):return a+b)),acc,str(practiced)+" of 14"][i],x,190,220,45,27,p.WHITE,true)
	var values=[all[R.SOLO],all[R.HELPED],all[R.MISSED],all[R.HINTS],all[R.READS]]
	for i in values.size():
		var x=269+194*i
		p._rect(x,260,188,75,p.WHITE)
		p._txt(["Independent correct","Help or retry","Misses","Hints","Audio requests"][i],x,267,188,24,16,p.TEAL,true,true)
		p._txt(values[i],x,291,188,35,22,p.INK,true,true)
	p._txt("Skill",280,357,240,29,17,p.QUIET,true)
	p._txt("First try",536,357,135,29,17,p.QUIET,true)
	p._txt("Independent right",693,357,203,29,17,p.QUIET,true)
	p._txt("Suggestion",975,357,220,29,17,p.QUIET,true)
	p._pager(14,6)
	for i in 6:
		var n=i+p.page*6
		if n>=14:break
		var t=r.totals[n]
		var y=394+39*i
		if i%2==0:p._rect(269,y,966,38,p.WHITE)
		p._txt(C.SKILLS[n],280,y,240,38,18,p.INK,true)
		p._txt("%d / %d"%[t[R.RIGHT],t[R.FIRST]],536,y,134,38)
		p._txt("%d / %d"%[t[R.SOLO],t[R.UNASSISTED]],693,y,201,38)
		var revisit=t[R.MISSED]+t[R.HELPED]>=2 and t[R.SOLO]<t[R.MISSED]+t[R.HELPED]
		p._txt("Revisit together" if revisit else ("Keep exploring" if t[R.FIRST] else "Untried"),975,y,237,38,18,p.TEAL,true)
	p._txt("First try includes help. A retry stays outside independent work.",272,646,634,35,17,p.QUIET)

func history(p,r):
	p._txt("Most recent events first   •   Up to 500 per player   •   UTC",270,150,940,34,19,p.TEAL,true)
	p._pager(r.events.size(),6)
	if not r.events:p._txt("Try a story from the bag to start a history.",277,235,817,52,24)
	for i in 6:
		var n=r.events.size()-1-(p.page*6+i)
		if n<0:break
		var e=r.events[n]
		var c=C.card(e[1],e[2])
		var y=201+i*71
		var label={"start":"Started","resume":"Resumed","exit":"Left unfinished","hint":"Hint "+str(e[7]),"word":"Word audio","read":"Read aloud","finish":"Completed","nav":"Route requested","level":"Moved to level "+str(e[5]+1)}.get(e[4],"")
		if e[4]=="attempt":
			label=("Correct" if e[9] else "Miss")+"  /  "+("Independent" if e[10] else ("Listened" if e[8] else "Help or retry"))
		p._rect(268,y,965,65,p.WHITE)
		var time=Time.get_datetime_string_from_unix_time(e[0],true).left(16)
		p._txt(time+"     •     "+C.TITLES[e[1]]+"     /     "+C.SKILLS[c.skill],281,y,651,33,17,p.TEAL,true)
		p._txt(C.passage(e[1],c,int(e[3]==2)).replace("\n"," "),281,y+29,669,32,17)
		p._txt("Level "+str(c.level),956,y,258,32,16,p.QUIET,true,true)
		p._txt(label,956,y+27,258,32,17,p.INK,true,true)
	p._txt("Open Reading CSV for full passages and responses.",270,642,620,40,17,p.QUIET)

func settings(p,r):
	p._txt("Reading level   •   "+R.BANDS[r.level-1],271,158,955,49,25,p.INK,true)
	for i in 5:p._btn(str(i+1),272+i*113,218,96,50,"literacy/band"+str(i+1),p.GOLD if r.level==i+1 else p.FOAM,22)
	p._txt("Applies to new stories. A saved clue keeps its level.",270,277,949,38,19,p.QUIET)
	for i in 3:
		var key=["auto","hints","aloud"][i]
		var y=326+i*60
		p._txt(["Adjust reading automatically","Show Help me","Allow passage, word and choice audio"][i],275,y,623,48,20,p.INK,true)
		p._btn("On" if r[key] else "Off",987,y,236,46,"literacy/"+key,p.MINT if r[key] else p.FOAM)
	p._btn("Passages   •   "+("Slower" if r.get("slow",false) else "Normal"),270,509,252,46,"literacy/slow",p.MINT,17)
	p._btn("Highlight words   •   "+("On" if r.get("highlight",true) else "Off"),534,509,263,46,"literacy/highlight",p.MINT,17)
	var session=p.game.session
	if session.latest:
		p._btn("Confirm deletion" if session.confirm_delete else "Delete last report",814,509,237,46,"literacy/discard",p.GOLD,17)
		if session.confirm_delete:p._btn("Cancel",1061,509,165,46,"literacy/keep",p.FOAM,17)
	p._btn("Reset reading",270,577,234,52,"literacy/reset",p.GOLD)
	if p.game.profiles.active=="testing":p._btn("+30 coins  •  "+str(p.data.coins)+" now",535,577,258,52,"literacy/coins",p.MINT)
	p._btn("Save report" if p.game.session.enabled else "Start playtest",816,577,195,52,"literacy/report",p.MINT,17)
	if p.game.session.enabled:p._btn("End test",1027,577,195,52,"literacy/end",p.FOAM,17)
	p._txt("Playtest is optional. Reports stay here. End test clears the session counters.",270,640,889,35,17,p.TEAL,true)

func command(p,id:String):
	var r=p.data.reading
	var op=id.get_slice("/",1)
	if op=="discard":
		if p.game.session.confirm_delete:p.game.session.discard()
		else:p.game.session.confirm_delete=true
	elif op=="keep":p.game.session.confirm_delete=false
	elif op in ["highlight","slow"]:
		r[op]=not r.get(op,op=="highlight")
		p.game.record.save()
	elif op=="report":
		if p.game.session.enabled:
			p.export_path=p.game.session.export(p.game.record.directory)
			p.panel="export"
		else:
			p.game.session.enabled=true
			if p.game.reading.active():p.game.session.begin(r.focus,true)
	elif op=="end":
		var last=p.game.session.latest
		p.game.session=preload("res://play_session.gd").new()
		p.game.session.latest=last
	elif op in ["0","1","2","3"]:
		tab=int(op)
		p.page=0
	elif op=="csv":
		p.export_path=R.export_csv(r,p.game.record.directory)
		p.panel="export"
	elif op=="reset":
		p.panel="reading_reset"
	elif op in ["hints","aloud","auto"]:
		r[op]=not r[op]
		if op=="auto":r.evidence.clear()
		p.game.record.save()
	elif op.begins_with("band") and int(op[-1]) in range(1,6):
		r.level=int(op[-1])
		r.evidence.clear()
		p.game.record.save()
	elif op=="coins" and p.game.profiles.active=="testing":
		p.data.coins+=30
		p.game.record.save()
	p._draw_page()