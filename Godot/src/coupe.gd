extends Node3D
var paint=Color("ff5626")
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
		m.roughness=.23 if color==paint else .62
		m.metallic=.27 if color==paint else .06
		if color==paint:
			m.clearcoat_enabled=true
			preload("res://src/finish.gd").grain(m,3.,.13)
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

# Longitudinal sections of the painted shell. Each wheel opening is cut
# directly into the lower edge instead of covering the tyre with a box.
func bodywork():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev=[]
	for i in 121:
		var z=lerpf(-2.255,2.24,i/120.)
		var wheel=minf(absf(z+1.30),absf(z-1.40))
		var flare=exp(-pow(wheel/.60,2))
		var nose=smoothstep(1.48,2.3,-z)
		var rear=smoothstep(1.82,2.28,z)
		var w=.903+.067*flare-.122*nose-.088*rear
		var h=.317+.068*flare+.054*smoothstep(-.85,1.52,z)-.184*nose-.061*rear
		var sill=-.203+.043*nose+.048*rear
		var cut=maxf(sill,-.174+sqrt(maxf(0,.413*.413-wheel*wheel))) if wheel<=.413 else sill
		var shoulder=maxf(cut+.028,h-.114)
		var ring=[]
		for side in [-1,1]:
			var half=[Vector3(side*(w-.103),cut+.008,z),Vector3(side*(w-.018),cut,z),Vector3(side*w,cut*.72+shoulder*.28,z),Vector3(side*(w-.009),shoulder-.029,z),Vector3(side*w,shoulder,z),Vector3(side*(w-.019),h-.059,z),Vector3(side*(w-.054),h-.026,z),Vector3(side*(w-.123),h,z),Vector3(side*.48,h-.007-.038*flare,z)]
			if side==1:half.reverse()
			ring.append_array(half)
		if prev:
			for j in ring.size()-1:
				for v in [prev[j],prev[j+1],ring[j+1],prev[j],ring[j+1],ring[j]]:st.add_vertex(v)
		prev=ring
	st.generate_normals()
	roof.append(shape(self,st.commit(),Vector3.ZERO,paint))
	panels.append(roof[0])
	for side in [-1,1]:
		for z in [-1.30,1.40]:
			var arch=SurfaceTool.new()
			arch.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in 28:
				var a=j*PI/28
				var b=(j+1)*PI/28
				var points=[]
				for angle in [a,b]:
					for r in [.398,.424]:
						points.append(Vector3(side*(.903+.069*exp(-pow(r*cos(angle)/.60,2))),-.174+r*sin(angle),z+r*cos(angle)))
				for k in [0,1,2,2,1,3]:arch.add_vertex(points[k])
			arch.generate_normals()
			shape(self,arch.commit(),Vector3.ZERO,black)

