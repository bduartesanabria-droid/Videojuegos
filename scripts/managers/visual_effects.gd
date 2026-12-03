extends RefCounted


static func make_pixel_sparkle_texture() -> Texture2D:
	var image := Image.create(5, 5, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for point in [
		Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2),
		Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(2, 4),
	]:
		image.set_pixel(point.x, point.y, Color.WHITE)
	return ImageTexture.create_from_image(image)


static func spawn_pixel_burst(parent: Node, at: Vector2, tint: Color, amount: int = 12) -> CPUParticles2D:
	if not is_instance_valid(parent):
		return null
	var particles := CPUParticles2D.new()
	particles.name = "PixelBurst"
	particles.one_shot = true
	particles.emitting = false
	particles.amount = amount
	particles.lifetime = 0.48
	particles.explosiveness = 1.0
	particles.local_coords = false
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 115)
	particles.initial_velocity_min = 38.0
	particles.initial_velocity_max = 92.0
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.25
	particles.color = tint
	particles.texture = make_pixel_sparkle_texture()
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(particles)
	particles.global_position = at
	particles.finished.connect(particles.queue_free)
	particles.emitting = true
	return particles
