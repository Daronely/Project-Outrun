extends Node3D
# X east, -Z north. Road paint and architecture share instanced block batches.
const X=[-1370,-1250,-1100,-940,-760,-605,-465,-340,-220,-114,0,122,244,360,460,560,675,780,955]
const Z=[-1390,-1220,-1070,-910,-760,-625,-480,-365,-245,-160,0,105,210,360,525,720,920]
const ROUTE=[Vector3(0,0,20),Vector3(0,0,-160),Vector3(0,0,-450),Vector3(-36,0,-480),Vector3(-760,0,-480),Vector3(-1220,0,-480),Vector3(-1250,0,-520),Vector3(-1250,0,-1040),Vector3(-1210,0,-1070),Vector3(0,0,-1070),Vector3(745,0,-1070),Vector3(780,0,-1035),Vector3(780,0,185),Vector3(742,0,210),Vector3(25,0,210),Vector3(0,0,171),Vector3(0,0,20)]
const SITES=[
	["Central avenue",3,74,0],["Acceleration strip",-1500,1210,-90],["Slalom",-1510,1300,-90],
	["Skidpan",-943,1520,-90],["Suspension",-720,1370,-90],["Launch ramp",-720,1500,-90],
	["Wet asphalt",-720,1650,-90],["Hill climb",150,1400,-90],["West tunnel",-1540,3,90],
	["Express loop",200,1813,-90],["Skyline ridge",1090,920,-90],["North district",3,-900,0],
	["Hairpins",782,1010,180],["Freight yard",-1253,66,0],["Dock parking",-1648,255,-90],["West viaduct",-1560,-910,180]]
const ROAD=Color("454b55")
const CHALK=Color("f1ebda")
const YELLOW=Color("ffc15a")
const CURB=Color("b8bcc1")
const RAIL=Color("687488")
var seed_value=28757
var batches={}
var cells={}
var edges=[]
var nodes={}
var buildings=[]
var paint=StandardMaterial3D.new()
var boxmesh=BoxMesh.new()
var last=Vector3(9000,0,0)
var asphalt
var floor_body=StaticBody3D.new()
var quality=1
var network_ok=false

func half(n):
	return 10.8 if n==0 else (7.2 if n in [-1250,-1070,-480,780,210,920] else 4.1)

func cuboid(pos:Vector3,size:Vector3,col:Color,collision=false,basis=Basis.IDENTITY,body=floor_body):
	var key=Vector2i(floori(pos.x/220.),floori(pos.z/220.))
	if not batches.has(key): batches[key]=[]
	var transform3=Transform3D(basis.scaled_local(size),pos)
	if recording!=null:recording.parts.append([key,batches[key].size(),transform3,col])
	batches[key].append([transform3,col])
	if collision:
		var shape=BoxShape3D.new()
		shape.size=size
		var owner=body.create_shape_owner(body)
		body.shape_owner_set_transform(owner,Transform3D(basis,pos))
		body.shape_owner_add_shape(owner,shape)

func stripe(a:Vector3,b:Vector3,width=.15,col=CHALK,h=.012):
	var delta=b-a
	if delta.length()<.01:return
	cuboid((a+b)*.5+Vector3.UP*h,Vector3(width,.009,delta.length()),col,false,Basis.looking_at(delta.normalized()))

func link(a,b,lanes=2,limit=50):
	var i=Vector3i((a*10).round())
	var j=Vector3i((b*10).round())
	if i==j:return
	if not nodes.has(i):nodes[i]=[]
	if not nodes.has(j):nodes[j]=[]
	nodes[i].append(j)
	nodes[j].append(i)
	edges.append([a,b,lanes,limit,true])

func validate():
	var todo=[Vector3i.ZERO]
	var seen={}
	while todo:
		var p=todo.pop_back()
		if seen.has(p): continue
		seen[p]=true
		todo.append_array(nodes[p])
	network_ok=seen.size()==nodes.size()
	print("Road graph ",seen.size(),"/",nodes.size()," nodes, ",edges.size()," links")
	if not network_ok:push_error("Disconnected road junctions")

