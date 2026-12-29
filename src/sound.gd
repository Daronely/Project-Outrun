extends Node
var motor
var tyres
var wind
var volume=.72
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
		if kind==1:v=low*.78+.11*sin(t*865+7*sin(t*17))+.06*sin(t*972)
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
	motor=voice(0)
	tyres=voice(1)
	wind=voice(2)
func mix(car,muted,dt):
	var v=0 if muted else volume
	motor.pitch_scale=lerpf(motor.pitch_scale,car.box.rpm/1740,1-exp(-27*dt))
	motor.volume_db=linear_to_db(maxf(.0001,v*(.16+.26*car.box.gas)))
	tyres.pitch_scale=.91+.18*car.squeal
	tyres.volume_db=linear_to_db(maxf(.0001,v*car.squeal*.54))
	wind.volume_db=linear_to_db(maxf(.0001,v*minf(1,car.kmh/225)*.68))
