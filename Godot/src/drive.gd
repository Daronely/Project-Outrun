extends Node3D
const BIND={"Throttle":KEY_W,"Brake":KEY_S,"Left":KEY_A,"Right":KEY_D,"Handbrake":KEY_SPACE,"Gear up":KEY_E,"Gear down":KEY_Q,"Clutch":KEY_ALT,"Transmission":KEY_G,"Lights":KEY_L,"Ignition":KEY_I,"View":KEY_V,"Look back":KEY_C,"Recover":KEY_B,"Radio":KEY_R,"Traction":KEY_T,"Telemetry":KEY_F1,"Physics":KEY_F2,"Travel":KEY_F3,"Circuit":KEY_ENTER,"Map":KEY_M,"Interact":KEY_F,"Pause":KEY_ESCAPE}
const PAD={"Ignition":JOY_BUTTON_BACK,"Lights":JOY_BUTTON_DPAD_LEFT,"Handbrake":JOY_BUTTON_A,"Gear up":JOY_BUTTON_RIGHT_SHOULDER,"Gear down":JOY_BUTTON_LEFT_SHOULDER,"Clutch":JOY_BUTTON_X,"Transmission":JOY_BUTTON_DPAD_UP,"View":JOY_BUTTON_Y,"Look back":JOY_BUTTON_RIGHT_STICK,"Recover":JOY_BUTTON_B,"Traction":JOY_BUTTON_DPAD_DOWN,"Travel":JOY_BUTTON_DPAD_RIGHT,"Circuit":JOY_BUTTON_LEFT_STICK,"Pause":JOY_BUTTON_START}
var nav=preload("res://src/navigation.gd").new()
var traffic=preload("res://src/traffic.gd").new()
var city=preload("res://src/city.gd").new()
var car=preload("res://src/car.gd").new()
var rig=preload("res://src/camera.gd").new()
var audio=preload("res://src/sound.gd").new()
var hud=preload("res://src/hud.gd").new()
var tracks=preload("res://src/trails.gd").new()
var light=DirectionalLight3D.new()
var cfg=ConfigFile.new()
var walker=preload("res://src/walk.gd").new()
var keys=BIND.duplicate()
var safe
var safe_yaw=0.
var next=-1
var finish_time=0.
var cycle=0
const CYCLES=["90 min","180 min","Fixed day","Fixed night","20 min"]
var timer=0.
var record=0.
var gate=Node3D.new()
var stats=false
var debug=false
var page=0
var binding=""
var selected=0
var tip=""
var fade=0.
var sim=false
var args=OS.get_cmdline_user_args()
var frame=0
var old_launcher=false
var weather=0
var signal_mode=0
var designer_start=false

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit=false
	car.process_mode=Node.PROCESS_MODE_PAUSABLE
	Engine.max_fps=144
	get_viewport().use_occlusion_culling=DisplayServer.get_name()!="headless"
	sim="test" in args or "smoke" in args or "lap" in args
	if not sim:cfg.load("user://meridian.cfg")
	designer_start=not sim and args.has("self-update") and not cfg.has_section_key("character","done")
	for i in walker.look.size():
		walker.look[i]=clampi(cfg.get_value("character",walker.OPTIONS[i],walker.look[i]),0,walker.SIZES[i]-1)
	cycle=clampi(cfg.get_value("config","cycle",0),0,4)
	weather=clampi(cfg.get_value("config","weather",0),0,2)
	if cfg.has_section_key("keys","Motor audio"):
		cfg.set_value("keys","Ignition",cfg.get_value("keys","Motor audio"))
		cfg.erase_section_key("keys","Motor audio")
	for k in keys:keys[k]=cfg.get_value("keys",k,keys[k])
	if cfg.get_value("config","layout",0)<4:
		for pair in [["Pause",KEY_M],["Map",KEY_N],["Gear up",KEY_SHIFT],["Gear down",KEY_CTRL]]:
			if keys[pair[0]]==pair[1] and BIND[pair[0]] not in keys.values():keys[pair[0]]=BIND[pair[0]]
		for action in ["Interact","Gear up","Gear down","Map"]:
			if keys.values().count(keys[action])>1 and not cfg.has_section_key("keys",action):
				for candidate in range(KEY_A,KEY_Z+1):
					if candidate not in keys.values():
						keys[action]=candidate
						break
	if keys.values().count(keys.Map)>1:
		for keycode in range(KEY_A,KEY_Z+1):
			if keycode not in keys.values():
				keys.Map=keycode
				break
	if not cfg.has_section_key("config","layout"):
		if keys.Transmission==KEY_M and keys.Pause==KEY_ESCAPE and KEY_G not in keys.values():
			keys.Pause=KEY_M
			keys.Transmission=KEY_G
		for action in ["Lights","Ignition"]:
			var used=keys.values()
			used.erase(keys[action])
			var fallback=KEY_A
			while keys[action] in used:
				keys[action]=fallback
				fallback+=1
		cfg.set_value("config","layout",2)
	if cfg.get_value("config","layout",0)<3:
		if keys.View==KEY_C and keys["Look back"]==KEY_B and KEY_V not in keys.values():
			keys.View=KEY_V
			keys["Look back"]=KEY_C
		cfg.set_value("config","layout",3)
	if cfg.get_value("config","layout",0)<5:
		if keys.Recover==KEY_R and KEY_B not in keys.values():keys.Recover=KEY_B
		if keys.values().count(keys.Radio)>1:
			for free in range(KEY_A,KEY_Z+1):
				if free not in keys.values():
					keys.Radio=free
					break
	cfg.set_value("config","layout",5)
	old_launcher=not OS.has_feature("editor") and not sim and "self-update" not in args
	traffic.level=0 if sim else clampi(cfg.get_value("config","traffic",2),0,4)
	car.mode=clampi(cfg.get_value("config","mode",1 if cfg.get_value("config","arcade",false) else 0),0,2)
	traffic.police.fines=cfg.get_value("config","fines",0)
	car.box.manual=cfg.get_value("config","manual",false)
	record=cfg.get_value("race","best",0.)
	car.tcs=cfg.get_value("assist","tcs",true)
	car.abs_on=cfg.get_value("assist","abs",true)
	car.counter=cfg.get_value("assist","counter",false)
	car.steering_assist=cfg.get_value("assist","steer",true)
	car.box.auto_clutch=cfg.get_value("assist","clutch_v3",false)
	audio.music_level=cfg.get_value("config","music",.6)
	if designer_start:menu(6)
	if "lap" in args:car.box.ignition(false)
	rig.response=clampi(cfg.get_value("config","response",1),0,2)
	for arg in args:
		if arg in ["follow=0","follow=1","follow=2"]:rig.response=int(arg.right(1))
		if arg=="view=cabin":rig.inside=true
	audio.volume=cfg.get_value("config","volume",.72)
	rig.cockpit_fov=cfg.get_value("config","fov",74.)
	city.quality=cfg.get_value("config","quality",1)
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("528ab6")
	sky.sky_horizon_color=Color("f4ece2")
	sky.ground_horizon_color=Color("f4ece2")
	sky.ground_bottom_color=Color("949da9")
	sky.sky_curve=.24
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c2d4eb")
	env.ambient_light_energy=.53
	env.fog_enabled=true
	env.fog_light_color=Color("d4ddea")
	env.fog_density=.00215
	env.fog_sky_affect=.26
	rig.environment=env
	light.rotation_degrees=Vector3(-48,-34,0)
	light.light_color=Color("fff0d6")
	light.light_energy=.65
	light.directional_shadow_max_distance=136
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	light.directional_shadow_blend_splits=true
	light.directional_shadow_split_1=.115
	light.directional_shadow_split_2=.29
	light.directional_shadow_split_3=.58
	light.directional_shadow_pancake_size=120
	light.shadow_bias=.035
	light.shadow_normal_bias=.85
	add_child(light)
	add_child(city)
	nav.setup(city)
	add_child(car)
	if not sim and cfg.get_value("config","vehicle",0):car.choose_vehicle(clampi(cfg.get_value("config","vehicle",0),0,9))
	traffic.process_mode=Node.PROCESS_MODE_PAUSABLE
	traffic.player=car
	traffic.city=city
	add_child(traffic)
	add_child(walker)
	add_child(preload("res://src/lights.gd").new())
	add_child(tracks)
	rig.car=car
	add_child(rig)
	audio.police=traffic.police
	add_child(audio)
	var layer=CanvasLayer.new()
	add_child(layer)
	hud.game=self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(gate)
	for s in [-1,0,1]:
		var bar=MeshInstance3D.new()
		bar.mesh=BoxMesh.new()
		bar.mesh.size=Vector3(.32,5.8,.32) if s else Vector3(17.92,.43,.38)
		bar.position=Vector3(s*8.8,2.9 if s else 5.8,0)
		bar.material_override=StandardMaterial3D.new()
		bar.material_override.albedo_color=Color("59ffe1")
		bar.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		gate.add_child(bar)
	quality()
	travel(0)
	tip="I   Ignition      G   Gearbox      V   View      M   Map      F   Walk      R   Radio      B   Recover      Esc   Menu"
	fade=7.
	if OS.has_feature("editor") and "foot" in args:walker.exit_car(car)
	if "cockpit" in args:rig.inside=true
	if "studio" in args:
		car.box.ignition(false)
		fade=0.
	if "night" in args:solar_time=.77
	if "race" in args:start_race()
	if "pause" in args:menu(1)
	if OS.has_feature("editor") and "settings" in args:menu(3)
	if OS.has_feature("editor") and "atlas" in args:
		nav.set_pin(Vector3(-744,0,-1035),car.position)
		menu(5)
	if OS.has_feature("editor") and "pursuit" in args:
		car.box.ignition(false)
		traffic.police.escalate(3)
		fade=0.
	if designer_start:menu(6)
	if "lap" in args:
		add_child(preload("res://src/lap.gd").new())
	if "test" in args or "smoke" in args:
		add_child(preload("res://src/tests.gd").new())