func street(a,b,w,margin_a,margin_b):
	var d=(b-a).normalized()
	var r=d.cross(Vector3.UP)
	var lanes=2*int(w/3.59)
	link(a,b,lanes,70 if lanes>=4 else 45)
	a+=d*(margin_a+2)
	b-=d*(margin_b+2)
	if lanes==2 and posmod(roundi(a.x+a.z+b.x),3)==1:
		for k in range(-3,4):
			var mark=a+r*k*.9
			stripe(mark,mark+d*2.7,.39,CHALK)
	if lanes>=4:
		for end in [a,b]:
			var forward=d if end==b else -d
			var right=forward.cross(Vector3.UP)
			var line=end-forward*4.25
			stripe(line+right*.4,line+right*(w-.4),.27)
			for lane in range(int(lanes/2)):
				var tip=end-forward*12+right*(1.8+3.6*lane)
				stripe(tip,tip-forward*4.5,.26)
				for k in [-1,1]:stripe(tip,tip-forward*1.65+right*.72*k,.24)
		for k in range(1,int(w/.95)):
			for s in [-1,1]:
				var u=b+r*s*k*.95
				stripe(u,u-d*2.7,.45)
	for s in [-1,1]:
		var offset=r*s*(w-.2)
		stripe(a+offset,b+offset,.15)
		stripe(a+r*s*.13,b+r*s*.13,.103,YELLOW)
		for j in range(1,lanes/2):
			for t in range(0,int(a.distance_to(b))-4,11):
				var u=a+d*t+r*j*s*3.6
				stripe(u,u+d*4,.135)
		if lanes>=4:
			for k in range(1,int(w/.95)):
				var u=a+r*s*k*.95
				stripe(u,u+d*2.7,.45)


func tower(p:Vector3,s:Vector3,c:Color,style:int):
	cuboid(p,s+Vector3(.51,0,.51),c,true)
	if minf(s.x,s.z)>14. and s.y>13. and DisplayServer.get_name()!="headless":
		var blocker=OccluderInstance3D.new()
		blocker.occluder=BoxOccluder3D.new()
		blocker.occluder.size=s-Vector3.ONE*.5
		blocker.position=p
		add_child(blocker)
	var y=s.y*.5
	var dark=c.lerp(Color("193449"),.66)
	var accent=[Color("e58549"),Color("36858e"),Color("ede1bb"),Color("b05245")][posmod(int(p.x+p.z),4)]
	# Ground floor windows, recessed entry canopy and facade fins.
	cuboid(p+Vector3.UP*(1.59-y),Vector3(s.x+.17,2.77,s.z+.17),dark)
	cuboid(p+Vector3.UP*(3.28-y),Vector3(s.x+.92,.28,s.z+.92),accent)
	for side in [-1,1]:
		for t in range(3,int(s.z),10):
			cuboid(p+Vector3(side*(s.x*.5+.17),0,t-s.z*.5),Vector3(.32,s.y,.36),c.lightened(.14))
		for t in range(3,int(s.x),11):
			cuboid(p+Vector3(t-s.x*.5,0,side*(s.z*.5+.17)),Vector3(.36,s.y,.32),c.lightened(.08))
		cuboid(p+Vector3(side*(s.x*.5+.4),2.-y,0),Vector3(.85,3.8,5.),Color("233442"),true)
		cuboid(p+Vector3(side*(s.x*.5+.9),3.93-y,0),Vector3(1.95,.22,6.1),accent)
	if style==1:
		cuboid(p+Vector3.UP*(y+.72),Vector3(s.x*.73,1.44,s.z*.65),dark)
	if style==2:
		for side in [-1,1]:
			var stack=p+Vector3(side*s.x*.28,y+4,side*s.z*.27)
			cuboid(stack,Vector3(2.2,10,2.2),Color("8f5746"))
			for band in [1,3,5]:cuboid(stack+Vector3.UP*band,Vector3(2.32,.68,2.32),CHALK)
			for bay in range(1,4):
				var door=p+Vector3(side*(s.x*.5+.32),2.2-y,(bay-2)*9)
				cuboid(door,Vector3(.27,4.4,6.2),RAIL,true)
				cuboid(door+Vector3.UP*2.35,Vector3(.91,.25,6.8),YELLOW)
		cuboid(p+Vector3.UP*y,Vector3(s.x+1,1.15,s.z+1),dark)
		return
	for lev in range(4,int(s.y)-1,6 if style==1 else 4):
		cuboid(p+Vector3.UP*(lev-y),Vector3(s.x+.12,1.28,s.z+.12),dark)
	if s.y>24:
		for side in [-1,1]:
			cuboid(p+Vector3(side*(s.x*.5-.85),0,0),Vector3(1.42,s.y+.6,s.z+.4),c.lightened(.11))
		cuboid(p+Vector3.UP*(y+1),Vector3(s.x*.68,2,s.z*.74),dark)
		cuboid(p+Vector3.UP*(3-y),Vector3(s.x+.8,.49,s.z+.8),Color("323b49"))

