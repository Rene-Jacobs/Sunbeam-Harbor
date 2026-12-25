extends Node

# A small original marimba score, cue notes and cartoon quacks generated locally.
var music_gain:=1.0
var duck:=1.
var music_nodes:Array=[]
var fx_gain:=1.0
var notes := {}
const RATE := 22050
func sound(note:int, time:float, reed:=false) -> AudioStreamWAV:
	var id:=[note,time,reed]
	if notes.has(id): return notes[id]
	var wave := AudioStreamWAV.new()
	wave.mix_rate=RATE
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes:=PackedByteArray()
	bytes.resize(int(time*RATE)*2)
	var freq := 440.0*pow(2.0,(note-69.0)/12)
	for i in range(bytes.size()/2):
		var t:=float(i)/RATE
		var a:=TAU*t*freq
		var v:=sin(a)+0.23*sin(a*2.005)+0.12*sin(3.0*a)
		if reed:
			a*=1.0-.21*t/time+.016*sin(t*42)
			v=sin(a)+.48*sin(2*a)+.42*sin(3*a)
		var env:=minf(1,t*95)*pow(1-t/time,1.2 if reed else 2.8)
		bytes.encode_s16(i*2,int(15000*v*env))
	wave.data=bytes
	notes[id]=wave
	return wave

var fx:=true
var music:=true
var beat:=0
var clock:=0.0
func play(note:int, time:=.35, reed:=false, volume:=-9.0, bg:=false):
	if (bg and not music) or (not bg and not fx): return
	var gain=music_gain if bg else fx_gain*lerpf(.55,1.,duck)
	if gain<=0: return
	var a:=AudioStreamPlayer.new()
	a.stream=sound(note,time,reed)
	a.volume_db=volume+linear_to_db(gain)
	if bg:
		music_nodes.append(a)
		a.set_meta("base",a.volume_db)
		a.volume_db+=linear_to_db(duck)
		a.finished.connect(func():music_nodes.erase(a))
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func chime():
	play(76)
	get_tree().create_timer(.12).timeout.connect(func(): play(83,.55))

func quack():
	play(63,.23,true)

func _process(delta):
	for a in music_nodes:a.volume_db=a.get_meta("base")+linear_to_db(duck)
	if not music: return
	clock-=delta
	if clock>0: return
	clock+=.32
	var bass:=[48,53,57,55,48,53,55,48]
	var tune:=[76,0,72,74,79,0,0,0,81,0,79,0,76,74,72,0,69,0,72,0,76,0,79,81,74,0,0,0,0,0,0,0,
		79,0,76,0,84,0,83,79,81,0,0,0,77,0,76,0,74,0,71,74,79,0,0,0,72,0,0,0,0,0,0,0]
	if beat%8==0: play(bass[beat/8],1.4,false,-22,true)
	if tune[beat]: play(tune[beat],.92,false,-25,true)
	beat=(beat+1)%64