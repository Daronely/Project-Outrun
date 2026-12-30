extends Node3D
var people=[]
var first_pose=Transform3D.IDENTITY
var batch=MultiMeshInstance3D.new()
var clock=0.
var last=Vector3.INF
var random=RandomNumberGenerator.new()
var count=0
var city
const PARTS=28

func _ready():
	add_child(batch)
	random.seed=277
	for i in 30:catalog.append(outfit(i))
	var cube=BoxMesh.new()
	cube.subdivide_width=2
	cube.subdivide_height=2
	cube.subdivide_depth=2
	var arrays=cube.surface_get_arrays(0)
	var points=arrays[Mesh.ARRAY_VERTEX]
	var normals=arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var inner=points[i].clamp(Vector3.ONE*-.29,Vector3.ONE*.29)
		normals[i]=(points[i]-inner).normalized()
		points[i]=inner+normals[i]*.21
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var skin=StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo=true
	mesh.surface_set_material(0,skin)
	batch.multimesh=MultiMesh.new()
	batch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	batch.multimesh.use_colors=true
	batch.multimesh.mesh=mesh

func rebuild(pos,amount):
	panic.clear()
	people.clear()
	frame=0
	count=amount
	last=pos
	var walks=[]
	for i in range(city.X.size()-1):
		for j in range(city.Z.size()-1):
			var x=city.X[i]+city.half(city.X[i])+2.9
			var xx=city.X[i+1]-city.half(city.X[i+1])-2.9
			var z=city.Z[j]+city.half(city.Z[j])+3.4
			var zz=city.Z[j+1]-city.half(city.Z[j+1])-3.4
			for side in [x,xx]:
				if absf(pos.x-side)<185 and z<pos.z+195 and zz>pos.z-195:
					walks.append([Vector3(side,.13,z),Vector3(side,.13,zz)])
			for side in [z,zz]:
				if absf(pos.z-side)<185 and x<pos.x+195 and xx>pos.x-195:
					walks.append([Vector3(x,.13,side),Vector3(xx,.13,side)])
	if walks.is_empty():amount=0
	poses.resize(amount*PARTS)
	batch.multimesh.instance_count=amount*PARTS
	for i in amount:
		var lane=walks[i%walks.size()]
		var step=(lane[1]-lane[0]).normalized()
		var length=lane[0].distance_to(lane[1])
		var state=random.randi_range(0,39)
		if state>=20:state%=12
		var id=i%30
		people.append([lane[0],step,length,random.randf()*length*2,SPEED[state],state,id,0.,Vector3.ZERO])
		for j in PARTS:batch.multimesh.set_instance_color(i*PARTS+j,catalog[id][j])
	animate()

const Debris=preload("res://src/debris.gd")
const STATES=["Stroll","Commute","Tired","Late","Phone","Coffee","Shopper","Hiker","Wave","Cold","Read","Look left","Look right","Text","Call","Carry","Drink","Head down","Power walk","Run"]
const SPEED=[.85,1.42,.73,1.87,1.05,1.25,1.18,1.53,1.19,1.27,.77,1.12,1.16,.94,1.18,1.15,.88,.92,2.1,3.8]
var catalog=[]
var falls=0
var poses=[]
var target
var sample=[]

func outfit(i):
	var skin=Color(["db9971","824a35","f5c29d","b47152","643d30"][i%5])
	var top=Color(["e67141","317688","c3a46e","812e46","31405b","638055","ebe1bf","785a96","23629b","d6ae29"][i%10]).darkened(.1*int(i/10.))
	var hair=Color(["281c19","b48249","49332a","282630","b7aaa0","8f4a32"][i%6])
	var pants=Color(["272838","41566d","726252","393e33"][i%4])
	var shoe=Color("f3eddc") if i%3 else Color("231e28")
	var ink=Color("271e24")
	var sleeve=skin if i%5 in [1,3] else top
	var shin=skin if i%4 in [0,1] else pants
	return [top,skin,hair,sleeve,sleeve,pants,pants,shoe,shoe,hair,ink,ink,ink,ink,shoe,top,skin,skin,ink,shoe,pants,shoe,hair,ink,shin,shin,skin if i%3 else sleeve,skin if i%3 else sleeve]

