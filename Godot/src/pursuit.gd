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
	nav=preload("res://src/navigation.gd").new()
	nav.setup(owner.city)

func reset():
	stars=0
	closest=INF
	arrest=0.
	units.clear()
	boost_timer=0.
	backup_timer=0.

func escalate(amount):
	if immunity>0:return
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
	var p=traffic.player
	closest=INF
	var existing=0
	units.clear()
	for c in traffic.fleet:
		if not c.bar or not c.active:continue
		existing+=1
		var distance=c.node.position.distance_to(p.position)
		if stars==0 and distance<100 and p.kmh>(140 if c.highway else 105):escalate(1)
		if stars and distance<=radius:
			units.append(c)
			closest=minf(closest,distance)
		elif c.chasing:
			c.chasing=false
			c.bar.material_override.albedo_color=Color("2d4166")
			if not c.highway and c.wreck<=0:traffic.spawn(c,false)
	if stars==0:return
	if closest>radius:
		finish(false)
		return
	boost_timer+=dt
	backup_timer-=dt
	if boost_timer>18 and p.kmh>125:escalate(1)
	if backup_timer<=0 and units.size()<stars and existing<7:
		traffic.reinforce()
		backup_timer=3.
	for c in units:
		c.chasing=true
		c.bar.material_override.albedo_color=Color("ff1824") if traffic.tick%42<21 else Color("1f88ff")
	if closest<10 and p.kmh<3:arrest+=dt
	else:arrest=0.
	if arrest>=4.:finish(true)

func pursue(c,dt):
	var p=c.node.position
	var dest=traffic.player.position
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
	c.goal=minf(limit,maxf(0,(gap-5.2)*1.3))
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
