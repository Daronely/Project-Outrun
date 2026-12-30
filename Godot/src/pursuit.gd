extends RefCounted

var stars=0
var closest=INF
var arrest=0.
var immunity=0.
var notice=""
var notice_time=0.
var ticket=0
var fines=0
var cooldown=0.
var boost_timer=0.
var radius=155.
var units=[]
var traffic
var nav
var backup_timer=0.

func setup(owner):
	traffic=owner
	aircraft()
	nav=preload("res://src/navigation.gd").new()
	nav.setup(owner.city)

var officer
var recovery_grace=0.
var down_time=0.
var foot_path=[]
var reconsider=0.
func hit_officer(start,aim,reach):
	if not officer or not officer.visible:return false
	var delta=officer.position+Vector3.UP-start
	var d=delta.dot(aim)
	var miss=delta-aim*d
	if d<0 or d>reach or absf(miss.y)>.87 or Vector2(miss.x,miss.z).length()>.38:return false
	var crowd=traffic.crowd
	crowd.sample.resize(crowd.PARTS)
	crowd.pose_person(0,officer.global_transform,0,1,0.,0.,officer.multimesh,true)
	var trunk=crowd.articulate(-1,aim*8.,Vector3.ZERO,0)
	crowd.sample.clear()
	traffic.get_tree().create_timer(10,false).timeout.connect(trunk.get_parent().queue_free)
	officer.hide()
	down_time=12.
	arrest=0.
	return true

# Local four-neighbour search around barriers. Bound work per replan.
func detour(space,eye,target):
	var queue=[Vector2i.ZERO]
	var seen={Vector2i.ZERO:null}
	var best=Vector2i.ZERO
	var score=eye.distance_squared_to(target)
	for i in 80:
		if i>=queue.size():break
		var cell=queue[i]
		var point=eye+Vector3(cell.x,0,cell.y)*1.25
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(point,target,23)).is_empty():
			best=cell
			break
		for dir in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var n=cell+dir
			if seen.has(n):continue
			var to=eye+Vector3(n.x,0,n.y)*1.25
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(point,to,23)):continue
			queue.append(n)
			seen[n]=cell
			if to.distance_squared_to(target)<score:
				score=to.distance_squared_to(target)
				best=n
	foot_path.clear()
	while best!=Vector2i.ZERO:
		foot_path.push_front(eye+Vector3(best.x,0,best.y)*1.25)
		best=seen[best]

func can_arrest(p):
	if closest>=10:return false
	var space=p.get_world_3d().direct_space_state
	var end=p.position+Vector3.UP*(.45 if p==traffic.player else 1.15)
	if officer and officer.visible and officer.position.distance_to(p.position)<10:
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(officer.position+Vector3.UP*1.3,end,23)):return true
	for c in units:
		if c.node.position.distance_to(p.position)>=10:continue
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(c.node.position+Vector3.UP*1.35,end,17)):return true
	return false
var foot_time=0.
var fire_delay=0.
var violent=false
var block_point=null
var block_axis=Vector3.RIGHT
var block_time=0.
func target_actor():
	var w=traffic.get_parent().walker
	return w if w.visible else traffic.player

func gunshot(at):
	for c in traffic.fleet:
		if c.active and c.bar and c.node.position.distance_to(at)<100:
			violent=true
			immunity=0.
			escalate(2 if stars==0 else 1)
			last_seen=at
			sight_timer=0.
			return

