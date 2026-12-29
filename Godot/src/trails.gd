extends MultiMeshInstance3D
# Ring buffer. Never creates per-frame scene nodes or collision shapes.
const CAPACITY=768
var cursor=0
var prev=[null,null,null,null]

func _ready():
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var strip=BoxMesh.new()
	strip.material=StandardMaterial3D.new()
	strip.material.albedo_color=Color("2b3038")
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=strip
	multimesh.instance_count=CAPACITY
	multimesh.visible_instance_count=0

func update_tracks(c):
	for i in 4:
		if c.loads[i]<=0 or c.kmh<14 or c.ice[i] or (absf(c.angle[i])<.24 and absf(c.slip[i])<.21):
			prev[i]=null
			continue
		var p=c.hit[i]+c.normals[i]*.024
		if prev[i]!=null:
			var delta=p-prev[i]
			var d=delta.length()
			if d<.24:continue
			if d<1.6:
				var orient=Basis.looking_at(delta.normalized(),c.normals[i]).scaled_local(Vector3(.19,.004,d+.05))
				multimesh.set_instance_transform(cursor,Transform3D(orient,(p+prev[i])*.5))
				multimesh.visible_instance_count=maxi(cursor+1,multimesh.visible_instance_count)
				cursor=(cursor+1)%CAPACITY
		prev[i]=p
