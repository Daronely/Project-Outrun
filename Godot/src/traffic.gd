extends Node3D
# Right-hand lanes on the city's flat grid. Cars are recycled outside the player's district.
const LEVELS=["Off","Light","Medium","High"]
const DIRECTIONS=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
var level=2
var city
var player
var fleet=[]
var signals={}
var elapsed=0.
var tick=0
var enabled=true
var alert=0.
var rng=RandomNumberGenerator.new()
var paint=StandardMaterial3D.new()
var cube=BoxMesh.new()
var models=preload("res://src/models.gd").new()
var designs=[]

var red=Color("ff3825")
var green=Color("38ffc0")

func _ready():
	rng.seed=7301
	paint.vertex_color_use_as_albedo=true
	paint.roughness=.38
	cube.material=paint
	for i in 20:designs.append(models.build(i))

func block(parts,p,s,c):
	parts.append([Transform3D(Basis.IDENTITY.scaled(s),p),c])

func mesh_for(parts):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=cube
	mm.instance_count=parts.size()
	for i in parts.size():
		mm.set_instance_transform(i,parts[i][0])
		mm.set_instance_color(i,parts[i][1])
	return mm

func make_car(i):
	var car=AnimatableBody3D.new()
	car.sync_to_physics=false
	car.collision_layer=4
	car.collision_mask=0
	var body=MeshInstance3D.new()
	body.mesh=designs[i%20]
	body.material_override=paint
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	car.add_child(body)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	var spec=models.SPECS[i%20]
	shape.shape.size=Vector3(spec[2],spec[5]-.22,spec[3])
	shape.position.y=spec[5]*.5+.11
	car.add_child(shape)
	var bar=null
	if i%20==0:
		bar=MeshInstance3D.new()
		bar.mesh=BoxMesh.new()
		bar.mesh.size=Vector3(1.12,.14,.26)
		bar.position.y=1.56
		bar.material_override=StandardMaterial3D.new()
		bar.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		car.add_child(bar)

	add_child(car)
	return {"node":car,"id":i,"speed":0.,"goal":0.,"dir":Vector3.ZERO,"bar":bar if i%20==0 else null,"active":false,"cruise":0.}

func nearest(values,x):
	var result=values[0]
	for v in values:
		if absf(v-x)<absf(result-x):result=v
	return result

func spawn(c,initial):
	var p=player.position
	c.active=false
	c.node.hide()
	c.node.collision_layer=0
	for attempt in 24:
		var d=DIRECTIONS[(c.id+attempt)%4]
		var vertical=d.z!=0
		var grid=city.X if vertical else city.Z
		var x=p.x if vertical else p.z
		var line=nearest(grid,x+rng.randf_range(-220,220))
		if attempt==0 and c.id<10:line=nearest(grid,x)
		var offset=1.8+3.6*rng.randi_range(0,int(city.half(line)/3.59)-1)
		var q=Vector3(line,0,p.z) if vertical else Vector3(p.x,0,line)
		q+=d.cross(Vector3.UP)*offset+d*rng.randf_range(-305,305)
		if initial and attempt==0 and c.id==0:q=Vector3(line+1.8,0,p.z-34)
		if initial and attempt==0 and c.id==2:q=Vector3(line-1.8,0,p.z-39)
		if initial and attempt==0 and c.id==4:q=Vector3(line+5.4,0,p.z-48) if city.half(line)>=7.2 else q
		if q.x<city.X[0] or q.x>city.X[-1] or q.z<city.Z[0] or q.z>city.Z[-1]:continue
		if q.distance_to(p)<(19 if initial else 165) or q.distance_to(p)>398:continue
		var along=q.z if vertical else q.x
		if absf(nearest(city.Z if vertical else city.X,along)-along)<21:continue
		var clear=true
		for other in fleet:
			if other.active and other.node.position.distance_squared_to(q)<169:clear=false;break
		if not clear:continue
		c.dir=d
		c.node.transform=Transform3D(Basis.looking_at(d),q)
		c.node.reset_physics_interpolation()
		c.node.collision_layer=4
		c.node.show()
		c.active=true
		c.cruise=rng.randf_range(10,13) if city.half(line)<5 else rng.randf_range(14,18)
		c.speed=c.cruise*.65
		c.goal=c.speed
		return

