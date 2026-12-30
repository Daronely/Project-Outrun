extends Control
const B=preload("res://fonts/BarlowCondensed-Bold.ttf")
const M=preload("res://fonts/BarlowCondensed-Medium.ttf")
const INK=Color("111820ec")
const DIM=Color("a7b5c3")
const ORANGE=Color("ff6935")
const AQUA=Color("57ffce")
const WHITE=Color("fcfcfa")
var game
var car
var option_rects=[]
var frame_ms=16.
var center=Vector2.ZERO
var map_origin=Vector3(10000,0,0)
var roads=[]

func txt(p,s,px=18,col=WHITE,font=M,align=0):
	var w=font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,p-Vector2(align*w,0),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func panel(x,y,w,h,c=INK):
	draw_rect(Rect2(x,y,w,h),c)

func district():
	var p=game.focus()
	if maxf(absf(p.x),absf(p.z))>1760:return "EXPRESS LOOP"
	if p.z>1020:return "PROVING GROUNDS"
	if p.x>1100:return "SKYLINE RIDGE"
	if p.x< -780:return "FREIGHT YARD"
	if p.z< -730:return "NORTH HEIGHTS"
	return "CENTRAL AVENUE"

func _process(dt):
	frame_ms=lerpf(frame_ms,dt*1000,.06)

