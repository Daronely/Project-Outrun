extends Node
# Deterministic integration exercises, explicitly enabled by -- test or -- smoke.
var root
var car
var failures=0
var log_file
func verify(ok,label,value=""):
	var row=("PASS " if ok else "FAIL ")+label+"  "+str(value)
	print(row)
	log_file.store_line(row)
	log_file.flush()
	if not ok:failures+=1

func ticks(n):
	for i in n:await get_tree().physics_frame

func stage(n):
	car.hand=false
	root.travel(n)
	await ticks(100)

func _ready():
	root=get_parent()
	car=root.car
	log_file=FileAccess.open("user://test.txt",FileAccess.WRITE)
	call_deferred("run")

func press(code):
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	root.handle_input(event)

func run():
	await stage(0)
	verify(root.city.network_ok,"connected graph",root.city.nodes.size())
	verify(car.contact==4 and absf(car.position.y-.51)<.04,"stationary suspension",car.position)
	press(KEY_M)
	await get_tree().process_frame
	await get_tree().process_frame
	verify(root.page==1 and root.audio.music.playing,"M opens menu and starts music")
	press(KEY_M)
	verify(root.page==0 and not root.audio.engine_on,"resume with motor audio off")
	press(KEY_I)
	verify(root.audio.engine_on,"optional motor audio")
	press(KEY_I)
	press(KEY_L)
	verify(car.shell.lit and car.shell.lamps[0].visible and car.shell.lens.emission_enabled,"headlights")
	press(KEY_L)
	press(KEY_G)
	verify(car.box.manual,"G selects manual")
	car.box.gear=5
	press(KEY_G)
	await ticks(25)
	verify(not car.box.manual and car.box.gear==1,"automatic selects first at rest")
	var heading=root.rig.yaw
	car.steer=1.
	root.rig.follow(.016,false)
	verify(absf(root.rig.yaw-heading)<.001 and absf(root.rig.basis.z.x)<.01,"steering alone does not swing camera")
	car.steer=0.
	car.gas=1
	await ticks(250)
	verify(car.kmh>35 and car.position.z<65,"acceleration in city",car.kmh)
	root.rig.inside=true
	root.rig.reset()
	await ticks(4)
	verify(root.rig.position.distance_to(car.position)<1.9,"cockpit")
	verify(car.shell.roof[0].visible and car.shell.roof[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,"cockpit keeps exterior shadows")
	root.rig.inside=false
	root.rig.reset()
	root.start_race()
	car.gas=1
	await ticks(500)
	verify(root.next==1 and root.timer>0,"timing gate",root.timer)
	if "smoke" in root.args:
		finish()
		return
	await stage(1)
	car.gas=1
	var count=0
	while car.kmh<100 and count<1200:
		count+=1
		await ticks(1)
	verify(count>=550 and count<=650,"0 to 100 km/h seconds",count*.01)
	var x=car.position.x
	car.gas=0
	car.brake=1
	count=0
	while car.kmh>1 and count<700:
		count+=1
		await ticks(1)
	verify(car.kmh<=1 and car.position.x-x<55,"emergency braking metres",car.position.x-x)
	await ticks(210)
	verify(car.speed< -2 and car.box.gear==-1,"reverse",car.speed)
	await stage(2)
	car.gas=.58
	for i in 860:
		car.steer=sin(i*.047)*.32
		await ticks(1)
	verify(car.basis.y.y>.86 and car.position.x> -1470,"steering reversals",car.position)
	await stage(3)
	car.gas=.7
	await ticks(335)
	car.steer=.72
	car.hand=true
	await ticks(62)
	verify(absf(car.angular_velocity.y)>.25,"handbrake turn",car.angular_velocity.y)
	verify(car.wheel_speed[2]==0 and car.wheel_speed[3]==0,"rear lock")
	car.hand=false
	car.steer=0
	car.gas=.18
	await ticks(430)
	verify(car.basis.y.y>.88 and car.contact==4,"regained road contact")
	for stage_id in [4,5,6,7,9]:
		await stage(stage_id)
		var peak=0.
		var air=0
		var wet=false
		var peak_kmh=0.
		car.gas=1
		for i in (1410 if stage_id==7 else (2350 if stage_id==9 else 900)):
			peak=maxf(car.position.y,peak)
			peak_kmh=maxf(peak_kmh,car.kmh)
			if car.contact==0:air+=1
			if true in car.ice:wet=true
			await ticks(1)
		match stage_id:
			4:verify(peak>.53 and car.basis.y.y>.8,"uneven lane body height",peak)
			5:verify(air>10 and car.contact>=2 and car.basis.y.y>.8,"jump and landing, seconds in air",air*.01)
			6:verify(wet,"reduced grip")
			7:verify(peak>21,"hill crest",peak)
			9:verify(peak_kmh>190 and car.contact==4,"expressway km/h",peak_kmh)
	await stage(0)
	car.box.manual=true
	car.box.select(2,0)
	verify(car.box.gear==2,"manual upshift")
	car.box.manual=false
	car.gas=1
	await ticks(2210)
	verify(car.position.z< -600 and car.contact==4,"continuous city crossing",car.position)
	root.recover()
	await ticks(100)
	verify(car.kmh<1 and car.contact==4,"recovery")
	root.stats=true
	root.debug=true
	await ticks(2)
	for n in [1,2,3,4,0]:
		root.menu(n)
		await get_tree().process_frame
	finish()

func finish():
	print("Failures: ",failures)
	log_file.store_line("Failures: "+str(failures))
	log_file.close()
	root.quit_clean(1 if failures else 0)
