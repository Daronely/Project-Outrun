extends RefCounted

const RATIOS = [-3.16,0.,3.55,2.18,1.56,1.22,1.,.84]
const FINAL = 3.85
const TORQUE = [190.,220.,317.,380.,420.,414.,378.,300.]
var gear := 1
var manual := false
var running:=false
var stall_time:=0.
var auto_clutch := false

func ignition(pedal:bool):
	if not running and manual and not auto_clutch and gear!=0 and not pedal:return
	running=not running
	rpm=850. if running else 0.
	clutch=0.
	stall_time=0.
	gas=0.
	torque=0.

var rpm := 0.
var torque := 0.
var shift := 0.
var hold := 0.
var clutch := 0.
var gas := 0.
var brake := 0.
var rear_speed := 0.

func select(n:int, speed:float, pedal:=false):
	if manual and not auto_clutch and not pedal:return
	if n == gear or n < -1 or n > 6 or shift > 0: return
	if (n < 0 and speed > .6) or (n > 0 and speed < -.6): return
	if absf(rear_speed*RATIOS[n+1]*FINAL) > 7000: return
	gear = n
	shift = .185
	hold = .55

func step(dt:float, speed:float, wheel:float, w:float, s:float, pedal:bool) -> float:
	rear_speed = wheel * 9.5493
	shift = maxf(0,shift-dt)
	hold = maxf(0,hold-dt)
	if not running:
		gas=0.
		brake=s
		torque=0.
		clutch=0.
		rpm=0.
		return 0.
	if not manual:
		if s>.15 and speed<.35 and w<.04: select(-1,speed)
		elif gear<=0 and speed>-.45 and (w>.05 or gear==0):
			var n:=1
			while n<6 and absf(rear_speed*RATIOS[n+1]*FINAL)>5900: n+=1
			select(n,speed)
		elif gear>0 and hold<=0:
			if gear>1 and absf(speed)<.6 and absf(rear_speed)<60: select(1,speed)
			elif rpm>3800+2900*w: select(gear+1,speed)
			elif gear>1 and (rpm<1660 or (w>.84 and rpm<3500)): select(gear-1,speed)
	gas = s if gear<0 and not manual else w
	brake = w if gear<0 and not manual else s
	var ratio:float=RATIOS[gear+1]*FINAL
	var shaft:=absf(rear_speed*ratio)
	var target:=1.
	if auto_clutch or not manual:
		target=clampf(shaft/1900.+gas*.66,0,1)
	if gear==0 or shift>0 or (manual and pedal): target=0
	clutch = minf(target,clutch+dt*7)
	if manual and not auto_clutch and clutch>.92 and shaft<550 and gas<.13:
		stall_time+=dt
		if stall_time>.24:
			ignition(false)
			return 0.
	else:stall_time=0.
	var r:=clampf(rpm*.001,0,6.999)
	var power:=lerpf(TORQUE[int(r)],TORQUE[int(r)+1],fmod(r,1.))*gas
	if rpm>=7000 or shift>0: power=0
	power-=50*(1.-gas)*clampf((rpm-850)/1250,0,1)
	torque=clampf((rpm-shaft)*.48+power,-500,510)*clutch
	if shaft<850 and gas<.03: torque=0
	rpm=clampf(rpm+(power-torque)*dt*9.5493/.24,850,7020)
	return torque*ratio*.91