func quality():
	light.shadow_enabled=city.quality>0
	get_viewport().msaa_3d=Viewport.MSAA_2X if city.quality else Viewport.MSAA_DISABLED
	city.stream(car.position,true)

func save():
	cfg.set_value("config","cycle",cycle)
	cfg.set_value("config","weather",weather)
	for i in walker.look.size():cfg.set_value("character",walker.OPTIONS[i],walker.look[i])
	for k in keys: cfg.set_value("keys",k,keys[k])
	cfg.set_value("config","traffic",traffic.level)
	cfg.set_value("config","mode",car.mode)
	cfg.set_value("config","fines",traffic.police.fines)
	cfg.set_value("config","manual",car.box.manual)
	cfg.set_value("config","music",audio.music_level)
	if car.borrowed<0:cfg.set_value("config","vehicle",car.variant)
	cfg.set_value("config","response",rig.response)
	cfg.set_value("race","best",record)
	cfg.set_value("config","volume",audio.volume)
	cfg.set_value("config","quality",city.quality)
	cfg.set_value("config","fov",rig.cockpit_fov)
	var assists={"tcs":car.tcs,"abs":car.abs_on,"counter":car.counter,"steer":car.steering_assist,"clutch_v3":car.box.auto_clutch}
	for k in assists:
		cfg.set_value("assist",k,assists[k])
	if not sim:cfg.save("user://meridian.cfg")

