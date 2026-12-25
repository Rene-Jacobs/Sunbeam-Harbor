extends RefCounted
## Reading lives in the same atomic snapshot as its world state and coins.
const Cards=preload("res://reading_cards.gd")
const HISTORY=500
const BANDS=["Emerging","Beginning","Developing","Independent early","Confident early"]
const FIELDS=["time","route","item","step","kind","choice","try","hint","reads","correct","independent"]
enum { FIRST, RIGHT, SOLO, HELPED, MISSED, HINTS, READS, UNASSISTED }

static func fresh()->Dictionary:
	var totals=[]
	for i in Cards.SKILLS.size(): totals.append([0,0,0,0,0,0,0,0])
	return {"version":1,"level":1,"auto":true,"hints":true,"aloud":true,"focus":0,
		"jobs":[{},{},{},{},{}],"done":[0,0,0,0,0],"pages":[[],[],[],[],[]],
		"recent":[[],[],[],[],[]],"evidence":[],"totals":totals,"events":[]}

static func _num(v,hi:=1000000000)->bool:
	return (v is float or v is int) and is_finite(v) and v==floor(v) and v>=0 and v<=hi

static func _array(a,n:int)->bool:
	return a is Array and a.size()==n

static func _ids(a,limit:int,cap:int)->bool:
	if a is not Array or a.size()>cap:return false
	for value in a:
		if not _num(value,limit-1) or a.count(value)!=1:return false
	return true

static func valid(r)->bool:
	var schema=fresh()
	if r is not Dictionary:return false
	# Some older saves have a chatter flag. Accept it as inert history.
	var extra=0
	for key in ["chatter","highlight","slow"]:
		if r.has(key):
			if r[key] is not bool:return false
			extra+=1
	if r.size()!=schema.size()+extra or not r.has_all(schema.keys()):return false
	if not _num(r.version,1) or r.version!=1 or not _num(r.level,5) or r.level<1 or not _num(r.focus,4):return false
	for key in ["hints","aloud","auto"]:
		if r[key] is not bool:return false
	for key in ["jobs","done","pages","recent"]:
		if not _array(r[key],5):return false
	for k in 5:
		var n=Cards.count(k)
		if not _num(r.done[k]) or not _ids(r.pages[k],n,n) or not _ids(r.recent[k],n,20):return false
		var j=r.jobs[k]
		if j is not Dictionary:return false
		if j.is_empty():continue
		if j.size()!=6 or not j.has_all(["id","step","tries","hint","reads","order"]):return false
		if not _num(j.id,n-1) or not _num(j.step,3) or not _num(j.tries) or not _num(j.hint,3) or not _num(j.reads):return false
		if not _array(j.order,3) or not _ids(j.order,3,3):return false
		if k==4 and j.step!=1:return false
		if j.step==2 and Cards.card(k,int(j.id)).next<0:return false
		if j.step==3 and (k not in [1,3] or j.tries<1):return false
	if not _array(r.totals,Cards.SKILLS.size()):return false
	for t in r.totals:
		if not _array(t,8):return false
		for v in t:
			if not _num(v):return false
	if r.evidence is not Array or r.evidence.size()>7:return false
	for e in r.evidence:
		if not _array(e,3) or not _num(e[0],4) or not _num(e[1],Cards.count(int(e[0]))-1) or e[2] is not bool:return false
	if r.events is not Array or r.events.size()>HISTORY:return false
	for e in r.events:
		if not _array(e,FIELDS.size()) or not _num(e[0],9999999999) or not _num(e[1],4):return false
		if not _num(e[2],Cards.count(int(e[1]))-1) or not _num(e[3],3) or e[4] not in ["hint","read","attempt","finish","word","nav","level","start","resume","exit"]:return false
		if not _num(e[5],4 if e[4]=="level" else 3) or not _num(e[6]) or not _num(e[7],3) or not _num(e[8]) or e[9] is not bool or e[10] is not bool:return false
	return true

static func pick(r:Dictionary,k:int)->int:
	var high=-INF
	var best=0
	for id in Cards.count(k):
		var c=Cards.card(k,id)
		if c.level!=r.level:continue
		var t=r.totals[c.skill]
		var score=randf()+float(t[MISSED]+t[HELPED])/maxf(1,t[SOLO]+t[MISSED]+t[HELPED])
		if id not in r.pages[k]:score+=3.
		var age=r.recent[k].find(id)
		if age>=0:score-=10.+age*2.
		if score>high:
			high=score
			best=id
	return best

static func start(r:Dictionary,k:int)->Dictionary:
	r.focus=k
	if r.jobs[k].is_empty():
		var id=pick(r,k)
		var order=[0,1,2]
		order.shuffle()
		r.jobs[k]={"id":id,"step":1 if k==4 else 0,"tries":0,"hint":0,"reads":0,"order":order}
		r.recent[k].erase(id)
		r.recent[k].append(id)
		if r.recent[k].size()>20:r.recent[k].pop_front()
	return r.jobs[k]

static func _event(r:Dictionary,k:int,kind:String,value:=3,ok:=false,solo:=false):
	var j=r.jobs[k]
	r.events.append([int(Time.get_unix_time_from_system()),k,j.id,j.step,kind,value,j.tries,j.hint,j.reads,ok,solo])
	if r.events.size()>HISTORY:r.events.pop_front()

