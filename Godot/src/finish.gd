extends RefCounted

# Tileable flecks. Triplanar mapping also covers the procedurally lofted panels.
static func grain(material,scale_factor,contrast):
	var image=Image.create(128,128,false,Image.FORMAT_RGB8)
	var rng=RandomNumberGenerator.new()
	rng.seed=593
	for x in 128:
		for y in 128:
			var v=1.-contrast*rng.randf()
			image.set_pixel(x,y,Color(v,v,v))
	image.generate_mipmaps()
	material.albedo_texture=ImageTexture.create_from_image(image)
	material.uv1_triplanar=true
	material.uv1_scale=Vector3.ONE*scale_factor
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
