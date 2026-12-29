extends Node3D
# A single instanced mesh for the visible walkers. No colliders.
var people=[]
var first_pose=Transform3D.IDENTITY
var batch=MultiMeshInstance3D.new()
var clock=0.
var last=Vector3.INF
var random=RandomNumberGenerator.new()
var count=0
var city
const PARTS=9

func _ready():
	add_child(batch)
	random.seed=277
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
	batch.multimesh.instance_count=amount*PARTS
	for i in amount:
		var lane=walks[i%walks.size()]
		var step=(lane[1]-lane[0]).normalized()
		var length=lane[0].distance_to(lane[1])
		people.append([lane[0],step,length,random.randf()*length*2,random.randf_range(1.05,1.7)])
		var skin=[Color("d99f79"),Color("86533d"),Color("f0c4a4")][i%3]
		var shirt=Color.from_hsv(random.randf(),.55,.76)
		for j in PARTS:batch.multimesh.set_instance_color(i*PARTS+j,[shirt,skin,Color("28212a"),shirt,shirt,Color("334458"),Color("334458"),Color("20242c"),Color("20242c")][j])
	animate()

func part(id,pose,pos,size,angle=0.):
	batch.multimesh.set_instance_transform(id,pose*Transform3D(Basis(Vector3.RIGHT,angle).scaled_local(size),pos))

func animate():
	for i in people.size():
		var p=people[i]
		var t=fmod(p[3]+clock*p[4],2*p[2])
		var dir=p[1] if t<p[2] else -p[1]
		var pose=Transform3D(Basis.looking_at(dir),p[0]+p[1]*minf(t,2*p[2]-t))
		if i==0:first_pose=pose
		var stride=sin((clock*p[4]+i)*5)
		var k=i*PARTS
		part(k,pose,Vector3(0,1.14,0),Vector3(.41,.64,.26))
		part(k+1,pose,Vector3(0,1.615,0),Vector3(.247,.29,.247))
		part(k+2,pose,Vector3(0,1.761,.024),Vector3(.27,.105,.25))
		for j in 2:
			var s=j*2-1
			part(k+3+j,pose,Vector3(s*.254,1.13,s*stride*.14),Vector3(.11,.59,.14),-s*stride*.5)
			part(k+5+j,pose,Vector3(s*.116,.47,-s*stride*.145),Vector3(.165,.77,.19),s*stride*.39)
			part(k+7+j,pose,Vector3(s*.116,.08,-.05-s*stride*.29),Vector3(.18,.14,.29))

func step(dt,pos):
	clock+=dt
	if pos.distance_squared_to(last)>140*140:rebuild(pos,count)
	else:animate()