func rebuild():
	for c in fleet:
		remove_child(c.node)
		c.node.queue_free()
	fleet.clear()
	alert=0.
	if enabled:
		for i in level*20:
			var c=make_car(i)
			fleet.append(c)
			spawn(c,true)
	refresh_signals()

func phase(vertical):
	return fmod(elapsed+(0. if vertical else 13.),26.)

func refresh_signals():
	var p=player.position
	var nearby={}
	if enabled and level>0:
		for x in city.X:
			for z in city.Z:
				var pos=Vector3(x,0,z)
				if pos.distance_squared_to(p)>320*320:continue
				nearby[pos]=true
				if signals.has(pos):continue
				var parts=[]
				for d in DIRECTIONS:
					var v=d.z!=0
					var r=d.cross(Vector3.UP)
					var w=city.half(x if v else z)
					var q=pos-d*(city.half(z if v else x)+1)+r*(w+1.15)
					block(parts,q+Vector3.UP*2.55,Vector3(.14,5.1,.14),Color("354053"))
					block(parts,q+Vector3.UP*5-r*1.6,Vector3(.17, .15,.17)+r.abs()*3.2,Color("354053"))
					block(parts,q+Vector3.UP*4.45-r*3,Vector3(.57,1.15,.57),Color("151d2b"))
					block(parts,q+Vector3.UP*4.45-r*3-d*.31,Vector3(.39,.5,.39),red)
				var frame=MultiMeshInstance3D.new()
				frame.multimesh=mesh_for(parts)
				add_child(frame)
				signals[pos]=frame
	for pos in signals.keys():
		if not nearby.has(pos):
			signals[pos].queue_free()
			signals.erase(pos)
			continue
		for j in 4:
			var t=phase(j%2==0)
			signals[pos].multimesh.set_instance_color(j*4+3,green if t<10 else (Color.ORANGE if t<11.5 else red))

func plan(c):
	var p=c.node.position
	var d=c.dir
	var vertical=d.z!=0
	var speed=c.cruise
	var delta=player.position-p
	if c.bar and alert>0 and delta.dot(d)>0 and absf(delta.dot(d.cross(Vector3.UP)))<12:speed=29.
	var remaining=1000.
	for line in (city.Z if vertical else city.X):
		var dist=(line-p.z)*d.z if vertical else (line-p.x)*d.x
		var stop=dist-city.half(line)-8.
		if stop>-.45:remaining=minf(remaining,stop)
	var t=phase(vertical)
	if t>=11.5 or (t>=10 and remaining>c.speed*.9):
		speed=minf(speed,sqrt(maxf(0,12.*remaining)))
	var side=d.cross(Vector3.UP)
	if absf(delta.dot(side))<2.15 and absf(delta.y)<2.5 and delta.dot(d)>0:
		speed=minf(speed,maxf(0,(delta.dot(d)-4.-models.SPECS[c.id%20][3]*.5)*.78))
	for other in fleet:
		if other.id==c.id or not other.active:continue
		var gap=other.node.position-p
		var ahead=gap.dot(d)
		if ahead<=0 or ahead>49:continue
		if absf(gap.dot(side))<2.2:
			speed=minf(speed,maxf(0,(ahead-2.-(models.SPECS[c.id%20][3]+models.SPECS[other.id%20][3])*.5)*.78))
	c.goal=speed

func _physics_process(dt):
	if not enabled or level==0:return
	tick+=1
	elapsed+=dt
	alert=maxf(0.,alert-dt)
	if tick%24==0:refresh_signals()
	for c in fleet:
		if not c.active:
			if tick%100==c.id:spawn(c,false)
			continue
		var p=c.node.position
		if p.distance_squared_to(player.position)>405*405 or p.x<city.X[0] or p.x>city.X[-1] or p.z<city.Z[0] or p.z>city.Z[-1]:
			spawn(c,false)
			continue
		if c.bar:
			if player.kmh>105 and p.distance_squared_to(player.position)<10000:alert=9.
			c.bar.material_override.albedo_color=(red if tick%48<24 else Color.DODGER_BLUE) if alert>0 else Color("284876")
		if tick%10==c.id%10:plan(c)
		c.speed=move_toward(c.speed,c.goal,dt*(3. if c.goal>c.speed else 9.))
		c.node.position+=c.dir*c.speed*dt
