extends RefCounted
# name, paint, width, length, belt, roof, windshield base/top, rear roof/glass,
# wheel radius, axle locations, front/rear deck heights. Z values are fractions of length.
const SPECS=[
["Interceptor","203252",1.94,4.91,.92,1.48,-.29,-.13,.14,.32,.35,-.32,.32,.74,.91],
["City pod","efd885",1.62,2.83,.85,1.58,-.40,-.22,.31,.43,.29,-.34,.34,.57,.99],
["Fastback","bf3740",1.92,4.71,.82,1.31,-.28,-.09,.07,.45,.34,-.32,.32,.56,.81],
["Trail 4x4","627b41",1.97,4.02,1.12,1.96,-.21,-.16,.35,.37,.43,-.33,.29,1.04,1.08],
["Panel van","e6e2d6",2.05,5.63,1.17,2.51,-.43,-.30,.46,.48,.38,-.31,.33,.94,1.28],
["Roadster","32a997",1.83,3.98,.77,1.22,-.19,-.07,.08,.23,.32,-.33,.31,.48,.76],
["Estate","407997",1.84,4.86,.94,1.53,-.30,-.13,.32,.45,.34,-.32,.32,.74,.91],
["Stepside","ad572c",2.03,5.48,1.08,1.84,-.24,-.15,.016,.045,.41,-.32,.31,.98,1.04],
["Metro bus","268387",2.41,9.25,1.17,3.06,-.486,-.45,.465,.485,.48,-.29,.29,1.11,1.14],
["Executive","252936",1.97,5.40,.99,1.51,-.26,-.12,.205,.33,.36,-.335,.34,.86,.96],
["Wedge GT","ff9039",2.02,4.46,.74,1.12,-.36,-.055,.10,.285,.34,-.32,.31,.37,.78],
["Courier","9fbee5",1.74,4.27,1.,1.98,-.34,-.19,.40,.45,.31,-.335,.305,.77,1.04],
["Cabover box","bc3c31",2.25,6.45,1.30,2.45,-.486,-.44,-.21,-.19,.435,-.34,.295,1.24,.72],
["Rally hatch","3154a3",1.84,4.07,.94,1.48,-.345,-.15,.27,.39,.345,-.34,.31,.71,.98],
["Lifted crew","464f5b",2.19,5.89,1.29,2.03,-.256,-.152,.142,.176,.49,-.33,.33,1.2,1.31],
["Retro coupe","8d3651",1.96,5.05,.86,1.37,-.15,-.065,.16,.28,.355,-.325,.30,.83,.88],
["Family MPV","c6bdb0",1.89,4.69,.975,1.78,-.395,-.18,.31,.45,.348,-.329,.324,.65,.945],
["Flatbed","f2b633",2.26,6.94,1.21,2.30,-.482,-.424,-.205,-.178,.426,-.323,.32,1.16,.71],
["Taxi","ffbd28",1.78,4.48,.96,1.61,-.32,-.16,.19,.33,.32,-.33,.32,.74,.92],
["Dune buggy","b8d84e",1.88,3.65,.91,1.62,-.31,-.15,.17,.30,.45,-.36,.355,.60,.84],
["Ambulance","edf2f2",2.18,5.97,1.26,2.52,-.44,-.33,.435,.46,.401,-.326,.32,1.04,1.30],
["Track coupe","6f3fb5",2.04,4.59,.78,1.23,-.33,-.105,.112,.37,.354,-.336,.327,.48,.86],
["Town cab","82ab7b",1.77,3.98,1.02,1.72,-.37,-.29,.34,.43,.305,-.306,.33,.79,1.06],
["Service truck","ed802b",2.06,5.35,1.14,1.91,-.29,-.151,.06,.098,.421,-.351,.295,1.02,1.09],
["Retro micro","85cdd5",1.56,3.12,.86,1.42,-.28,-.163,.226,.398,.28,-.33,.308,.59,.78],
["Grand tourer","29604d",2.01,4.88,.84,1.36,-.16,-.043,.18,.364,.365,-.321,.306,.61,.80],
["Rescue 4x4","cb3328",2.13,4.93,1.19,2.06,-.25,-.17,.392,.435,.432,-.332,.332,1.09,1.12],
["Mini coach","5c638b",2.07,6.53,1.14,2.4,-.452,-.37,.411,.46,.396,-.31,.31,.89,1.16],
["Aeroline","a3bdd7",1.92,4.81,.905,1.45,-.368,-.115,.06,.405,.345,-.343,.333,.58,.954],
["Buggy XL","dbb032",1.91,4.33,1.05,1.68,-.289,-.127,.10,.251,.46,-.355,.343,.76,.98],
["Apex","dd342e",.76,2.12,.86,1.45,0,0,0,0,.316,-.342,.343],
["Nomad","427eba",.94,2.44,1.,1.84,0,0,0,0,.37,-.34,.34],
["Cruiser","5f5954",.9,2.62,.68,1.57,0,0,0,0,.355,-.361,.35],
["Sprint","f2be30",.69,1.83,.77,1.48,0,0,0,0,.26,-.34,.33],
["Enduro","f07824",.77,2.23,1.,1.82,0,0,0,0,.387,-.34,.34],
["Cafe","317c6f",.76,2.14,.805,1.52,0,0,0,0,.343,-.34,.335],
["Courier bike","93cb34",.8,2.05,.81,1.64,0,0,0,0,.31,-.34,.34],
["Tourer","a4b8cb",.985,2.52,.83,1.67,0,0,0,0,.35,-.34,.34],
["Street","7548a4",.81,2.11,.86,1.56,0,0,0,0,.32,-.34,.34],
["Scrambler","c65830",.795,2.29,.91,1.67,0,0,0,0,.363,-.34,.34]]
const DARK=Color("151e2a")
const GLASS=Color("274557")
const TRIM=Color("adbac2")
var surface
var cache={}