func block(i,j,rng):
	var west=X[i]+half(X[i])+.8
	var east=X[i+1]-half(X[i+1])-.8
	var north=Z[j]+half(Z[j])+.8
	var south=Z[j+1]-half(Z[j+1])-.8
	var industrial=i<4
	var homes=j<=3
	var rows=1 if industrial else (4 if homes else 2)
	var w=(east-west)*.5-3
	var d=(south-north)/rows
	for s in [0,1]:
		var x=west+.5*w+s*(w+6)
		var center=Vector3(x,.065,(north+south)*.5)
		cuboid(center,Vector3(w,.13,south-north),CURB,true)
		var side=1 if s==1 else -1
		var edge=x+side*(w*.5-1.25)
		for k in rows:
			var z=north+d*(k+.5)
			if (industrial and s==1) or rng.randf()<.115:
				for n in range(1,int(d*.31)):
					stripe(Vector3(edge,.13,north+d*k+n*3),Vector3(edge-6*side,.13,north+d*k+n*3))
				continue
			var h=rng.randf_range(24,102) if not homes else rng.randf_range(6,15)
			if industrial:h=rng.randf_range(9,17)
			var col=[Color("8099a7"),Color("d3c3a9"),Color("748a9d"),Color("b18873"),Color("a7b3b0")][(i+j+k+s)%5].lightened(rng.randf_range(0,.22))
			var size=Vector3(w-(19 if homes else 9),h,d-(23 if industrial else 9))
			tower(Vector3(x,h*.5,z),size,col,2 if industrial else (1 if homes else 0))
			if (i+j+k+s)%3==0 and size.z>11:
				var brand=(i*5+j*3+k+s)%8
				var hue=[Color("267976"),Color("b94a36"),Color("405b89"),Color("734670")][brand%4]
				var facade=Vector3(x+side*(size.x*.5+.38),3.83,z)
				var nameplate=["BEAN LAB","NORTH BAKERY","OCEAN MART","VINYL","URBAN FIT","SORA RAMEN","STUDIO 8","PARK DELI"][brand]
				if industrial:nameplate="DOCK   /   "+str(j*10+k)
				signboard(facade,nameplate,side,hue,8.5)
				cuboid(facade+Vector3(side*.58,-.84,0),Vector3(1.65,.18,8.65),hue)
				for m in [-1,1]:
					cuboid(facade+Vector3(0,-2.36,m*2.52),Vector3(.14,2.65,3.02),Color("456176"))
					cuboid(facade+Vector3(.09*side,-1.23,m*2.52),Vector3(.04,.087,2.84),Color("ffde9a"))
		for k in range(0,int(south-north)-8,41):
			var q=Vector3(edge,0,north+6+k)
			if not industrial and (i*3+j*7+s+k)%5==0:
				var seat=q+Vector3(-side*.28,.52,8)
				prop(seat-Vector3.UP*.15,Vector3(.58,.55,1.82),42)
				cuboid(seat,Vector3(.58,.14,1.82),Color("986747"))
				for leg in [-1,1]:cuboid(seat+Vector3(0,-.17,.65*leg),Vector3(.47,.35,.17),RAIL)

			if not industrial and q.z+19<south:
				var tree=q+Vector3(-side*.65,0,17)
				prop(tree+Vector3.UP*2.35,Vector3(.68,4.5,.68),950)
				cuboid(tree+Vector3.UP*.29,Vector3(1.7,.34,2.4),Color("798890"))
				cuboid(tree+Vector3.UP*1.95,Vector3(.25,3.35,.25),Color("63493b"))
				cuboid(tree+Vector3.UP*3.58,Vector3(2.84,2.46,3.3),Color("44765a"),false,Basis(Vector3.UP,.27))
				cuboid(tree+Vector3(.2,4.92,0),Vector3(2.18,1.56,2.48),Color("76a263"),false,Basis(Vector3.UP,-.31))
			prop(q+Vector3.UP*3.65,Vector3(.35,7.3,.35),780 if industrial else 90)
			if not industrial:cuboid(q+Vector3(.12*side,2.4,0),Vector3(.18,1.55,.79),Color("197577") if j%2 else Color("be5c38"))
			cuboid(q+Vector3.UP*3.65,Vector3(.155,7.3,.155),RAIL)
			cuboid(q+Vector3(side*1.35,7.28,0),Vector3(2.84,.18,.32),RAIL)
			cuboid(q+Vector3(0,.56,0),Vector3(.38,1.1,.38),YELLOW)
			recording=null