func _draw():
	if not game:return
	car=game.car
	center=size*.5
	if game.page==5:
		atlas()
		return
	if game.page:
		pause_screen()
		return
	if game.weather==1:
		var t=Time.get_ticks_msec()*.001
		var sweep=sin(t*4.)*.83
		for i in (84 if game.city.quality else 39):
			var p=Vector2(fmod(i*373.+30*t,size.x),fmod(i*59.+t*(610+13*(i%9)),size.y))
			draw_line(p,p+Vector2(-3,15),Color(.76,.88,1.,.34),1.)
		if car.shell.interior:
			for i in 2:
				var pivot=Vector2(size.x*(.24+i*.44),size.y*.73)
				var end=pivot+Vector2.UP.rotated(sweep)*size.y*.49
				draw_line(pivot,end,INK,4)
				draw_line(pivot.lerp(end,.39),end,Color("141921"),8)
	panel(size.x-99,18,80,29,INK)
	txt(Vector2(size.x-59,39),"%d FPS"%Engine.get_frames_per_second(),17,AQUA,B,.5)
	if game.walker.visible:
		map()
		pursuit_overlay()
		if game.walker.stunned>0:txt(center+Vector2(0,80),"DOWN   /   %.1f"%game.walker.stunned,22,ORANGE,B,.5)
		panel(center.x-230,size.y-72,460,48)
		var near=game.walker.nearest_ride()!=null
		txt(Vector2(center.x,size.y-84),"WHEEL   /   "+("PISTOL" if game.walker.armed else "FISTS")+"      LMB   /   ATTACK",16,WHITE,M,.5)
		if game.walker.armed:
			draw_circle(center,3,WHITE)
			if game.walker.strike>.25:draw_arc(center,11,0,TAU,20,ORANGE,2)
		txt(Vector2(center.x,size.y-40),"WASD    WALK       V    VIEW       "+("F    ENTER" if near else "%d m    CAR"%game.focus().distance_to(car.position)),23,AQUA,B,.5)
		return
	var x=size.x-288
	var y=size.y-149
	var gear="R" if car.box.gear==-1 else ("N" if car.box.gear==0 else str(car.box.gear))
	if not car.shell.interior:
		panel(x,y,254,116)
		pursuit_overlay()
		if not car.box.running:
			panel(center.x-154,101,308,46,INK)
			txt(Vector2(center.x,132),"ENGINE OFF   /   "+OS.get_keycode_string(game.keys.Ignition) if car.gas>.1 else OS.get_keycode_string(game.keys.Ignition)+"    /    START ENGINE",25,ORANGE,B,.5)
		elif car.box.rpm>=6750:
			txt(Vector2(center.x,130),"REV LIMIT",24,ORANGE,B,.5)
		if car.box.manual:txt(Vector2(x+94,y-10),"CLUTCH" if car.pedal else "MT",15,AQUA)
		if car.shell.lit:txt(Vector2(x+10,y-10),"LIGHTS",17,AQUA)
		if car.box.manual and car.box.rpm>6350 and car.box.gear in [1,2,3,4,5]:
			txt(Vector2(x+154,y-10),"SHIFT UP",18,ORANGE,B)
		for i in 32:
			var col=Color("3b4650")
			if car.box.rpm>=i*219:col=ORANGE if i>=27 else WHITE
			panel(x+16+7*i,y+14,5,10,col)
		txt(Vector2(x+16,y+83),"%03d"%roundi(car.kmh),76,WHITE,B)
		txt(Vector2(x+129,y+79),"KM/H",17,DIM)
		txt(Vector2(x+129,y+54),"MT" if car.box.manual else "AT",20,WHITE,B)
		panel(x+185,y+33,51,53,ORANGE)
		txt(Vector2(x+210,y+77),gear,49,INK,B,.5)
		txt(Vector2(x+16,y+105),"%04d RPM"%int(car.box.rpm),16,DIM)
		txt(Vector2(x+121,y+105),"ABS" if car.abs_on else "•",15,AQUA)
		txt(Vector2(x+153,y+105),"TCS" if car.tcs else "•",15,AQUA)
		txt(Vector2(x+188,y+105),"LOCK" if car.hand else ("CS" if car.counter else car.drive_name()),15,ORANGE if car.hand else DIM)
	else:
		pursuit_overlay()
		if not car.box.running:txt(Vector2(center.x,53),"I    /    START ENGINE",19,ORANGE,B,.5)
	map()
	panel(32,29,235,55)
	panel(32,29,5,55,ORANGE)
	txt(Vector2(51,64),"02",30,ORANGE,B)
	txt(Vector2(90,52),"M E R I D I A N",15,DIM)
	txt(Vector2(90,73),district(),20,WHITE,B)
	if game.gate.visible:
		panel(center.x-155,29,310,64)
		panel(center.x-155,89,310*game.next/game.city.ROUTE.size(),4,AQUA)
		txt(Vector2(center.x-138,68),"GATE   %02d / %02d"%[game.next+1,game.city.ROUTE.size()],23,AQUA,B)
		txt(Vector2(center.x+139,70),clock(game.timer),33,WHITE,B,1)
		var dest=game.gate.position+Vector3.UP*6.6
		var turns={2:"LEFT",5:"RIGHT",7:"RIGHT",10:"RIGHT",12:"RIGHT",14:"RIGHT"}
		if turns.has(game.next) and car.position.distance_to(dest)<220:
			panel(center.x-84,99,168,32,INK)
			txt(Vector2(center.x,122),"NEXT   /   "+turns[game.next],19,ORANGE,B,.5)
		var point=game.rig.unproject_position(dest)
		if game.rig.is_position_behind(dest):point=Vector2(72 if car.to_local(dest).x<0 else size.x-72,center.y)
		point=point.clamp(Vector2(66,142),size-Vector2(66,182))
		panel(point.x-36,point.y-34,72,30)
		txt(point-Vector2(0,11),"%d m"%car.position.distance_to(dest),19,AQUA,B,.5)
		draw_colored_polygon([point-Vector2(9,0),point+Vector2(9,0),point+Vector2(0,9)],AQUA)
	elif game.finish_time>0:
		panel(center.x-172,30,344,83)
		txt(Vector2(center.x,65),"FINISH    "+clock(game.timer),32,AQUA,B,.5)
		txt(Vector2(center.x,94),"BEST   "+clock(game.record)+"     /     ENTER   RESTART",18,WHITE,M,.5)
	if game.fade>0 and (not car.shell.interior or not game.tip.begins_with("I   Ignition")):
		var lines=game.tip.split("      ")
		var tip_y=size.y-70
		var budget=size.x-620
		var row=""
		for i in range(lines.size()-1,-1,-1):
			var candidate=lines[i]+("     "+row if row else "")
			if row and M.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>budget:
				tip_line(row,tip_y)
				tip_y-=39
				row=lines[i]
			else:row=candidate
		tip_line(row,tip_y)
	if game.stats:telemetry()
	if game.debug:debug_lines()

func tip_line(line,y):
	var w=M.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36.
	if w>size.x-580:y=minf(y,size.y-215)
	panel(center.x-w*.5,y,w,35)
	txt(Vector2(center.x,y+24),line,18,WHITE,M,.5)

func clock(t):
	return "%02d:%02d.%02d"%[int(t/60),int(t)%60,int(t*100)%100]

func project(p):
	return Vector2(p.x-game.focus().x,p.z-game.focus().z).rotated(game.walker.yaw if game.walker.visible else car.rotation.y)*.27

