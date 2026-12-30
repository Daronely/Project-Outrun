extends Node3D
# Nearby agents follow grid lanes and a closed beltway. Impacts hand control to physics.
const LEVELS=["Off","Light","Medium","High","Very High"]
const COUNTS=[0,32,64,100,144]
const WALKERS=[0,20,38,64,88]
var crowd=preload("res://src/pedestrians.gd").new()
var police=preload("res://src/pursuit.gd").new()
var on_belt=false
var belt_s=0.
var changes=0
var turns=0
var limit=0
var index_by_body={}
const DIRECTIONS=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
var level=2
var city
var player
var fleet=[]
var signals={}
var elapsed=0.
var tick=0
var enabled=true
var alert:float:
	get:return float(police.stars)
var rng=RandomNumberGenerator.new()
var paint=StandardMaterial3D.new()
var cube=BoxMesh.new()
var models=preload("res://src/models.gd").new()
var designs=[]
var windows={}
func separate_glass(id):
	var arrays=designs[id].surface_get_arrays(0)
	var glass_indices=PackedInt32Array()
	var body_indices=PackedInt32Array()
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		if arrays[Mesh.ARRAY_COLOR][i].to_html(false)==models.GLASS.to_html(false):glass_indices.append(i)
		else:body_indices.append(i)
	var frame=ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX]=body_indices
	frame.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	smashed[id]=frame
	arrays[Mesh.ARRAY_INDEX]=glass_indices
	var glass=ArrayMesh.new()
	glass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var tint=StandardMaterial3D.new()
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color=Color(.13,.25,.32,.38)
	tint.roughness=.13
	glass.surface_set_material(0,tint)
	windows[id]=glass

var cells={}
var planning=false
func cell(p):
	return Vector2i(floori(p.x/64.),floori(p.z/64.))

func index_fleet():
	cells.clear()
	for c in fleet:
		if not c.active:continue
		var key=cell(c.node.position)
		if not cells.has(key):cells[key]=[]
		cells[key].append(c)

func local_fleet(p):
	if not planning:return fleet
	var key=cell(p)
	var result=[]
	for x in range(-1,2):
		for z in range(-1,2):result.append_array(cells.get(key+Vector2i(x,z),[]))
	return result

func unstick(c):
	if c.highway or c.cool>0 or c.speed>.6:return
	var p=c.node.position
	var tail=p-c.dir*(c.length*.5+2.)
	for other in local_fleet(p):
		if other.id!=c.id and other.active and tail.distance_to(other.node.position)<other.length*.5+1.5:return
	if tail.distance_to(player.position)<4 or tail.distance_to(get_parent().focus())<3:return
	for person in crowd.people:
		if tail.distance_to(person[8])<2.8:return
	var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.66,tail+Vector3.UP*.66,17)
	if get_world_3d().direct_space_state.intersect_ray(ray):return
	c.reverse_time=.85+.07*(c.id%5)
	c.stopped=0.
	c.cool=4.5
	c.speed=0.
	if c.turn==null and c.lane==c.offset:
		c.cool=0.
		change_lane(c,c.offset<3)
		c.cool=4.5


var red=Color("ff3825")
var green=Color("38ffc0")

func _ready():
	rng.seed=7301
	paint.vertex_color_use_as_albedo=true
	paint.roughness=.38
	paint.metallic=.16
	paint.clearcoat_enabled=true
	paint.clearcoat=.43
	preload("res://src/finish.gd").grain(paint,2.,.145)
	cube.material=paint
	for i in 40:designs.append(models.build(i))
	crowd.city=city
	add_child(crowd)
	rider_buffer.transform_format=MultiMesh.TRANSFORM_3D
	rider_buffer.mesh=crowd.batch.multimesh.mesh
	rider_buffer.instance_count=crowd.PARTS
	police.setup(self)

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

