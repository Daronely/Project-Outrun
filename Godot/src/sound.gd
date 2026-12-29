extends Node
var police
var warning
var siren
var starter
var was_running=false
var beep_clock=0.
var motor
var tyres
var wind
var volume=.72
var music_level=.6
var music=AudioStreamPlayer.new()
var scrub=0.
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
		if kind==1:v=low*.76+(.047*sin(t*753+9*sin(t*13))+.025*sin(t*946+6*sin(t*9)))*(.71+.23*sin(t*7)+.06*sin(t*21))
		if kind==2:v=low
		if kind==3:v=.44*sin(t*1060)*minf(1.,i/120.)*clampf((2210-i)/600.,0,1) if i<2210 else 0.
		if kind==5:
			var sec=i/22050.
			var churn=sin(t*8.+t*t*.35)
			var spin=sin(t*227.+t*t*10.+2.*churn)
			var catch=smoothstep(.42,.55,sec)
			v=((.32*spin+.23*low)*(.74+.26*churn)*(1.-catch)+catch*(.43*sin(t*53.+t*t*2)+.18*sin(t*106.)+.22*low)+low*maxf(0,1-sec*34))*(1.-smoothstep(.72,1.,sec))
		if kind==4:v=.36*sin(785*t-194*cos(t))+.094*sin(1570*t-388*cos(t))
		if kind>=6:
			var sec=i/22050.
			var decay=[44.,115.,23.,17.][kind-6]
			var freq=[142.,1130.,83.,61.][kind-6]
			var tail=sec-.046
			v=(.55*low+.4*sin(freq*t))*exp(-decay*sec)
			if kind==6 and tail>0:v+=.45*sin(620*t)*exp(-tail*58.)
			if kind==9:v+=rng.randf_range(-.74,.74)*exp(-sec*28.)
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
var radio=AudioStreamPlayer.new()
var station=-1
var tracks=[preload("res://radio0.ogg"),preload("res://radio1.ogg")]
var effects=[]
var previous_gear=1
var headlights=false

func next_track():
	station=(station+2)%3-1
	radio.stop()
	if station<0:return "RADIO   /   OFF"
	radio.stream=tracks[station]
	radio.volume_db=linear_to_db(maxf(.0001,music_level*.48))
	radio.play()
	return ["NIGHT EXPRESS","SUNLIT BOULEVARD"][station]

func effect(index):
	effects[index].volume_db=linear_to_db(maxf(.0001,volume*.9))
	effects[index].play()

func _ready():
	add_child(radio)
	radio.finished.connect(func():
		if station>=0:
			station=1-station
			radio.stream=tracks[station]
			radio.play())
	for i in range(6,10):
		var s=voice(i)
		s.stop()
		s.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
		effects.append(s)
	music.stream=preload("res://menu.ogg")
	music.volume_db=-80
	add_child(music)
	motor=voice(0)
	tyres=voice(1)
	wind=voice(2)
	warning=voice(3)
	warning.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	warning.stop()
	starter=voice(5)
	starter.stop()
	starter.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	var source=voice(4)
	siren=source.stream
	source.stop()
	source.queue_free()
func mix(car,menu,dt):
	if music.stream==null:return
	radio.stream_paused=menu or get_parent().walker.visible
	radio.volume_db=linear_to_db(maxf(.0001,music_level*.48))
	if car.box.gear!=previous_gear:effect(0)
	if headlights!=car.shell.lit:effect(1)
	previous_gear=car.box.gear
	headlights=car.shell.lit
	blend=move_toward(blend,1. if menu else 0.,dt*4.)
	if menu and music_level>0 and not music.playing and not music.stream_paused:music.play()
	music.volume_db=linear_to_db(maxf(.0001,blend*music_level*.55))
	if blend==0 or music_level==0:
		if music.playing:music.stream_paused=true
	elif music.stream_paused:music.stream_paused=false
	var v=volume*(1.-blend)
	if car.box.running and not was_running:starter.play()
	if not car.box.running:starter.stop()
	was_running=car.box.running
	starter.volume_db=linear_to_db(maxf(.0001,v*.87))
	beep_clock=maxf(0.,beep_clock-dt)
	var high=car.box.running and car.box.rpm>=6750
	var off=not car.box.running and car.gas>.1
	if (high or off) and not menu and beep_clock<=0:
		warning.volume_db=linear_to_db(maxf(.0001,v*.48))
		warning.pitch_scale=1. if high else .52
		warning.play()
		beep_clock=.31 if high else .86
	for unit in police.traffic.fleet:
		if not unit.bar:continue
		if not unit.has("speaker"):
			if not unit.chasing:continue
			unit.speaker=AudioStreamPlayer3D.new()
			unit.node.add_child(unit.speaker)
			unit.speaker.position.y=1.5
			unit.speaker.stream=siren
			unit.speaker.unit_size=18
			unit.speaker.max_distance=270
			unit.speaker.max_db=-3
			unit.speaker.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
			unit.speaker.pitch_scale=.94+.025*(unit.id%7)
		var speaker=unit.speaker
		if unit.chasing and unit.active:
			if not speaker.playing:speaker.play()
			speaker.volume_db=linear_to_db(maxf(.0001,v*.86/sqrt(maxi(1,police.units.size()))))
		else:speaker.stop()
	motor.pitch_scale=lerpf(motor.pitch_scale,maxf(.42,car.box.rpm/1740),1-exp(-27*dt))
	motor.volume_db=linear_to_db(maxf(.0001,v*(.16+.26*car.box.gas))) if car.box.running else -80
	scrub=move_toward(scrub,1. if car.squeal>.14 else 0.,dt*(1.9 if car.squeal>.14 else 7.))
	var target=car.squeal*(1.-.63*scrub)
	skid=lerpf(skid,target,1-exp(-dt*(30 if target>skid else 32)))
	tyres.pitch_scale=.72+.27*skid+.21*smoothstep(10,150,car.kmh)
	tyres.volume_db=linear_to_db(maxf(.0001,v*skid*.42))
	wind.volume_db=linear_to_db(maxf(.0001,v*minf(1,car.kmh/225)*.68))