func map():
	var mid=Vector2(122,size.y-122)
	draw_circle(mid,91,INK,true,-1,true)
	draw_arc(mid,91,0,TAU,92,Color("cddbe579"),1.6,true)
	if map_origin.distance_squared_to(game.focus())>1600:
		map_origin=game.focus()
		roads.clear()
		for e in game.city.edges:
			if Geometry3D.get_closest_point_to_segment(map_origin,e[0],e[1]).distance_squared_to(map_origin)<144400:roads.append(e)
	for e in roads:
		var a=project(e[0])
		var b=project(e[1])
		var dir=(b-a).normalized()
		var t=-a.dot(dir)
		var q=a+dir*t
		if q.length_squared()>=6889:continue
		var span=sqrt(6889-q.length_squared())
		var lo=maxf(0,t-span)
		var hi=minf(a.distance_to(b),t+span)
		if hi>lo:draw_line(mid+a+dir*lo,mid+a+dir*hi,Color("738393"),e[2]*.74,true)
	var nav=game.nav
	if nav.marker!=null:
		for i in range(1,nav.path.size()):
			var a=project(nav.path[i-1])
			var b=project(nav.path[i])
			if a.length()<80 or b.length()<80:draw_line(mid+a.limit_length(81),mid+b.limit_length(81),AQUA,4,true)
		draw_circle(mid+project(nav.marker).limit_length(81),5,AQUA)
		panel(mid.x-66,mid.y-123,132,27,INK)
		txt(mid+Vector2(0,-103),"%d m"%nav.distance,18,AQUA,B,.5)
	var cops=game.traffic.police
	for unit in cops.units:
		var dot=project(unit.node.position)
		draw_circle(mid+dot,4,Color("479aff"))
		var r=cops.radius*.27
		for i in 48:
			var a=dot+Vector2.RIGHT.rotated(TAU*i/48)*r
			var b=dot+Vector2.RIGHT.rotated(TAU*(i+1)/48)*r
			if a.length()<88 and b.length()<88:draw_line(mid+a,mid+b,Color("5bb2ff"),1.7)
	if game.gate.visible:
		var marker=project(game.gate.position).limit_length(80)
		draw_dashed_line(mid,mid+marker,AQUA,2,5)
		draw_circle(mid+marker,5,AQUA)
	var north=Vector2.UP.rotated(game.walker.yaw if game.walker.visible else car.rotation.y)
	txt(mid+north*90+Vector2(0,5),"N",16,WHITE,B,.5)
	draw_colored_polygon([mid+Vector2(0,-12),mid+Vector2(9,9),mid+Vector2(0,5),mid+Vector2(-9,9)],ORANGE)

func telemetry():
	panel(32,100,540,236)
	txt(Vector2(50,129),"%d FPS    %.1f ms    FORCE STEP   %d µs    %d Nm"%[Engine.get_frames_per_second(),frame_ms,car.physics_us,car.box.torque],20,AQUA,B)
	txt(Vector2(50,157),"VELOCITY  %s    ANGULAR  %s"%[car.linear_velocity.snapped(Vector3.ONE*.1),car.angular_velocity.snapped(Vector3.ONE*.1)],16)
	txt(Vector2(50,182),"GAS %d%%    BRAKE %d%%    RACK %.1f°    LATERAL  %.1f    LONG  %.1f m/s²"%[car.box.gas*100,car.box.brake*100,rad_to_deg(car.rack),car.accel.x,-car.accel.z],16)
	for i in 4:
		var y=213+i*28
		txt(Vector2(50,y),["FL","FR","RL","RR"][i],17,WHITE,B)
		txt(Vector2(85,y),"ROAD" if car.loads[i]>0 else "AIR",16,AQUA if car.loads[i]>0 else ORANGE)
		txt(Vector2(143,y),"%d rpm"%(car.wheel_speed[i]*9.5493),16)
		txt(Vector2(223,y),"%d N"%car.loads[i],16)
		txt(Vector2(290,y),"%d mm"%(car.travel[i]*1000),16)
		txt(Vector2(365,y),"SLIP  %.2f"%car.slip[i],16)
		txt(Vector2(453,y),"ANGLE  %.1f°"%rad_to_deg(car.angle[i]),16)

func line3(a,b,c):
	var cam=game.rig
	if not cam.is_position_behind(a) and not cam.is_position_behind(b):
		draw_line(cam.unproject_position(a),cam.unproject_position(b),c,2,true)

