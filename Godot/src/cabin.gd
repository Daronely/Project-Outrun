extends Node3D
const HIDE=2
const CHARCOAL=Color("202733")
const BLACK=Color("0c1016")
const ALLOY=Color("a7b3bd")
const LEATHER=Color("3a4552")
var wheel=Node3D.new()
var stick=Node3D.new()
var hands=[]
var sleeves=[]
var mirrors=[]
var screens=[]
var car
var shell
var accent
var trim
var shift_time=1.
var gear=1
var old_angle=Vector2.ZERO
var target_angle=Vector2.ZERO
var clock=0.
var tick=0
var mats={}

func finish(color):
	if not mats.has(color):
		var m=StandardMaterial3D.new()
		m.albedo_color=color
		m.roughness=.29 if color==ALLOY else .61
		m.metallic=.82 if color==ALLOY else .035
		if color==accent:
			m.emission_enabled=true
			m.emission=color
			m.emission_energy_multiplier=.45
		if color in [CHARCOAL,LEATHER,trim]:preload("res://src/finish.gd").grain(m,9.,.25)
		mats[color]=m
	return mats[color]

func piece(parent,mesh,p,col):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=finish(col)
	node.layers=HIDE
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=p
	return node

func box(parent,p,size,col):
	var mesh=BoxMesh.new()
	mesh.size=size
	return piece(parent,mesh,p,col)

func oval(parent,p,size,col):
	var mesh=SphereMesh.new()
	mesh.radial_segments=18
	mesh.rings=9
	var node=piece(parent,mesh,p,col)
	node.scale=size
	return node

func ring(parent,p,r,thickness,col):
	var mesh=TorusMesh.new()
	mesh.outer_radius=r+thickness
	mesh.inner_radius=r-thickness
	mesh.rings=56
	mesh.ring_segments=12
	var n=piece(parent,mesh,p,col)
	n.rotation.x=PI/2
	return n

func display_surface(view,p,size,flip):
	var quad=QuadMesh.new()
	quad.size=size
	var node=piece(self,quad,p,BLACK)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=view.get_texture()
	if flip:
		mat.uv1_scale.x=-1
		mat.uv1_offset.x=1
	node.material_override=mat
	return node

func screen(p,size,route):
	var view=SubViewport.new()
	view.size=Vector2i(640,240)
	view.disable_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	var graphic=preload("res://src/cluster.gd").new()
	graphic.car=car
	graphic.route=route
	graphic.accent=accent
	graphic.scale=Vector2.ONE*.8
	view.add_child(graphic)
	box(self,p-Vector3.BACK*.014,Vector3(size.x+.016,size.y+.015,.026),BLACK)
	display_surface(view,p,size,false)
	screens.append([view,graphic])

func mirror(side):
	var rear=side==0
	var p=Vector3(.013,.754,-.493) if rear else Vector3(.956*side,.474,-.555)
	var size=Vector2(.262,.073) if rear else Vector2(.185,.085)
	var view=SubViewport.new()
	view.size=Vector2i(256,72) if rear else Vector2i(144,66)
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	var camera=Camera3D.new()
	camera.cull_mask=1
	camera.environment=car.get_parent().rig.environment
	camera.fov=27 if rear else 44
	camera.far=146
	camera.near=.1
	view.add_child(camera)
	camera.current=true
	var frame=box(self,p-Vector3.BACK*.014,Vector3(size.x+.014,size.y+.014,.025),BLACK)
	var surface=display_surface(view,p,size,true)
	surface.rotation.y=-side*.37
	frame.rotation.y=surface.rotation.y
	frame.position=p-surface.basis.z*.017
	if side:
		box(self,Vector3(.833*side,.426,-.569),Vector3(.219,.037,.054),CHARCOAL).rotation.z=side*.28
		oval(self,p-Vector3.BACK*.057,Vector3(.213,.116,.094),shell.paint)
	if rear:box(self,p+Vector3(0,.061,-.026),Vector3(.023,.08,.026),CHARCOAL)
	mirrors.append([view,camera,side])