func tri(a,b,c,col):
	surface.set_color(col)
	surface.set_normal((c-a).cross(b-a).normalized())
	for v in [a,b,c]:surface.add_vertex(v)

func quad(a,b,c,d,col):
	tri(a,b,c,col)
	tri(a,c,d,col)

func loft(rows,col):
	var last=[]
	for r in rows:
		var w=r[1]*.5
		var t=r[2]*.5
		var ring=[Vector3(-w,r[3],r[0]),Vector3(w,r[3],r[0]),Vector3(t,r[4],r[0]),Vector3(-t,r[4],r[0])]
		if last.is_empty():quad(ring[0],ring[1],ring[2],ring[3],col)
		else:
			for j in 4:
				var k=(j+1)%4
				quad(last[j],ring[j],ring[k],last[k],col)
		last=ring
	quad(last[3],last[2],last[1],last[0],col)

func box(x,y,z,w,h,l,col):
	loft([[z-l*.5,w,w,y-h*.5,y+h*.5],[z+l*.5,w,w,y-h*.5,y+h*.5]],col)

var coat_color=null
var rider=true
var axles={}
func axle(i):
	if axles.has(i):return axles[i]
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		wheel(side*(SPECS[i][2]*.5-.056) if i<30 else 0.,SPECS[i][10],side,i>=30)
	axles[i]=surface.commit()
	return axles[i]

func wheel(x,r,s,bike):
	var center=Vector3(x,0,0)
	var width=.093 if bike else .145
	for j in 12:
		var a=Vector3(0,cos(j*PI/6),sin(j*PI/6))*r
		var b=Vector3(0,cos((j+1)*PI/6),sin((j+1)*PI/6))*r
		var out=center+Vector3.RIGHT*width*s
		var inside=center-Vector3.RIGHT*width*s
		quad(out+a,out+b,inside+b,inside+a,DARK)
		quad(out+a*.6,out+b*.6,out+b,out+a,Color("14171a"))
		tri(out,out+a*.6,out+b*.6,TRIM if j%2 else Color("56606a"))
		if not bike:tri(inside,inside+b,inside+a,DARK)
		if j%2==0:
			var face=out+Vector3.RIGHT*.006*s
			quad(face+a*.14,face+a*.59,face+a*.59+b*.08,face+b*.14,TRIM)
			tri(face,face+a*.15,face+b*.15,Color("282831"))