func debug_lines():
	for i in 4:
		line3(car.global_transform*car.HUBS[i],car.hit[i],Color.YELLOW)
		line3(car.hit[i],car.hit[i]+car.forces[i]/2800.,ORANGE)
		line3(car.hit[i],car.hit[i]+car.normals[i]*car.loads[i]/3500.,AQUA)
	line3(car.position,car.position+car.linear_velocity*.3,Color.SKY_BLUE)
	draw_circle(game.rig.unproject_position(car.position),4,Color.RED)
	for e in game.city.edges:
		if e[0].distance_squared_to(car.position)<80000:line3(e[0]+Vector3.UP*.15,e[1]+Vector3.UP*.15,AQUA)
	for shape in car.get_children():
		if not shape is CollisionShape3D:continue
		for i in 8:
			var corner=Vector3(i&1,(i>>1)&1,(i>>2)&1)-Vector3.ONE*.5
			for axis in 3:
				if corner[axis]<0:
					var v=Vector3.ZERO
					v[axis]=1.
					line3(shape.global_transform*(corner*shape.shape.size),shape.global_transform*((corner+v)*shape.shape.size),WHITE)

func pause_screen():
	panel(0,0,size.x,size.y,Color("06101bbb"))
	if game.page==1 and game.old_launcher:
		txt(Vector2(center.x,62),"F5     Download the new launcher for automatic launcher updates",22,AQUA,B,.5)
	var options=game.entries()
	var cols=2 if options.size()>10 else 1
	var rows=ceili(float(options.size())/cols)
	var w=cols*337
	var start=center-Vector2(w*.5,rows*23+22)
	if game.page==6:
		start.x-=134
		var wlk=game.walker
		var p=center+Vector2(184,0)
		panel(p.x-116,p.y-220,232,438,INK)
		preview(wlk,p)
		txt(p+Vector2(0,-178),"DRIVER   /   01",19,AQUA,B,.5)
	panel(start.x-24,start.y-77,w+44,rows*46+147,INK)
	txt(start+Vector2(0,-26),["","PAUSED","FAST TRAVEL","SETTINGS","CONTROLS","","CHARACTER"][game.page],40,WHITE,B)
	txt(start+Vector2(w-5,-26),"MERIDIAN    /    02",19,ORANGE,B,1)
	option_rects.clear()
	for i in options.size():
		var p=start+Vector2(floori(i/float(rows))*337,(i%rows)*46)
		var rect=Rect2(p,Vector2(330,40))
		option_rects.append(rect)
		var chosen=i==game.selected
		draw_rect(rect,ORANGE if chosen else Color("27333d"))
		txt(p+Vector2(14,28),options[i],21,WHITE,B if chosen else M)
		if game.page==4 and i<game.keys.size():
			txt(p+Vector2(314,28),OS.get_keycode_string(game.keys[options[i]]),18,WHITE if chosen else DIM,M,1)
	txt(start+Vector2(0,rows*46+33),"Press a key   /   ESC cancels" if game.binding else "ARROWS    Navigate        ENTER    Select        ESC    Back",18,AQUA if game.binding else DIM)

func mouse(p,click):
	for i in option_rects.size():
		if option_rects[i].has_point(p):
			game.selected=i
			if click:game.choose(i)
			return

func pursuit_overlay():
	var cops=game.traffic.police
	if cops.stars:
		var pulse=.36+.23*sin(game.traffic.elapsed*10.)
		for i in 14:
			var opacity=pulse*pow(1.-i/14.,2)
			panel(i*5,0,5,size.y,Color(.99,.05,.1,opacity))
			panel(size.x-(i+1)*5,0,5,size.y,Color(.06,.32,1.,opacity))
		panel(center.x-154,18,308,70,INK)
		for j in 5:
			var points=PackedVector2Array()
			for k in 10:points.append(Vector2(center.x+(j-2)*35,40)+Vector2.UP.rotated(k*PI/5)*(14 if k%2==0 else 6))
			draw_colored_polygon(points,ORANGE if j<cops.stars else Color("49505c"))
		var label="PURSUIT     %d m    /    %d m"%[cops.closest,cops.radius]
		if cops.block_point!=null:label="ROADBLOCK    /    %d m"%game.focus().distance_to(cops.block_point)
		if cops.lost>.25:label="SEARCHING     /     %.1f s"%(8.-cops.lost)
		if cops.arrest>0:
			label="ARREST IN    %.1f s"%(4.-cops.arrest)
			panel(center.x-154,83,308*cops.arrest/4.,5,ORANGE)
		txt(Vector2(center.x,75),label,19,WHITE,B,.5)
	elif cops.notice_time>0:
		panel(center.x-156,22,312,51,INK)
		txt(Vector2(center.x,56),cops.notice,24,AQUA,B,.5)

