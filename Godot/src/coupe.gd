extends Node3D
var paint=Color("ff5626")
var black=Color("131922")
var metal=Color("949fa5")
var rubber=Color("101217")
var rims=[]
var lamps=[]
var lit=false
var lens=StandardMaterial3D.new()

func set_lights(enabled):
	if lit==enabled and lens.emission_enabled:return
	lit=enabled
	lens.emission_enabled=true
	lens.emission=Color("dfedff")
	lens.emission_energy_multiplier=3. if lit else 0.
	for lamp in lamps:lamp.visible=lit

var roof=[]
var materials={}
var outside_parts=[]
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

var instrument
var readout
var dial
var bike_body
var parked
func make_bike(id):
	var builder=preload("res://src/models.gd").new()
	var spec=builder.SPECS[id]
	var coat=StandardMaterial3D.new()
	coat.vertex_color_use_as_albedo=true
	coat.cull_mode=BaseMaterial3D.CULL_DISABLED
	coat.roughness=.38
	bike_body=Node3D.new()
	add_child(bike_body)
	bike_body.position.y=-.51
	for seated in [true,false]:
		var body=MeshInstance3D.new()
		builder.rider=seated
		builder.coat_color=get_parent().get_parent().walker.colors[0]
		builder.cache.clear()
		body.mesh=builder.build(id)
		body.material_override=coat
		if seated:bike_body.add_child(body)
		else:
			parked=body
			parked.position.y=-.51
			add_child(parked)
			parked.hide()
	for axle in [11,12]:
		var rim=MeshInstance3D.new()
		rim.mesh=builder.axle(id)
		rim.material_override=coat
		rim.position=Vector3(0,spec[10]-.51,spec[3]*spec[axle])
		add_child(rim)
		rims.append(rim)
	instrument=Node3D.new()
	add_child(instrument)
	instrument.hide()
	var height=spec[4]+(.46 if id==32 else .24)-.51
	instrument.position=Vector3(0,height,-.46)
	var panel=Node3D.new()
	instrument.add_child(panel)
	panel.position=Vector3(0,.059,-.023)
	panel.rotation.x=-.58
	var width=.246 if id%2==0 else .19
	cube(panel,Vector3.ZERO,Vector3(width,.113,.057),black)
	cube(panel,Vector3(0,0,.03),Vector3(width-.012,.096,.008),paint)
	cube(panel,Vector3(0,0,.036),Vector3(width-.021,.087,.007),Color("0f1b22"))
	readout=Label3D.new()
	readout.font=preload("res://fonts/BarlowCondensed-Bold.ttf")
	readout.font_size=56
	readout.pixel_size=.00079
	readout.position=Vector3(0,-.005,.041)
	readout.modulate=Color("adfff1")
	readout.outline_size=0
	panel.add_child(readout)
	dial=cube(panel,Vector3(0,.033,.042),Vector3(.158,.006,.003),Color("ffb237"))
	dial.material_override=material(Color("ffb237")).duplicate()
	dial.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for side in [-1,1]:
		cube(instrument,Vector3(.203*side,.025,.02),Vector3(.056,.067,.088),rubber)
		cube(instrument,Vector3(.203*side,.045,.066),Vector3(.027,.016,.009),Color("cc4728"))
		cube(instrument,Vector3(.291*side,.009,-.071),Vector3(.156,.012,.014),metal).rotation.y=.15*side
		cube(instrument,Vector3(.28*side,.034,.025),Vector3(.094,.067,.11),Color("282c37")).rotation.x=-.28
		for j in 4:
			cube(instrument,Vector3(side*(.248+j*.021),.026,-.028),Vector3(.019,.046,.048),Color("50505a")).rotation.x=.41
		cube(instrument,Vector3(.267*side,-.043,.16),Vector3(.093,.1,.25),get_parent().get_parent().walker.colors[0]).rotation.x=.48
	var beam=SpotLight3D.new()
	beam.position=Vector3(0,.37,-.91)
	beam.rotation.x=-.11
	beam.spot_range=28
	beam.light_energy=6
	add_child(beam)
	lamps.append(beam)
	set_lights(false)

