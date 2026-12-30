extends Node
# Closed-loop route validation through normal steering and pedals.
var root
var car
var step=0
var corners=[Vector3(0,0,-480),Vector3(-1250,0,-480),Vector3(-1250,0,-1070),Vector3(780,0,-1070),Vector3(780,0,210),Vector3(0,0,210),Vector3(0,0,-50)]
var segment=0
var previous=0
func _ready():
	root=get_parent()
	car=root.car
	root.start_race()
func _physics_process(dt):
	if root.quitting:return
	step+=1
	var p=car.position*Vector3(1,0,1)
	var goal=corners[segment]
	var distance=goal.distance_to(p)
	if distance<6.2 and segment+1<corners.size():
		segment+=1
		goal=corners[segment]
		distance=p.distance_to(goal)
	var a=corners[segment-1] if segment else Vector3(0,0,74)
	var dir=(goal-a).normalized()
	var along=clampf((p-a).dot(dir)+clampf(car.speed*.95,10,40),0,a.distance_to(goal))
	var steer_target=car.to_local(a+dir*along)
	var curve=atan2(steer_target.x,-steer_target.z)
	var authority=deg_to_rad(3.+32./(1+pow(car.kmh/48,2)))
	car.steer=clampf(atan2(5.4*sin(curve),steer_target.length())/authority,-1.,1.)
	var want=minf(42.,sqrt(24+8.4*maxf(0,distance-18)))
	want*=clampf(1-.65*absf(curve),.2,1.)
	car.gas=clampf((want-car.speed)*.9,0,1)
	car.brake=clampf((car.speed-want)*.22,0,.91)
	if root.next!=previous:
		previous=root.next
		print("Gate ",root.city.ROUTE.size() if root.next<0 else root.next," at ",car.position," t=",root.timer)
	if root.next==-1 and root.finish_time>0 and root.traffic.enabled:
		print("Completed ",root.timer)
		root.quit_clean()
	elif step>37000 or (step%2000==0 and car.kmh<2):
		print("Stopped ",car.position," segment ",segment," next ",root.next)
		root.quit_clean(1)