func menu(n):
	page=n
	hud.option_rects.clear()
	hud.queue_redraw()
	selected=0
	get_tree().paused=n>0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if page else Input.MOUSE_MODE_CAPTURED
	if not page:save()

func travel(i,race=false):
	finish_time=0.
	traffic.enabled=not race and i not in range(1,8)
	var loc=city.SITES[i]
	next=-1
	timer=0
	gate.hide()
	safe=Vector3(loc[1],0,loc[2])
	safe_yaw=deg_to_rad(loc[3])
	recover()
	tip="P1   /   STRAIGHT UP TO P2   /   TURN LEFT TWICE FOR P3" if i==14 else loc[0].to_upper()
	fade=6. if i==14 else 2.
	menu(0)

func focus():
	return walker.position if walker.visible else car.position

func recover():
	var wanted=traffic.police.stars
	var armed=traffic.police.violent
	walker.park()
	car.spawn(safe,safe_yaw)
	traffic.rebuild()
	if wanted:
		traffic.police.escalate(wanted)
		traffic.police.violent=armed
		traffic.police.recovery_grace=6.
		traffic.reinforce()
	city.stream(safe,true)
	rig.reset()

func start_race():
	travel(0,true)
	next=0
	move_gate()
	tip="Cross the green gate to start"
	fade=3.