func make_car(i,patrol=false):
	var model=0 if patrol else i%40
	var car=RigidBody3D.new()
	car.freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
	car.freeze=true
	car.mass=290 if model>=30 else (4300 if model in [8,12,17,27] else 1430)
	car.continuous_cd=true
	car.angular_damp=.8
	car.linear_damp=.25
	car.physics_material_override=PhysicsMaterial.new()
	car.physics_material_override.friction=.43
	car.physics_material_override.bounce=.14
	car.collision_layer=4
	car.collision_mask=7
	var body=MeshInstance3D.new()
	body.mesh=designs[model]
	body.visibility_range_end=310.
	body.material_override=paint
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	car.add_child(body)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	var spec=models.SPECS[model]
	var axles=[]
	for j in [11,12]:
		var axle=MeshInstance3D.new()
		axle.mesh=models.axle(model)
		axle.visibility_range_end=160.
		axle.material_override=paint
		axle.position=Vector3(0,spec[10],spec[3]*spec[j])
		car.add_child(axle)
		axles.append(axle)
	shape.shape.size=Vector3(spec[2],spec[5],spec[3])
	shape.position.y=spec[5]*.5
	car.add_child(shape)
	if model<30:
		if not windows.has(model):separate_glass(model)
		body.mesh=smashed[model]
		var glass=MeshInstance3D.new()
		glass.mesh=windows[model]
		glass.name="Window"
		glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(glass)
		var driver=Node3D.new()
		driver.name="Driver"
		car.add_child(driver)
		driver.position=Vector3(-spec[2]*.215,lerpf(spec[4],spec[5],.53),spec[7]*spec[3]+.36)
		for j in 2:
			var part=MeshInstance3D.new()
			part.mesh=SphereMesh.new()
			part.mesh.radial_segments=8
			part.mesh.rings=4
			part.scale=Vector3(.28,.136,.26) if j==0 else Vector3(.49,.209,.28)
			part.position.y=-.23*j
			part.material_override=StandardMaterial3D.new()
			part.material_override.albedo_color=Color("c89069") if j==0 else (Color("173158") if model==0 else Color("486475"))
			part.visibility_range_end=60.
			driver.add_child(part)
	var bar=null
	if model in [0,20]:
		bar=MeshInstance3D.new()
		bar.mesh=BoxMesh.new()
		bar.mesh.size=Vector3(1.12,.14,.26)
		bar.position.y=1.56 if model==0 else 2.64
		if model==20:bar.position.z=-1.68
		bar.material_override=StandardMaterial3D.new()
		bar.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		car.add_child(bar)

	add_child(car)
	index_by_body[car]=i
	return {"node":car,"id":i,"speed":0.,"goal":0.,"dir":Vector3.ZERO,"bar":bar if model==0 else null,"rescue":bar if model==20 else null,"active":false,"cruise":0.,
		"model":model,"axles":axles,"radius":spec[10],"angle":0.,"length":spec[3],"highway":false,"s":0.,"sign":1.,
		"lane":1.8,"shift":0.,"turn":null,"choice":0,"junction":null,"wreck":0.,"style":[.82,1.,1.16][i%3],
		"chasing":false,"replan":0.,"path":PackedVector3Array(),"cool":0.,"offset":1.8}

func nearest(values,x):
	var result=values[0]
	for v in values:
		if absf(v-x)<absf(result-x):result=v
	return result

func belt_pose(c):
	var length=city.belt.get_baked_length()
	c.s=fposmod(c.s,length)
	var p=city.belt.sample_baked(c.s)
	var tangent=(city.belt.sample_baked(fposmod(c.s+2,length))-city.belt.sample_baked(fposmod(c.s-2,length))).normalized()
	c.dir=tangent*c.sign
	return p+c.dir.cross(Vector3.UP)*c.offset

func locate():
	belt_s=city.belt.get_closest_offset(player.position)
	on_belt=city.belt.sample_baked(belt_s).distance_to(player.position)<105

var emergency_time=0.
var crash_site=Vector3.ZERO
var responder=null
var empty_bikes={}
var smashed={}
func dismount(c):
	if c.get("empty",false):return
	c.empty=true
	c.speed=0.
	c.goal=0.
	if not empty_bikes.has(c.model):
		var maker=preload("res://src/models.gd").new()
		maker.rider=false
		empty_bikes[c.model]=maker.build(c.model)
	c.node.get_child(0).mesh=empty_bikes[c.model]