func _ready():
	bodywork()
	# Glasshouse, crown and sculpted front and rear fascias.
	roof.append(loft([[-1.098,.298,.36,.778,.704],[-.61,.305,.667,.772,.675],[-.29,.31,.802,.741,.621],[.09,.312,.855,.74,.62],[.49,.317,.842,.753,.626],[.83,.327,.764,.768,.65],[1.28,.343,.524,.793,.707],[1.62,.354,.392,.811,.734]],Color("173247")))
	loft([[-.31,.79,.812,.628,.57],[-.13,.822,.855,.657,.577],[.22,.846,.872,.665,.575],[.51,.823,.859,.66,.575],[.78,.758,.795,.67,.61]],paint)
	bumpers[-1]=loft([[-2.26,-.165,.17,.779,.655],[-2.107,-.186,.20,.824,.733],[-1.85,-.167,.229,.842,.776]],paint)
	bumpers[1]=loft([[1.852,-.156,.289,.867,.793],[2.12,-.184,.331,.87,.802],[2.24,-.151,.303,.811,.747]],paint)
	loft([[2.13,-.11,.19,.852,.802],[2.26,-.13,.199,.82,.778],[2.276,-.092,.18,.772,.735]],rubber)
	cube(self,Vector3(0,.224,2.246),Vector3(1.59,.104,.041),black)
	loft([[1.96,.367,.391,.823,.787],[2.139,.342,.394,.852,.808],[2.212,.369,.412,.83,.814]],black)
	cube(self,Vector3(0,-.153,2.185),Vector3(1.71,.057,.214),black)
	loft([[-2.294,-.113,.049,.686,.539],[-2.249,-.137,.057,.746,.611]],black)
	cube(self,Vector3(0,-.146,-2.236),Vector3(1.64,.045,.147),rubber)
	for k in range(-6,7):
		cube(self,Vector3(k*.079,-.036,-2.296),Vector3(.013,.127,.014),Color("354050"))
	glass=roof[1]
	panels.append_array(bumpers.values())
	for panel in panels:original.append(panel.mesh)
	lever=cube(self,Vector3(0,.22,-.16),Vector3(.04,.19,.04),black)
	cube(lever,Vector3(0,.1,0),Vector3(.068,.063,.068),paint)
	lamp_mat.albedo_color=Color("ff2520")
	lamp_mat.emission_enabled=true
	lamp_mat.emission=Color("ff1804")
	for s in [-1,1]:
		cube(self,Vector3(s*.888,-.177,0),Vector3(.1,.085,1.9),black)
		cube(self,Vector3(s*.72,.582,-.675),Vector3(.057,.061,.948),black).rotation.x=-.56
		cube(self,Vector3(s*.721,.588,1.054),Vector3(.115,.093,1.06),paint).rotation.x=.48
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
		cube(self,Vector3(s*.64,.367,2.038),Vector3(.065,.052,.11),black)
		for j in 3:
			var led=cube(self,Vector3(s*(.393+.157*j),.23,2.267),Vector3(.151,.046,.039),Color.RED)
			led.material_override=lamp_mat
		disc(self,Vector3(s*.638,-.075,2.262),.072,.128,metal).rotation=Vector3(PI/2,0,0)
		cube(self,Vector3(s*.375,.27,.54),Vector3(.56,.78,.15),black).rotation.x=.13
		cube(self,Vector3(s*.38,.602,.56),Vector3(.308,.235,.18),rubber)
		cube(self,Vector3(s*.915,.196,.424),Vector3(.032,.032,.191),metal)
		cube(self,Vector3(s*.944,.082,.752),Vector3(.037,.129,.367),rubber).rotation.x=.20
		cube(self,Vector3(s*.951,.473,-.635),Vector3(.188,.026,.097),paint)
		for j in 4:
			cube(self,Vector3(s*(.55+j*.061),.071,2.273),Vector3(.039,.042,.035),Color("343a42"))
	roof[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	set_lights(false)
	cube(self,Vector3(0,.031,2.282),Vector3(.442,.108,.028),Color("c0c6c1"))
	var plate=Label3D.new()
	plate.text="MD  •  240"
	plate.font_size=42
	plate.pixel_size=.00168
	plate.modulate=Color("16222d")
	plate.outline_size=0
	plate.position=Vector3(0,.032,2.3)
	add_child(plate)
	cube(self,Vector3(0,.23,2.274),Vector3(.625,.019,.016),Color.RED).material_override=lamp_mat
	for i in 4:
		var pivot=Node3D.new()
		add_child(pivot)
		rims.append(pivot)
		var side=1 if i%2 else -1
		disc(pivot,Vector3.ZERO,.34,.249,rubber)
		disc(pivot,Vector3.ZERO,.252,.255,metal)
		disc(pivot,Vector3.ZERO,.23,.26,black)
		disc(pivot,Vector3.ZERO,.198,.263,Color("3c4651"))
		for k in 5:
			var a=k*TAU/5
			for turn in [-1,1]:
				cube(pivot,Vector3(side*.139,.134*cos(a),.134*sin(a)),Vector3(.017,.201,.019),metal).rotation.x=a+turn*.19
		disc(pivot,Vector3.ZERO,.062,.28,rubber)
	for s in [-1,1]:
		disc(self,Vector3(s*.638,-.075,2.33),.057,.012,rubber).rotation=Vector3(PI/2,0,0)
		for j in 3:
			cube(self,Vector3(s*(.154+j*.135),-.148,2.228),Vector3(.025,.105,.14),rubber)
	# Sills, rear valance, illuminated signature and centre diffuser.
	for side in [-1,1]:
		cube(self,Vector3(side*.795,.195,2.255),Vector3(.028,.115,.042),black).material_override=lamp_mat
		cube(self,Vector3(side*.899,.032,2.078),Vector3(.032,.119,.27),rubber)
		cube(self,Vector3(side*.94,-.103,-.42),Vector3(.035,.104,.68),black).rotation.x=.075
		cube(self,Vector3(side*.445,.34,-1.23),Vector3(.17,.016,.41),black).rotation.x=-.05
		cube(self,Vector3(side*.74,-.146,2.231),Vector3(.3,.027,.12),paint)
	cube(self,Vector3(0,-.116,2.257),Vector3(.84,.038,.086),metal)
	var liner=cube(self,Vector3(0,.087,-.055),Vector3(1.59,.034,1.34),black)
	inside_parts.append(liner)
	inside_parts.append(cube(self,Vector3(0,.798,.135),Vector3(1.51,.032,1.076),black))
	for piece in inside_parts:
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.hide()
	var badge=Label3D.new()
	badge.text="M  E  R  I  D  I  A  N"
	badge.font_size=42
	badge.pixel_size=.0011
	badge.position=Vector3(0,.145,2.281)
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
	hit_delay=maxf(0,hit_delay-get_physics_process_delta_time())
	lever.rotation.x=lerpf(lever.rotation.x,0. if c.box.gear==0 else (.32 if c.box.gear%2==0 else -.32),.15)
	lever.rotation.z=lerpf(lever.rotation.z,clampf((c.box.gear-3)*-.08,-.24,.24),.15)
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

const Debris=preload("res://src/debris.gd")
var panels=[]
var original=[]
var bumpers={}
var glass
var lever
var hit_delay=0.

func repair():
	for i in panels.size():
		panels[i].mesh=original[i]
		panels[i].show()
	if glass:glass.show()
	hit_delay=0.

func dent(point,severity):
	if severity<4.2 or hit_delay>0:return
	hit_delay=.18
	var intrusion=clampf(severity*.017,.07,.45)
	var inward=-Vector3(point.x,-.14,point.z).normalized()
	for panel in panels:
		if not panel.visible:continue
		var arrays=panel.mesh.surface_get_arrays(0)
		var vertices=arrays[Mesh.ARRAY_VERTEX]
		var touched=false
		for i in vertices.size():
			var v=vertices[i]
			var weight=1.-smoothstep(.12,1.3,v.distance_to(point))
			if weight<=0:continue
			touched=true
			vertices[i]+=weight*intrusion*(inward+Vector3.UP*sin(v.z*21+v.x*15)*.29)
		if touched:
			arrays[Mesh.ARRAY_VERTEX]=vertices
			var mesh=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			panel.mesh=mesh
	var world=get_tree().current_scene
	var vel=get_parent().linear_velocity*.52
	if severity>11 and glass.visible:
		glass.hide()
		for i in 16:
			var size=Vector3(.09,.025,randf_range(.04,.16))
			var pose=Transform3D(global_basis,to_global(Vector3(randf_range(-.74,.74),.63,randf_range(-.84,1.1))))
			var shard=Debris.body(world,pose,size,.05,vel+Vector3(randf_range(-4,4),3,randf_range(-5,5)),4.)
			Debris.block(shard,pose.scaled_local(size),Color("8abdcf"))
	if severity>15 and absf(point.z)>1.35:
		var side=signi(roundi(point.z))
		var panel=bumpers[side]
		if panel.visible:
			var pose=Transform3D(global_basis,to_global(Vector3(0,0,side*2.15)))
			var bumper=Debris.body(world,pose,Vector3(1.65,.32,.32),12.,vel+global_basis*Vector3(1,2,side*3))
			var copy=panel.duplicate()
			bumper.add_child(copy)
			copy.global_transform=global_transform
			panel.hide()
