extends RefCounted
## Disposable, aggregate-only observations. Never stored in the player snapshot.
const C=preload("res://reading_cards.gd")
var enabled:=false
var seconds:=0.
var idle:=0.
var counts:={}
var frames:=0
var slow:=0
var repeats:=0
var longest:=0.
var peak:=0
var recent_route:=-1
var activities:={}
var seen:={}
var last_action:=0.
var max_gap:=0.
var consecutive_hints:=0
var consecutive_opens:=0
var latest:=""
var confirm_delete:=false

func tally(key:String):
	counts[key]=counts.get(key,0)+1
	if recent_route>=0:
		var row=activities[C.TITLES[recent_route]]
		row[key]=row.get(key,0)+1

func begin(k:int,resumed:bool):
	if not enabled:return
	if recent_route>=0 and recent_route!=k:
		tally("switch")
		leave()
	recent_route=k
	if C.TITLES[k] not in activities:activities[C.TITLES[k]]={"seconds":0.}
	event("resume" if resumed else "start")

func leave():
	if enabled and recent_route>=0:event("exit")
	recent_route=-1

func finish(k:int):
	if not enabled:return
	if recent_route!=k:begin(k,true)
	event("finish")
	recent_route=-1

func decision(k:int,id:int,part:int):
	if not enabled:return
	var key=Vector3i(k,id,part)
	if not seen.has(key):tally("unique_challenge")
	seen[key]=true
	event("decision")

func event(key:String):
	if not enabled:return
	tally(key)
	if key in ["start","resume","step","decision","finish","hint","interaction","reopen","word","read","exit"]:
		max_gap=maxf(max_gap,seconds-last_action)
		last_action=seconds
	if key=="miss":
		repeats+=1
		if repeats==3:tally("three_misses")
	if key=="hint":
		consecutive_hints+=1
		if consecutive_hints==2:tally("repeat_help")
	if key=="reopen":
		consecutive_opens+=1
		if consecutive_opens==3:tally("repeat_journal")
	if key in ["step","finish","start","resume","exit"]:
		repeats=0
		consecutive_hints=0
		consecutive_opens=0
		idle=0.

func tick(dt:float,active:bool):
	if not enabled:return
	seconds+=dt
	frames+=1
	if dt>.0334:slow+=1
	peak=maxi(peak,OS.get_static_memory_usage())
	if active and recent_route>=0:
		activities[C.TITLES[recent_route]].seconds+=dt
		idle+=dt
		longest=maxf(longest,idle)
		if idle>=90.:
			event("ninety_seconds_without_progress")
			idle=0.

func discard()->bool:
	if latest.is_empty():return false
	for ext in [".html",".json"]:
		var path=latest+ext
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:return false
	latest=""
	confirm_delete=false
	return true

func phrase(n:int,label:String)->String:
	return str(n)+" "+(label if n==1 else ("activities" if label=="activity" else label+"s"))

func export(directory:String)->String:
	if not enabled:return ""
	var named={}
	for title in activities:
		named[title]=activities[title].duplicate()
		named[title].seconds=roundi(named[title].seconds)
	var summary="During this session, "+phrase(counts.get("decision",0),"attempt")+" covered "+phrase(seen.size(),"distinct challenge")+". You finished "+phrase(counts.get("finish",0),"activity")+"."
	var report={"version":"0.2.0B.1D.1","build":"0.2.0.7","summary":summary,"seconds":roundi(seconds),"counts":counts,"activities":named,
		"frames":frames,"frames_over_33ms":slow,"mean_fps":roundi(frames/maxf(.01,seconds)),
		"longest_active_interval_s":roundi(longest),"longest_action_gap_s":roundi(max_gap),"peak_engine_bytes":peak}
	var stem=directory.path_join("Playtest-"+str(int(Time.get_unix_time_from_system()))+"-"+str(Time.get_ticks_msec()))
	var html="<meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>Sunbeam Harbor playtest</title><style>body{max-width:780px;margin:5% auto;padding:16px;font:18px system-ui;background:#fff9ec;color:#133b52}td{padding:7px 20px;border-bottom:1px solid #d3ddd9}h2{color:#006461}table{width:100%}</style><h1>Sunbeam Harbor · Playtest</h1><p>"+summary+"</p><p>Look together at repeated tries, help requests or journal visits. A pause may simply mean exploration. Active intervals restart at 90 seconds. Each clue step counts once as a distinct challenge. Attempts include retries.</p>"
	var groups={"Session":report,"All activities":counts}
	groups.merge(named)
	var labels={"decision":"Attempts","start":"Started","resume":"Resumed","exit":"Left unfinished","finish":"Completed","miss":"Incorrect attempts","hint":"Help requests","map":"Landmark requests","read":"Read aloud","word":"Individual word requests","repeat_help":"Repeated help requests","repeat_journal":"Repeated journal visits","three_misses":"Runs of three misses","seconds":"Time in seconds","reopen":"Clue reopened","reading_independent":"Independent decisions","reading_supported":"Listening-supported decisions","narrate_word":"Individual words played","math_narration":"Math questions heard","switch":"Activity switches","unique_challenge":"Distinct challenges"}
	for title in groups:
		html+="<h2>"+title.xml_escape()+"</h2><table>"
		for key in groups[title]:
			if key in ["counts","activities","summary"]:continue
			html+="<tr><td>"+labels.get(key,key.replace("_"," ").capitalize()).xml_escape()+"</td><td>"+str(groups[title][key]).xml_escape()+"</td></tr>"
		html+="</table>"
	for suffix in [".json",".html"]:
		var file=FileAccess.open(stem+suffix,FileAccess.WRITE)
		if not file:return ""
		file.store_string(html if suffix==".html" else JSON.stringify(report,"  "))
		file.flush()
		if file.get_error()!=OK:return ""
		file.close()
	latest=stem
	confirm_delete=false
	return stem+".html"