func foot_chase(p,dt):
	if down_time>0:return
	if not officer:
		officer=MultiMeshInstance3D.new()
		traffic.add_child(officer)
		officer.multimesh=traffic.crowd.single(traffic.crowd.catalog[0])
		for i in [0,3,4,5,6,24,25,26,27]:officer.multimesh.set_instance_color(i,Color("193452"))
		officer.hide()
	if not officer.visible:
		if closest>26:return
		for c in units:
			if c.node.position.distance_to(p.position)<=closest+.1:
				officer.position=c.node.position+c.node.basis.x*1.65
				officer.show()
				break
	if not officer.visible:return
	foot_time+=dt
	var delta=(last_seen-officer.position).slide(Vector3.UP)
	var dir=delta.normalized()
	var space=p.get_world_3d().direct_space_state
	var eye=officer.position+Vector3.UP*1.32
	var sight=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,p.position+Vector3.UP*1.22,7))
	var dist=officer.position.distance_to(p.position)
	if not sight and dist<38:
		visible_target=true
		last_seen=p.position
		lost=0.
	closest=minf(closest,dist)
	var moving=delta.length()>1.9
	if moving:
		reconsider-=dt
		var target=eye+delta
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,target,23)):foot_path.clear()
		elif reconsider<=0:
			detour(space,eye,target)
			reconsider=.72
		while foot_path and eye.distance_squared_to(foot_path[0])<.16:foot_path.pop_front()
		if foot_path:dir=(foot_path[0]-eye).slide(Vector3.UP).normalized()
		if dir.is_zero_approx() or space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+dir*.36,23)):return
		var goal=officer.position+dir*dt*(4.4+.34*stars)
		var ground=space.intersect_ray(PhysicsRayQueryParameters3D.create(goal+Vector3.UP*.42,goal-Vector3.UP*.55,1))
		if ground:officer.position=ground.position
		officer.basis=Basis.looking_at(dir)
	var phase=foot_time*10.
	traffic.crowd.pose_person(0,Transform3D.IDENTITY,0,19 if moving else 1,sin(phase) if moving else 0.,phase,officer.multimesh)
	if violent:
		officer.multimesh.set_instance_color(18,Color("1c2123"))
		for j in [4,27,17,18]:
			var z=[-.15,-.41,-.56,-.63][[4,27,17,18].find(j)]
			officer.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3(.105,.11,.24 if j!=17 else .12)),Vector3(.215,1.38,z)))
		fire_delay-=dt
		if not sight and dist<17 and fire_delay<=0 and p.roll<=0 and p.stunned<=0:
			fire_delay=3.5
			traffic.get_parent().audio.effect(3)
			traffic.crowd.alarm(officer.position,35.)
			p.armed=false
			p.tumble((p.position-officer.position).normalized()*8.)
			p.stunned=6.

func reset():
	foot_path.clear()
	down_time=0.
	recovery_grace=0.
	if officer:officer.hide()
	violent=false
	block_point=null
	block_time=0.
	fire_delay=1.35
	airborne.hide()
	lost=0.
	sight_timer=0.
	visible_target=false
	pit_timer=0.
	stars=0
	closest=INF
	arrest=0.
	units.clear()
	boost_timer=0.
	backup_timer=0.

func escalate(amount):
	if immunity>0:return
	if stars==0:last_seen=target_actor().position
	stars=mini(5,stars+amount)
	radius=155.+stars*18.
	boost_timer=0.

func impact():
	if cooldown>0:return
	escalate(2 if stars==0 else 1)
	cooldown=2.

func finish(caught):
	if caught:
		ticket=150*stars
		fines+=ticket
		notice="ARRESTED    /    $%d FINE"%ticket
	else:notice="ESCAPED"
	for c in units:
		c.chasing=false
		c.bar.material_override.albedo_color=Color("2d4166")
		if not c.highway and c.wreck<=0:traffic.spawn(c,false)
	notice_time=4.
	immunity=8.
	reset()

