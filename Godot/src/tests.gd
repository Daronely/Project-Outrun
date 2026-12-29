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
	verify(root.page==0 and not car.box.running,"resume with motor audio off")
	car.gas=1
	await ticks(100)
	verify(car.kmh<.1 and car.box.rpm==0 and car.box.torque==0,"ignition blocks drive")
	car.gas=0
	press(KEY_I)
	await ticks(30)
	verify(car.box.running and car.box.rpm==850 and root.audio.motor.volume_db>-40,"idle with audio")
	press(KEY_I)
	verify(not car.box.running and car.box.rpm==0,"ignition shuts down")
	press(KEY_I)
	press(KEY_V)
	verify(root.rig.inside and root.keys["Look back"]==KEY_C,"V cockpit and C rear")
	press(KEY_V)
	press(KEY_L)
	verify(car.shell.lit and car.shell.lamps[0].visible and car.shell.lens.emission_enabled,"headlights")
	press(KEY_L)
	press(KEY_G)
	verify(car.box.manual,"G selects manual")
	press(KEY_SHIFT)
	verify(car.box.gear==0,"clutch required")
	car.box.select(1,0,true)
	await ticks(80)
	verify(not car.box.running and car.box.gear==1,"manual stalls in gear")
	car.box.ignition(false)
	verify(not car.box.running,"manual starter interlock")
	car.box.ignition(true)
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
	car.box.select(2,0,true)
	verify(car.box.gear==2,"manual upshift")
	car.box.manual=false
	car.gas=1
	await ticks(2210)
	verify(car.position.z< -600 and car.contact==4,"continuous city crossing",car.position)
	root.recover()
	await ticks(100)
	verify(car.kmh<1 and car.contact==4,"recovery")
	car.global_transform=Transform3D(Basis(Vector3.BACK,PI),Vector3(3,1.05,74))
	car.linear_velocity=Vector3.ZERO
	car.angular_velocity=Vector3.ZERO
	await ticks(100)
	car.steer=1
	await ticks(145)
	car.steer=0
	await ticks(170)
	verify(car.basis.y.y>.84,"held D rights overturned car",car.basis.y.y)
	root.recover()
	await ticks(100)
	car.steer=1
	await ticks(90)
	verify(car.righting==0 and car.basis.y.y>.9,"upright car cannot self-roll")
	car.steer=0
	var traffic=root.traffic
	traffic.enabled=true
	for i in [1,2,3]:
		traffic.level=i
		traffic.rebuild()
		verify(traffic.fleet.size()==20*i and traffic.fleet.all(func(c):return c.active),"traffic level "+str(i),traffic.fleet.size())
	verify(traffic.designs.size()==20 and traffic.signals.size()>0,"20 meshes and live signals")
	var lead=traffic.fleet[0]
	var before=lead.node.position
	await ticks(80)
	verify(lead.node.position.distance_to(before)>2,"moving patrol")
	lead.node.position=Vector3(1.8,0,20)
	lead.dir=Vector3.FORWARD
	traffic.elapsed=15
	traffic.plan(lead)
	verify(lead.goal<5,"red signal braking",lead.goal)
	traffic.elapsed=0
	traffic.plan(lead)
	verify(lead.goal>7,"green signal release",lead.goal)
	lead.node.position=car.position+Vector3.BACK*5-Vector3.UP*.5
	traffic.plan(lead)
	verify(lead.goal<.1,"patrol yields to stopped player")
	car.kmh=117
	traffic._physics_process(.01)
	verify(traffic.alert>0,"patrol detects speeding")
	traffic.level=0
	traffic.rebuild()
	verify(traffic.fleet.is_empty() and traffic.signals.is_empty(),"clear traffic")
	var stock=car.arcade
	root.menu(3)
	root.choose(12)
	verify(car.arcade!=stock,"arcade setting")
	root.choose(12)
	root.menu(0)
	car.box.manual=true
	car.box.gear=0
	car.pedal=true
	car.box.select(1,0,true)
	car.gas=.42
	await ticks(30)
	verify(car.kmh<.5 and car.box.rpm>1100,"clutch disconnects drivetrain")
	car.pedal=false
	await ticks(120)
	verify(car.kmh>4 and car.box.gear==1,"manual launch without automatic shift",car.kmh)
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
