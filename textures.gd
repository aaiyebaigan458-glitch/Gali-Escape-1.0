class_name TextureBundle
extends RefCounted

## Zero-dependency procedural ImageTexture bundle tuned for 3GB RAM Android GPUs.
## Keeps texture sizes compact (128x128 to 256x128) with crisp rural Indian colors.

var village_road: ImageTexture
var dirt_road: ImageTexture
var highway_asphalt: ImageTexture
var ground_field: ImageTexture
var walls: Array[ImageTexture] = []
var tin_roof: ImageTexture
var tarp_stripes: Array[ImageTexture] = []
var police_door: ImageTexture
var contact_shadow: ImageTexture
var sky_gradient: ImageTexture

func _init() -> void:
	village_road = _make_village_road()
	dirt_road = _make_dirt_road()
	highway_asphalt = _make_highway()
	ground_field = _make_ground_field()
	walls = [
		_make_wall(Color("#e6d8be"), Color("#b89468"), Color("#3c6e8c")),
		_make_wall(Color("#d89b6e"), Color("#9b5c3b"), Color("#2e5945")),
		_make_wall(Color("#c4dce5"), Color("#587f91"), Color("#6e472d")),
		_make_wall(Color("#e5c66e"), Color("#a97a2d"), Color("#4f3524")),
		_make_wall(Color("#d9d5cc"), Color("#8f7d6a"), Color("#2d526b")),
	]
	tin_roof = _make_tin_roof()
	tarp_stripes = [
		_make_tarp(Color("#e06c1f"), Color("#f4ede1")),
		_make_tarp(Color("#1d65b8"), Color("#e6eef7")),
		_make_tarp(Color("#c9332b"), Color("#f5e4dc")),
		_make_tarp(Color("#24824f"), Color("#e7f2ea")),
	]
	police_door = _make_police_door()
	contact_shadow = _make_contact_shadow()
	sky_gradient = _make_sky_gradient()

func _finish(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), col)

func _scatter(img: Image, rng: RandomNumberGenerator, count: int, colors: Array[Color], max_sz: int) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for i in range(count):
		var c: Color = colors[rng.randi_range(0, colors.size() - 1)]
		var sz: int = rng.randi_range(1, max_sz)
		var px: int = rng.randi_range(0, max(0, w - sz))
		var py: int = rng.randi_range(0, max(0, h - sz))
		_fill_rect(img, px, py, sz, sz, c)

func _make_village_road() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color("#8b7e6d"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for x in range(24):
		var t: float = 1.0 - float(x) / 24.0
		var edge := Color("#b38957")
		var blended := Color("#8b7e6d").lerp(edge, t)
		_fill_rect(img, x, 0, 1, 128, blended)
		_fill_rect(img, 127 - x, 0, 1, 128, blended)
	_fill_rect(img, 34, 0, 13, 128, Color("#6b6052"))
	_fill_rect(img, 81, 0, 13, 128, Color("#6b6052"))
	_scatter(img, rng, 420, [Color("#786c5c"), Color("#9c8f7d"), Color("#a98456"), Color("#5e5549")], 2)
	return _finish(img)

func _make_dirt_road() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color("#b48755"))
	_fill_rect(img, 0, 0, 18, 128, Color("#c9a16d"))
	_fill_rect(img, 110, 0, 18, 128, Color("#c9a16d"))
	_fill_rect(img, 31, 0, 17, 128, Color("#8a6136"))
	_fill_rect(img, 80, 0, 17, 128, Color("#8a6136"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	_scatter(img, rng, 500, [Color("#9b6d3f"), Color("#cda776"), Color("#825a32"), Color("#d7ba8c")], 2)
	return _finish(img)

func _make_highway() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color("#383d40"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	_scatter(img, rng, 460, [Color("#2e3336"), Color("#464b4f"), Color("#555b5f"), Color("#25292b")], 2)
	_fill_rect(img, 0, 0, 6, 128, Color("#8b7352"))
	_fill_rect(img, 122, 0, 6, 128, Color("#8b7352"))
	_fill_rect(img, 9, 0, 3, 128, Color("#e8e7e0"))
	_fill_rect(img, 116, 0, 3, 128, Color("#e8e7e0"))
	_fill_rect(img, 62, 9, 4, 46, Color("#e8b93a"))
	_fill_rect(img, 62, 73, 4, 46, Color("#e8b93a"))
	return _finish(img)

func _make_ground_field() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color("#99895e"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	_scatter(img, rng, 420, [Color("#7f7f48"), Color("#ad8f5b"), Color("#6d7041"), Color("#b89c68"), Color("#8d714a")], 4)
	_scatter(img, rng, 250, [Color("#656a3b"), Color("#c2a773")], 2)
	return _finish(img)

func _make_wall(base: Color, trim: Color, shutter: Color) -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(base)
	_fill_rect(img, 0, 103, 128, 25, trim)
	_fill_rect(img, 0, 0, 128, 8, trim)
	# Two shuttered windows
	for wx in [14, 90]:
		_fill_rect(img, wx, 40, 24, 28, Color("#2d2621"))
		_fill_rect(img, wx + 2, 42, 9, 24, shutter)
		_fill_rect(img, wx + 13, 42, 9, 24, shutter)
		_fill_rect(img, wx - 2, 67, 28, 3, trim)
	# Wooden doorway
	_fill_rect(img, 49, 65, 30, 63, Color("#4e331f"))
	_fill_rect(img, 51, 67, 26, 59, Color("#5f3f26"))
	_fill_rect(img, 71, 96, 3, 3, Color("#c89b3c"))
	return _finish(img)

func _make_tin_roof() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color("#7b8082"))
	for x in range(0, 64, 4):
		_fill_rect(img, x, 0, 2, 64, Color("#929799") if (x % 8 == 0) else Color("#63686b"))
	return _finish(img)

func _make_tarp(c1: Color, c2: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for i in range(8):
		_fill_rect(img, i * 8, 0, 8, 64, c1 if (i % 2 == 0) else c2)
	return _finish(img)

func _make_police_door() -> ImageTexture:
	var img := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color("#f2f3f0"))
	_fill_rect(img, 0, 22, 128, 18, Color("#143c78"))
	_fill_rect(img, 0, 40, 128, 5, Color("#cc2323"))
	# Crisp blocky white emblem bar on navy stripe
	_fill_rect(img, 24, 28, 80, 6, Color("#f8fafc"))
	return _finish(img)

func _make_contact_shadow() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d: float = Vector2(x - 31.5, y - 31.5).length() / 30.0
			var a: float = clampf((1.0 - d) * 0.65, 0.0, 0.65)
			img.set_pixel(x, y, Color(0.07, 0.06, 0.04, a))
	return ImageTexture.create_from_image(img)

func _make_sky_gradient() -> ImageTexture:
	var img := Image.create(4, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		var t: float = float(y) / 127.0
		var col: Color
		if t < 0.45:
			col = Color("#4a7ea8").lerp(Color("#89b4cf"), t / 0.45)
		elif t < 0.72:
			col = Color("#89b4cf").lerp(Color("#e2c596"), (t - 0.45) / 0.27)
		else:
			col = Color("#e2c596").lerp(Color("#dfbc8a"), (t - 0.72) / 0.28)
		_fill_rect(img, 0, y, 4, 1, col)
	return ImageTexture.create_from_image(img)
