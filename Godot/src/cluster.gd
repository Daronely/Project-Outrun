extends Node2D
const FONT=preload("res://fonts/BarlowCondensed-Bold.ttf")
var car
var accent
var route=false
func label(p,s,h,color=Color.WHITE):
	var width=FONT.get_string_size(s,0,-1,h).x
	draw_string(FONT,p-Vector2(width*.5,0),s,0,-1,h,color)

func _draw():
	if not car:return
	var dim=Color("88a4b9")
	draw_rect(Rect2(0,0,800,300),Color("09111c"))
	if route:
		var mid=Vector2(540,148)
		for edge in car.get_parent().city.edges:
			var a=Vector2(edge[0].x-car.position.x,edge[0].z-car.position.z).rotated(car.rotation.y)
			var b=Vector2(edge[1].x-car.position.x,edge[1].z-car.position.z).rotated(car.rotation.y)
			if a.length()<600:draw_line(mid+a,mid+b,Color("365266"),edge[2]+3,true)
		var route_points=car.get_parent().nav.path
		for i in range(1,route_points.size()):
			var a=route_points[i-1]-car.position
			var b=route_points[i]-car.position
			draw_line(mid+Vector2(a.x,a.z).rotated(car.rotation.y),mid+Vector2(b.x,b.z).rotated(car.rotation.y),accent,8,true)
		draw_rect(Rect2(0,0,308,300),Color("101c2a"))
		draw_colored_polygon([mid+Vector2(0,-26),mid+Vector2(18,18),mid+Vector2(0,10),mid+Vector2(-18,18)],accent)
		label(Vector2(155,76),"MERIDIAN",50)
		label(Vector2(155,147),car.profile[0].to_upper(),39,accent)
		label(Vector2(155,226),car.drive_name()+"    /    "+("MT" if car.box.manual else "AT"),36,dim)
		return
	for j in 2:
		var center=Vector2(153+j*494,153)
		var value=car.box.rpm/8000. if j==0 else car.kmh/280.
		draw_arc(center,125,2.38,7.05,64,Color("294159"),10,true)
		draw_arc(center,125,2.38,2.38+4.67*value,56,accent,11,true)
		for i in 41:
			var axis=Vector2.RIGHT.rotated(2.38+4.67*i/40.)
			draw_line(center+axis*116,center+axis*(99 if i%5==0 else 109),Color("ff4937") if i>=34 else dim,3,true)
			if i%5==0:label(center+axis*80+Vector2(0,10),str(i/5 if not j else i*7),27)
		draw_line(center,center+Vector2.RIGHT.rotated(2.38+4.67*value)*107,accent,6,true)
		draw_circle(center,12,Color.WHITE)
		label(center+Vector2(0,89),"RPM" if not j else "KM/H",29,dim)
	label(Vector2(400,55),"MERIDIAN",34,accent)
	label(Vector2(400,170),"%03d"%car.kmh,125)
	var gear=car.box.gear
	label(Vector2(400,232),("MT   " if car.box.manual else "AT   ")+("R" if gear<0 else ("N" if not gear else str(gear))) if car.box.running else "OFF",53,accent)