func build(owner_car,body):
	car=owner_car
	shell=body
	accent=Color(car.profile[5])
	trim=Color(car.profile[6])
	var variant=car.profile[4]
	var style=variant%3
	# Padded dash, double seam and brushed-metal divider.
	box(self,Vector3(0,.241,-.627),Vector3(1.59,.316,.39),CHARCOAL)
	oval(self,Vector3(0,.375,-.602),Vector3(1.65,.093,.48),trim)
	oval(self,Vector3(-.386,.405,-.507),Vector3(.452,.189,.295),BLACK)
	for side in [-1,1]:
		var x=side*.748
		box(self,Vector3(x,.23,-.047),Vector3(.115,.32,.94),trim)
		oval(self,Vector3(x,.376,-.047),Vector3(.13,.072,.91),CHARCOAL)
		box(self,Vector3(side*.687,.317,-.02),Vector3(.014,.009,.87),accent)
		box(self,Vector3(side*.682,.263,-.169),Vector3(.024,.024,.153),ALLOY)
		oval(self,Vector3(side*.68,.186,-.03),Vector3(.115,.093,.48),LEATHER)
		box(self,Vector3(side*.704,.594,-.636),Vector3(.055,.078,.81),CHARCOAL).rotation.x=-.57
		mirror(side)
	mirror(0)
	box(self,Vector3(0,.08,.94),Vector3(1.65,.18,1.05),CHARCOAL)
	box(self,Vector3(0,.34,1.31),Vector3(1.63,.47,.16),trim).rotation.x=-.19
	for side in [-1,1]:
		var x=side*.39
		oval(self,Vector3(x,.202,1.),Vector3(.73,.15,.57),LEATHER)
		oval(self,Vector3(x,.605,1.31),Vector3(.32,.204,.137),LEATHER)
		box(self,Vector3(side*.767,.22,.85),Vector3(.12,.42,1.01),trim)
		box(self,Vector3(side*.71,.59,1.12),Vector3(.09,.47,.18),CHARCOAL).rotation.x=-.36
	box(self,Vector3(.439,.307,-.424),Vector3(.497,.015,.022),ALLOY)
	box(self,Vector3(.439,.326,-.421),Vector3(.497,.006,.02),accent)
	for i in 16:box(self,Vector3(.21+i*.028,.365,-.421),Vector3(.007,.0018,.002),LEATHER)
	screen(Vector3(-.386,.387,-.349),Vector2(.349,.127),false)
	screen(Vector3(.017,.371,-.361),Vector2(.295-.009*(variant%4),.112),true)
	for x in [-.637,.304,.555]:
		box(self,Vector3(x,.364,-.405),Vector3(.107,.067,.028),BLACK)
		if style==1:
			ring(self,Vector3(x,.363,-.38),.037,.005,ALLOY)
			for k in 6:box(self,Vector3(x,.363,-.381),Vector3(.069,.003,.008),LEATHER).rotation.z=k*PI/6
		else:
			for j in 5:box(self,Vector3(x,.341+j*.012,-.387),Vector3(.099,.004,.014),ALLOY)
	if style==2:
		for j in 6:box(self,Vector3(.236+j*.032,.27,-.389),Vector3(.019,.028,.052),ALLOY if j!=2 else accent).rotation.x=.31
		box(self,Vector3(.32,.276,-.412),Vector3(.217,.068,.024),BLACK)
	for j in 3:
		var p=Vector3(-.077+j*.082,.258,-.355)
		oval(self,p,Vector3(.057,.057,.044),BLACK)
		ring(self,p+Vector3.BACK*.019,.022,.0026,ALLOY)
		box(self,p+Vector3(0,.016,.024),Vector3(.003,.009,.003),accent)
	box(self,Vector3(0,.147,-.093),Vector3(.239,.164,.582),trim)
	box(self,Vector3(0,.231,-.123),Vector3(.184,.009,.238),ALLOY)
	box(self,Vector3(0,.238,-.123),Vector3(.172,.01,.222),BLACK)
	oval(self,Vector3(0,.247,-.14),Vector3(.143,.086,.173),LEATHER)
	add_child(stick)
	stick.position=Vector3(0,.259,-.14)
	box(stick,Vector3(0,.06,0),Vector3(.022,.122,.022),ALLOY)
	oval(stick,Vector3(0,.119,0),Vector3(.065,.067,.064),BLACK)
	ring(stick,Vector3(0,.114,0),.032,.002,accent).rotation.x=0.
	oval(stick,Vector3(0,.148,0),Vector3(.042,.012,.042),ALLOY)
	for x in [-.011,0,.011]:box(stick,Vector3(x,.154,0),Vector3(.002,.002,.023),BLACK)
	box(stick,Vector3(0,.154,0),Vector3(.024,.002,.002),BLACK)
	add_child(wheel)
	wheel.position=Vector3(-.386,.318,-.254)
	ring(wheel,Vector3.ZERO,.162,.017,BLACK)
	ring(wheel,Vector3(0,0,.011),.152,.0023,trim)
	for i in 28:
		var a=TAU*i/28
		box(wheel,Vector3(.153*cos(a),.153*sin(a),.014),Vector3(.002,.008,.002),LEATHER).rotation.z=a
	box(wheel,Vector3(0,.162,0),Vector3(.016,.036,.038),accent)
	for side in [-1,1]:
		box(wheel,Vector3(side*.102,0,0),Vector3(.11,.048,.025),CHARCOAL).rotation.z=side*.11
		box(wheel,Vector3(side*.099,-.023,.013),Vector3(.092,.007,.01),ALLOY).rotation.z=side*.14
		box(wheel,Vector3(side*.116,.038,-.039),Vector3(.026,.106,.011),ALLOY)
		box(wheel,Vector3(side*.11,.014,.027),Vector3(.064,.034,.01),trim)
		for j in 3:oval(wheel,Vector3(side*(.068+j*.019),.004,.016),Vector3(.012,.012,.006),ALLOY)
		var spread=.019+variant%4*.012
		box(wheel,Vector3(side*spread,-.094,0),Vector3(.017,.131,.021),ALLOY).rotation.z=side*spread*3
		build_hand(side)
	oval(wheel,Vector3.ZERO,Vector3(.17,.129,.072),CHARCOAL)
	ring(wheel,Vector3(0,0,.035),.025,.002,ALLOY)
	for i in 3:box(wheel,Vector3((i-1)*.008,0,.037),Vector3(.005,.021,.004),accent).rotation.z=-.37
	var glow=OmniLight3D.new()
	glow.position=Vector3(-.22,.6,.05)
	glow.light_color=Color("fff2e5")
	glow.omni_range=1.28
	glow.light_energy=.24
	glow.light_cull_mask=HIDE
	add_child(glow)

