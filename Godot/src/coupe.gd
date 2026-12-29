extends Node3D
var paint=Color("fc5722")
var readout=Label3D.new()
var gauges=[]
var gloves=[]
var black=Color("131922")
var metal=Color("949fa5")
var rubber=Color("101217")
var rims=[]
var lamps=[]
var lit=false
var lens=StandardMaterial3D.new()

func set_lights(enabled):
	lit=enabled
	lens.emission_enabled=lit
	lens.emission=Color("dfedff")
	lens.emission_energy_multiplier=3.
	for lamp in lamps:lamp.visible=lit

var roof=[]
var steer
var materials={}
var inside_parts=[]
var interior=false
var lamp_mat=StandardMaterial3D.new()

func material(color:Color):
	if not materials.has(color):
		var m=StandardMaterial3D.new()
		m.albedo_color=color
		m.roughness=.29 if color==paint else .62
		m.metallic=.34 if color==paint else .06
		if color==paint:
			m.clearcoat_enabled=true
			m.clearcoat=.62
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		materials[color]=m
	return materials[color]

func shape(parent,mesh,p,col):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material(col)
	parent.add_child(node)
	node.position=p
	return node

func cube(parent,p,size,col):
	var mesh=BoxMesh.new()
	mesh.size=size
	return shape(parent,mesh,p,col)

func disc(parent,p,r,width,col):
	var mesh=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.radial_segments=24
	mesh.rings=1
	mesh.height=width
	var node=shape(parent,mesh,p,col)
	node.rotation.z=PI/2
	return node

func loft(rows,col):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev=[]
	for row in rows:
		var z=row[0]
		var y=row[1]
		var h=row[2]
		var w=row[3]
		var t=row[4]
		var ring=[Vector3(-w*.91,y,z),Vector3(-w,y+.07,z),Vector3(-w,y+(h-y)*.77,z),Vector3(-t,h,z),Vector3(t,h,z),Vector3(w,y+(h-y)*.77,z),Vector3(w,y+.07,z),Vector3(w*.91,y,z)]
		if prev.is_empty():
			for j in range(1,7):
				for v in [ring[0],ring[j],ring[j+1]]: st.add_vertex(v)
		else:
			for j in 8:
				var k=(j+1)%8
				for v in [prev[j],prev[k],ring[k],prev[j],ring[k],ring[j]]: st.add_vertex(v)
		prev=ring
	for j in range(1,7):
		for v in [prev[0],prev[j+1],prev[j]]: st.add_vertex(v)
	st.generate_normals()
	return shape(self,st.commit(),Vector3.ZERO,col)