var belt=Curve3D.new()

func highway():
	var p=[Vector3(0,0,1810)]
	for k in 4:
		var center=Vector3(1500 if k<2 else -1500,0,1500 if k==0 or k==3 else -1500)
		for j in 33:
			var a=(1.-k-j/32.)*PI/2
			p.append(center+Vector3(cos(a),0,sin(a))*310)
		p.append([Vector3(1810,0,0),Vector3(0,0,-1810),Vector3(-1810,0,0),Vector3(0,0,1810)][k])
	for point in p:belt.add_point(point)
	for i in range(1,p.size()):
		var a=p[i-1]
		var b=p[i]
		var d=(b-a).normalized()
		var out=d.cross(Vector3.UP)
		link(a,b,6,130)
		stripe(a,b,.24,YELLOW)
		for s in [-1,1]:
			stripe(a+out*s*11.3,b+out*s*11.3,.27)
			for n in [3.6,7.2]:
				for t in range(0,int(a.distance_to(b))-4,14):
					var q=a+out*s*n+d*t
					stripe(q,q+d*4)
		cuboid((a+b)*.5-out*13+Vector3.UP*.53,Vector3(.53,1.06,a.distance_to(b)+.6),CURB,true,Basis.looking_at(d))
	for pair in [[Vector3(-1370,0,0),Vector3(-1810,0,0)],[Vector3(0,0,-1390),Vector3(0,0,-1810)],[Vector3(955,0,0),Vector3(1810,0,0)],[Vector3(0,0,920),Vector3(0,0,1810)]]:
		street(pair[0],pair[1],7.2,10,12)
	cuboid(Vector3(-1690,6.6,0),Vector3(184,1,25),CURB,true)
	for s in [-1,1]:
		cuboid(Vector3(-1690,3,11*s),Vector3(184,6,.55),RAIL,true)
		for j in 19: cuboid(Vector3(-1778+j*10,5.97,s*6),Vector3(3,.13,.46),CHALK)

func ribbon(path,width,rails=false):
	var faces=PackedVector3Array()
	var l
	var r
	for i in path.size():
		var p=path[i]
		var dir=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		var off=dir.cross(Vector3.UP).normalized()*width
		if i>0:
			var a=path[i-1]
			var b=p
			faces.append_array([l,p-off,p+off,l,p+off,r])
			if rails:
				link(a,b,2,70)
				stripe(a,b,.18,YELLOW,.025)
				for pair in [[l,p-off],[r,p+off]]:
					var delta=pair[1]-pair[0]
					cuboid((pair[0]+pair[1])*.5+Vector3.UP*.42,Vector3(.3,.88,delta.length()+.06),CURB,true,Basis.looking_at(delta.normalized()))
				if i%6==0 and p.y>1.8 and absf(p.z)>16: cuboid(Vector3(p.x,p.y*.5-.25,p.z),Vector3(3,p.y-.5,3),RAIL,true)
			else:
				stripe(l,p-off,.2,YELLOW,.024)
				stripe(r,p+off,.2,YELLOW,.024)
		l=p-off
		r=p+off
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in faces:st.add_vertex(v)
	st.generate_normals()
	var road=MeshInstance3D.new()
	road.mesh=st.commit()
	road.material_override=StandardMaterial3D.new()
	road.material_override.albedo_color=Color("5b6370")
	road.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	add_child(road)
	road.create_trimesh_collision()
	road.get_child(0).get_child(0).shape.backface_collision=true

