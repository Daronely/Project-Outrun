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
	press(KEY_F)
	await ticks(3)
	verify(root.walker.visible,"exit via F")
	var body_angle=root.walker.rotation.y
	root.walker.turn(Vector2(250,0))
	await ticks(3)
	verify(is_equal_approx(body_angle,root.walker.rotation.y),"free orbit leaves standing body still")
	root.walker.turn(Vector2(-250,0))
	var spot=root.traffic.crowd.ground_mark(root.walker.position+Vector3.UP*1.6,.1)
	verify(spot!=null and absf(spot.position.y-root.walker.position.y)<.2,"airborne stain projects to road")
	press(KEY_V)
	verify(root.walker.first,"first person walk")
	await ticks(72)
	press(KEY_C)
	await ticks(26)
	verify(root.walker.blend>.9 and root.walker.capsule.shape.height<1.2,"crouch reduces clearance")
	press(KEY_C)
	await ticks(29)
	press(KEY_SPACE)
	await ticks(14)
	verify(root.walker.velocity.y>1.,"jump impulse")
	await ticks(75)
	var from=root.walker.position
	for i in 14:root.walker.walk(.01,Vector2.UP)
	await ticks(10)
	verify(root.walker.position.distance_to(from)>.12,"walking moves capsule")
	press(KEY_F)
	await ticks(135)
	verify(not root.walker.visible,"enter via F")
	verify(root.rig.inside,"keep first person when boarding")
	press(KEY_V)
	car.hand=false
	car.brake=0
	verify(root.keys["Gear up"]==KEY_E and root.keys["Gear down"]==KEY_Q and root.keys.Clutch==KEY_ALT,"manual bindings")
	verify(root.city.network_ok,"connected graph",root.city.nodes.size())
	verify(car.contact==4 and absf(car.position.y-.51)<.04,"stationary suspension",car.position)
	press(KEY_ESCAPE)
	await get_tree().process_frame
	await get_tree().process_frame
	verify(root.page==1 and root.audio.music.playing,"Esc opens menu and starts music")
	press(KEY_ESCAPE)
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
	press(KEY_E)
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
	root.next=root.city.ROUTE.size()
	root.move_gate()
	verify(root.next==-1 and root.traffic.enabled and root.finish_time>0 and not root.gate.visible,"finish restores free drive and keeps result")
	root.menu(3)
	verify(root.entries()[0].begins_with("Character"),"driver editor first in Settings")
	root.choose(0)
	verify(root.page==6,"driver editor opens from Settings")
	root.menu(3)
	root.choose(1)
	root.choose(1)
	root.daylight(500.)
	verify(root.solar_time==.25,"fixed daylight")
	root.cycle=0
	root.menu(0)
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
	for i in [1,2,3,4]:
		traffic.level=i
		traffic.rebuild()
		verify(traffic.fleet.size()==traffic.COUNTS[i] and traffic.fleet.all(func(c):return c.active),"traffic level "+str(i),traffic.fleet.size())
	verify(traffic.designs.size()==40 and traffic.signals.size()>0,"40 meshes and live signals")
	verify(traffic.crowd.people.size()==traffic.WALKERS[4],"walkers follow density")
	var walker=traffic.crowd.first_pose
	var lead=traffic.fleet[0]
	var before=lead.node.position
	await ticks(80)
	verify(lead.node.position.distance_to(before)>2,"moving patrol")
	verify(absf(lead.angle)>.001,"wheels rotate")
	verify(traffic.crowd.catalog.size()==30 and traffic.crowd.STATES.size()==20,"pedestrian catalog")
	var victim=traffic.crowd.people[0]
	var before_falls=traffic.crowd.falls
	var probe=Node3D.new()
	add_child(probe)
	probe.global_position=victim[8]
	traffic.crowd.collide(probe,Vector3.RIGHT*12,.04)
	probe.queue_free()
	verify(traffic.crowd.falls>before_falls,"pedestrian impact triggers ragdoll")
	verify(traffic.crowd.get_children().any(func(g):return g.get_child_count()==19),"ten bodies and nine joints")
	verify(traffic.crowd.first_pose!=walker,"walker animation")
	verify(traffic.fleet.filter(func(c):return c.active and c.node.position.distance_to(car.position)<110).size()>12,"very high local coverage")
	traffic.level=1
	traffic.rebuild()
	lead=traffic.fleet[0]
	for c in traffic.fleet:
		if c.id>0:
			c.active=false
			c.node.collision_layer=0
	lead.node.position=Vector3(1.8,0,20)
	lead.dir=Vector3.FORWARD
	lead.highway=false
	lead.cruise=12.
	lead.junction=Vector3.ZERO
	lead.choice=0
	traffic.elapsed=15
	traffic.plan(lead)
	verify(lead.goal<5,"red signal braking",lead.goal)
	traffic.elapsed=0
	traffic.plan(lead)
	verify(lead.goal>7,"green signal release",lead.goal)
	lead.stopped=5.
	lead.speed=0.
	lead.cool=0.
	var old_pos=lead.node.position
	traffic.unstick(lead)
	traffic.travel(lead,.1)
	verify((lead.node.position-old_pos).dot(lead.dir)<0,"stalled lane reverses into free space")
	lead.reverse_time=0.
	lead.node.position=old_pos
	lead.choice=1
	traffic.plan(lead)
	verify(is_equal_approx(lead.goal,6.7),"turn speed on green",lead.goal)
	lead.choice=0
	lead.node.position=car.position+Vector3.BACK*5-Vector3.UP*.5
	traffic.plan(lead)
	verify(lead.goal<.1,"patrol yields to stopped player")
	car.kmh=117
	traffic._physics_process(.01)
	verify(traffic.alert>0,"patrol detects speeding")
	var cops=traffic.police
	verify(cops.stars==1 and cops.closest<10,"patrol radius")
	for i in 6:
		cops.cooldown=0
		cops.impact()
	verify(cops.stars==5,"wanted cap")
	car.kmh=0
	cops.step(2.)
	verify(cops.airborne.visible,"air support")
	verify(cops.arrest>1 and cops.stars==5,"arrest countdown")
	verify(traffic.fleet.size()>traffic.limit,"dispatch backup")
	cops.step(2.1)
	verify(cops.stars==0 and cops.fines==750,"arrest fine")
	cops.immunity=0
	cops.escalate(1)
	lead.node.position=car.position+Vector3.BACK*16.
	car.kmh=12.
	cops.step(20.)
	car.kmh=130.
	cops.step(.1)
	verify(cops.stars==1 and cops.boost_timer<.2,"slow chase cannot bank speeding time")
	var wall=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(6,5,.3)
	wall.add_child(shape)
	add_child(wall)
	wall.position=car.position+Vector3.BACK*2.
	lead.node.position=car.position+Vector3.BACK*5.
	cops.units=[lead]
	verify(not cops.can_arrest(car),"close patrol blocked by wall cannot arrest")
	wall.queue_free()
	for unit in traffic.fleet:
		if unit.bar:unit.node.position=car.position+Vector3.RIGHT*(270+unit.id)
	cops.step(.01)
	verify(cops.stars==0 and cops.notice=="ESCAPED","leave pursuit radius")
	traffic.level=0
	traffic.rebuild()
	verify(traffic.fleet.is_empty() and traffic.signals.is_empty(),"clear traffic")
	press(KEY_M)
	verify(root.page==5 and get_tree().paused,"M opens map")
	root.hud.pin(root.hud.atlas_pos(Vector3(-780,0,-1031)))
	verify(root.nav.path.size()>4 and root.nav.distance>1100,"snapped street route",root.nav.distance)
	var start=root.nav.path[0]
	root.nav.update(Vector3(244,0,210))
	verify(root.nav.path[0].distance_to(start)>100,"navigation reroute")
	root.nav.update(root.nav.marker)
	verify(root.nav.marker==null,"waypoint arrival")
	press(KEY_M)
	verify(root.page==0 and not get_tree().paused,"map closes")
	var stock=car.arcade
	root.menu(3)
	root.choose(14)
	verify(car.arcade!=stock,"arcade setting")
	root.choose(14)
	verify(car.mode==2,"drift setting")
	root.choose(14)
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
	await advanced()
	await stage(1)
	car.spawn(Vector3(-1500,0,1210),0.)
	await ticks(60)
	car.linear_velocity=Vector3.FORWARD*31
	car.wheel_speed.fill(31./car.R)
	await ticks(48)
	verify(car.position.z>1203.3 and not car.shell.glass.visible,"wall stops car and glass breaks",car.position)
	verify(not car.shell.bumpers[-1].visible and car.shell.panels[0].mesh!=car.shell.original[0],"detached front bumper and localized dent")
	await stage(0)
	verify(car.shell.glass.visible and car.shell.bumpers[-1].visible,"recover restores body")
	var found=false
	for key in root.city.active_props:
		for n in root.city.active_props[key]:
			if n.mass!=90 or n.position.distance_to(car.position)>90:continue
			var target=n.position*Vector3(1,0,1)
			car.spawn(target+Vector3.BACK*5,0.)
			await ticks(40)
			car.linear_velocity=Vector3.FORWARD*18
			car.wheel_speed.fill(18./car.R)
			await ticks(40)
			verify(not n.freeze,"pole breaks away",target)
			verify(n.collision_mask&2 and n in root.city.loose,"fallen lamp can be struck again")
			found=true
			break
		if found:break
	verify(found,"nearby breakable props")
	await stage(14)
	verify(car.contact==4,"dock parking spawn")
	await stage(15)
	verify(car.contact==4,"viaduct spawn")
	await stage(0)
	car.shell.dent(Vector3(.7,0,-2.14),9.)
	verify(car.shell.bumpers[-1].visible and car.shell.bumpers[-1].rotation.z<-.1,"bumper hanging on one side")
	car.shell.repair()
	for i in 10:
		car.choose_vehicle(i)
		await ticks(4)
		verify(car.shell.glass.visible and car.profile==car.FLEET[i] and car.mass==car.profile[1] and car.shell.cabin.mirrors.size()==3,"car and mirror rig "+str(i))
	car.choose_vehicle(0)
	root.solar_time=.77
	root.lighting_clock=1.
	root.daylight(.1)
	verify(root.was_dark and car.shell.lit and root.city.lamp_pool.size()>0,"night illumination")
	car.choose_vehicle(0)
	verify(car.shell.lit,"night headlights survive vehicle change")
	root.solar_time=.38
	root.lighting_clock=1.
	root.daylight(.1)
	var cockpit=car.shell.cabin
	cockpit.update(car,.01)
	car.box.gear=2 if car.box.gear!=2 else 1
	cockpit.update(car,.2)
	verify(cockpit.hands[1].position.x>-.11,"right hand reaches gear lever")
	cockpit.update(car,.52)
	verify(cockpit.hands[1].position.x<-.16,"right hand returns to wheel")
	car.linear_velocity=Vector3.FORWARD*13.
	press(KEY_F)
	verify(root.walker.visible and root.walker.roll>1,"moving exit starts tumble")
	verify(is_instance_valid(root.walker.trunk) and root.walker.trunk.get_parent().get_child_count()==19,"player articulated impact")
	await ticks(240)
	verify(root.walker.roll<=0 and root.walker.is_on_floor(),"tumble recovery")
	root.recover()

	await street_tests()
	await update28()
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