static func assist(r:Dictionary,k:int,kind:String):
	var j=r.jobs[k]
	var t=r.totals[Cards.card(k,j.id).skill]
	if kind=="hint":
		j.hint=mini(j.hint+1,3)
		t[HINTS]+=1
	else:
		j.reads+=1
		t[READS]+=1
	_event(r,k,kind)

static func navigation(r:Dictionary,k:int):
	# Route advice never scores a choice. Guided answers already have a hint.
	_event(r,k,"nav")

static func summary(r:Dictionary)->Dictionary:
	var all=[0,0,0,0,0,0,0,0]
	for t in r.totals:
		for i in 8:all[i]+=t[i]
	var stats={"solo_correct":all[SOLO],"solo_first":all[UNASSISTED],
		"assisted_correct":all[RIGHT]-all[SOLO],"assisted_first":all[FIRST]-all[UNASSISTED],
		"resolved":all[SOLO]+all[HELPED],"started":all[FIRST],"misses":all[MISSED],
		"retries":all[SOLO]+all[HELPED]+all[MISSED]-all[FIRST],"hints":all[HINTS],
		"audio":all[READS],"recent_word":0,"recent_read":0,"recent_nav":0}
	var unique={}
	stats.total_attempts=stats.resolved+stats.misses
	for key in ["start","resume","finish","exit"]:stats["recent_"+key]=0
	for e in r.events:
		if e[4] in ["word","read","nav","start","resume","finish","exit"]:stats["recent_"+e[4]]+=1
		if e[4]=="attempt":unique[Vector3i(e[1],e[2],e[3])]=true
	stats.recent_unique=unique.size()
	return stats

static func submit(r:Dictionary,k:int,choice:int)->bool:
	var j=r.jobs[k]
	if not j or j.step not in [1,2] or choice not in range(3):return false
	var c=Cards.card(k,j.id)
	var ok=choice==(c.answer if j.step==1 else c.next)
	var t=r.totals[c.skill]
	j.tries+=1
	var solo=j.tries==1 and j.hint==0 and j.reads==0
	if solo:t[UNASSISTED]+=1
	if j.tries==1:
		t[FIRST]+=1
		if ok:t[RIGHT]+=1
	if ok:t[SOLO if solo else HELPED]+=1
	else:t[MISSED]+=1
	_event(r,k,"attempt",choice,ok,solo)
	# One independent first decision per card can influence adaptation.
	if solo and j.step==1 and r.auto and c.level==r.level:
		r.evidence.append([k,j.id,ok])
		if r.evidence.size()>=8:
			var distinct=[]
			var score=0
			for row in r.evidence:
				if row[2]:
					score+=1
					var key=Vector2i(row[0],row[1])
					if key not in distinct:distinct.append(key)
			var previous=r.level
			if score>=7 and distinct.size()>=3:r.level=mini(5,r.level+1)
			elif score<=3:r.level=maxi(1,r.level-1)
			if previous!=r.level:_event(r,k,"level",r.level-1)
			r.evidence.clear()
	if ok and j.step==1 and c.next>=0:
		j.step=2
		j.tries=0
		# Preserve assistance across a linked clue, including any read of the list.
		if k!=1:
			j.hint=0
			j.reads=0
	elif ok:j.step=3
	return ok

static func finish(r:Dictionary,k:int)->bool:
	var j=r.jobs[k]
	if not j or j.step!=3:return false
	_event(r,k,"finish")
	r.done[k]+=1
	if j.id not in r.pages[k]:r.pages[k].append(j.id)
	r.jobs[k]={}
	return true

static func export_csv(r:Dictionary,directory:String)->String:
	var path=directory.path_join("SunbeamHarbor-reading-"+Time.get_datetime_string_from_system().replace(":","-")+".csv")
	var file=FileAccess.open(path,FileAccess.WRITE)
	if not file:return ""
	var metrics=summary(r)
	file.store_csv_line(PackedStringArray(["utc","activity","item","step","event","response","attempt","hint_tier","reads","correct","independent","skill","level","passage","target","decision_class","level_after","lifetime_solo_correct","lifetime_solo_first","lifetime_assisted_correct","lifetime_assisted_first","lifetime_decisions_resolved","lifetime_decisions_started","lifetime_misses","lifetime_retries","lifetime_hints","lifetime_audio","recent_word","recent_read","recent_nav","lifetime_attempts","recent_starts","recent_resumes","recent_completions","recent_exits","recent_unique_challenges"]))
	for e in r.events:
		var k=e[1]
		var c=Cards.card(k,e[2])
		var part=int(e[3]==2)
		var names=c.choices if k==4 else Cards.LABELS[k]
		if k==3 and part:names=Cards.TOOLS
		var row=PackedStringArray()
		for v in e:row.append(str(v))
		row[0]=Time.get_datetime_string_from_unix_time(e[0])+"Z"
		row[1]=Cards.TITLES[k]
		row[5]=names[e[5]] if e[4]=="attempt" else ""
		row.append(Cards.SKILLS[c.skill])
		row.append(str(c.level))
		row.append(Cards.passage(k,c,part))
		row.append(names[c.next if part and c.next>=0 else c.answer] if e[4]=="attempt" else "")
		row.append(("retry" if e[6]>1 else ("independent" if e[10] else "assisted")) if e[4]=="attempt" else "")
		row.append(str(e[5]+1) if e[4]=="level" else "")
		for key in metrics:row.append(str(metrics[key]))
		file.store_csv_line(row)
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	return path if ok else ""