func tracks():
	var path=[]
	for j in 281:
		var t=j/280.
		path.append(Vector3(1400+184*sin(t*PI*6),27*pow(sin(t*PI),2),920-2310*t))
	ribbon(path,5,true)
	street(Vector3(955,0,920),path[0],4,6,0)
	street(Vector3(955,0,-1530),path[-1],4,6,0)
	for i in 12:
		path=[]
		for j in 13:
			path.append(Vector3(-660+10*i+j*.35,(.09+i*.009)*pow(sin(PI*j/12.),2),1370))
		ribbon(path,6)
	path=[]
	for j in 31:path.append(Vector3(-642+j,4.*pow(j/30.,2),1500))
	ribbon(path,6)
	path=[]
	for j in 151:path.append(Vector3(215+j*1.9,22*pow(sin(PI*j/150.),2),1400))
	ribbon(path,7)
	var ice=StaticBody3D.new()
	ice.set_meta("ice",true)
	add_child(ice)
	cuboid(Vector3(-482,.012,1650),Vector3(370,.024,34),Color("718a9f"),true,Basis.IDENTITY,ice)
	for s in [-1,1]:
		stripe(Vector3(-1550,0,1210+s*7),Vector3(-120,0,1210+s*7),.26)
		for i in 70:
			cuboid(Vector3(-1540+i*20,.56,1210+s*9),Vector3(20,1.12,.6),CHALK if i%2 else RAIL,true)
	for i in 11:
		stripe(Vector3(-1500+i*100,0,1203),Vector3(-1500+i*100,0,1217),.56,YELLOW)
	for i in 17:
		var cone=Vector3(-1460+22*i,.43,1298+4*(i%2))
		prop(cone,Vector3(.38,.86,.38),3.)
		cuboid(cone,Vector3(.24,.86,.24),YELLOW)
		cuboid(cone-Vector3.UP*.38,Vector3(.59,.09,.59),RAIL)
		cuboid(cone+Vector3.UP*.17,Vector3(.25,.16,.25),CHALK)
		recording=null
	for rad in [28,48,68,88]:
		for i in 128:
			var a=i*TAU/128
			var b=(i+1)*TAU/128
			stripe(Vector3(-1031+rad*cos(a),0,1520+rad*sin(a)),Vector3(-1031+rad*cos(b),0,1520+rad*sin(b)),.21)
	path=[Vector3(780,0,920),Vector3(780,0,1510)]
	for j in 2:
		for i in range(1,51):
			var a=i*PI/50
			path.append(Vector3(850+j*140-70*cos(a),0,(1510 if j==0 else 1150)+(70 if j==0 else -70)*sin(a)))
		path.append(Vector3(920+j*140,0,1150 if j==0 else 1630))
	path.append(Vector3(640,0,1630))
	path.append(Vector3(640,0,920))
	for j in range(1,path.size()):
		var a=path[j-1]
		var b=path[j]
		link(a,b)
		stripe(a,b,.19,YELLOW)
		for s in [-1,1]:
			var v=(b-a).normalized().cross(Vector3.UP)*5*s
			stripe(a+v,b+v,.32)

func _ready():
	add_child(floor_body)
	paint.vertex_color_use_as_albedo=true
	paint.roughness=.83
	preload("res://src/finish.gd").grain(paint,1.,.125)
	boxmesh.material=paint
	var base=MeshInstance3D.new()
	base.mesh=BoxMesh.new()
	base.mesh.size=Vector3(3860,2,3860)
	base.position.y=-1
	base.material_override=StandardMaterial3D.new()
	base.material_override.albedo_color=ROAD
	preload("res://src/finish.gd").grain(base.material_override,.24,.31)
	asphalt=base.material_override
	base.material_override.roughness=.91
	var aggregate=NoiseTexture2D.new()
	var stone=FastNoiseLite.new()
	stone.frequency=.24
	stone.fractal_octaves=3
	aggregate.noise=stone
	aggregate.seamless=true
	aggregate.as_normal_map=true
	aggregate.bump_strength=.55
	base.material_override.normal_enabled=true
	base.material_override.normal_texture=aggregate
	base.material_override.normal_scale=.28
	add_child(base)
	# Solid foundation, including the underside of the raised sidewalks.
	var slab=CollisionShape3D.new()
	slab.shape=BoxShape3D.new()
	slab.shape.size=Vector3(3860,8,3860)
	slab.position.y=-4
	floor_body.add_child(slab)
	tracks()
	highway()
	rotary()
	docks()
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	for i in X.size():
		for j in Z.size():
			var p=Vector3(X[i],0,Z[j])
			if i>0:street(Vector3(X[i-1],0,Z[j]),p,half(Z[j]),half(X[i-1]),half(X[i]))
			if j>0:street(Vector3(X[i],0,Z[j-1]),p,half(X[i]),half(Z[j-1]),half(Z[j]))
			if i<X.size()-1 and j<Z.size()-1:block(i,j,rng)
	validate()
	stream(Vector3.ZERO,true)