func rod(a,b,width,col):
	var dir=(b-a).normalized()
	var x=dir.cross(Vector3.RIGHT).normalized()*width*.5
	var y=dir.cross(x).normalized()*width*.5
	for edge in [x,y,-x,-y]:
		var next=dir.cross(edge)
		quad(a+edge-next,a+edge+next,b+edge+next,b+edge-next,col)

func bike(i,s,col):
	var r=s[10]
	var h=s[4]
	var l=s[3]
	var front=r+.14 if i==33 else h+.13
	var lean=[.39,.14,.01,.08,.19,.28,.09,.13,.24,.18][i-30]
	var tank=Vector3(0,h,-.27)
	var hip=Vector3(0,h+.085,.133)
	var shoulder=Vector3(0,h+.61-lean*.52,.08-lean)
	var bars=Vector3(0,h+.24 if i!=32 else h+.46,-.46)
	box(0,h*.69,0,.36,h*.51,.51,DARK)
	box(0,h*.74,.05,.38,.16,.34,TRIM)
	box(0,h,.27,.39,.115,.61,DARK)
	loft([[-.55,.18,.26,h-.21,h],[-.27,.39,.34,h-.26,h+.12],[.024,.36,.33,h-.22,h+.045]],col)
	rod(Vector3(0,r,l*s[12]),Vector3(0,h,.08),.09,TRIM)
	rod(Vector3(0,r,l*s[11]),bars,.09,TRIM)
	box(0,bars.y,bars.z,.718,.056,.055,DARK)
	box(0,front,-.55,.27,.2,.11,Color("fff1c7"))
	box(0,h,.574,.273,.075,.09,Color.RED)
	for side in [-1,1]:
		rod(Vector3(side*.14,h*.5,.014),Vector3(side*.18,h*.483,l*.38),.093,TRIM)
		box(side*.29,bars.y+.01,bars.z,.124,.069,.079,DARK)
		rod(bars+Vector3(side*.22,0,0),bars+Vector3(side*.33,.17,-.09),.021,TRIM)
		box(side*.33,bars.y+.17,bars.z-.09,.147,.079,.04,TRIM)
		if not rider:continue
		var knee=Vector3(side*.235,h-.153,-.18)
		var foot=Vector3(side*.208,h-.463,.077)
		rod(hip+Vector3.RIGHT*side*.101,knee,.143,DARK)
		rod(knee,foot,.112,Color("323e4c"))
		box(foot.x,foot.y,foot.z-.036,.144,.13,.255,DARK)
		var elbow=shoulder+Vector3(side*.27,-.23,-.063)
		rod(shoulder+Vector3.RIGHT*.14*side,elbow,.121,col)
		rod(elbow,bars+Vector3.RIGHT*.303*side,.097,DARK)
		if i in [31,37]:box(side*.285,h-.15,.481,.20,.352,.51,col)
	if rider:
		rod(hip,shoulder,.327,coat_color if coat_color!=null else Color("283343"))
		box(0,shoulder.y,shoulder.z,.41,.13,.229,coat_color if coat_color!=null else col)
		var y=shoulder.y+.258
		loft([[shoulder.z-.23,.233,.18,y-.09,y+.09],[shoulder.z-.05,.322,.265,y-.15,y+.167],[shoulder.z+.113,.284,.2,y-.117,y+.099]],Color("eae8db") if i%2 else col)
		box(0,y+.016,shoulder.z-.188,.312,.106,.114,GLASS)
	if i in [30,31,37,38]:
		loft([[-.848,.22,.36,front-.118,front+.066],[-.49,.47,.393,h-.34,h+.21]],col)
		rod(Vector3(0,h+.2,-.596),Vector3(0,h+(.495 if i in [31,37] else .29),-.46),.164,GLASS)
	if i in [33,36]:box(0,h+.22,.613,.545,.44,.44,col)
	if i in [34,39]:box(0,h-.065,-.81,.191,.081,.485,col)
	if i==32:box(0,h+.20,.418,.347,.43,.087,DARK)