func eject(c,aim):
	if c.empty:return
	dismount(c)
	crowd.sample.resize(crowd.PARTS)
	crowd.pose_person(0,c.node.global_transform.translated(c.node.basis.x*.56+Vector3.UP*.16),2,1,0.,0.,rider_buffer,true)
	var trunk=crowd.articulate(-1,aim*3.+c.node.basis.x*2.,Vector3.ZERO,0)
	crowd.sample.clear()
	get_tree().create_timer(10,false).timeout.connect(trunk.get_parent().queue_free)

var rider_buffer=MultiMesh.new()
func bullet(hit,aim):
	var node=hit.collider
	if node==player and not player.bike:
		player.shell.dent(player.to_local(hit.position),11.5)
		return
	if not index_by_body.has(node):return
	var c=fleet[index_by_body[node]]
	if c.model>=30:
		if node.to_local(hit.position).y>.7:eject(c,aim)
		return
	if c.bar:police.impact()
	var spec=models.SPECS[c.model]
	var local=node.to_local(hit.position)
	var seat=Vector3(-spec[2]*.215,lerpf(spec[4],spec[5],.53),spec[7]*spec[3]+.36)
	var near=Geometry3D.get_closest_point_to_segment(seat,local,node.basis.inverse()*aim*12.+local)
	if local.y>=spec[4]-.14 and not c.empty and near.distance_to(seat)<.31:
		c.empty=true
		c.goal=0.
		c.speed=0.
		c.chasing=false
		c.node.get_node("Driver").hide()
		if c.bar:police.escalate(2)
	if c.broken:return
	if node.to_local(hit.position).y<spec[4]-.14:return
	c.broken=true
	node.get_node('Window').hide()
	for i in 7:
		var chip=crowd.Debris.body(self,Transform3D(Basis.IDENTITY,hit.position-aim*.13),Vector3(.048,.014,.061),.04,Vector3(randf_range(-2,2),1.6,randf_range(-2,2)),1.6)
		chip.collision_layer=0
		crowd.Debris.block(chip,chip.global_transform.scaled_local(Vector3(.048,.014,.061)),Color("96bfd8"))

func activate(c,q,vel):
	c.reverse_time=0.
	c.empty=false
	c.broken=false
	if c.model<30:
		c.node.get_node('Driver').show()
		c.node.get_node('Window').show()
	else:c.node.get_child(0).mesh=designs[c.model]
	c.node.transform=Transform3D(Basis.looking_at(c.dir),q)
	c.node.reset_physics_interpolation()
	c.node.collision_layer=4
	c.node.show()
	c.active=true
	c.persona=["Cautious","Lawful","Rushed","Nervous"][c.id%4]
	c.style=[.81,1.,1.16,.94][c.id%4]
	c.cruise=vel*(1.22 if c.rescue else c.style)
	c.speed=c.cruise*.72
	c.goal=c.speed
	c.turn=null
	c.junction=null
	c.stopped=0.
	c.reserved=false
	c.cool=0.
	c.replan=0.

func available(c,q):
	for other in fleet:
		if other.active and other.id!=c.id and other.node.position.distance_squared_to(q)<pow(4+(other.length+c.length)*.5,2):return false
	return true