func advanced():
	var traffic=root.traffic
	car.box.manual=false
	traffic.level=2
	await stage(9)
	verify(traffic.on_belt and traffic.fleet[0].highway,"beltway spawn")
	var c=traffic.fleet[0]
	var pos=c.node.position
	await ticks(55)
	verify(c.node.position.distance_to(pos)>2,"highway flow")
	traffic.level=1
	await stage(0)
	c=traffic.fleet[1]
	c.dir=Vector3.FORWARD
	# Exercise the curve in an empty junction, independent of the live queue.
	for other in traffic.fleet:
		if other.id!=c.id:other.node.position=Vector3(220,0,220+other.id*2)
	c.turn=null
	c.speed=6.
	c.offset=1.8
	c.lane=1.8
	c.node.position=Vector3(1.8,0,12)
	c.junction=Vector3.ZERO
	c.choice=1
	traffic.elapsed=1.
	traffic.plan(c)
	for i in 500:
		traffic.travel(c,.01)
		if c.turn==null:break
	verify(c.dir.x>.95 and c.turn==null,"curved intersection turn",c.dir)
	c.turn=null
	c.cool=0.
	c.node.position=Vector3(1.8,0,57)
	c.dir=Vector3.FORWARD
	c.lane=1.8
	c.offset=1.8
	for other in traffic.fleet:
		if other.id!=c.id:
			other.node.position=Vector3(220,0,220+other.id*2)
			other.node.collision_layer=0
	var emergency=traffic.fleet[0]
	emergency.node.position=c.node.position+Vector3.BACK*14
	emergency.chasing=true
	traffic.plan(c)
	verify(c.lane>5 and c.goal<c.cruise*.6,"yield to approaching patrol")
	emergency.chasing=false
	emergency.node.position=Vector3(250,0,240)
	c.cool=0.
	c.lane=1.8
	traffic.change_lane(c,true)
	verify(c.lane>5,"safe lane change")
	c.turn=null
	c.dir=Vector3.FORWARD
	c.node.position=Vector3(3.05,0,60)
	c.lane=1.8
	c.offset=1.8
	c.speed=0.
	c.goal=0.
	c.cruise=0.
	c.cool=4.
	car.gas=0
	car.brake=0
	car.steer=0
	car.linear_velocity=Vector3.FORWARD*22.
	car.wheel_speed.fill(22./car.R)
	await ticks(66)
	verify(c.wreck>0 and c.node.linear_velocity.length()>2 and car.speed<19,"two-body collision",[c.node.linear_velocity.length(),car.speed])
	traffic.level=1
	await stage(0)
	var unit=traffic.fleet[0]
	unit.node.position=Vector3(1.8,0,121)
	unit.dir=Vector3.FORWARD
	traffic.police.immunity=0
	traffic.police.escalate(1)
	await ticks(90)
	verify(unit.chasing and unit.node.position.z<113 and unit.has("speaker") and unit.speaker.get_parent()==unit.node and unit.speaker.playing,"chase closes with audible siren",unit.node.position)
	traffic.level=0
	await stage(1)
	car.linear_velocity=Vector3.RIGHT*49
	car.wheel_speed.fill(49./car.R)
	car.box.gear=5
	var worst=1.
	for i in 190:
		car.steer=minf(1.,i*.031)
		worst=minf(worst,car.basis.y.y)
		await ticks(1)
	verify(worst<.05,"high speed snap rollover",worst)
	await stage(0)
	car.box.rpm=6910
	root.audio.beep_clock=0.
	root.audio.mix(car,false,.01)
	verify(root.audio.beep_clock>0,"rev chime")
	car.box.ignition(false)
	car.gas=1
	root.audio.beep_clock=0.
	root.audio.mix(car,false,.01)
	verify(root.audio.beep_clock>.5,"engine-off chime")