func move_gate():
	if next>=city.ROUTE.size():
		gate.hide()
		if record==0 or timer<record:
			record=timer
			save()
		next=-1
		finish_time=6.
		traffic.enabled=true
		traffic.rebuild()
		return
	gate.show()
	var d=city.ROUTE[next]-city.ROUTE[next-1] if next else Vector3.FORWARD
	gate.transform=Transform3D(Basis.looking_at(d.normalized()),city.ROUTE[next])

func held(k):
	return Input.is_physical_key_pressed(keys[k]) or (PAD.has(k) and Input.is_joy_button_pressed(0,PAD[k]))

func _physics_process(dt):
	if page:return
	if walker.visible:
		walker.walk(dt,Vector2(float(held("Right"))-float(held("Left")),float(held("Brake"))-float(held("Throttle"))))
		if walker.position.y< -5:recover()
		if nav.marker!=null:nav.update(focus())
		return
	if car.bike and car.crash_velocity.length_squared()>0 and next<0:
		var impulse=car.crash_velocity
		car.crash_velocity=Vector3.ZERO
		if walker.exit_car(car):
			if not is_instance_valid(walker.trunk):walker.tumble(impulse.normalized()*maxf(8.,impulse.length()))
			car.shell.cockpit(true)
			return
	if not sim:
		var stick=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
		var axis=float(held("Right"))-float(held("Left"))
		if absf(stick)>.1:axis=signf(stick)*pow((absf(stick)-.1)/.9,1.4)
		car.steer=move_toward(car.steer,axis,dt*(8 if absf(stick)>.1 else (5.8 if axis==0 else 3.1)))
		car.gas=move_toward(car.gas,maxf(float(held("Throttle")),Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)),dt*6.4)
		car.brake=move_toward(car.brake,maxf(float(held("Brake")),Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)),dt*10)
		car.pedal=held("Clutch")
		car.hand=held("Handbrake")
	if nav.marker!=null:
		nav.update(car.position)
		if nav.marker==null:
			tip="Destination reached"
			fade=3.
	tracks.update_tracks(car)
	if car.position.y< -4:recover()
	if car.contact==4 and car.basis.y.y>.96 and car.position.distance_to(safe)>17 and car.shock<.01:
		safe=car.position-Vector3.UP*.46
		safe_yaw=car.rotation.y
	if gate.visible:
		if next>0:timer+=dt
		var p=gate.to_local(car.position)
		if absf(p.x)<8.8 and absf(p.y)<5.9 and absf(p.z)<1.6:
			next+=1
			move_gate()