func spawn(c,initial):
	var p=get_parent().focus()
	c.active=false
	c.chasing=false
	c.wreck=0.
	c.node.hide()
	c.node.freeze=true
	c.reported=false
	c.node.collision_layer=0
	c.highway=on_belt
	for attempt in 42:
		var q
		if on_belt:
			c.sign=1. if c.id%2==0 else -1.
			c.offset=1.8+3.6*rng.randi_range(0,2)
			c.lane=c.offset
			var distance=rng.randf_range(24,315) if initial else rng.randf_range(230,376)
			if c.bar and initial:distance=64.+c.id%31
			c.s=belt_s+distance*(1 if rng.randi()%2 else -1)
			q=belt_pose(c)
			if not available(c,q):continue
			activate(c,q,31. if c.bar else rng.randf_range(22,33))
			return
		var d=DIRECTIONS[(c.id+attempt)%4]
		var vertical=d.z!=0
		var grid=city.X if vertical else city.Z
		var x=p.x if vertical else p.z
		var line=nearest(grid,x+rng.randf_range(-170,170))
		if attempt<4 and c.id<limit*.50:line=nearest(grid,x)
		var offset=1.8+3.6*rng.randi_range(0,int(city.half(line)/3.59)-1)
		q=Vector3(line,0,p.z) if vertical else Vector3(p.x,0,line)
		q+=d.cross(Vector3.UP)*offset+d*rng.randf_range(-203,203)
		if initial and attempt==0 and vertical and c.id<12:
			q=Vector3(line+offset*(-d.z),0,p.z-22-c.id*6)
		if initial and attempt==0 and city.half(line)>7 and vertical and c.id<12 and absf(p.x-line)<14:
			offset=[5.4,1.8,9.,5.4,1.8,9.][int(c.id/2)]
			q=Vector3(line+offset*(-d.z),0,p.z-[34,24,21,41,49,32][int(c.id/2)])
		if q.x<city.X[0] or q.x>city.X[-1] or q.z<city.Z[0] or q.z>city.Z[-1]:continue
		if q.distance_to(p)<(19 if initial else 138) or q.distance_to(p)>310:continue
		var along=q.z if vertical else q.x
		if absf(nearest(city.Z if vertical else city.X,along)-along)<19:continue
		if not available(c,q):continue
		c.dir=d
		c.lane=offset
		c.offset=offset
		activate(c,q,rng.randf_range(10,13) if city.half(line)<5 else rng.randf_range(14,18))
		return

func reinforce():
	for i in range(limit,fleet.size()):
		var reserve=fleet[i]
		if not reserve.active or (not reserve.chasing and reserve.node.position.distance_squared_to(get_parent().focus())>22500):
			spawn(reserve,true)
			return
	if fleet.size()>=limit+7:return
	var c=make_car(fleet.size(),true)
	if police.stars>=4:
		c.node.mass=2450
		c.node.get_child(0).material_override=paint.duplicate()
		c.node.get_child(0).material_override.albedo_color=Color("546a87")
		c.cruise=34.
		c.node.set_meta("special",true)
	fleet.append(c)
	spawn(c,true)

func rebuild():
	responder=null
	emergency_time=0.
	for c in fleet:
		remove_child(c.node)
		c.node.queue_free()
	fleet.clear()
	index_by_body.clear()
	police.reset()
	locate()
	limit=COUNTS[level] if enabled else 0
	for i in limit:
		var c=make_car(i,on_belt and i%17==0)
		fleet.append(c)
		spawn(c,true)
	crowd.rebuild(get_parent().focus(),WALKERS[level] if enabled else 0)
	refresh_signals()

func phase(vertical):
	return fmod(elapsed+(0. if vertical else 13.),26.)

func refresh_signals():
	var p=get_parent().focus()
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

func decide(c,p,d,vertical):
	var crossroad=null
	var remaining=INF
	for line in (city.Z if vertical else city.X):
		var dist=(line-p.z)*d.z if vertical else (line-p.x)*d.x
		if dist>0 and dist<remaining:
			remaining=dist
			crossroad=line
	if crossroad==null:return INF
	var line=nearest(city.X if vertical else city.Z,p.x if vertical else p.z)
	var center=Vector3(line,0,crossroad) if vertical else Vector3(crossroad,0,line)
	if c.junction!=center:
		c.junction=center
		c.choice=rng.randi_range(-1,1) if rng.randf()<.57 else 0
		if c.length>6 or remaining<15:c.choice=0
		if crossroad in [city.X.front(),city.X.back(),city.Z.front(),city.Z.back()]:c.choice=0
		if line in [city.X.front(),city.X.back(),city.Z.front(),city.Z.back()]:c.choice=0
	var stop=remaining-city.half(crossroad)-8.
	var t=phase(vertical)
	if stop>-.45 and (t>=11.5 or (t>=10 and stop>c.speed*.9)):
		c.goal=minf(c.goal,sqrt(maxf(0,11.*stop)))
	if c.choice and remaining<33.:
		c.goal=minf(c.goal,6.7)
		if remaining<=city.half(crossroad)+3. and remaining>3.:
			var exit_dir=d.cross(Vector3.UP)*c.choice
			var end=center+exit_dir*(city.half(line)+4)+exit_dir.cross(Vector3.UP)*1.8
			var control=p+d*maxf(1.,(end-p).dot(d))
			c.turn=[p,control,end,0.,maxf(4,p.distance_to(control)+control.distance_to(end)),exit_dir]
			c.choice=0
	return remaining

