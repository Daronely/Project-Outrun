extends Node3D
# One instanced draw for signals and luminous lenses, one for ground marks.
var lamps
var marks
var lit=0
var count=0
func batch(flat):
	var n=MultiMeshInstance3D.new()
	n.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var b=MultiMesh.new()
	b.transform_format=MultiMesh.TRANSFORM_3D
	b.use_colors=true
	b.mesh=PlaneMesh.new() if flat else BoxMesh.new()
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if flat:
		var g=GradientTexture2D.new()
		g.fill=GradientTexture2D.FILL_RADIAL
		g.fill_from=Vector2(.5,.5)
		g.fill_to=Vector2(1.,.5)
		g.gradient=Gradient.new()
		g.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		m.albedo_texture=g
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	b.mesh.material=m
	b.instance_count=1400
	b.visible_instance_count=0
	n.multimesh=b
	return b

func _ready():
	lamps=batch(false)
	marks=batch(true)

func lens(t,p,s,color):
	lamps.set_instance_transform(lit,t*Transform3D(Basis.IDENTITY.scaled(s),p))
	lamps.set_instance_color(lit,color)
	lit+=1

func patch(t,z,w,h,color):
	marks.set_instance_transform(count,t*Transform3D(Basis.IDENTITY.scaled(Vector3(w*.5,1,h*.5)),Vector3(0,.026,z)))
	marks.set_instance_color(count,color)
	count+=1

func vehicle(t,w,l,y,night,turn,wet,blink,model=-1):
	patch(t,0,w*1.35,l*1.18,Color(0,0,0,.78))
	if w<1.:
		if night:
			lens(t,Vector3(0,.40 if model==33 else y+.13,-.61),Vector3(.158,.106,.085),Color("e6f7ff"))
			lens(t,Vector3(0,y,.622),Vector3(.176,.064,.062),Color("ff3936"))
			patch(t,-l*.5-1.6,1.52,4.,Color(.73,.85,1.,.16))
		return
	for s in [-1,1]:
		var x=w*s*.337
		if night:
			lens(t,Vector3(x,y,-l*.5-.028),Vector3(w*.19,.067,.067),Color("e6f7ff"))
			lens(t,Vector3(x,y,l*.5+.028),Vector3(w*.21,.074,.061),Color("ff3936"))
		if blink and (turn==s or turn==2):
			for end in [-1,1]:lens(t,Vector3(w*s*.424,y+.08,end*(l*.5+.038)),Vector3(.13,.065,.065),Color("ffad21"))
	if night:
		patch(t,-l*.5-2.,w*1.8,5.,Color(.73,.85,1.,.37 if wet else .16))
		if wet:patch(t,l*.5+1.,w,3.,Color(.94,.07,.05,.31))

func _process(_dt):
	var game=get_parent()
	if game.page or game.sim:return
	lit=0
	count=0
	var wet=game.weather==1
	var blink=fmod(Time.get_ticks_msec()*.001,.88)<.44
	var center=game.focus()
	for c in game.traffic.fleet:
		if not c.active or c.node.position.distance_squared_to(center)>25600 or c.wreck>0:continue
		var spec=game.traffic.models.SPECS[c.model]
		var turn=signf(c.lane-c.offset)
		if c.turn!=null:turn=signf(c.turn[5].dot(c.dir.cross(Vector3.UP)))
		if c.empty or c.rescue:turn=2
		vehicle(c.node.get_global_transform_interpolated(),spec[2],spec[3],spec[4]*(1. if c.model>=30 else .74),game.was_dark,turn,wet,blink,c.model)
	var car=game.car
	if car.contact and car.basis.y.y>.95:
		var t=car.get_global_transform_interpolated()
		t.origin.y-=.51
		var s=car.get_child(0).shape.size
		vehicle(t,s.x,s.z,game.traffic.models.SPECS[car.borrowed][4] if car.bike else .63,car.shell.lit,game.signal_mode,wet,blink,car.borrowed)
	if game.walker.visible and game.walker.is_on_floor():patch(game.walker.global_transform,0,.88,.71,Color(0,0,0,.84))
	for person in game.traffic.crowd.people:
		if person[7]<=game.traffic.crowd.clock and person[8].distance_squared_to(center)<4900:
			patch(Transform3D(Basis.IDENTITY,person[8]),0,.89,.73,Color(0,0,0,.76))
	lamps.visible_instance_count=lit
	marks.visible_instance_count=count