func step(dt):
	cooldown=maxf(0,cooldown-dt)
	immunity=maxf(0,immunity-dt)
	notice_time=maxf(0,notice_time-dt)
	var p=target_actor()
	closest=INF
	var existing=0
	units.clear()
	for c in traffic.fleet:
		if not c.bar or not c.active or c.empty:continue
		existing+=1
		var distance=c.node.position.distance_to(p.position)
		if p==traffic.player and stars==0 and distance<100 and p.kmh>(140 if c.highway else 105):escalate(1)
		if stars and distance<=radius:
			units.append(c)
			closest=minf(closest,distance)
		elif c.chasing:
			c.chasing=false
			c.bar.material_override.albedo_color=Color("2d4166")
			if not c.highway and c.wreck<=0:traffic.spawn(c,false)
	if stars==0:return
	block_time=maxf(0,block_time-dt)
	if block_time<=0 or p!=traffic.player:block_point=null
	if stars>=4 and p==traffic.player and p.speed>8 and units.size()>=3 and visible_target and block_point==null:
		var candidate=p.position-p.basis.z.slide(Vector3.UP).normalized()*55.
		var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP,candidate+Vector3.UP,1)
		if p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			block_point=candidate
			block_axis=p.basis.x.slide(Vector3.UP).normalized()
			block_time=8.
	recovery_grace=maxf(0.,recovery_grace-dt)
	if closest>radius and recovery_grace<=0 and not (officer and officer.visible):
		finish(false)
		return
	down_time=maxf(0.,down_time-dt)
	track(p,dt)
	if p!=traffic.player:foot_chase(p,dt)
	elif officer:officer.hide()
	if lost>8.:
		finish(false)
		return
	boost_timer=boost_timer+dt if visible_target and p==traffic.player and p.kmh>125 else 0.
	backup_timer-=dt
	if boost_timer>18 and p.kmh>125:escalate(1)
	if backup_timer<=0 and units.size()<stars and existing<7:
		traffic.reinforce()
		backup_timer=3.
	for c in units:
		c.chasing=true
		c.bar.material_override.albedo_color=Color("ff1824") if traffic.tick%42<21 else Color("1f88ff")
	if visible_target and (p.kmh<3 or (p!=traffic.player and p.stunned>0)) and can_arrest(p):arrest+=dt
	else:arrest=0.
	if arrest>=4.:finish(true)

func pursue(c,dt):
	var p=c.node.position
	var player=target_actor()
	var dest=last_seen
	var slot=units.find(c)
	var blocking=false
	var pit=false
	if visible_target:
		var forward=-player.basis.z
		var flank=player.basis.x
		var rel=p-player.position
		var side=1 if rel.dot(flank)>0 else -1
		if block_point!=null and slot in [2,3]:
			dest=block_point+block_axis*(2.6 if slot==2 else -2.6)
			blocking=true
		elif player==traffic.player and stars>=3 and slot==0 and player.kmh>42 and player.kmh<138:
			pit=true
			dest+=flank*side*1.63-forward*1.65
			if pit_timer<=0 and rel.length()<3.35 and rel.dot(forward)<-.3 and c.dir.dot(forward)>.72:
				player.apply_impulse(-flank*side*2600,-forward*1.63)
				pit_timer=6.
		elif stars>=3 and slot==2:
			dest+=forward*clampf(player.speed*1.5,9,38)
			blocking=true
		elif stars>=2 and slot>0:
			dest+=flank*(3.25 if slot%2 else -3.25)+forward*(3 if slot<3 else -4)
	else:dest+=Vector3.RIGHT*(slot-1)*minf(lost*2.,12.)
	var gap=p.distance_to(dest)
	c.replan-=dt
	if c.replan<=0:
		c.path=nav.route(p,dest)
		c.replan=.78
	while not c.path.is_empty() and p.distance_to(c.path[0])<maxf(5,c.speed*.34):c.path.remove_at(0)
	var target=dest
	if not c.path.is_empty() and gap>28:
		target=c.path[0]
		if c.path.size()>1 and c.path[0].distance_to(dest)>gap+3:target=c.path[1]
	var desired=(target-p)*Vector3(1,0,1)
	if desired.length_squared()<.04:return
	var angle=c.dir.signed_angle_to(desired.normalized(),Vector3.UP)
	c.dir=c.dir.rotated(Vector3.UP,clampf(angle,-dt*2.85,dt*2.85)).normalized()
	var limit=lerpf(29.+stars*3,5.,smoothstep(.07,1.1,absf(angle)))
	c.goal=minf(limit,maxf(0,(gap-(1. if slot>0 else 5.2))*1.3))
	if player!=traffic.player and gap<8:c.goal=0.
	if pit:c.goal=minf(limit,player.kmh/3.6+gap*.65)
	if blocking and gap<5:
		c.goal=0
		c.dir=block_axis if block_point!=null else player.basis.x.slide(Vector3.UP).normalized()
	if c.path.size()>1 and p.distance_to(target)<22:
		var next=(c.path[1]-target).normalized()
		if next.dot(c.dir)<.75:c.goal=minf(c.goal,10.)
	# Avoid pushing through facades and parked vehicles.
	var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.66,p+Vector3.UP*.66+c.dir*4.,1)
	if not c.node.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		c.goal=0.
		c.replan=0.
		c.speed=0.
	c.speed=move_toward(c.speed,c.goal,dt*(7 if c.goal>c.speed else 17))
	c.node.position+=c.dir*c.speed*dt
	c.node.basis=Basis.looking_at(c.dir)