func change_lane(c,away):
	if c.cool>0 or c.turn!=null:return
	var right=c.dir.cross(Vector3.UP)
	var p=c.node.position
	var width=10.8 if c.highway else city.half(nearest(city.X,p.x) if absf(c.dir.z)>.5 else nearest(city.Z,p.z))
	var target=c.lane+(3.6 if away else -3.6)
	if target<1 or target>width:return
	var offset=right*(target-c.offset)
	for other in fleet:
		if not other.active or other.id==c.id:continue
		var gap=other.node.position-p-offset
		if absf(gap.dot(right))<2.6 and absf(gap.dot(c.dir))<maxf(14,c.speed*.82):return
	if (player.position-p-offset).length()<13:return
	c.lane=target
	c.cool=4.
	changes+=1

func plan(c):
	var p=c.node.position
	var d=c.dir
	var delta=player.position-p
	c.goal=c.cruise
	if c.turn!=null:c.goal=6.
	var remain=INF
	if not c.highway and c.turn==null:remain=decide(c,p,d,d.z!=0)
	if emergency_time>0 and p.distance_squared_to(crash_site)<1100:
		c.goal=minf(c.goal,4.8)
	if c.persona=="Nervous":c.goal*=.9+.09*sin(elapsed*1.72+c.id)
	var side=d.cross(Vector3.UP)
	var ahead=delta.dot(d)
	if absf(delta.dot(side))<2.12 and absf(delta.y)<2.5 and ahead>0:
		c.goal=minf(c.goal,maxf(0,(ahead-4.-c.length*.5)*.8))
	if not c.highway:
		for person in crowd.people:
			if person[7]>crowd.clock:continue
			var offset=person[8]-p
			var distance=offset.dot(d)
			if distance>0 and distance<30 and absf(offset.dot(side))<1.46:
				c.goal=minf(c.goal,maxf(0,(distance-3.8)*.79))
	var pass_slow=false
	var blocked=false
	var clearance=INF
	var yield_right=false
	for other in local_fleet(p):
		if other.id==c.id or not other.active:continue
		var gap=other.node.position-p
		if gap.length_squared()>3600:continue
		ahead=gap.dot(d)
		if (other.chasing or other.rescue) and ahead<0 and absf(gap.dot(side))<4.2:
			yield_right=true
			c.goal=minf(c.goal,c.cruise*.48)
		if ahead<=0 or absf(gap.dot(side))>2.1:continue
		# Let crossing queues drain in stable order, preserving a hard clearance.
		if absf(other.dir.dot(d))<.65 and other.speed<.5 and c.stopped>1. and c.id<other.id:
			if absf(gap.dot(side))>1.6 or ahead>(c.length+other.length)*.5+.25:continue
		var space=ahead-(.65 if c.stopped>1. else (3.4 if c.persona=="Cautious" else 2.2))-(c.length+other.length)*.5
		c.goal=minf(c.goal,maxf(0,space*.79*c.style))
		if space<24 and other.speed<c.cruise*.85:pass_slow=true
		clearance=minf(space,clearance)
		if space<2:blocked=true
	if blocked and c.stopped>3.1+(c.id%7)*.29 and (c.turn!=null or c.goal>0 or phase(d.z!=0)<10.):
		unstick(c)
	if blocked and c.stopped>2 and remain>24:
		change_lane(c,c.lane<3)
		if c.lane!=c.offset and clearance>.2:c.goal=maxf(c.goal,.75)
	if remain>33 and c.turn==null:
		if yield_right:change_lane(c,true)
		elif pass_slow and c.style>=1:change_lane(c,c.lane<3)
		elif c.style>1 and rng.randf()<.008:change_lane(c,c.lane<3)

