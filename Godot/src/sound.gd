extends Node
var motor
var tyres
var wind
var volume=.72
var music_level=.6
var music=AudioStreamPlayer.new()
var engine_on=false
var skid=0.
var blend=0.

func voice(kind):
	var src=AudioStreamPlayer.new()
	var wav=AudioStreamWAV.new()
	var data=PackedByteArray()
	data.resize(44100)
	var rng=RandomNumberGenerator.new()
	rng.seed=46
	var low=0.
	for i in 22050:
		var t=TAU*i/22050.
		low=lerpf(low,rng.randf_range(-1,1),.18 if kind==1 else .043)
		var v=(.48*sin(t*58)+.21*sin(t*116+.23)+.09*sin(t*29)+.075*sin(t*232)+.048*sin(t*348)+.1*low)
		if kind==1:v=low*.91+(.087*sin(t*834+5*sin(t*13))+.054*sin(t*1061+3*sin(t*9)))*(.82+.18*sin(t*7))
		if kind==2:v=low
		data.encode_s16(i*2,clampi(int(v*31000),-32767,32767))
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=22050
	wav.data=data
	src.stream=wav
	src.volume_db=-70
	add_child(src)
	src.play()
	return src
func _ready():
	music.stream=preload("res://menu.ogg")
	music.volume_db=-80
	add_child(music)
	motor=voice(0)
	tyres=voice(1)
	wind=voice(2)
func mix(car,menu,dt):
	if music.stream==null:return
	blend=move_toward(blend,1. if menu else 0.,dt*4.)
	if menu and music_level>0 and not music.playing and not music.stream_paused:music.play()
	music.volume_db=linear_to_db(maxf(.0001,blend*music_level*.55))
	if blend==0 or music_level==0:
		if music.playing:music.stream_paused=true
	elif music.stream_paused:music.stream_paused=false
	var v=volume*(1.-blend)
	motor.pitch_scale=lerpf(motor.pitch_scale,car.box.rpm/1740,1-exp(-27*dt))
	motor.volume_db=linear_to_db(maxf(.0001,v*(.16+.26*car.box.gas))) if engine_on else -80
	skid=lerpf(skid,car.squeal,1-exp(-dt*(19 if car.squeal>skid else 6)))
	tyres.pitch_scale=.72+.27*skid+.21*smoothstep(10,150,car.kmh)
	tyres.volume_db=linear_to_db(maxf(.0001,v*skid*.67))
	wind.volume_db=linear_to_db(maxf(.0001,v*minf(1,car.kmh/225)*.68))