func atlas_scale():
	return minf(size.y-60,size.x-420)/3860.

func atlas_center():
	return Vector2(size.x*.5-151,size.y*.5)

func atlas_pos(p):
	return atlas_center()+Vector2(p.x,p.z)*atlas_scale()

func pin(pos):
	var offset=(pos-atlas_center())/atlas_scale()
	if maxf(absf(offset.x),absf(offset.y))<=1930:
		game.nav.set_pin(Vector3(offset.x,0,offset.y),game.focus())

func atlas():
	panel(0,0,size.x,size.y,Color("0c151ef9"))
	var origin=atlas_center()
	var half=1930*atlas_scale()
	panel(origin.x-half,origin.y-half,half*2,half*2,Color("152331"))
	for edge in game.city.edges:
		draw_line(atlas_pos(edge[0]),atlas_pos(edge[1]),Color("889eb0") if edge[2]>2 else Color("506579"),maxf(1.,edge[2]*.49),true)
	for site in game.city.SITES:draw_circle(atlas_pos(Vector3(site[1],0,site[2])),3,WHITE)
	var nav=game.nav
	if nav.marker!=null:
		for i in range(1,nav.path.size()):draw_line(atlas_pos(nav.path[i-1]),atlas_pos(nav.path[i]),AQUA,4,true)
		draw_circle(atlas_pos(nav.marker),10,AQUA,false,3,true)
		draw_circle(atlas_pos(nav.marker),4,AQUA)
	for c in game.traffic.police.units:
		draw_circle(atlas_pos(c.node.position),game.traffic.police.radius*atlas_scale(),Color("408eff"),false,2,true)
	if game.walker.visible:draw_circle(atlas_pos(car.position),6,AQUA)
	var parking=atlas_pos(Vector3(-1570,0,234))
	draw_circle(parking,13,Color("2071c0"))
	txt(parking+Vector2(0,7),"P",21,WHITE,B,.5)
	var here=atlas_pos(game.focus())
	draw_circle(here,8,ORANGE)
	draw_circle(here,11,WHITE,false,1.5,true)
	var x=origin.x+half+48
	txt(Vector2(x,96),"MERIDIAN    /    02",19,ORANGE,B)
	txt(Vector2(x,153),"ROAD MAP",46,WHITE,B)
	txt(Vector2(x,199),district(),22,DIM)
	panel(x,230,252,2,Color("384452"))
	txt(Vector2(x,280),"DESTINATION",18,AQUA,B)
	txt(Vector2(x,330),"%.2f km"%(nav.distance/1000.) if nav.marker!=null else "Select a road",34,WHITE,B)
	txt(Vector2(x,397),"LEFT CLICK    Set waypoint",19,WHITE)
	txt(Vector2(x,427),"RIGHT CLICK    Clear",19,WHITE)
	txt(Vector2(x,457),"M   /   ESC    Return",19,WHITE)
	txt(Vector2(x,535),"FINES    $%d"%game.traffic.police.fines,20,DIM,B)

var portrait
var mannequin
var cached_look=[]
func preview(w,p):
	if not portrait:
		portrait=SubViewport.new()
		portrait.size=Vector2i(430,744)
		portrait.own_world_3d=true
		portrait.transparent_bg=true
		portrait.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(portrait)
		var cam=Camera3D.new()
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=2.19
		cam.position=Vector3(0,.96,4.)
		portrait.add_child(cam)
		cam.current=true
		for side in [-1,1]:
			var sun=DirectionalLight3D.new()
			sun.rotation_degrees=Vector3(-32,side*46,0)
			sun.light_energy=1.28 if side==1 else .63
			portrait.add_child(sun)
		mannequin=MultiMeshInstance3D.new()
		portrait.add_child(mannequin)
	if cached_look!=w.look:
		cached_look=w.look.duplicate()
		mannequin.multimesh=game.traffic.crowd.single(w.colors)
		mannequin.scale=w.avatar.scale
		game.traffic.crowd.pose_person(0,Transform3D(Basis(Vector3.UP,PI-.24),Vector3.ZERO),w.look[0],1,.18,0.,mannequin.multimesh)
		portrait.render_target_update_mode=SubViewport.UPDATE_ONCE
	draw_texture_rect(portrait.get_texture(),Rect2(p-Vector2(107,162),Vector2(215,372)),false)