var last_seen=Vector3.ZERO
var lost=0.
var airborne
var rotor
var sight_timer=0.
var visible_target=false
var pit_timer=0.

func aircraft():
	airborne=Node3D.new()
	traffic.add_child(airborne)
	var navy=Color("213042")
	var white=Color("e3e5e7")
	var box=preload("res://src/debris.gd")
	for entry in [[Vector3.ZERO,Vector3(2.4,1.9,4),navy],[Vector3(0,.15,-1.96),Vector3(2.15,1.35,1.28),Color("477894")],[Vector3(0,0,4),Vector3(.51,.55,6),white],[Vector3(0,.64,6.7),Vector3(.19,1.84,.85),navy],[Vector3(0,1.15,0),Vector3(.3,.72,.3),white]]:
		box.block(airborne,Transform3D(Basis.IDENTITY.scaled(entry[1]),entry[0]),entry[2])
	for side in [-1,1]:
		box.block(airborne,Transform3D(Basis.IDENTITY.scaled(Vector3(.15,.16,4.7)),Vector3(side,-1.27,0)),navy)
		box.block(airborne,Transform3D(Basis.IDENTITY.scaled(Vector3(.19,.57,.21)),Vector3(side,-1,0)),white)
	rotor=Node3D.new()
	airborne.add_child(rotor)
	for i in 2:box.block(rotor,Transform3D(Basis(Vector3.UP,i*PI*.5).scaled_local(Vector3(12,.065,.27)),Vector3(0,1.52,0)),navy)
	var light=SpotLight3D.new()
	airborne.add_child(light)
	light.position.y=-1
	light.rotation.x=-PI/2
	light.spot_range=65
	light.spot_angle=14
	light.light_energy=11
	airborne.hide()

func track(p,dt):
	pit_timer=maxf(0,pit_timer-dt)
	sight_timer-=dt
	if sight_timer<=0:
		sight_timer=.16
		visible_target=false
		var space=p.get_world_3d().direct_space_state
		for c in units:
			var ray=PhysicsRayQueryParameters3D.create(c.node.position+Vector3.UP*1.35,p.position+Vector3.UP*.45,17)
			if space.intersect_ray(ray).is_empty():
				visible_target=true
				break
	if visible_target:
		last_seen=p.position
		lost=0.
	else:lost+=dt
	if stars>=4:
		if not airborne.visible:
			airborne.position=last_seen+Vector3(28,32,28)
			airborne.show()
		var t=traffic.elapsed*.52
		airborne.position=airborne.position.move_toward(last_seen+Vector3(cos(t)*14,24,sin(t)*14),dt*44.)
		airborne.rotation.y=-t
		rotor.rotation.y+=dt*31.