func part(id,pose,pos,size,angle=0.):
	var result=pose*Transform3D(Basis(Vector3.RIGHT,angle).scaled_local(size),pos)
	if target==batch.multimesh:poses[id]=result
	elif sample.size():sample[id]=result
	target.set_instance_transform(id,result)

func pose_person(k,pose,id,state,stride,phase,output=null,air=false,duck=0.):
	target=output if output else batch.multimesh
	pose=pose.scaled_local(Vector3(1.,.945+.022*(id%6),1.))
	var running=state==19
	var lean=(.24 if state in [2,17,19] else .06)+duck*.39
	var width=.36 if id%2 else .43
	var hip_height=.84-.44*duck
	var torso=pose.translated_local(Vector3(0,hip_height,0)).rotated_local(Vector3.RIGHT,-lean)
	part(k,torso,Vector3(0,.31,0),Vector3(width,.62,.25))
	var head=torso.translated_local(Vector3(0,.76,0)).rotated_local(Vector3.UP,.76 if state==11 else (-.76 if state==12 else 0.))
	if state in [4,10,13,17]:head=head.rotated_local(Vector3.RIGHT,-.39)
	part(k+1,head,Vector3.ZERO,Vector3(.227+.01*(id%5),.27+.012*(id%4),.247))
	part(k+2,head,Vector3(0,.143,.024),Vector3(.27,.076+.02*(id%4),.26))
	part(k+9,head,Vector3(0,-.013,.111),Vector3(.26,.46 if id%2 else .18,.089))
	for j in 2:
		var s=j*2-1
		var swing=s*stride*(.87 if running else .39)
		var leg=pose.translated_local(Vector3(s*.105,hip_height,0)).rotated_local(Vector3.RIGHT,swing*(1.-.71*duck)+1.14*duck)
		part(k+5+j,leg,Vector3(0,-.19,0),Vector3(.17,.398,.19))
		var knee=(1.16 if running else .46)*maxf(0,-s*cos(phase))
		knee=lerpf(knee,2.25,duck)
		if air:knee=1.04+s*.33
		leg=leg.translated_local(Vector3(0,-.38,0)).rotated_local(Vector3.RIGHT,-knee)
		part(k+24+j,leg,Vector3(0,-.185,0),Vector3(.145,.39,.163))
		part(k+7+j,leg,Vector3(0,-.378,-.049),Vector3(.175,.14,.29))
		var angle=-.96 if air else -swing
		if j or state in [9,10,13,15]:
			match state:
				4,5,10,13,15:angle=1.03
				8:angle=2.7+.3*sin(phase)
				9:angle=.41
				14:angle=2.86
				16:angle=2.05
				6:angle=.02
		if air:angle=.69+.42*s+.28*sin(phase)
		var arm=torso.translated_local(Vector3(s*(width*.5+.055),.55,0)).rotated_local(Vector3.RIGHT,angle)
		if air:arm=arm.rotated_local(Vector3.BACK,s*.85)
		part(k+3+j,arm,Vector3(0,-.132,0),Vector3(.132,.285,.148))
		arm=arm.translated_local(Vector3(0,-.261,0)).rotated_local(Vector3.RIGHT,.87 if running else (.21 if angle<.9 else .08))
		part(k+26+j,arm,Vector3(0,-.124,0),Vector3(.112,.269,.119))
		var hand=arm.translated_local(Vector3(0,-.287,0))
		part(k+16+j,hand,Vector3.ZERO,Vector3(.1,.12,.12))
		if j:
			var prop=Transform3D(pose.basis,hand.origin)
			if state==14:prop.origin=head.origin+pose.basis*Vector3(.144,-.055,0)
			if state==16:prop.origin=head.origin+pose.basis*Vector3(.062,-.148,-.15)
			var cup=state in [5,16]
			var phone=state in [4,13,14]
			var bag=state in [6,10,15]
			part(k+18,prop,Vector3(0,.083,-.044),Vector3(.09,.17,.028) if phone else (Vector3(.33,.31,.16) if bag else Vector3.ZERO))
			part(k+19,prop,Vector3(0,.052,-.057),Vector3(.102,.17,.1) if cup else Vector3.ZERO)
		part(k+10+j,head,Vector3(s*(.052+.003*(id%5)),.021,-.126),Vector3(.031,.028,.012))
		part(k+12+j,head.rotated_local(Vector3.BACK,s*(id%3-1)*.32),Vector3(s*.023,-.067,-.126),Vector3(.052,.012,.014))
	part(k+14,head,Vector3(0,.209,-.047),Vector3(.31,.062,.39) if id%4==0 else Vector3.ZERO)
	part(k+15,pose,Vector3(0,hip_height+.009,0),Vector3(width+.04,.26 if id%3 else .095,.28))
	part(k+20,torso,Vector3(0,.31,.166),Vector3(.32,.44,.17) if state==7 else Vector3.ZERO)
	part(k+21,torso,Vector3(0,.44,-.128),Vector3(.16,.047,.009))
	part(k+22,head,Vector3(0,-.118,-.103),Vector3(.23,.095,.064) if id%6==2 else Vector3.ZERO)
	part(k+23,head,Vector3(0,.027,-.13),Vector3(.26,.064,.021) if id%7==0 else Vector3.ZERO)

