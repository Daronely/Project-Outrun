extends Node3D
var car=preload("res://src/car.gd").new()
var tick=0
var hundred=false
var stopped=false
var mark=0.
func _ready():
	var floor_body=StaticBody3D.new()
	add_child(floor_body)
	var collider=CollisionShape3D.new()
	collider.shape=WorldBoundaryShape3D.new()
	floor_body.add_child(collider)
	add_child(car)
	car.spawn(Vector3.ZERO,0)
	car.box.ignition(false)
	Engine.max_fps=0
func _physics_process(dt):
	tick+=1
	if tick<100:return
	var test=OS.get_cmdline_user_args()
	car.gas=1
	if not hundred and car.kmh>=100:
		print("0-100 ",(tick-100)*dt)
		hundred=true
		mark=car.position.z
	if "brake" in test and hundred:
		car.gas=0
		car.brake=1
		if car.kmh<1:
			print("stop ",mark-car.position.z)
			get_tree().quit()
	if "turn" in test and tick>510:
		car.gas=.25
		car.steer=.4
	if tick%500==0:print(tick," ",car.position," kph ",snapped(car.kmh,.1)," gear ",car.box.gear," rpm ",int(car.box.rpm)," load ",car.loads," slip ",car.slip," up ",car.basis.y)
	if tick>=6500:get_tree().quit()