func stream(p,urgent=false):
	if p.distance_squared_to(last)<900 and not urgent and buildings.is_empty():return
	if p.distance_squared_to(last)>=900 or urgent:
		stream_props(p)
		var car=get_parent().car
		var ahead=p if not car or get_parent().walker.visible else p+car.linear_velocity.slide(Vector3.UP).limit_length(64.)*1.6
		last=p
		buildings.clear()
		for key in batches:
			var center=Vector2(key)*220+Vector2(110,110)
			var dist=minf(Vector2(p.x,p.z).distance_to(center),Vector2(ahead.x,ahead.z).distance_to(center))
			var near=dist<(820 if quality else 580)
			if cells.has(key):cells[key].visible=near
			elif near:buildings.append(key)
	for i in mini(buildings.size(),buildings.size() if urgent else 3):
		var key=buildings.pop_back()
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=boxmesh
		m.instance_count=batches[key].size()
		for j in m.instance_count:
			m.set_instance_transform(j,batches[key][j][0])
			m.set_instance_color(j,batches[key][j][1])
		var draw=MultiMeshInstance3D.new()
		draw.multimesh=m
		add_child(draw)
		cells[key]=draw
		batches[key]=[]

func rotary():
	var center=Vector3(560,0,-1550)
	var island=MeshInstance3D.new()
	island.mesh=CylinderMesh.new()
	island.mesh.height=.48
	island.mesh.top_radius=24
	island.mesh.bottom_radius=24
	island.position=center
	island.material_override=StandardMaterial3D.new()
	island.material_override.albedo_color=CURB
	add_child(island)
	island.create_trimesh_collision()
	var points=[]
	for i in 48:
		var t=i*TAU/48
		var axis=Vector3(cos(t),0,sin(t))
		points.append(center+axis*32)
		if i%4==0:cuboid(center+axis*21+Vector3.UP*.97,Vector3(.68,1.64,.68),YELLOW,true)
	for i in 48:
		var a=points[i]
		var b=points[(i+1)%48]
		link(a,b,2,35)
		stripe(a,b,.14)
		stripe(center+(a-center)*.82,center+(b-center)*.82,.26,YELLOW)
		if i%12 not in [0,1,10,11]:stripe(center+(a-center)*1.16,center+(b-center)*1.16,.22)
	for s in [-1,1]:
		var a=points[0 if s==1 else 24]
		for i in range(1,41):
			var t=PI*.5*i/40.
			var b=center+Vector3(s*(32+(188 if s==1 else 168)*sin(t)),0,160*(1-cos(t)))
			link(a,b)
			var r=(b-a).normalized().cross(Vector3.UP)*4
			stripe(a,b,.14,YELLOW)
			stripe(a+r,b+r,.18)
			stripe(a-r,b-r,.18)
			a=b
	street(points[12],Vector3(560,0,-1390),4,6,6)

# Keep distant props instanced. Only the active neighbourhood needs bodies.
var props={}
var active_props={}
var loose=[]
var recording=null
const Debris=preload("res://src/debris.gd")

func prop(center,size,weight):
	var key=Vector2i(floori(center.x/100),floori(center.z/100))
	if not props.has(key):props[key]=[]
	recording={"center":center,"size":size,"weight":weight,"parts":[],"gone":false}
	props[key].append(recording)

func stream_props(p):
	for n in loose.duplicate():
		if not is_instance_valid(n):loose.erase(n)
		elif p.distance_squared_to(n.position)>250000 and n.mass>3.:
			loose.erase(n)
			n.queue_free()
	var cell=Vector2i(floori(p.x/100),floori(p.z/100))
	for key in active_props.keys():
		if (key-cell).length_squared()>5:
			for n in active_props[key]:
				if is_instance_valid(n) and n.freeze:n.queue_free()
			active_props.erase(key)
	for x in range(-1,2):
		for z in range(-1,2):
			var key=cell+Vector2i(x,z)
			if not props.has(key) or active_props.has(key):continue
			active_props[key]=[]
			for a in props[key]:
				if a.gone:continue
				var n=Debris.body(self,Transform3D(Basis.IDENTITY,a.center),a.size,a.weight,Vector3.ZERO,0)
				# Training cones must have finite mass at first contact.
				if a.weight<=3.:
					break_prop(Vector3.ZERO,n,a)
					n.linear_velocity=Vector3.ZERO
					n.angular_velocity=Vector3.ZERO
					n.collision_layer=32
					n.collision_mask=1
					cones.append(n)
					continue
				n.freeze=true
				if a.has("tilt"):n.transform=a.tilt
				n.collision_layer=1
				n.set_meta("breakable",break_prop.bind(n,a))
				active_props[key].append(n)

