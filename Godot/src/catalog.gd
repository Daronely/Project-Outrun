extends SceneTree
# Run with godot --script src/catalog.gd from the project directory.
func _initialize():
	call_deferred("render")

func render():
	var stage=Node3D.new()
	root.add_child(stage)
	root.size=Vector2i(1680,1050)
	var camera=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=8.24
	camera.position=Vector3(0,0,10)
	var environment=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("142234")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color.WHITE
	environment.ambient_light_energy=.81
	camera.environment=environment
	var sun=DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation=Vector3(-.72,.42,0)
	var crowd=preload("res://src/pedestrians.gd").new()
	stage.add_child(crowd)
	crowd.poses.resize(30*crowd.PARTS)
	crowd.batch.multimesh.instance_count=30*crowd.PARTS
	for i in 30:
		var position=Vector3((i%10-4.5)*1.28,1.52-floori(i/10.)*2.39,0)
		var k=i*crowd.PARTS
		for j in crowd.PARTS:crowd.batch.multimesh.set_instance_color(k+j,crowd.catalog[i][j])
		crowd.pose_person(k,Transform3D(Basis(Vector3.UP,PI+.34),position),i,i%20,.64,1.)
		var label=Label3D.new()
		label.font=preload("res://fonts/BarlowCondensed-Medium.ttf")
		label.text="%02d   %s"%[i+1,crowd.STATES[i%20]]
		label.font_size=24
		label.outline_size=0
		label.pixel_size=.0076
		label.modulate=Color("72ecd3")
		stage.add_child(label)
		label.position=position-Vector3.UP*.2
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/walkers.png")
	quit()