func travel(c,dt):
	if c.reverse_time>0:
		c.reverse_time-=dt
		c.goal=0.
		if c.turn!=null:c.turn[3]=maxf(0,c.turn[3]-1.5*dt/c.turn[4])
		else:c.node.position-=c.dir*dt*1.5
		if c.reverse_time<=0:c.goal=1.
	c.stopped=c.stopped+dt if c.speed<.6 else 0.
	c.speed=move_toward(c.speed,c.goal,dt*(3.3*c.style if c.goal>c.speed else 10.))
	var dist=c.speed*dt
	var old=c.offset
	c.offset=move_toward(old,c.lane,dt*minf(2.15,c.speed*.22))
	if c.highway:
		c.s+=dist*c.sign
		c.node.position=belt_pose(c)
	elif c.turn!=null:
		var curve=c.turn
		curve[3]=minf(1.,curve[3]+dist/curve[4])
		var t=curve[3]
		var u=curve[0].lerp(curve[1],t)
		var v=curve[1].lerp(curve[2],t)
		c.node.position=u.lerp(v,t)
		c.dir=(v-u).normalized()
		if t>=1:
			c.dir=curve[5]
			c.turn=null
			c.lane=1.8
			c.offset=1.8
			turns+=1
	else:
		c.node.position+=c.dir*dist+c.dir.cross(Vector3.UP)*(c.offset-old)
	c.node.basis=Basis.looking_at(c.dir)

func impact(c):
	if c.wreck>0:return
	if c.model>=30 and not c.empty:
		var momentum=c.speed
		eject(c,c.dir*maxf(1.,momentum*.29))
		c.speed=momentum
	c.wreck=7.
	crowd.alarm(c.node.position,23.)
	if emergency_time<=0 and not c.rescue:
		crash_site=c.node.position
		var nearest=INF
		for unit in fleet:
			if unit.active and unit.rescue and unit.wreck<=0:
				var dist=unit.node.position.distance_squared_to(crash_site)
				if dist<nearest:
					nearest=dist
					responder=unit
		if responder!=null:
			emergency_time=24.
			responder.path=police.nav.route(responder.node.position,crash_site)
	c.node.collision_mask=7
	c.node.freeze=false
	c.node.linear_velocity=c.dir*c.speed
	c.node.angular_velocity=Vector3.ZERO
	c.node.sleeping=false
	c.node.contact_monitor=true
	c.node.max_contacts_reported=5

func check_contact(c,delta):
	var v=player.linear_velocity-c.dir*c.speed
	if v.length()<.45 or delta.dot(v)>0:return
	var projected=delta+v*clampf(-delta.dot(v)/v.length_squared(),0,.055)
	if absf(projected.dot(c.dir))<c.length*.5+2.18 and absf(projected.dot(c.dir.cross(Vector3.UP)))<1.97 and absf(projected.y)<1.9:
		impact(c)