func entries():
	match page:
		1:return ["Resume","Start / restart circuit","Free drive","Fast travel","Settings","Controls","Quit"]
		2:return city.SITES.map(func(s):return s[0])
		3:return ["Character   /   Edit driver","Day length     "+CYCLES[cycle],"Traction control     "+toggle(car.tcs),"Anti-lock brakes     "+toggle(car.abs_on),"Countersteer     "+toggle(car.counter),"Speed steering     "+toggle(car.steering_assist),"Auto clutch     "+toggle(car.box.auto_clutch),"Graphics     "+("HIGH" if city.quality else "LOW"),"Driving audio     %d%%"%roundi(audio.volume*100),"Cabin FOV     %d"%rig.cockpit_fov,"Fullscreen     "+toggle(DisplayServer.window_get_mode()==3),"Music     %d%%"%roundi(audio.music_level*100),"Camera     "+rig.MODES[rig.response],"Traffic     "+traffic.LEVELS[traffic.level],"Driving     "+car.MODES[car.mode],"Gearbox     "+("Manual" if car.box.manual else "Automatic") ,"Weather     "+["Clear","Rain","Fog"][weather],"Radio folder","Back"]
		6:
			var options=[]
			for i in walker.look.size():options.append(walker.OPTIONS[i]+"     "+str(walker.look[i]+1))
			return options+["Drive" if designer_start else "Save & back"]
		4:return keys.keys()+["Defaults","Back"]
	return []

func toggle(b):return "ON" if b else "OFF"

func choose(i):
	if page==3:
		if i==0:menu(6);return
		if i==1:
			cycle=(cycle+1)%5
			lighting_clock=1.
			save()
			return
		if i<16:i-=2
		else:i-=1
	if traffic.police.stars and ((page==1 and i in [1,2,3]) or (page==3 and i==11)):return
	match page:
		1:
			match i:
				0:menu(0)
				1:start_race()
				2:next=-1;gate.hide();traffic.enabled=true;traffic.rebuild();menu(0)
				3:menu(2)
				4:menu(3)
				5:menu(4)
				6:save();quit_clean()
		2:travel(i)
		3:
			match i:
				0:car.tcs=not car.tcs
				1:car.abs_on=not car.abs_on
				2:car.counter=not car.counter
				3:car.steering_assist=not car.steering_assist
				4:car.box.auto_clutch=not car.box.auto_clutch
				5:city.quality=1-city.quality;quality()
				6:audio.volume=fmod(round(audio.volume*5)+1,6)/5.
				7:rig.cockpit_fov=rig.cockpit_fov+4 if rig.cockpit_fov<94 else 58
				8:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==3 else DisplayServer.WINDOW_MODE_FULLSCREEN)
				9:audio.music_level=fmod(round(audio.music_level*5)+1,6)/5.
				10:rig.response=(rig.response+1)%3
				11:
					traffic.level=(traffic.level+1)%traffic.LEVELS.size()
					traffic.rebuild()
				12:car.mode=(car.mode+1)%3
				13:change_gearbox()
				15:weather=(weather+1)%3;lighting_clock=1.
				16:OS.shell_open(ProjectSettings.globalize_path("user://Radio"))
				17:menu(1)
			save()
		6:
			if i<walker.look.size():
				walker.look[i]=(walker.look[i]+1)%walker.SIZES[i]
				walker.customize()
			else:
				cfg.set_value("character","done",true)
				menu(0 if designer_start else 3)
				designer_start=false
			save()
			hud.queue_redraw()
		4:
			if i==keys.size():keys=BIND.duplicate()
			elif i>keys.size():menu(1)
			else:binding=keys.keys()[i]

func change_gearbox():
	car.box.manual=not car.box.manual
	car.box.hold=0.
	if car.box.manual and absf(car.speed)<.6:car.box.gear=0
	tip="Manual    /    Alt + E or Q" if car.box.manual else "Automatic"
	fade=3.
	save()

func _input(e):
	if sim:return
	handle_input(e)