func break_prop(velocity,n,a):
	if a.gone or not is_instance_valid(n):return
	if a.weight>3. and velocity.length()<(12 if a.weight>500 else 4):return
	if a.weight==950:
		var axis=Vector3.UP.cross(velocity).normalized()
		if axis.length_squared()<.9:return
		var bend=Basis(axis,minf(.18,velocity.length()*.005))
		var pivot=a.center-Vector3.UP*2.35
		for part in a.parts:
			if not cells.has(part[0]):continue
			var leaned=Transform3D(bend*part[2].basis,pivot+bend*(part[2].origin-pivot))
			cells[part[0]].multimesh.set_instance_transform(part[1],leaned)
		n.transform=Transform3D(bend,pivot+bend*Vector3.UP*2.35)
		a.tilt=n.transform
		return
	a.gone=true
	n.remove_meta("breakable")
	for part in a.parts:
		var hidden=Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO)
		if cells.has(part[0]):cells[part[0]].multimesh.set_instance_transform(part[1],hidden)
		else:batches[part[0]][part[1]][0]=hidden
		Debris.block(n,part[2],part[3])
	n.freeze=false
	n.collision_layer=16
	n.linear_velocity=velocity.limit_length(22)*(.22 if a.weight>500 else .68)+Vector3.UP*2
	n.angular_velocity=Vector3.UP.cross(velocity).limit_length(3)
	n.collision_mask=23
	loose.append(n)

func signboard(at,label,side,tint,width=6.):
	cuboid(at,Vector3(.19,1.36,width),tint)
	var text=Label3D.new()
	text.text=label
	text.font=preload("res://fonts/BarlowCondensed-Bold.ttf")
	text.font_size=64
	text.pixel_size=.013
	text.outline_size=3
	text.position=at+Vector3.RIGHT*side*.108
	text.rotation.y=side*PI*.5
	text.visibility_range_end=110
	text.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(text)