func _physics_process(dt):
	if not enabled or level==0:return
	tick+=1
	elapsed+=dt
	if tick%24==0:
		locate()
		refresh_signals()
	var focus=get_parent().focus()
	if tick%4==0:crowd.step(dt*4,focus)
	police.step(dt)
	index_fleet()
	emergency_time=maxf(0,emergency_time-dt)
	if emergency_time<=0 and responder!=null:
		if responder.active and responder.wreck<=0:spawn(responder,false)
		responder=null
	for c in fleet:
		if not c.active:
			if c.id<limit and tick%180==c.id:spawn(c,false)
			continue
		var p=c.node.position
		var delta=player.position-p
		if c.wreck>0:
			c.wreck-=dt
			var contacts=c.node.get_colliding_bodies()
			if c.node.linear_velocity.length_squared()>36:
				for body in contacts:
					if index_by_body.has(body):
						var other=fleet[index_by_body[body]]
						if other.active and other.wreck<=0:
							impact(other)
							var push=(other.node.position-p).normalized()
							var impulse=push*minf(6000.,c.node.linear_velocity.length()*other.node.mass*.21)
							other.node.apply_central_impulse(impulse)
							c.node.apply_central_impulse(-impulse)
			if c.bar and player in contacts and not c.get("reported",false):
				police.impact()
				c.reported=true
			if c.wreck<=0:
				if p.distance_to(focus)<24:
					if c.node.linear_velocity.length()<.8 and c.node.basis.y.y>.75:
						c.node.freeze=true
						c.node.contact_monitor=false
						c.empty=true
						c.chasing=false
						c.speed=0.
						c.goal=0.
						if c.model<30:c.node.get_node("Driver").hide()
					else:c.wreck=1.
				else:
					c.reported=false
					spawn(c,false)
			continue
		if delta.length_squared()<121:check_contact(c,delta)
		if c.wreck>0:continue
		if not c.chasing and (p.distance_squared_to(focus)>(424*424 if c.highway else 310*310) or (not c.highway and (p.x<city.X[0] or p.x>city.X[-1] or p.z<city.Z[0] or p.z>city.Z[-1]))):
			spawn(c,false)
			continue
		if c.rescue:c.rescue.material_override.albedo_color=red if tick%58<29 else Color.WHITE
		c.cool-=dt
		var walker=get_parent().walker
		if c.get('reserved',false) or c.empty:continue
		if walker.visible:
			var offset=walker.position-p
			var distance=offset.dot(c.dir)
			if distance>0 and absf(offset.y)<1.9 and absf(offset.dot(c.dir.cross(Vector3.UP)))<1.53:
				var gap=distance-c.length*.5-.7
				if gap<c.speed*c.speed/20.+2:
					c.goal=0.
					c.speed=minf(c.speed,sqrt(maxf(0,gap*20.)))
					if gap<.06:continue
					travel(c,dt)
					continue
		if responder!=null and c.id==responder.id and not c.highway:
			ambulance(c,dt)
		elif c.chasing and not c.highway:
			police.pursue(c,dt)
		else:
			var period=10 if p.distance_squared_to(focus)<14400 or c.chasing else 25
			if tick%period==c.id%period:
				planning=true
				plan(c)
				planning=false
			if c.chasing:
				if delta.dot(c.dir)<-10:
					c.sign=-c.sign
					c.dir=-c.dir
					c.offset=-c.offset
				c.goal=minf(39.+police.stars*2,maxf(0,(delta.length()-6)*1.7))
			travel(c,dt)
		c.angle=fmod(c.angle-c.speed*dt/c.radius,TAU)
		if delta.length_squared()<115*115 and tick%2==0:
			for axle in c.axles:axle.rotation.x=c.angle

func ambulance(c,dt):
	var p=c.node.position
	while c.path.size() and p.distance_to(c.path[0])<6:c.path.remove_at(0)
	var goal=c.path[0] if c.path.size() and p.distance_to(crash_site)>22 else crash_site
	var delta=(goal-p).slide(Vector3.UP)
	if delta.length_squared()<.04:return
	var angle=c.dir.signed_angle_to(delta.normalized(),Vector3.UP)
	c.dir=c.dir.rotated(Vector3.UP,clampf(angle,-dt*2.,dt*2.)).normalized()
	var limit=minf(19.,maxf(0.,p.distance_to(crash_site)-9.))
	if absf(angle)>.42:limit=minf(6.,limit)
	var eye=p+Vector3.UP
	var ray=PhysicsRayQueryParameters3D.create(eye,eye+c.dir*(4.+c.speed*.55),15,[c.node.get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(ray):limit=0.
	c.speed=move_toward(c.speed,limit,dt*10.)
	c.node.position+=c.dir*c.speed*dt
	c.node.basis=Basis.looking_at(c.dir)
