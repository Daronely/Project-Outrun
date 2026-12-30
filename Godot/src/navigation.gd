extends RefCounted

var graph=AStar3D.new()
var ids={}
const CELL=96.
var bins={}
func cell(p):
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func candidates(p):
	var origin=cell(p)
	var result=[]
	for x in range(-1,2):
		for z in range(-1,2):
			result.append_array(bins.get(origin+Vector2i(x,z),[]))
	return result
var city
var marker=null
var path=PackedVector3Array()
var distance=0.
var previous=Vector3.INF

func setup(world):
	city=world
	for e in city.edges:
		var a=cell(e[0])
		var b=cell(e[1])
		for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1):
			for z in range(mini(a.y,b.y),maxi(a.y,b.y)+1):
				var bin=Vector2i(x,z)
				if not bins.has(bin):bins[bin]=[]
				bins[bin].append(e)
	for key in city.nodes:
		ids[key]=ids.size()
		graph.add_point(ids[key],Vector3(key)*.1)
	for key in city.nodes:
		for dest in city.nodes[key]:
			if ids[key]<ids[dest]:graph.connect_points(ids[key],ids[dest])

func edge_at(pos):
	var best=INF
	var found
	for e in candidates(pos):
		var point=Geometry3D.get_closest_point_to_segment(pos,e[0],e[1])
		var d=point.distance_squared_to(pos)
		if d<best:
			best=d
			found=[point,e[0],e[1]]
	# Outside the searched cells every point is at least one full cell away.
	if best>=CELL*CELL:
		for e in city.edges:
			var point=Geometry3D.get_closest_point_to_segment(pos,e[0],e[1])
			if point.distance_squared_to(pos)<best:
				best=point.distance_squared_to(pos)
				found=[point,e[0],e[1]]
	return found

func key(p):
	return ids[Vector3i((p*10.).round())]

func route(start,end):
	var a=edge_at(start)
	var b=edge_at(end)
	if a[1]==b[1] and a[2]==b[2]:return PackedVector3Array([a[0],b[0]])
	var best=INF
	var result=PackedVector3Array()
	for i in [1,2]:
		for j in [1,2]:
			var chain=graph.get_point_path(key(a[i]),key(b[j]))
			if chain.is_empty():continue
			var length=a[0].distance_to(a[i])+b[0].distance_to(b[j])
			for k in range(1,chain.size()):length+=chain[k].distance_to(chain[k-1])
			if length<best:
				best=length
				result=PackedVector3Array([a[0]])
				result.append_array(chain)
				result.append(b[0])
	return result

func clear():
	marker=null
	path.clear()
	distance=0.

func set_pin(point,origin):
	path.clear()
	marker=edge_at(point)[0]
	previous=Vector3.INF
	update(origin)

func update(pos):
	if marker==null:return
	if pos.distance_to(marker)<12:
		clear()
		return
	if pos.distance_squared_to(previous)<64:return
	previous=pos
	var edge=edge_at(pos)
	if path.size()>1 and edge[0].distance_to(Geometry3D.get_closest_point_to_segment(edge[0],path[0],path[1]))<1.:
		path[0]=edge[0]
	else:path=route(pos,marker)
	distance=0.
	for i in range(1,path.size()):distance+=path[i].distance_to(path[i-1])