func docks():
	# One-way ramps alternate sides. Open ends provide space to turn around.
	var concrete=Color("858e98")
	signboard(Vector3(-1636,3.07,255),"P1   /   DOCK PARK   /   UP",-1,Color("176073"),13.)
	for i in 2:
		var side=1-i*2
		var y=i*4.
		var z=234+side*21
		var color=Color("15766a") if i==0 else Color("b4572c")
		signboard(Vector3(-1570-side*34,y+3.06,z),"UP   /   P"+str(i+2),-side,color,9.)
		signboard(Vector3(-1570+side*64,y+7.,z),"P2   /   LEFT   /   P3" if i==0 else "P3   /   ROOF",-side,color,10.)
		for n in 6:
			var p=Vector3(-1570+side*(-30+n*11),y+.052+(4.+n*11)*4./68.,z)
			for k in [-1,1]:stripe(p+Vector3(-side*2.,-.118,k*1.6),p,.39,CHALK,.025)
		for edge in [-1,1]:
			var p=Vector3(-1570,y+2.42,z+edge*6.86)
			cuboid(p,Vector3(68,.56,.14),color,true,Basis(Vector3.BACK,side*.0587))
	for level in 3:
		var y=level*4.
		for n in 5:
			var p=Vector3(-1594+n*12,y+.02,234)
			cuboid(p+Vector3.UP*.43,Vector3(2.16,.83,4.35),[Color("337183"),Color("e0a45f"),Color("833449")][(n+level)%3],true)
			cuboid(p+Vector3.UP*1.1,Vector3(1.86,.55,2.52),Color("293947"),true)
		for x in [-1620,-1520]:
			cuboid(Vector3(x,y-.19,234),Vector3(32,.38,56),concrete,true)
		cuboid(Vector3(-1570,y-.19,234),Vector3(68,.38,27),concrete,true)
		for side in [-1,1]:
			var z=234+side*21
			var start=Vector3(-1570-side*34,y,z)
			var end=Vector3(-1570+side*34,y+4,z)
			if level<2 and side==(1 if level==0 else -1):
				ribbon([start,end],7)
				cuboid((start+end)*.5+Vector3(0,.54,side*7),Vector3(68,.95,.27),YELLOW,true,Basis(Vector3.BACK,side*.0587))
			elif level==0 or (level==2 and side==1):cuboid(Vector3(-1570,y-.19,z),Vector3(68,.38,14),concrete,true)
			for i in 12:
				var p=Vector3(-1595+i*4.5,y,234+side*6)
				stripe(p,p+Vector3(0,0,side*6),.105,CHALK,.025)
			for i in 7:
				var p=Vector3(-1627+i*19,y,234+side*28)
				if level<2:cuboid(p+Vector3.UP*2,Vector3(.66,4,.66),concrete,true)
				if level or i>1:cuboid(p+Vector3.UP*.44,Vector3(19,.88,.32),RAIL,true)
		if level:
			for side in [-1,1]:cuboid(Vector3(-1570+side*66,y+.48,234),Vector3(.32,.96,56),RAIL,true)
	# A covered service road runs beneath the elevated west bypass.
	var path=[]
	for i in 101:
		var t=i/100.
		path.append(Vector3(-1560+60*sin(t*TAU),10*pow(sin(t*PI),2),-910+910*t))
	ribbon(path,6,true)
	for z in [-550,-245]:
		var a=Vector3(-1370,0,z)
		var b=Vector3(-1710,0,z)
		stripe(a,b,.2,YELLOW)
		cuboid(b+Vector3(51,5.5,0),Vector3(102,.65,19),concrete,true)
		for side in [-1,1]:
			cuboid(b+Vector3(51,2.7,side*9),Vector3(102,5.4,.6),concrete,true)
			for i in 9:cuboid(b+Vector3(i*12,4.9,side*8.6),Vector3(4,.25,.3),YELLOW)
	street(Vector3(-1370,0,-910),path[0],6,6,6)
	# Terraced rock outcrops flank the ridge without blocking the road.
	for j in 145:
		var t=j/144.
		var z=920-2310*t
		if absf(z)<45:continue
		for side in [-1,1]:
			var x=1400+184*sin(t*PI*6)+side*(72+12*sin(j))
			var h=15+33*pow(sin(j*.127),2)
			cuboid(Vector3(x,h*.5,z),Vector3(53,h,26),Color("797774").lightened(.16*sin(j)),true,Basis(Vector3.UP,j*.13))
			cuboid(Vector3(x,h,z),Vector3(45,1.3,25),Color("596e51"),false,Basis(Vector3.UP,j*.13))

var lamp_pool=[]
func street_lights(p,night):
	if not night:
		for lamp in lamp_pool:lamp.hide()
		return
	var nearest=[]
	for key in active_props:
		for pole in active_props[key]:
			if not is_instance_valid(pole) or not pole.freeze or pole.mass not in [90.,780.]:continue
			if pole.position.distance_squared_to(p)<6400:nearest.append(pole)
	nearest.sort_custom(func(a,b):return a.position.distance_squared_to(p)<b.position.distance_squared_to(p))
	var amount=mini(2 if quality else 1,nearest.size())
	for i in range(amount,lamp_pool.size()):lamp_pool[i].hide()
	for i in amount:
		if i>=lamp_pool.size():
			var lamp=OmniLight3D.new()
			lamp.light_color=Color("ffcc92")
			lamp.omni_range=19.
			lamp.light_energy=3.7
			add_child(lamp)
			lamp_pool.append(lamp)
		lamp_pool[i].position=nearest[i].position+Vector3.UP*3.23
		lamp_pool[i].show()


# Flexible cones are too light to lift the chassis or act as a wheel surface.
var cones=[]
func _physics_process(dt):
	if cones.is_empty() or get_parent().page:return
	var car=get_parent().car
	var dims=car.get_child(0).shape.size*.5
	for cone in cones:
		if cone.position.distance_squared_to(car.position)>36.:continue
		var point=car.to_local(cone.position)
		if absf(point.x)>dims.x+.18 or absf(point.y)>.68:continue
		if absf(point.z)>dims.z+.18+dt*absf(car.speed):continue
		var v=car.linear_velocity-cone.linear_velocity
		if v.length_squared()<1. or (cone.position-car.position).dot(v)<0:continue
		cone.linear_velocity=car.linear_velocity*.82+car.basis.x*signf(point.x)*3.+Vector3.UP*2.
		cone.angular_velocity=Vector3.UP.cross(v).limit_length(9.)
