extends RigidBody3D

const Gearbox=preload("res://src/transmission.gd")
const R=.34
const HUBS=[Vector3(-.79,.12,-1.30),Vector3(.79,.12,-1.30),Vector3(-.79,.12,1.40),Vector3(.79,.12,1.40)]
const REST=.38
const SPRING=39500.
const GRAVITY=9.81
var box=Gearbox.new()
const MODES=["Simulation","Arcade","Drift"]
var mode=0
var arcade:bool:
	get:return mode==1
var turn_load=0.
var previous_steer=0.
var rollover_lock=0.
var righting=0.
var roll_request=0.
func right_car(dt):
	# A held key can start recovery only while tipped over at low speed.
	if basis.y.y>.28 or kmh>18 or absf(steer)<.8:
		roll_request=0.
	else:
		roll_request+=dt
	if roll_request>.42 and righting<=0:
		righting=.82
		roll_request=0.
		apply_central_impulse(Vector3.UP*mass*3.25)
	if righting>0:
		righting-=dt
		var axis=basis.y.cross(Vector3.UP)
		if basis.y.y<-.93:axis=basis.z*signf(steer if steer!=0 else 1.)
		apply_torque(axis.normalized()*12500*minf(1,axis.length()*3)-angular_velocity*4500)

var tcs:=true
var abs_on:=true
var counter:=false
var steering_assist:=true
var steer:=0.
var rack:=0.
var gas:=0.
var brake:=0.
var hand:=false
var rear_lock:=0.
var pedal:=false
var wheel_speed:=[0.,0.,0.,0.]
var spin:=[0.,0.,0.,0.]
var travel:=[0.,0.,0.,0.]
var loads:=[0.,0.,0.,0.]
var slip:=[0.,0.,0.,0.]
var angle:=[0.,0.,0.,0.]
var normals:=[Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP]
var hit:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var forces:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var ice:=[false,false,false,false]
var speed:=0.
var kmh:=0.
var accel:=Vector3.ZERO
var last:=Vector3.ZERO
var contact:=0
var squeal:=0.
var shock:=0.
var ray=PhysicsRayQueryParameters3D.new()
var physics_us:=0
var shell

# Label, mass, torque multiplier, front differential share, shell, cabin accent, trim
const FLEET=[
	["Meridian GT",1450,1.,0.,0,"ff652b","313d50"],
	["Kite",1060,.63,1.,1,"ffcc42","654632"],
	["Vela",1390,1.08,0.,2,"fa354c","412433"],
	["Range 4",1830,1.04,.5,3,"8bc875","363d31"],
	["Lumen",1130,.89,0.,5,"42ecc4","23514d"],
	["Harbor",1590,.92,.6,6,"68aeff","384664"],
	["Regent",1790,1.19,0.,9,"ecbe73","613b26"],
	["Arrow",1340,1.26,.36,10,"ff9042","262329"],
	["Summit",1280,1.03,.54,13,"51c9fb","223450"],
	["Classic",1520,.77,0.,15,"e6bb82","702f31"]]
var variant=0
var profile=FLEET[0]
func drive_name():
	return "RWD" if profile[3]==0 else ("FWD" if profile[3]==1 else "AWD")

