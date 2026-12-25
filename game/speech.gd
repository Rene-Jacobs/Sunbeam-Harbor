extends AudioStreamPlayer
## A single interruptible channel. Load just the requested Vorbis slice.
var index:Dictionary={}
var bank:FileAccess
var g
var role:=""
var queue:Array=[]
var current:Dictionary={}
var missing:=0
var failures:=0
var played:=0
var word_index:=-1
var prompt_index:=-1
var token_offset:=0
var first:=0
var until:=-1.
var fading:=false
var pending:Array=[]
var separator=RegEx.new()
var last_key:=""
var pending_first:=0
var pending_end:=-1


func setup(game):
	g=game
	separator.compile("[^a-z0-9_']+")
	if FileAccess.file_exists("res://speech.bank") and FileAccess.file_exists("res://speech.json"):
		bank=FileAccess.open("res://speech.bank",FileAccess.READ)
		var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://speech.json"))
		if parsed is Dictionary:index=parsed
	finished.connect(_ended)

func clean(s:String)->String:
	return separator.sub(s.to_lower().replace("’","'")," ",true).strip_edges()

# A full utterance always wins. Dynamic templates use the longest complete
# sequence of recorded segments, with backtracking for overlapping phrases.
func resolve(s:String,slow:=false)->Array:
	var text=clean(s)
	if not text:return []
	if slow and index.has("slow/"+text):return ["slow/"+text]
	if index.has(text):return [text]
	var words=text.split(" ")
	var routes={words.size():[]}
	for i in range(words.size()-1,-1,-1):
		for j in range(mini(i+32,words.size()),i,-1):
			if not routes.has(j):continue
			var key=" ".join(words.slice(i,j))
			if index.has(key):
				routes[i]=[key]+routes[j]
				break
	return routes.get(0,[])

func busy()->bool:
	return playing or stream_paused or not pending.is_empty() or not queue.is_empty()

func cancel():
	pending.clear()
	queue.clear()
	word_index=-1
	prompt_index=-1
	if stream_paused:
		stop()
		stream_paused=false
	fading=playing
	if not fading:
		role=""
		current={}

func request(text:String,start:=0,end:=-1)->bool:
	var keys=resolve(text,g.d.reading.get("slow",false))
	if busy() and not fading:g.session.event("playback_replaced")
	cancel()
	if not keys:
		missing+=1
		g.session.event("missing_audio")
		push_warning("No recorded line for "+clean(text).left(70))
		return false
	if text==last_key:g.session.event("narration_repeat")
	last_key=text
	pending_first=start
	pending_end=end
	pending=keys
	if not fading:_begin()
	return busy()

func _begin():
	token_offset=0
	queue=pending
	pending=[]
	first=pending_first
	until=pending_end
	_next()

func _next():
	if queue.is_empty():
		current={}
		role=""
		word_index=-1
		prompt_index=-1
		return
	var key=queue.pop_front()
	current=index[key]
	role=current.role
	if not bank or int(current.offset)+int(current.size)>bank.get_length():
		failures+=1
		g.session.event("audio_error")
		g.announce("Audio unavailable. You can still read along.",3.)
		cancel()
		return
	bank.seek(int(current.offset))
	stream=AudioStreamOggVorbis.load_from_buffer(bank.get_buffer(int(current.size)))
	if not stream:
		failures+=1
		g.session.event("audio_error")
		g.announce("Audio unavailable. You can still read along.",3.)
		cancel()
		return
	var at=0.
	if first>0 and first<current.starts.size():at=current.get("sentences",{}).get(str(first),maxf(0,current.starts[first]-.07))
	if until>=0 and until<current.starts.size():until=current.get("sentences",{}).get(str(int(until)),current.starts[int(until)]-.08)
	else:until=-1.
	volume_db=linear_to_db(clampf(g.d.voice_volume*.01,0.,1.))
	play(at)
	played+=1
	first=0

func _ended():
	if fading:return
	if current:token_offset+=clean(current.text).split(" ",false).size()
	prompt_index=-1
	word_index=-1
	_next()

func _process(dt):
	if not g:return
	g.sound.duck=move_toward(g.sound.duck,.23 if busy() and not stream_paused else 1.,dt*3.)
	if fading:
		volume_db-=dt*890.
		if volume_db<=-43 or not playing:
			stop()
			fading=false
			role=""
			current={}
			if pending:_begin()
		return
	if not playing or stream_paused or not current:return
	var pos=maxf(0,get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())
	# Schedule the fade on the mixer clock. Highlighting uses the audible clock.
	if until>0 and pos+AudioServer.get_output_latency()+.035>=until:
		cancel()
		return
	word_index=current.starts.bsearch(pos,false)-1
	if not queue.is_empty() or token_offset or current.kind=="math":
		# A multi-syllable number may have several spoken words. Bind
		# them to its one printed token, including at a join.
		var cues=current.get("cues",current.starts)
		var n=cues.bsearch(pos,false)-1
		prompt_index=token_offset+n if n>=0 else -1
	else:prompt_index=word_index