var panic={}
var frightened=0
func alarm(origin,radius,aim=Vector3.ZERO):
	for i in people.size():
		var p=people[i]
		var gap=p[8]-origin
		if gap.length()>radius or p[7]>clock:continue
		if aim!=Vector3.ZERO and gap.normalized().dot(aim)<.86:continue
		if not panic.has(i):
			frightened+=1
			var audio=get_parent().get_parent().audio
			if gap.length()<15 and not audio.gasp.playing and not get_parent().get_parent().sim:
				audio.gasp.global_position=p[8]+Vector3.UP*1.5
				audio.gasp.volume_db=linear_to_db(maxf(.0001,audio.volume*.82))
				audio.gasp.pitch_scale=.88+(i%6)*.045
				audio.gasp.play()
			var distance=clampf((p[8]-p[0]).dot(p[1]),0.,p[2])
			p[3]=(distance if gap.dot(p[1])>=0 else 2*p[2]-distance)-clock*p[4]
		panic[i]=clock+4.
var frame=0
func animate():
	frame+=1
	for i in people.size():
		var p=people[i]
		if panic.has(i):
			if panic[i]<clock:panic.erase(i)
			else:p[3]+=(4.8-p[4])*animation_dt
		var t=fposmod(p[3]+clock*p[4],2*p[2])
		var dir=p[1] if t<p[2] else -p[1]
		var pose=Transform3D(Basis.looking_at(dir),p[0]+p[1]*minf(t,2*p[2]-t))
		if i==0:first_pose=pose
		p[8]=pose.origin
		if p[7]>clock:continue
		if frame>1 and i%3!=frame%3 and pose.origin.distance_squared_to(get_parent().get_parent().focus())>4900:
			if pose.origin.distance_squared_to(get_parent().get_parent().focus())>12100 or get_parent().get_parent().rig.is_position_behind(pose.origin):continue
		var phase=clock*(11. if panic.has(i) else 3.2+p[4]*1.96)+i
		pose.origin.y+=.034*absf(sin(phase))
		pose_person(i*PARTS,pose,p[6],19 if panic.has(i) else p[5],sin(phase),phase)

func ground_mark(pos,radius):
	var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.32,pos-Vector3.UP*5.,1))
	if not hit or hit.normal.y<.75:return null
	var mark=MeshInstance3D.new()
	mark.mesh=CylinderMesh.new()
	mark.mesh.height=.003
	mark.mesh.top_radius=radius
	mark.mesh.bottom_radius=radius
	mark.material_override=StandardMaterial3D.new()
	mark.material_override.albedo_color=Color("731e26")
	add_child(mark)
	mark.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,hit.normal)),hit.position+hit.normal*.004)
	mark.scale.z=1.28
	var fade=create_tween()
	fade.tween_interval(18)
	fade.tween_property(mark,"scale",Vector3(.001,.001,.001),2)
	fade.tween_callback(mark.queue_free)
	return mark