var borrowed=-1
var bike=false
var crash_velocity=Vector3.ZERO
var moto=preload("res://src/motorcycle.gd").new()
func choose_vehicle(index,model=-1):
	var keep_lights=shell.lit if shell else false
	variant=index
	profile=FLEET[index]
	borrowed=model
	crash_velocity=Vector3.ZERO
	get_parent().signal_mode=0
	bike=model>=30
	if model>=0:
		var spec=preload("res://src/models.gd").SPECS[model]
		var sport=model in [0,2,5,10,13,21,25,28]
		var heavy=model in [8,12,17,20,27]
		var power=1.38 if sport else (.69 if model in [1,11,22,24] else .97)
		var diff=.46 if model in [0,3,13,14,19,26,29] else (1. if model in [1,4,6,11,16,18,22,24] else 0.)
		profile=[spec[0],(258+7*(model-30)) if bike else (3250 if heavy else clampf(spec[3]*330,990,2040)),.81 if bike else (1.47 if heavy else power),diff,model,spec[1],"313d50"]
		variant=1
	get_child(0).shape.size=Vector3(.78,.49,2.18) if bike else Vector3(1.92,.49,4.56)
	get_child(1).shape.size=Vector3(.56,.64,.65) if bike else Vector3(1.45,.56,1.91)
	mass=profile[1]
	moto.lean=0.
	inertia=Vector3(155,135,58) if bike else Vector3(2210,2550,625)*mass/1450.
	if model>=0:
		var s=preload("res://src/models.gd").SPECS[model]
		get_child(0).shape.size=Vector3(s[2],.49,s[3])
		if not bike:get_child(1).shape.size=Vector3(s[2]*.8,maxf(.32,s[5]-.78),s[3]*.42)
	if shell:
		remove_child(shell)
		shell.queue_free()
	shell=preload("res://src/coupe.gd").new()
	if index or model>=0:shell.paint=Color(preload("res://src/models.gd").SPECS[profile[4]][1])
	add_child(shell)
	shell.set_lights(keep_lights)

func _ready():
	mass=1450
	inertia=Vector3(2210,2550,625)
	center_of_mass_mode=CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass=Vector3.ZERO
	continuous_cd=true
	can_sleep=false
	linear_damp_mode=DAMP_MODE_REPLACE
	angular_damp_mode=DAMP_MODE_REPLACE
	linear_damp=0
	angular_damp=.18
	max_contacts_reported=8
	collision_layer=2
	collision_mask=21
	ray.collision_mask=1
	physics_material_override=PhysicsMaterial.new()
	physics_material_override.friction=.32
	collider(Vector3(1.92,.49,4.56),Vector3(0,.01,0))
	collider(Vector3(1.45,.56,1.91),Vector3(0,.53,.18))
	choose_vehicle(0)

func collider(size:Vector3,pos:Vector3):
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=size
	c.position=pos
	add_child(c)

func spawn(pos:Vector3,yaw:float):
	shell.repair()
	global_transform=Transform3D(Basis(Vector3.UP,yaw),pos+Vector3.UP*.58)
	linear_velocity=Vector3.ZERO
	angular_velocity=Vector3.ZERO
	last=Vector3.ZERO
	crash_velocity=Vector3.ZERO
	accel=Vector3.ZERO
	wheel_speed.fill(0.)
	travel.fill(0.)
	loads.fill(0.)
	steer=0
	rack=0
	hand=false
	rear_lock=0.
	pedal=false
	gas=0
	brake=0
	var old=box
	box=Gearbox.new()
	turn_load=0.
	previous_steer=0.
	rollover_lock=0.
	righting=0.
	roll_request=0.
	box.running=old.running
	box.rpm=850. if box.running else 0.
	box.manual=old.manual
	if box.manual:box.gear=0
	box.auto_clutch=old.auto_clutch
	reset_physics_interpolation()