func handle_input(e):
	if e is InputEventMouseMotion:
		if not page and walker.visible:walker.turn(e.relative.limit_length(110))
		elif not page:rig.turn(e.relative.limit_length(110)*.00155)
		else:hud.mouse(e.position,false)
		return
	if not page and walker.visible and e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and walker.stunned<=0:
			walker.armed=not walker.armed
			walker.strike=0.
		if e.button_index==MOUSE_BUTTON_LEFT:walker.attack(rig)
		return
	if page==5 and e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:nav.clear()
		elif e.button_index==MOUSE_BUTTON_LEFT:hud.pin(e.position)
		hud.queue_redraw()
		return
	if page and e is InputEventMouseButton and e.pressed and e.button_index==1 and not binding:
		hud.mouse(e.position,true)
		return
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.pressed or e.is_echo():return
	var code=e.physical_keycode if e is InputEventKey else -1
	var pad=e.button_index if e is InputEventJoypadButton else -1
	if binding:
		if code!=-1:
			if code!=KEY_ESCAPE:
				var previous=keys.find_key(code)
				if previous:keys[previous]=keys[binding]
				keys[binding]=code
			binding=""
			save()
		return
	if page==5:
		if code in [KEY_ESCAPE,keys.Map,keys.Pause] or pad in [JOY_BUTTON_START,JOY_BUTTON_B]:menu(0)
		if code==KEY_DELETE:nav.clear()
		return
	if not page and code==keys.Map:
		menu(5)
		return
	if code==KEY_ESCAPE or code==keys.Pause or pad==JOY_BUTTON_START or (page and pad==JOY_BUTTON_B):
		if page==6:choose(walker.look.size())
		else:menu(0 if page==1 else 1)
		return
	if page:
		if page==1 and old_launcher and code==KEY_F5:
			OS.shell_open("https://github.com/Daronely/Project-Outrun/releases/latest/download/Meridian.exe")
			return
		var count=entries().size()
		if code==KEY_ENTER or pad==JOY_BUTTON_A:choose(selected)
		elif code==KEY_UP or pad==JOY_BUTTON_DPAD_UP:selected=posmod(selected-1,count)
		elif code==KEY_DOWN or pad==JOY_BUTTON_DPAD_DOWN:selected=(selected+1)%count
		elif code in [KEY_LEFT,KEY_RIGHT] or pad in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			if count>10:
				var rows=ceili(count*.5)
				selected=mini(count-1,selected+rows) if selected<rows else selected-rows
		elif code==KEY_F3 and page==2:menu(0)
		return
	var k=keys.find_key(code) if code!=-1 else PAD.find_key(pad)
	if traffic.police.stars and (k in ["Travel","Recover","Circuit"] or code==KEY_F4):
		tip="Unavailable during pursuit"
		fade=2.
		return
	if not walker.visible and not k:
		if code==KEY_H:
			audio.effect(4)
			traffic.crowd.alarm(car.position,17.)
		if not car.bike and code in [KEY_Z,KEY_X,KEY_J]:
			var choice={KEY_Z:-1,KEY_X:1,KEY_J:2}[code]
			signal_mode=0 if signal_mode==choice else choice
	if code==KEY_F4 and not walker.visible and next<0:
		if car.kmh<2:
			car.choose_vehicle((car.variant+1)%car.FLEET.size())
			tip=car.profile[0]+"   /   "+car.drive_name()+"   /   "+str(car.mass)+" KG"
			save()
		else:tip="Stop to change vehicle"
		fade=3.
		return
	if k=="Interact":
		if walker.visible:
			if walker.nearest_ride()!=null:
				walker.board(car)
				rig.reset()
		elif next<0 and not walker.exit_car(car):
			tip="Stop on level ground with room beside the door"
			fade=3.
		return
	if walker.visible and code==KEY_C:
		walker.crouch=not walker.crouch
		return
	if walker.visible and code==KEY_SPACE:
		walker.jump=true
		return
	if walker.visible and k=="View":
		walker.first=not walker.first
		return
	if walker.visible and k not in ["Recover","Travel"]:return
	match k:
		"Radio":
			tip=audio.next_track()
			fade=2.
		"Recover":recover()
		"View":rig.inside=not rig.inside;rig.reset()
		"Travel":menu(2)
		"Telemetry":stats=not stats
		"Physics":debug=not debug
		"Traction":car.tcs=not car.tcs;save()
		"Lights":car.shell.set_lights(not car.shell.lit)
		"Ignition":
			var before=car.box.running
			car.box.ignition(held("Clutch"))
			tip="Hold clutch or select neutral" if before==car.box.running else ("Engine running" if car.box.running else "Engine off")
			fade=2.
		"Transmission":change_gearbox()
		"Gear up","Gear down":
			if car.box.manual:
				var pedal=held("Clutch")
				if not car.box.auto_clutch and not pedal:
					tip="Hold clutch to shift"
					fade=1.5
				car.box.select(car.box.gear+(1 if k=="Gear up" else -1),car.speed,pedal)
		"Circuit":start_race()