func _ready():
	# Section loft, split rocker panels leave room for the four tyres.
	roof.append(loft([[-2.25,-.16,.128,.795,.67],[-1.85,-.16,.24,.89,.76],[-1.65,-.08,.25,.71,.64],[1.68,-.08,.34,.72,.69],[1.91,-.17,.35,.92,.78],[2.22,-.15,.29,.88,.79]],paint))
	loft([[-1.86,.19,.272,.87,.79],[-1.28,.215,.325,.92,.75],[-.65,.20,.343,.9,.76]],paint)
	roof.append(loft([[-.65,.20,.343,.9,.76],[.81,.22,.355,.92,.75]],paint))
	loft([[.81,.22,.355,.92,.75],[1.37,.218,.391,.94,.76],[2.12,.20,.355,.91,.8]],paint)
	roof.append(loft([[-.91,-.22,.31,.91,.78],[.91,-.22,.35,.927,.8]],paint))
	roof.append(loft([[-1.06,.31,.36,.78,.70],[-.30,.31,.82,.755,.63],[.57,.31,.85,.77,.65],[1.54,.34,.395,.84,.74]],Color("1a2934")))
	cube(self,Vector3(0,.852,.17),Vector3(1.52,.052,.96),paint)
	cube(self,Vector3(0,.005,2.214),Vector3(1.69,.285,.065),black)
	cube(self,Vector3(0,.218,2.227),Vector3(1.69,.113,.048),rubber)
	cube(self,Vector3(0,.374,2.034),Vector3(1.74,.043,.21),black)
	cube(self,Vector3(0,-.153,2.17),Vector3(1.83,.061,.2),black)
	cube(self,Vector3(0,.018,-2.24),Vector3(1.52,.157,.051),black)
	cube(self,Vector3(0,-.14,-2.21),Vector3(1.76,.051,.16),rubber)
	lamp_mat.albedo_color=Color("ff2520")
	lamp_mat.emission_enabled=true
	lamp_mat.emission=Color("ff1804")
	for s in [-1,1]:
		cube(self,Vector3(s*.888,-.177,0),Vector3(.1,.085,1.9),black)
		cube(self,Vector3(s*.74,.59,-.674),Vector3(.057,.061,.948),black).rotation.x=-.56
		cube(self,Vector3(s*.744,.59,1.021),Vector3(.087,.074,1.04),paint).rotation.x=.48
		cube(self,Vector3(s*.752,.59,.51),Vector3(.045,.5,.085),black)
		cube(self,Vector3(s*.96,.432,-.64),Vector3(.22,.102,.136),black)
		# Recessed twin blades, shoulder trim and rear deck lip.
		cube(self,Vector3(s*.588,.084,-2.253),Vector3(.408,.10,.045),black)
		lens.albedo_color=Color("9fb3c4")
		for height in [.068,.107]:
			cube(self,Vector3(s*.59,height,-2.28),Vector3(.342,.017,.016),metal).material_override=lens
		var beam=SpotLight3D.new()
		add_child(beam)
		beam.position=Vector3(s*.59,.1,-2.31)
		beam.rotation_degrees=Vector3(-6,-s*4,0)
		beam.spot_range=32
		beam.spot_angle=23
		beam.spot_attenuation=1.6
		beam.light_energy=5
		beam.light_color=Color("e2efff")
		lamps.append(beam)
		cube(self,Vector3(s*.919,.17,.48),Vector3(.033,.039,.19),black)
		cube(self,Vector3(s*.943,-.184,0),Vector3(.024,.022,1.76),paint)
		cube(self,Vector3(s*.64,.414,2.038),Vector3(.065,.098,.11),black)
		for j in 3:
			var led=cube(self,Vector3(s*(.384+.157*j),.217,2.256),Vector3(.137,.063,.018),Color.RED)
			led.material_override=lamp_mat
		disc(self,Vector3(s*.638,-.085,2.242),.072,.128,metal).rotation=Vector3(PI/2,0,0)
		cube(self,Vector3(s*.375,.27,.54),Vector3(.56,.78,.15),black).rotation.x=.13
		cube(self,Vector3(s*.38,.602,.56),Vector3(.308,.235,.18),rubber)
		for z in [-1.30,1.40]:
			for j in range(-5,6):
				var a=j*.259
				cube(self,Vector3(.888*s,-.17+.426*cos(a),z+.426*sin(a)),Vector3(.097,.052,.124),paint).rotation.x=a
	roof[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	set_lights(false)
	cube(self,Vector3(0,.468,2.047),Vector3(1.81,.041,.166),black).rotation.x=-.1
	cube(self,Vector3(0,.217,2.255),Vector3(.625,.019,.016),Color.RED).material_override=lamp_mat
	for i in 4:
		var pivot=Node3D.new()
		add_child(pivot)
		rims.append(pivot)
		var side=1 if i%2 else -1
		disc(pivot,Vector3.ZERO,.34,.249,rubber)
		disc(pivot,Vector3.ZERO,.252,.255,metal)
		disc(pivot,Vector3.ZERO,.23,.26,black)
		for k in 5:
			cube(pivot,Vector3(side*.132,0,0),Vector3(.012,.444,.026),metal).rotation.x=k*PI/5
		disc(pivot,Vector3.ZERO,.062,.28,rubber)
	for s in [-1,1]:
		disc(self,Vector3(s*.638,-.085,2.31),.057,.012,rubber).rotation=Vector3(PI/2,0,0)
		for j in 3:
			cube(self,Vector3(s*(.154+j*.135),-.148,2.228),Vector3(.025,.105,.14),rubber)
	# Sills, rear valance, illuminated signature and centre diffuser.
	for side in [-1,1]:
		cube(self,Vector3(side*.824,.214,2.245),Vector3(.028,.115,.042),black).material_override=lamp_mat
		cube(self,Vector3(side*.899,.032,2.078),Vector3(.032,.119,.27),rubber)
		cube(self,Vector3(side*.94,-.103,-.42),Vector3(.035,.104,.68),black).rotation.x=.075
		cube(self,Vector3(side*.445,.34,-1.23),Vector3(.17,.016,.41),black).rotation.x=-.05
		cube(self,Vector3(side*.74,-.146,2.231),Vector3(.3,.027,.12),paint)
	cube(self,Vector3(0,-.116,2.257),Vector3(.84,.038,.086),metal)
	var liner=cube(self,Vector3(0,.087,-.055),Vector3(1.59,.034,1.34),black)
	inside_parts.append(liner)
	inside_parts.append(cube(self,Vector3(0,.816,.135),Vector3(1.51,.026,.972),black))
	for piece in inside_parts:
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.hide()
	var badge=Label3D.new()
	badge.text="M  E  R  I  D  I  A  N"
	badge.font_size=42
	badge.pixel_size=.00148
	badge.position=Vector3(0,.022,2.255)
	badge.outline_size=0
	add_child(badge)
	cube(self,Vector3(0,.219,-.61),Vector3(1.58,.33,.4),black)
	cube(self,Vector3(0,.302,-.403),Vector3(1.5,.012,.02),paint)
	steer=Node3D.new()
	add_child(steer)
	steer.position=Vector3(-.386,.366,-.284)
	var tor=TorusMesh.new()
	tor.inner_radius=.15
	tor.outer_radius=.18
	shape(steer,tor,Vector3.ZERO,rubber).rotation.x=PI/2
	cube(steer,Vector3.ZERO,Vector3(.325,.048,.048),black)
	cube(steer,Vector3(0,.165,0),Vector3(.018,.035,.038),paint)
	cube(steer,Vector3(0,-.08,0),Vector3(.048,.172,.037),black)
	cube(self,Vector3(-.39,.386,-.436),Vector3(.36,.114,.03),rubber)

	cube(steer,Vector3(0,0,.03),Vector3(.116,.083,.05),rubber)
	cube(steer,Vector3(0,0,.058),Vector3(.05,.022,.008),paint)
	for side in [-1,1]:
		var glove=cube(self,Vector3.ZERO,Vector3(.064,.091,.069),Color("343f50"))
		gloves.append(glove)
		var sleeve=cube(self,Vector3.ZERO,Vector3(.078,.08,.28),Color("243044"))
		gloves.append(sleeve)
		cube(self,Vector3(side*.741,.269,-.036),Vector3(.075,.236,.84),black)
		cube(self,Vector3(side*.702,.35,-.036),Vector3(.018,.012,.84),paint)
	for j in 17:
		var light=cube(self,Vector3(-.518+j*.016,.424,-.411),Vector3(.012,.009,.006),Color("47ecc1") if j<13 else paint)
		light.material_override=light.material_override.duplicate()
		light.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		gauges.append(light)
	readout.position=Vector3(-.388,.385,-.407)
	readout.font_size=42
	readout.pixel_size=.00094
	readout.modulate=Color("d2f3ff")
	readout.outline_size=0
	add_child(readout)
	cube(self,Vector3(.032,.38,-.413),Vector3(.328,.153,.022),rubber)
	for j in 6:
		cube(self,Vector3(.032,.332+.018*j,-.397),Vector3(.276,.007,.012),metal)
	cube(self,Vector3(.015,.754,-.415),Vector3(.244,.069,.032),black)
	cube(self,Vector3(.015,.754,-.396),Vector3(.226,.055,.009),Color("5b7885"))
	cube(self,Vector3(.01,.227,-.128),Vector3(.217,.147,.513),black)
	cube(self,Vector3(.01,.326,-.17),Vector3(.035,.136,.036),metal)
	cube(self,Vector3(.01,.392,-.17),Vector3(.063,.058,.067),rubber)

	interior=true
	cockpit(false)

func sync(c):
	for i in 4:
		rims[i].position=c.HUBS[i]-Vector3.UP*(c.REST-c.travel[i])
		rims[i].basis=Basis(Vector3.UP,-c.rack if i<2 else 0)*Basis(Vector3.RIGHT,-c.spin[i])
	steer.rotation.z=-c.rack*8
	if interior:
		var gear="R" if c.box.gear<0 else ("N" if c.box.gear==0 else str(c.box.gear))
		var reading="%03d   %s   %04d"%[c.kmh,gear,c.box.rpm] if c.box.running else "OFF"
		if readout.text!=reading:readout.text=reading
		for i in gauges.size():gauges[i].visible=i*410<c.box.rpm
		for j in 2:
			var side=2*j-1
			var palm=steer.position+Vector3(side*.161,.036,.021).rotated(Vector3.BACK,clampf(steer.rotation.z,-.92,.92))
			var elbow=Vector3(-.386+side*.227,.16,-.052)
			gloves[2*j].position=palm
			var sleeve=gloves[2*j+1]
			sleeve.position=(palm+elbow)*.5
			sleeve.basis=Basis.looking_at((palm-elbow).normalized()).scaled_local(Vector3(1,1,palm.distance_to(elbow)/.28))
	lamp_mat.emission_energy_multiplier=3. if c.box.brake>.1 or c.hand else (.95 if lit else .32)

func cockpit(active):
	if active==interior:return
	interior=active
	readout.visible=active
	for piece in gloves+gauges:
		piece.visible=active
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in roof:
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if active else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for part in inside_parts:part.visible=active
