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
["Dune buggy","b8d84e",1.88,3.65,.91,1.62,-.31,-.15,.17,.30,.45,-.36,.355,.60,.84]]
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

func wheel(x,z,r,s):
	var center=Vector3(x,r,z)
	for j in 12:
		var a=Vector3(0,cos(j*PI/6),sin(j*PI/6))*r
		var b=Vector3(0,cos((j+1)*PI/6),sin((j+1)*PI/6))*r
		var out=center+Vector3.RIGHT*.145*s
		var inside=center-Vector3.RIGHT*.145*s
		quad(out+a,out+b,inside+b,inside+a,DARK)
		quad(out+a*.6,out+b*.6,out+b,out+a,Color("14171a"))
		tri(out,out+a*.6,out+b*.6,TRIM if j%2 else Color("56606a"))
		tri(inside,inside+b,inside+a,DARK)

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
		for z in [spec[11],spec[12]]:wheel(s*(w*.5-.056),z*l,r,s)
		box(s*w*.315,spec[13]-.095,nose,.22 if i in [1,15,19] else .44,.09 if i in [2,10] else .15,.052,Color("fff3d4"))
		box(s*w*.32,spec[14]-.117,back,.39,.145,.05,Color("ee2720"))
		box(s*w*.53,h+.09,b,.21,.115,.2,DARK)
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