func _physics_process(dt):
	var start=Time.get_ticks_usec()
	var space=get_world_3d().direct_space_state
	var up=global_basis.y
	var fwd=-global_basis.z
	speed=linear_velocity.dot(fwd)
	kmh=linear_velocity.length()*3.6
	accel=accel.lerp(global_basis.inverse()*((linear_velocity-last)/dt),.14)
	shock=maxf(shock-dt*3,clampf((linear_velocity-last).length()*.16-.045,0,1))
	if bike and not get_parent().walker.visible and (last-linear_velocity).slide(Vector3.UP).length()>4.2:
		crash_velocity=last if last.length()>linear_velocity.length() else linear_velocity
	last=linear_velocity
	right_car(dt)
	if bike:
		moto.step(self,dt,space)
		shell.sync(self)
		return
	# Transient load transfer on a sudden, high-grip steering input.
	rollover_lock=maxf(0.,rollover_lock-dt)
	var rate=absf(steer-previous_steer)/dt
	previous_steer=steer
	turn_load=maxf(0,turn_load-dt*1.6)
	if mode==0 and contact==4 and rate>2.65 and absf(steer)>.48 and not hand:
		turn_load=smoothstep(121,165,kmh)
	if mode==0 and turn_load>.15 and contact>=2 and rollover_lock==0 and basis.y.y>.68 and absf(accel.x)>4 and absf(steer)>.72:
		apply_torque(global_basis.z*signf(accel.x)*turn_load*clampf(absf(accel.x),0,12)*3450.)
		if absf(angular_velocity.dot(global_basis.z))>4.5:rollover_lock=2.
	if arcade and contact>=3 and not hand and speed>3:
		var lateral=linear_velocity.dot(global_basis.x)
		apply_central_force(-global_basis.x*mass*clampf(lateral*1.65,-4,4))
		apply_torque(-global_basis.y*angular_velocity.y*1450.)
	var road_grip=1.-.28*(float(ice[0])+float(ice[1]))
	if contact>=2 and basis.y.y>.5:
		var lateral_g=clampf(accel.x/9.81,-1.45,1.45)
		var slide=smoothstep(.15,.55,absf(linear_velocity.dot(global_basis.x))/maxf(5,linear_velocity.length()))
		var transfer=mass*9.81*(.072+.94*slide*smoothstep(65,132,kmh))
		apply_torque(global_basis.z*(lateral_g*transfer-245*angular_velocity.dot(global_basis.z)))
	var authority=3.0+32./(1+pow(kmh/48,2)) if steering_assist else 35.
	var correction=0.
	if (counter or arcade) and speed>6: correction=clampf(atan2(linear_velocity.dot(global_basis.x),speed)*.32,-.22,.22)
	rack=move_toward(rack,deg_to_rad(steer*authority*road_grip)+correction,dt*3.2)
	contact=0
	# Stage one samples all four contact patches before coupling the axle springs.
	for i in 4:
		var mount=global_transform*hub(i)
		ray.from=mount
		ray.to=mount-up*(REST+R)
		var h=space.intersect_ray(ray)
		ice[i]=false
		if h.is_empty() or h.normal.dot(up)<.45:
			travel[i]=0.
			loads[i]=0.
			hit[i]=ray.to
			continue
		contact+=1
		hit[i]=h.position
		normals[i]=h.normal
		ice[i]=h.collider.has_meta("ice")
		var compression=clampf(REST+R-mount.distance_to(h.position),0,.30)
		var velocity=linear_velocity+angular_velocity.cross(mount-global_position)
		var compression_rate=-velocity.dot(h.normal)
		travel[i]=compression
		loads[i]=clampf(SPRING*compression+(4350 if compression_rate<0 else 3450)*compression_rate+maxf(0,compression-.225)*125000,0,31000)
	# Retain a positive rear lock and restore lateral grip progressively.
	rear_lock=move_toward(rear_lock,1. if hand else 0.,dt*(14. if hand else 5.))
	var front=profile[3]
	var driven=lerpf(wheel_speed[2]+wheel_speed[3],wheel_speed[0]+wheel_speed[1],front)*.5
	var drive=box.step(dt,speed,driven,gas,brake,pedal)*profile[2]
	var diff=clampf((wheel_speed[2]-wheel_speed[3])*25.,-absf(drive)*.32,absf(drive)*.32)
	squeal=0
	for i in 4:
		var rear=i>=2
		var bias=diff if rear else clampf((wheel_speed[0]-wheel_speed[1])*25.,-absf(drive)*.32,absf(drive)*.32)
		var motor=(drive*.5+(bias if i%2 else -bias))*(1.-front if rear else front)
		var stopping=box.brake*(1040 if rear else 1700)
		if hand and rear: stopping=4000
		if loads[i]<=0:
			wheel_speed[i]=move_toward(clampf(wheel_speed[i]+motor*dt/1.6,-230,230),0,stopping*dt/1.6)
			forces[i]=Vector3.ZERO
			slip[i]=0.
			angle[i]=0.
			spin[i]+=wheel_speed[i]*dt
			continue
		var load=clampf(loads[i]+(travel[i]-travel[i^1])*6300,0,32000)
		var n:Vector3=normals[i]
		var forward=fwd.rotated(up,0 if rear else -rack).slide(n).normalized()
		var right=forward.cross(n)
		var arm:Vector3=hit[i]-global_position
		var vel=linear_velocity+angular_velocity.cross(arm)
		var u=vel.dot(forward)
		var side=vel.dot(right)
		angle[i]=atan2(side,maxf(2.8,absf(u)))
		var grip=load*(.32 if ice[i] else (.91 if get_parent().get("weather")==1 else 1.115))*clampf(1.-(load-3550)*.000026,.80,1.08)
		if tcs:
			var available=grip*R*lerpf(.967,.45,smoothstep(.008,.139,absf(angle[i])))
			motor=clampf(motor,-available,available)
		if abs_on and not (hand and rear): stopping=minf(stopping,grip*R*.98)
		# Implicit wheel-ground constraint. The impulse is bounded by the contact friction ellipse.
		var free=move_toward(wheel_speed[i]+motor*dt/1.65,0,stopping*dt/1.65)
		var fx=(free*R-u)/(dt*(R*R/1.65+4./mass))
		var limit=grip*(.80 if absf(slip[i])>.28 else 1.)
		fx=clampf(fx,-limit,limit)
		var lat_limit=grip*(1.065 if rear else 1.)*sqrt(maxf(.06,1.-pow(fx/maxf(grip,1.),2)*.94))
		if rear:
			lat_limit*=lerpf(1.,.22,rear_lock)
			if mode==2:lat_limit*=lerpf(1.,.66,smoothstep(18,55,kmh)*maxf(gas,absf(steer)))
		var a=absf(angle[i])
		var fy=-lat_limit*tanh(angle[i]*7.6)*(1.-.24*smoothstep(.22,.82,a))
		fy=clampf(fy,-absf(side)*mass*.18/dt,absf(side)*mass*.18/dt)
		wheel_speed[i]=clampf(free-fx*R*dt/1.65,-260,260)
		if hand and rear: wheel_speed[i]=0.
		slip[i]=(wheel_speed[i]*R-u)/maxf(2,absf(u))
		spin[i]=fmod(spin[i]+wheel_speed[i]*dt,TAU)
		squeal=maxf(squeal,clampf(maxf(a*2.5,absf(slip[i]))-.29,0,1)*clampf(kmh/28,0,1))
		forces[i]=forward*fx+right*fy
		apply_force(n*load,arm)
		apply_force(forces[i],arm+up*.095)
	apply_central_force(-linear_velocity*linear_velocity.length()*.59-up*speed*speed*.27)
	if contact: apply_central_force(-fwd*clampf(speed,-1,1)*198)
	physics_us=Time.get_ticks_usec()-start
	shell.sync(self)

func _integrate_forces(state):
	for i in state.get_contact_count():
		var normal=state.get_contact_local_normal(i)
		if normal.y>.75:continue
		var impulse=state.get_contact_impulse(i).length()/mass
		var speed_in=absf((last-state.get_contact_collider_velocity_at_position(i)).dot(normal))
		var severity=maxf(impulse,speed_in)
		if severity<4.2:continue
		if bike and not get_parent().walker.visible:
			crash_velocity=last if last.length()>5. else normal*severity
		var node=state.get_contact_collider_object(i)
		if node and node.has_meta("breakable"):
			node.get_meta("breakable").call_deferred(last)
		shell.dent.call_deferred(state.transform.affine_inverse()*state.get_contact_local_position(i),severity)

func hub(i):
	if borrowed<0:return HUBS[i]
	var s=preload("res://src/models.gd").SPECS[borrowed]
	return Vector3((s[2]*.5-.105)*(-1 if i%2==0 else 1),.12,s[3]*s[11 if i<2 else 12])