func street_tests():
	var traffic=root.traffic
	var w=root.walker
	press(KEY_R)
	verify(root.audio.station==0 and root.audio.radio.playing and root.keys.Recover==KEY_B,"radio and recovery bindings")
	press(KEY_R)
	verify(root.audio.station==1 and root.audio.radio.stream.get_length()>59,"second track")
	press(KEY_R)
	verify(root.audio.station==-1 and not root.audio.radio.playing,"radio off")
	traffic.level=2
	traffic.enabled=true
	traffic.rebuild()
	traffic.set_physics_process(false)
	for c in traffic.fleet:
		c.node.collision_layer=0
		c.active=false
	var start=car.position
	var c=traffic.fleet[30]
	var anchor=Vector3(start.x-5,0,start.z)
	c.dir=Vector3.FORWARD
	traffic.activate(c,anchor,0.)
	press(KEY_F)
	await ticks(86)
	var obstacle=traffic.fleet[1]
	obstacle.dir=Vector3.FORWARD
	traffic.activate(obstacle,w.position+Vector3.BACK*7.,10.)
	c.reserved=true
	for step in 105:
		for other in traffic.fleet:
			if other.id!=1 and other.id!=30:other.active=false
		traffic._physics_process(.01)
	verify(obstacle.speed<.1 and obstacle.node.position.distance_to(w.position)>2.,"traffic stops before walker")
	obstacle.active=false
	c.reserved=false
	obstacle.node.collision_layer=0
	c.speed=0.
	c.node.position=anchor
	w.position=anchor+Vector3.RIGHT*1.72+Vector3.UP*.04
	await ticks(12)
	press(KEY_F)
	await ticks(12)
	verify(w.visible and w.approach!=null and not w.boarding,"walk to bike before mounting")
	await ticks(130)
	verify(car.bike and not w.visible and car.shell.rims.size()==2,"mount traffic motorcycle",car.position)
	car.shell.cockpit(true)
	verify(car.shell.instrument.visible and car.shell.parked.visible and not car.shell.bike_body.visible,"bike cockpit has one rider view")
	car.shell.cockpit(false)
	car.box.running=true
	car.hand=false
	car.brake=0
	car.gas=1
	await ticks(175)
	verify(car.kmh>10 and car.contact>=2 and car.basis.y.y>.6,"motorcycle accelerates",car.kmh)
	car.choose_vehicle(0)
	car.spawn(start-Vector3.UP*.51,0)
	await ticks(80)
	press(KEY_F)
	await ticks(85)
	var npc=traffic.crowd
	var old=npc.falls
	npc.people[0][8]=w.position+Vector3.FORWARD
	root.rig.global_basis=Basis.IDENTITY
	w.attack(root.rig)
	verify(npc.falls==old+1,"close punch")
	w.strike=0
	w.armed=true
	npc.people[1][8]=w.position+Vector3.FORWARD*9
	w.attack(root.rig)
	verify(npc.falls==old+2,"pistol hit")
	w.armed=false
	c=traffic.fleet[2]
	c.dir=Vector3.FORWARD
	traffic.activate(c,anchor,0.)
	w.position=anchor+Vector3.RIGHT*2.35+Vector3.UP*.04
	await ticks(14)
	press(KEY_F)
	await ticks(153)
	verify(car.borrowed==2 and not w.visible and not c.active,"enter stopped fastback")
	verify(not car.shell.bumpers[1].visible and not car.shell.bumpers[-1].visible,"borrowed body excludes stock bumpers")
	verify(is_equal_approx(car.get_child(0).shape.size.z,traffic.models.SPECS[2][3]) and car.shell.panels[0].mesh.get_aabb().size.z>4.65,"retain original fastback dimensions")
	for model in 40:
		car.choose_vehicle(0,model)
		car.shell.sync(car)
		car.shell.cockpit(true)
		car.shell.cockpit(false)
		await ticks(1)
	verify(car.borrowed==39,"cycle all 40 street shells")
	verify(car.position.y>0,"solid ground after vehicle swaps")
	car.choose_vehicle(0)
	traffic.set_physics_process(true)
	traffic.level=0
	root.recover()