var solar_time=.28
var lighting_clock=1.
func daylight(dt):
	if cycle in [2,3]:solar_time=.25 if cycle==2 else .75
	else:solar_time=fmod(solar_time+dt/[5400.,10800.,1.,1.,1200.][cycle],1.)
	lighting_clock+=dt
	if lighting_clock<.2:return
	lighting_clock=0.
	var sun=sin(solar_time*TAU)
	var daylight_level=smoothstep(-.24,.34,sun)
	var dusk=exp(-pow(sun*5,2))
	var env=rig.environment
	var sky=env.sky.sky_material
	light.rotation_degrees=Vector3(-sun*68.,-34.+(solar_time-.38)*155.,0)
	light.light_energy=daylight_level*.72
	light.shadow_enabled=city.quality>0 and daylight_level>.22
	light.light_color=Color("fff0d6").lerp(Color("ff9c54"),dusk)
	env.ambient_light_energy=.25+.32*daylight_level
	env.ambient_light_color=Color("627eb9").lerp(Color("c2d4eb"),daylight_level)
	sky.sky_top_color=Color("051329").lerp(Color("447eb6"),daylight_level)
	sky.sky_horizon_color=Color("152849").lerp(Color("f4ece2"),daylight_level).lerp(Color("ed8854"),dusk*.82)
	sky.ground_horizon_color=sky.sky_horizon_color
	env.fog_light_color=sky.sky_horizon_color
	env.fog_density=.00148+.00088*(1.-daylight_level)
	if weather==2:env.fog_density=.009
	elif weather==1:env.fog_density+=.0016
	city.asphalt.roughness=.28 if weather==1 else .91
	city.asphalt.albedo_color=city.ROAD.darkened(.24 if weather==1 else 0.)
	var night=daylight_level<.34
	if night and not was_dark:car.shell.set_lights(true)
	if was_dark and not night:car.shell.set_lights(false)
	was_dark=night
	city.street_lights(focus(),night)

var was_dark=false

func _process(dt):
	frame+=1
	if not page or frame==1:
		daylight(dt)
		finish_time=maxf(0.,finish_time-dt)
		if walker.visible:walker.follow(rig)
		else:rig.follow(dt,held("Look back"))
		city.stream(focus())
		fade=maxf(0,fade-dt)
	audio.mix(car,page>0,dt)
	if (not sim and not page) or frame%6==0:hud.queue_redraw()
	if OS.has_feature("editor") and "capture" in args and frame==4:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/show.png")
		quit_clean()

var quitting=false
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		save()
		quit_clean()

func quit_clean(code=0):
	if quitting:return
	quitting=true
	for sound in audio.get_children():
		sound.stream_paused=false
		sound.stop()
		sound.stream=null
	# Fixed-FPS tests can finish before the audio thread drains pending voices.
	if sim:OS.delay_msec(180)
	await get_tree().create_timer(.12,true,false,true).timeout
	get_tree().quit(code)