var last_bone=-1
func fall(i,velocity,offset=Vector3.ZERO,bone=-1):
	var person=people[i]
	if person[7]>clock:return
	person[7]=clock+10
	falls+=1
	last_bone=bone
	var body=articulate(i,velocity if bone<0 else velocity*.14,offset,bone)
	if bone<0:alarm(person[8],18.)
	get_tree().create_timer(9,false).timeout.connect(body.get_parent().queue_free)
	if velocity.length()>13:ground_mark(person[8],.204)

func player_fall(w,velocity):
	sample.resize(PARTS)
	pose_person(0,w.global_transform,2,19,sin(w.gait),w.gait,w.avatar.multimesh,true)
	var trunk=articulate(-1,velocity,Vector3.ZERO)
	sample.clear()
	trunk.angular_velocity=w.basis.x*-9.
	return trunk

func articulate(i,velocity,offset,bone=-1):
	var group=Node3D.new()
	add_child(group)
	var bones={}
	for j in [0,1,3,4,5,6,24,25,26,27,2,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23]:
		var idx=i*PARTS+j
		var pose=poses[idx].translated(offset) if i>=0 else sample[j]
		if i>=0:batch.multimesh.set_instance_transform(idx,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))
		if pose.basis.determinant()==0:continue
		var r
		if (j<7 and j!=2) or j>=24:
			r=Debris.body(group,pose.orthonormalized(),pose.basis.get_scale(),30 if j==0 else 6,velocity.limit_length(15)*.64+Vector3.UP*(.12 if bone>=0 else 1.65),0)
			r.collision_mask=1 if i<0 else 7
			if i<0:r.collision_layer=0
			if bone>=0:
				r.angular_velocity=Vector3.ZERO
				if j==bone:
					r.linear_velocity+=velocity.normalized()*(3.85 if j==1 else 2.8)
					r.angular_velocity=Vector3.UP.cross(velocity).limit_length(6.)
			r.angular_damp=3.5
			r.linear_damp=.48
			bones[j]=r
			if j:
				var joint=PinJoint3D.new()
				group.add_child(joint)
				joint.global_position=pose.origin+pose.basis.y*(.46 if j>=3 else -.44)
				joint.set_param(PinJoint3D.PARAM_BIAS,.19)
				var parent=[5,6,3,4][j-24] if j>=24 else 0
				joint.node_a=joint.get_path_to(bones[parent])
				joint.node_b=joint.get_path_to(r)
		else:r=bones[1 if j==2 else [24,25,1,1,1,1,1,1,0,26,27,27,27,0,0,1,1][j-7]]
		Debris.block(r,pose,Color("792733") if j==0 and velocity.length()>13 else (catalog[people[i][6]][j] if i>=0 else get_parent().get_parent().walker.colors[j]))
	return bones[0]

func collide(n,v,dt):
	if v.length_squared()<3:return
	for i in people.size():
		var p=people[i]
		if p[7]>clock or n.position.distance_squared_to(p[8])>64:continue
		var local=n.to_local(p[8])
		if absf(local.x)<1.17 and absf(local.y)<1.45 and absf(local.z)<2.39+v.length()*dt*.5:
			var side=1 if local.x>=0 else -1
			var outward=n.basis.x*side
			var push=outward*maxf(0,1.48-absf(local.x))
			if absf(local.z)>1.65:push=n.basis.z*signf(local.z)*maxf(0,2.77-absf(local.z))
			fall(i,v.limit_length(22)+outward*10,push)

var animation_dt=.04
func step(dt,pos):
	animation_dt=dt
	clock+=dt
	if pos.distance_squared_to(last)>140*140:rebuild(pos,count)
	else:animate()
	var traffic=get_parent()
	collide(traffic.player,traffic.player.linear_velocity,dt)
	for c in traffic.fleet:
		if c.active and c.node.position.distance_squared_to(pos)<240*240:collide(c.node,c.dir*c.speed,dt)

func single(colors):
	var result=MultiMesh.new()
	result.transform_format=MultiMesh.TRANSFORM_3D
	result.use_colors=true
	result.mesh=batch.multimesh.mesh
	result.instance_count=PARTS
	for i in PARTS:result.set_instance_color(i,colors[i])
	return result