func update28():
	var t=root.traffic
	var w=root.walker
	t.level=0
	root.menu(6)
	var face=w.look[0]
	root.choose(0)
	verify(w.look[0]!=face,"custom face cycles")
	root.choose(6)
	root.menu(0)
	for i in [0,1]:
		var y=i*4.
		var sign=1 if i==0 else -1
		var point=Vector3(-1570-sign*56,y,234+sign*21)
		car.choose_vehicle(0)
		car.spawn(point,-sign*PI*.5)
		car.box.manual=false
		car.box.running=true
		car.hand=false
		car.gas=0
		await ticks(55)
		car.linear_velocity=Vector3.RIGHT*sign*12.
		for frame in 1100:
			car.gas=.25 if car.kmh<38 else 0.
			await get_tree().physics_frame
			if (car.position.x+1570)*sign>39:break
		verify((car.position.x+1570)*sign>37 and absf(car.position.y-y-4.51)<.22,"drive dock ramp "+str(i+1),car.position)
	car.gas=0
	await stage(0)
	for id in range(30,40):
		car.choose_vehicle(0,id)
		car.spawn(Vector3(3,0,74),0)
		car.box.running=true
		car.box.manual=false
		car.gas=.72
		await ticks(152)
		car.steer=.64
		await ticks(64)
		verify(car.contact==2 and car.basis.y.y>.70 and absf(car.moto.lean)>.17 and car.kmh>12,"two wheel turn "+str(id),[car.kmh,car.basis.y.y])
		car.steer=0
	car.choose_vehicle(0)
	await stage(0)
	t.level=2
	t.enabled=true
	t.rebuild()
	t.set_physics_process(false)
	for c in t.fleet:
		c.active=false
		c.node.collision_layer=0
	var at=Vector3(0,0,63)
	var bike=t.fleet[30]
	bike.dir=Vector3.FORWARD
	t.activate(bike,at,0.)
	t.bullet({"collider":bike.node,"position":at+Vector3.UP*1.35},Vector3.LEFT)
	verify(bike.empty and bike.active and bike.speed==0 and bike.node.get_child(0).mesh!=t.designs[30],"rider ejected and bike retained")
	var sedan=t.fleet[2]
	sedan.dir=Vector3.FORWARD
	t.activate(sedan,at+Vector3.RIGHT*7.,0.)
	t.bullet({"collider":sedan.node,"position":sedan.node.position+Vector3.UP*1.15},Vector3.LEFT)
	verify(sedan.broken and not sedan.node.get_node('Window').visible,"traffic glazing shatters")
	var seat=sedan.node.get_node('Driver')
	t.bullet({"collider":sedan.node,"position":seat.global_position+Vector3.RIGHT*.88},Vector3.LEFT)
	verify(sedan.empty and not seat.visible,"driver hit stops vehicle after glass breaks")
	t.activate(bike,at,8.)
	t.impact(bike)
	verify(bike.empty and bike.wreck>0,"traffic bike impact ejects rider")
	press(KEY_F)
	await ticks(85)
	w.position=Vector3(-4,.02,55)
	var patrol=t.fleet[0]
	patrol.dir=Vector3.BACK
	t.activate(patrol,w.position+Vector3.FORWARD*12.,0.)
	t.police.immunity=0
	verify(w.nearest_ride()==null or w.nearest_ride()!=patrol,"patrol outside interaction range")
	var saved=w.position
	w.position=patrol.node.position+Vector3.RIGHT*2.
	verify(w.nearest_ride()==patrol,"patrol selectable")
	w.position=saved
	t.police.gunshot(w.position)
	t.police.step(.1)
	verify(t.police.stars==2 and t.police.last_seen.distance_to(w.position)<.2 and t.police.officer.visible,"patrol targets walker after gunfire")
	press(KEY_B)
	verify(w.visible and t.police.stars==2,"recovery cannot clear pursuit")
	for i in 18:t.police.step(.1)
	verify(w.stunned>0 and not w.armed,"officer disables armed suspect")
	var cop=t.police.officer
	verify(t.police.hit_officer(cop.position+Vector3.UP+Vector3.BACK*3.,Vector3.FORWARD,4.) and not cop.visible,"officer hit and reinforcement delay")
	t.crowd.alarm(t.crowd.people[0][8],15)
	verify(t.crowd.frightened>0,"civilian danger response")
	t.crowd.fall(0,Vector3.RIGHT*6,Vector3.ZERO,1)
	verify(t.crowd.last_bone==1,"localized head impulse")
	var medic=t.fleet[20]
	medic.dir=Vector3.FORWARD
	t.activate(medic,at+Vector3.BACK*29.,10.)
	t.impact(sedan)
	verify(t.responder!=null and t.emergency_time>0,"dispatch ambulance")
	root.weather=1
	root.lighting_clock=1.
	root.daylight(.01)
	verify(root.city.asphalt.roughness<.4,"wet asphalt")
	root.weather=2
	root.lighting_clock=1.
	root.daylight(.01)
	verify(root.rig.environment.fog_density>.008,"fog")
	root.weather=0
	t.set_physics_process(true)
	t.police.immunity=0.
	t.police.escalate(2)
	var wanted=t.police.stars
	root.recover()
	verify(t.police.stars==wanted and wanted>0,"automatic recovery preserves pursuit")
	t.police.reset()
	t.level=0
	root.recover()