func build_hand(side):
	var hand=Node3D.new()
	add_child(hand)
	hands.append(hand)
	oval(hand,Vector3.ZERO,Vector3(.079,.101,.063),trim)
	oval(hand,Vector3(side*.009,0,.021),Vector3(.055,.073,.028),LEATHER)
	for i in 4:
		var y=.033-.021*i
		var reach=[.028,.032,.029,.023][i]
		oval(hand,Vector3(side*.012,y,-.012),Vector3(.027,.019,.042),LEATHER).rotation.y=side*.38
		oval(hand,Vector3(-side*.008,y,-.032),Vector3(reach*1.49,.018,.021),trim).rotation.y=-side*.24
		oval(hand,Vector3(-side*reach,y,-.022),Vector3(.019,.017,.031),LEATHER).rotation.y=-side*.53
	oval(hand,Vector3(-side*.033,.008,.014),Vector3(.029,.059,.029),trim).rotation.z=-side*.77
	oval(hand,Vector3(-side*.052,.024,.002),Vector3(.021,.032,.029),LEATHER).rotation.x=-.65
	for i in 3:box(hand,Vector3(side*.004,.02-i*.012,.035),Vector3(.03,.003,.003),accent)
	var arm=Node3D.new()
	add_child(arm)
	sleeves.append(arm)
	oval(arm,Vector3(0,0,.53),Vector3(.108,.113,1.21),CHARCOAL)
	oval(arm,Vector3(0,0,.13),Vector3(.095,.092,.27),trim)
	oval(arm,Vector3(0,0,.195),Vector3(.097,.094,.05),accent)

func update(c,dt):
	clock+=dt
	var angle=-c.rack*8
	wheel.rotation.z=angle
	if gear!=c.box.gear:
		gear=c.box.gear
		shift_time=0.
		old_angle=Vector2(stick.rotation.x,stick.rotation.z)
		target_angle=Vector2(-.34 if gear%2 else .34,(1-floori((gear-1)/2.))*.28) if gear else Vector2.ZERO
	shift_time+=dt
	var grip=smoothstep(0,.168,shift_time)*(1.-smoothstep(.335,.56,shift_time))
	var gate=old_angle.lerp(target_angle,smoothstep(.165,.334,shift_time))
	stick.rotation=Vector3(gate.x,0,gate.y)
	for j in 2:
		var side=j*2-1
		var reach=grip if j else 0.
		var turn=clampf(angle,-1.02,1.02)
		var palm=wheel.position+Vector3(side*.159,.029,.022).rotated(Vector3.BACK,turn)
		var hand=hands[j]
		hand.position=palm.lerp(stick.transform*Vector3(0,.138,.015),reach)+Vector3.UP*.064*sin(reach*PI)
		hand.rotation=Vector3(-reach*.55,-reach*.65,lerpf(turn,-.8,reach))
		var elbow=Vector3(-.386+side*.247,.092,.103)
		var sleeve=sleeves[j]
		sleeve.position=hand.position+Vector3(0,-.013,.018)
		sleeve.basis=Basis.looking_at((sleeve.position-elbow).normalized(),Vector3.UP).scaled_local(Vector3(1,1,sleeve.position.distance_to(elbow)))

func _process(_dt):
	if not visible or get_tree().paused:return
	tick+=1
	for i in screens.size():
		if tick% (6 if i else 2)==1:
			screens[i][1].queue_redraw()
			screens[i][0].render_target_update_mode=SubViewport.UPDATE_ONCE
	for i in mirrors.size():
		var period=6 if car.get_parent().city.quality else 12
		if car.get_parent().was_dark:period*=2
		if tick!=i+1 and tick%period!=i*int(period/3.):continue
		var data=mirrors[i]
		var side=data[2]
		var camera=data[1]
		var pose=car.get_global_transform_interpolated()
		camera.global_transform=pose*Transform3D(Basis(Vector3.UP,PI+side*.23)*Basis(Vector3.RIGHT,-.09),Vector3(side*.966,.68,2.43))
		data[0].render_target_update_mode=SubViewport.UPDATE_ONCE
