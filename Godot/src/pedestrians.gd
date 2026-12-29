extends Node3D
var people=[]
var first_pose=Transform3D.IDENTITY
var batch=MultiMeshInstance3D.new()
var clock=0.
var last=Vector3.INF
var random=RandomNumberGenerator.new()
var count=0
var city
const PARTS=24

func _ready():
	add_child(batch)
	random.seed=277
	for i in 30:catalog.append(outfit(i))
	var mesh=BoxMesh.new()
	mesh.material=StandardMaterial3D.new()
	mesh.material.vertex_color_use_as_albedo=true
	batch.multimesh=MultiMesh.new()
	batch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	batch.multimesh.use_colors=true
	batch.multimesh.mesh=mesh

func rebuild(pos,amount):
	people.clear()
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

func outfit(i):
	var skin=Color(["db9971","824a35","f5c29d","b47152","643d30"][i%5])
	var top=Color(["e67141","317688","c3a46e","812e46","31405b","638055","ebe1bf","785a96","23629b","d6ae29"][i%10]).darkened(.1*int(i/10.))
	var hair=Color(["281c19","b48249","49332a","282630","b7aaa0","8f4a32"][i%6])
	var pants=Color(["272838","41566d","726252","393e33"][i%4])
	var shoe=Color("f3eddc") if i%3 else Color("231e28")
	var ink=Color("271e24")
	return [top,skin,hair,top,top,pants,pants,shoe,shoe,hair,ink,ink,ink,ink,shoe,top,skin,skin,ink,shoe,pants,shoe,hair,ink]

func part(id,pose,pos,size,angle=0.):
	var result=pose*Transform3D(Basis(Vector3.RIGHT,angle).scaled_local(size),pos)
	if target==batch.multimesh:poses[id]=result
	target.set_instance_transform(id,result)

func pose_person(k,pose,id,state,stride,phase,output=null):
	target=output if output else batch.multimesh
	pose=pose.scaled_local(Vector3(1.,.945+.022*(id%6),1.))
	var running=state==19
	var lean=.24 if state in [2,17,19] else .06
	var width=.36 if id%2 else .43
	var torso=pose.translated_local(Vector3(0,.84,0)).rotated_local(Vector3.RIGHT,-lean)
	part(k,torso,Vector3(0,.31,0),Vector3(width,.62,.25))
	var head=torso.translated_local(Vector3(0,.76,0)).rotated_local(Vector3.UP,.76 if state==11 else (-.76 if state==12 else 0.))
	if state in [4,10,13,17]:head=head.rotated_local(Vector3.RIGHT,-.39)
	part(k+1,head,Vector3.ZERO,Vector3(.247,.29,.247))
	part(k+2,head,Vector3(0,.143,.024),Vector3(.27,.076+.02*(id%4),.26))
	part(k+9,head,Vector3(0,-.013,.111),Vector3(.26,.46 if id%2 else .18,.089))
	for j in 2:
		var s=j*2-1
		var swing=s*stride*(.87 if running else .39)
		var leg=pose.translated_local(Vector3(s*.105,.84,0)).rotated_local(Vector3.RIGHT,swing)
		part(k+5+j,leg,Vector3(0,-.38,0),Vector3(.163,.76,.19))
		part(k+7+j,leg,Vector3(0,-.758,-.049),Vector3(.175,.14,.29))
		var angle=-swing
		if j or state in [9,10,13,15]:
			match state:
				4,5,10,13,15:angle=1.03
				8:angle=2.7+.3*sin(phase)
				9:angle=.41
				14:angle=2.86
				16:angle=2.05
				6:angle=.02
		var arm=torso.translated_local(Vector3(s*(width*.5+.055),.55,0)).rotated_local(Vector3.RIGHT,angle)
		part(k+3+j,arm,Vector3(0,-.254,0),Vector3(.119,.51,.144))
		var hand=arm.translated_local(Vector3(0,-.554,0))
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
		part(k+10+j,head,Vector3(s*.058,.021,-.126),Vector3(.031,.028,.012))
		part(k+12+j,head.rotated_local(Vector3.BACK,s*(id%3-1)*.32),Vector3(s*.023,-.067,-.126),Vector3(.052,.012,.014))
	part(k+14,head,Vector3(0,.209,-.047),Vector3(.31,.062,.39) if id%4==0 else Vector3.ZERO)
	part(k+15,pose,Vector3(0,.849,0),Vector3(width+.04,.26 if id%3 else .095,.28))
	part(k+20,torso,Vector3(0,.31,.166),Vector3(.32,.44,.17) if state==7 else Vector3.ZERO)
	part(k+21,torso,Vector3(0,.44,-.128),Vector3(.29 if id%2 else .032,.068 if id%2 else .54,.012))
	part(k+22,head,Vector3(0,-.118,-.103),Vector3(.23,.095,.064) if id%6==2 else Vector3.ZERO)
	part(k+23,head,Vector3(0,.027,-.13),Vector3(.26,.064,.021) if id%7==0 else Vector3.ZERO)

func animate():
	for i in people.size():
		var p=people[i]
		var t=fmod(p[3]+clock*p[4],2*p[2])
		var dir=p[1] if t<p[2] else -p[1]
		var pose=Transform3D(Basis.looking_at(dir),p[0]+p[1]*minf(t,2*p[2]-t))
		if i==0:first_pose=pose
		p[8]=pose.origin
		if p[7]>clock:continue
		var phase=clock*(3.2+p[4]*1.96)+i
		pose.origin.y+=.034*absf(sin(phase))
		pose_person(i*PARTS,pose,p[6],p[5],sin(phase),phase)

func fall(i,velocity):
	var person=people[i]
	if person[7]>clock:return
	person[7]=clock+10
	falls+=1
	var group=Node3D.new()
	add_child(group)
	get_tree().create_timer(9,false).timeout.connect(group.queue_free)
	var bones=[]
	for j in PARTS:
		var idx=i*PARTS+j
		var pose=poses[idx]
		batch.multimesh.set_instance_transform(idx,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))
		if pose.basis.determinant()==0:continue
		var r
		if j==2:
			r=bones[1]
			bones.append(r)
		elif j<7:
			r=Debris.body(group,pose.orthonormalized(),pose.basis.get_scale(),30 if j==0 else 6,velocity.limit_length(15)*.64+Vector3.UP*2.7,0)
			bones.append(r)
			if j:
				var joint=PinJoint3D.new()
				group.add_child(joint)
				joint.global_position=pose.origin+pose.basis.y*(.46 if j>=3 else -.44)
				joint.node_a=joint.get_path_to(bones[0])
				joint.node_b=joint.get_path_to(r)
		else:r=bones[[5,6,1,1,1,1,1,1,0,3,4,4,4,0,0,1,1][j-7]]
		Debris.block(r,pose,catalog[person[6]][j])

func collide(n,v,dt):
	if v.length_squared()<3:return
	for i in people.size():
		var p=people[i]
		if p[7]>clock or n.position.distance_squared_to(p[8])>64:continue
		var local=n.to_local(p[8])
		if absf(local.x)<1.17 and absf(local.y)<1.45 and absf(local.z)<2.39+v.length()*dt*.5:fall(i,v)

func step(dt,pos):
	clock+=dt
	if pos.distance_squared_to(last)>140*140:rebuild(pos,count)
	else:animate()
	var traffic=get_parent()
	collide(traffic.player,traffic.player.linear_velocity,dt)
	for c in traffic.fleet:
		if c.active:collide(c.node,c.dir*c.speed,dt)