func _ready():
	if get_parent().bike:
		make_bike(get_parent().borrowed)
		return
	bodywork()
	# Glasshouse, crown and sculpted front and rear fascias.
	roof.append(loft([[-1.098,.298,.36,.778,.704],[-.61,.305,.667,.772,.675],[-.29,.31,.802,.741,.621],[.09,.312,.855,.74,.62],[.49,.317,.842,.753,.626],[.83,.327,.764,.768,.65],[1.28,.343,.524,.793,.707],[1.62,.354,.392,.811,.734]],Color("173247")))
	outside_parts.append(loft([[-.31,.79,.812,.628,.57],[-.13,.822,.855,.657,.577],[.22,.846,.872,.665,.575],[.51,.823,.859,.66,.575],[.78,.758,.795,.67,.61]],paint))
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
	lamp_mat.albedo_color=Color("ff2520")
	lamp_mat.emission_enabled=true
	lamp_mat.emission=Color("ff1804")
	for s in [-1,1]:
		cube(self,Vector3(s*.888,-.177,0),Vector3(.1,.085,1.9),black)
		cube(self,Vector3(s*.72,.582,-.675),Vector3(.057,.061,.948),black).rotation.x=-.56
		cube(self,Vector3(s*.721,.588,1.054),Vector3(.115,.093,1.06),paint).rotation.x=.48
		cube(self,Vector3(s*.752,.59,.51),Vector3(.045,.5,.085),black)
		outside_parts.append(cube(self,Vector3(s*.96,.432,-.64),Vector3(.22,.102,.136),black))
		# Recessed twin blades, shoulder trim and rear deck lip.
		cube(self,Vector3(s*.588,.084,-2.253),Vector3(.408,.10,.045),black)
		lens.albedo_color=Color("9fb3c4")
		for height in [.068,.107]:
			cube(self,Vector3(s*.59,height,-2.28),Vector3(.342,.017,.016),metal).material_override=lens
		var beam=SpotLight3D.new()
		add_child(beam)
		beam.position=Vector3(0,.1,-2.31)
		beam.rotation_degrees=Vector3(-6,0,0)
		beam.spot_range=32
		beam.spot_angle=29
		beam.spot_attenuation=1.6
		beam.light_energy=5
		beam.light_color=Color("e2efff")
		if s<0:lamps.append(beam)
		else:beam.queue_free()


		cube(self,Vector3(s*.64,.367,2.038),Vector3(.065,.052,.11),black)
		for j in 3:
			var led=cube(self,Vector3(s*(.393+.157*j),.23,2.267),Vector3(.151,.046,.039),Color.RED)
			led.material_override=lamp_mat
		disc(self,Vector3(s*.638,-.075,2.262),.072,.128,metal).rotation=Vector3(PI/2,0,0)
		cube(self,Vector3(s*.375,.27,.54),Vector3(.56,.78,.15),black).rotation.x=.13
		cube(self,Vector3(s*.38,.602,.56),Vector3(.308,.235,.18),rubber)
		cube(self,Vector3(s*.915,.196,.424),Vector3(.032,.032,.191),metal)
		# A continuous inset rocker follows the bottom edge of the door.
		cube(self,Vector3(s*.909,-.126,.04),Vector3(.025,.034,1.79),paint)
		cube(self,Vector3(s*.91,-.153,.04),Vector3(.022,.012,1.79),metal)
		cube(self,Vector3(s*.844,.388,-.64),Vector3(.177,.048,.075),black).rotation.z=s*.48
		outside_parts.append(cube(self,Vector3(s*.951,.473,-.635),Vector3(.188,.026,.097),paint))
		for j in 4:
			cube(self,Vector3(s*(.55+j*.061),.071,2.273),Vector3(.039,.042,.035),Color("343a42"))
	roof[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	set_lights(false)
	cube(self,Vector3(0,.031,2.282),Vector3(.442,.108,.028),Color("c0c6c1"))
	var plate=Label3D.new()
	plate.text="MD  •  290"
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

		cube(self,Vector3(side*.445,.34,-1.23),Vector3(.17,.016,.41),black).rotation.x=-.05
		cube(self,Vector3(side*.74,-.146,2.231),Vector3(.3,.027,.12),paint)
	cube(self,Vector3(0,-.116,2.257),Vector3(.84,.038,.086),metal)
	var liner=cube(self,Vector3(0,.087,-.055),Vector3(1.59,.034,1.34),black)
	inside_parts.append(liner)
	inside_parts.append(cube(self,Vector3(0,.847,.175),Vector3(1.56,.024,1.14),black))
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
	var c=get_parent()
	if c.variant:
		var model=c.profile[4]
		var builder=preload("res://src/models.gd").new()
		var spec=builder.SPECS[model]
		for child in get_children():
			if child not in rims+inside_parts+lamps:child.hide()
		if model in [0,20]:
			for side in [-1,1]:
				cube(self,Vector3(side*.292,spec[5]-.405,(spec[7]+spec[8])*spec[3]*.5),Vector3(.57,.118,.24),Color("e32b38") if side<0 else Color("328bfa"))
		var arrays=builder.build(model).surface_get_arrays(0)
		var vertices=arrays[Mesh.ARRAY_VERTEX]
		var scale_body=Vector3.ONE if c.borrowed>=0 else Vector3(1.91/spec[2],1.,4.46/spec[3])
		if c.borrowed>=0:
			for rim in rims:rim.scale=Vector3.ONE*spec[10]/.34
			for beam in lamps:beam.position.z=-spec[3]*.5-.04
		for i in vertices.size():vertices[i]=vertices[i]*scale_body-Vector3.UP*.51
		arrays[Mesh.ARRAY_VERTEX]=vertices
		# Glass triangles have a dedicated vertex colour in the fleet catalogue.
		var opaque=PackedInt32Array()
		var transparent=PackedInt32Array()
		for i in vertices.size():
			if arrays[Mesh.ARRAY_COLOR][i].to_html(false)==builder.GLASS.to_html(false):transparent.append(i)
			else:opaque.append(i)
		arrays[Mesh.ARRAY_INDEX]=transparent
		var panes=ArrayMesh.new()
		panes.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		glass=shape(self,panes,Vector3.ZERO,builder.GLASS)
		roof[1]=glass
		arrays[Mesh.ARRAY_INDEX]=opaque
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var skin=shape(self,mesh,Vector3.ZERO,paint)
		skin.material_override=material(paint).duplicate()
		skin.material_override.albedo_color=Color.WHITE
		skin.material_override.vertex_color_use_as_albedo=true
		roof[0]=skin
		panels[0]=skin
		original[0]=mesh
		# Preserve the actual nose and deck in the driver's view.
		var front=PackedInt32Array()
		for j in range(0,opaque.size(),3):
			if vertices[opaque[j]].z<-.91 and vertices[opaque[j+1]].z<-.91 and vertices[opaque[j+2]].z<-.91:
				front.append_array(opaque.slice(j,j+3))
		if front.size():
			arrays[Mesh.ARRAY_INDEX]=front
			var nose=ArrayMesh.new()
			nose.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var hood=shape(self,nose,Vector3.ZERO,paint)
			hood.material_override=skin.material_override
			inside_parts.append(hood)
	cabin=preload("res://src/cabin.gd").new()
	add_child(cabin)
	cabin.build(c,self)
	interior=true
	cockpit(false)

var cabin
var door
func open_door(side):
	if bike_body:
		cockpit(not get_parent().get_parent().walker.visible)
		instrument.hide()
		return
	if not door:
		door=Node3D.new()
		add_child(door)
		cube(door,Vector3(0,0,.574),Vector3(.088,.59,1.14),paint)
		cube(door,Vector3(0,.19,.56),Vector3(.097,.082,1.1),black)
		cube(door,Vector3(0,.11,.953),Vector3(.12,.032,.17),metal)
	if door.has_meta("motion"):door.get_meta("motion").kill()
	var car=get_parent()
	var dims=car.get_child(0).shape.size
	door.scale=Vector3.ONE
	door.position=Vector3(side*dims.x*.487,.077,-.69)
	if car.variant:
		var spec=preload("res://src/models.gd").SPECS[car.profile[4]]
		var height=spec[4]-spec[10]*.72
		door.position=Vector3(side*dims.x*.496,spec[4]-.51-height*.5,spec[7]*dims.z-.08)
		door.scale=Vector3(1.,height/.59,clampf(dims.z*.235,.82,1.32)/1.14)
	door.show()
	var motion=create_tween()
	door.set_meta("motion",motion)
	motion.set_trans(Tween.TRANS_SINE)
	motion.tween_property(door,"rotation:y",side*.94,.22)
	motion.tween_interval(.19)
	motion.tween_property(door,"rotation:y",0.,.26)
	motion.tween_callback(door.hide)
func sync(c):
	if bike_body:
		if instrument.visible:
			var digits="%03d  /  %s"%[roundi(c.kmh),str(c.box.gear)]
			if readout.text!=digits:readout.text=digits
			dial.scale.x=clampf(c.box.rpm/7000.,.01,1.)
		for i in 2:rims[i].position.y=preload("res://src/models.gd").SPECS[c.borrowed][10]-.51+c.travel[i*2]
		for i in 2:rims[i].basis=Basis(Vector3.UP,-c.rack if not i else 0)*Basis(Vector3.RIGHT,-c.spin[i*2])
		return
	for i in 4:
		rims[i].position=c.hub(i)-Vector3.UP*(c.REST-c.travel[i])
		var radius=preload("res://src/models.gd").SPECS[c.borrowed][10] if c.borrowed>=0 else .34
		rims[i].position.y+=radius-.34
		rims[i].basis=(Basis(Vector3.UP,-c.rack if i<2 else 0)*Basis(Vector3.RIGHT,-c.spin[i])).scaled_local(Vector3.ONE*radius/.34)
	hit_delay=maxf(0,hit_delay-get_physics_process_delta_time())
	if interior:cabin.update(c,get_physics_process_delta_time())
	lamp_mat.emission_energy_multiplier=3. if c.box.brake>.1 or c.hand else (.95 if lit else .32)

func cockpit(active):
	if bike_body:
		instrument.visible=active and not get_parent().get_parent().walker.visible
		bike_body.visible=not active
		parked.visible=active
		return
	if active==interior:return
	interior=active
	cabin.visible=active
	for rim in rims:rim.visible=not active
	for part in roof:
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if active else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for part in inside_parts:part.visible=active
	for part in outside_parts:part.visible=not active and get_parent().variant==0

const Debris=preload("res://src/debris.gd")
var panels=[]
var original=[]
var bumpers={}
var glass
var hit_delay=0.

func repair():
	for i in panels.size():
		panels[i].mesh=original[i]
		panels[i].visible=i==0 or get_parent().variant==0
		panels[i].transform=Transform3D.IDENTITY
	if glass:glass.show()
	hit_delay=0.

func dent(point,severity):
	if bike_body:return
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
			shard.get_child(1).layers=4
	if severity>7 and severity<=15 and absf(point.z)>1.35:
		var hanging=bumpers[signi(roundi(point.z))]
		hanging.rotation.z=-signf(point.x)*.136
		hanging.position.y=-.119
	if severity>15 and absf(point.z)>1.35:
		var side=signi(roundi(point.z))
		var panel=bumpers[side]
		if panel.visible:
			var pose=Transform3D(global_basis,to_global(Vector3(0,0,side*2.56)))
			var bumper=Debris.body(world,pose,Vector3(1.65,.32,.32),12.,vel+global_basis*Vector3(1,2,side*3),0)
			bumper.collision_mask=23
			world.city.loose.append(bumper)
			var copy=panel.duplicate()
			bumper.add_child(copy)
			copy.global_transform=global_transform.translated_local(Vector3(0,0,side*.4))
			panel.hide()