func build(i):
	if cache.has(i):return cache[i]
	var spec=SPECS[i]
	var col=Color(spec[1])
	var w=spec[2]
	var l=spec[3]
	var h=spec[4]
	var top=spec[5]
	var a=spec[6]*l
	var b=spec[7]*l
	var c=spec[8]*l
	var d=spec[9]*l
	var r=spec[10]
	if i>=30:
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		bike(i,spec,col)
		cache[i]=surface.commit()
		return cache[i]
	var nose=-l*.5
	var back=l*.5
	var low=r*.70
	var upper=w*(.94 if i in [3,4,8,11,12,17] else .79)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	loft([[nose,w*.88,w*.85,low+.07,spec[13]],[nose+.14,w,w*.96,low,spec[13]+.045],[a,w,w*.96,low,h],[d,w,w*.96,low,h],[back-.1,w,w*.98,low,spec[14]],[back,w*.9,w*.9,low+.06,spec[14]]],col)
	box(0,low+.056,0,w*.985,.113,l-.2,DARK)
	if i in [5,19]:
		loft([[a,w*.93,w*.9,h-.04,h],[b,upper,upper,top-.04,top]],GLASS)
		box(0,h+.012,(b+c)*.5,w*.81,.05,c-b+.31,DARK)
		for s in [-1,1]:box(s*.41,h+.115,c,.37,.26,.16,DARK)
		if i==19:
			for s in [-1,1]:
				box(s*.69,1.26,c,.08,.74,.09,DARK)
				box(s*.69,top,0,.08,.08,c-b,DARK)
			box(0,top,c,1.48,.08,.09,DARK)
	else:
		loft([[a,w*.94,w*.94,h-.028,h],[b,w*.94,upper,h-.028,top],[c,w*.94,upper,h-.028,top],[d,w*.94,w*.94,h-.028,h]],GLASS)
		box(0,top,(b+c)*.5,upper+.02,.076,c-b+.055,col if i not in [1,3,13,16] else DARK)
		var count=8 if i==8 else (3 if i in [6,14,16] else 2)
		for j in range(1,count):
			var z=lerpf(b,c,float(j)/count)
			loft([[z-.04,w*.95,upper+.025,h,top],[z+.04,w*.95,upper+.025,h,top]],DARK)
	for s in [-1,1]:
		for z in [spec[11],spec[12]]:
			for j in 8:
				var p=Vector3(s*(w*.5+.011),r,z*l)
				var u=p+Vector3(0,sin(j*PI/8),cos(j*PI/8))*r*1.065
				var v=p+Vector3(0,sin((j+1)*PI/8),cos((j+1)*PI/8))*r*1.065
				rod(u,v,.052,col.darkened(.44))
		rod(Vector3(s*w*.468,h,a),Vector3(s*upper*.504,top,b),.046,col)
		rod(Vector3(s*w*.468,h,d),Vector3(s*upper*.504,top,c),.066,col)
		box(s*w*.498,low+.159,0,.044,.018,l*.53,TRIM)
		box(s*w*.498,h-.04,0,.021,.023,l*.57,col.lightened(.23))
		box(s*w*.326,low+.14,nose-.006,.267,.096,.065,DARK)
		box(s*w*.295,low+.146,back+.015,.193,.085,.071,TRIM)
		box(s*w*.315,spec[13]-.095,nose,.22 if i in [1,15,19] else .44,.09 if i in [2,10] else .15,.052,Color("fff3d4"))
		box(s*w*.32,spec[14]-.117,back,.39,.145,.05,Color("ee2720"))
		var van=i in [4,8,11,12,17,20,27]
		var sport=i in [2,5,10,21,25]
		var mirror=Vector3(s*(w*.5+(.21 if van else .106)),h+(.25 if van else .12),b-.05)
		var size=Vector3(.158,.33,.109) if van else (Vector3(.22,.082,.135) if sport else Vector3(.20,.145,.12))
		rod(Vector3(s*w*.445,h,b+.045),mirror,.038,DARK)
		box(mirror.x,mirror.y,mirror.z,size.x,size.y,size.z,col if sport else DARK)
		box(mirror.x,mirror.y,mirror.z+size.z*.5,size.x*.84,size.y*.75,.013,Color("98bace"))
		box(s*w*.504,low+.085,0,.045,.11,l*.52,DARK)
		box(s*w*.503,h-.093,(b+c)*.5,.034,.035,.23,TRIM)
		if i in [3,4,8,11,12,17]:
			box(s*w*.502,h-.24,0,.035,.086,l*.87,Color("303c4e"))
		if i in [3,7,14,19]:
			for z in [spec[11],spec[12]]:box(s*w*.49,r*2.08,z*l,.25,.109,r*2.42,DARK)
	box(0,spec[13]-.15,nose,.44 if i==10 else w*.39,.145,.047,DARK)
	box(0,low+.09,nose-.006,w*.918,.115,.11,DARK)
	box(0,low+.11,nose-.072,.37,.092,.03,TRIM)
	box(0,spec[14]-.20,back,.42,.13,.055,TRIM)
	match i:
		20,26:
			box(0,top+.1,b+.27,1.28,.157,.21,Color("2074de"))
			for side in [-1,1]:
				box(side*w*.501,h-.225,0,.033,.24,l*.79,Color("f7bf2d"))
				if i==20:
					box(side*w*.472,(top+h)*.5,.87,.146,top-h,2.63,Color.WHITE)
					for size in [Vector3(.18,.22,.89),Vector3(.18,.89,.22)]:box(side*w*.48,(top+h)*.5,.87,size.x,size.y,size.z,Color.RED)
		21:
			box(0,h+.356,back-.32,w,.077,.29,DARK)
			for k in [-1,1]:box(k*.51,h+.19,back-.32,.045,.36,.1,DARK)
		22:box(0,top+.136,.17,1.19,.25,1.46,TRIM)
		23:
			box(0,h+.147,1.48,w*.91,.38,1.94,DARK)
			for k in [-1,1]:box(k*.741,h+.49,1.48,.46,.69,1.91,col)
		24:box(0,top+.04,.063,upper,.076,c-b,Color("f1e7cd"))
		25,28:box(0,h-.085,back+.01,w*.84,.034,.05,Color.RED)
		27:
			box(0,top+.11,0,1.17,.196,2.57,TRIM)
			for k in range(-2,3):box(0,top-.515,k*.68,w*.851,.997,.068,DARK)
		29:box(0,1.26,1.219,w*.81,.38,.96,DARK)
		0,18:
			box(0,top+.11,0,1.04 if i==0 else .52,.14,.22,Color("367aff") if i==0 else Color.WHITE)
			for s in [-1,1]:box(s*w*.51,h-.22,0,.036,.26,l*.49,Color.WHITE if i==0 else DARK)
		3:
			box(0,1.13,back+.12,.84,.83,.28,DARK)
			box(0,top+.12,.25,1.46,.14,1.65,DARK)
		4,11:box(0,(h+top)*.5,(c+.08)*.5,w*.96,top-h+.08,c-.08,col)
		6,16:
			for s in [-1,1]:box(s*.62,top+.08,(b+c)*.5,.06,.12,c-b,TRIM)
		7,14:
			box(0,h+.085,(d+back)*.5,w*.86,.06,back-d-.16,DARK)
			for s in [-1,1]:box(s*w*.46,h+.065,(d+back)*.5,.13,.13,back-d,col)
		8:
			box(0,top+.13,0,1.6,.24,3.2,TRIM)
			box(0,top-.23,nose+.09,1.8,.33,.08,DARK)
			for s in [-1,1]:box(s*w*.5,.83,0,.03,.22,l-.49,Color("fff3bf"))
		10,13:
			box(0,h+.27,back-.28,w,.08,.3,DARK)
			for s in [-1,1]:box(s*.54,h+.12,back-.28,.06,.32,.09,DARK)
			if i==13:box(0,h+.025,a-.35,.72,.135,.4,DARK)
		12:box(0,2.05,(d+back)*.5,w+.08,2.15,back-d-.13,Color("e2e0d9"))
		15:
			for s in [-1,1]:box(s*.225,h+.005,a-.69,.25,.03,1.36,Color("ebdbc2"))
		17:
			box(0,1.28,(d+back)*.5,w+.1,.13,back-d,TRIM)
			for s in [-1,1]:
				for j in 6:box(s*1.1,1.56,d+.22+j*.84,.08,.6,.08,DARK)
	cache[i]=surface.commit()
	return cache[i]
