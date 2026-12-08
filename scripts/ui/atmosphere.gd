extends Control

var tint: Color = Color("#c7a66b")
var sky: String = "void"
var grains: Array[Vector3] = []
var clock: float = 0.0
var art: TextureRect
var elapsed: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	art = preload("res://scripts/ui/kit.gd").graphic("res://assets/backgrounds/%s.webp" % sky)
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.show_behind_parent = true
	var random := RandomNumberGenerator.new()
	random.seed = 340902
	for index: int in 64:
		grains.append(Vector3(random.randf(), random.randf(), random.randf_range(0.5, 2.3)))
	resized.connect(queue_redraw)
	set_process(State.settings.background and not State.settings.motion and not State.settings.quiet)

func _process(delta: float) -> void:
	clock += delta
	elapsed += delta
	if elapsed >= 0.055:
		elapsed = 0.0
		queue_redraw()

func show_art(new_art: String) -> void:
	sky = new_art
	var path: String = "res://assets/backgrounds/%s.webp" % sky
	art.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	queue_redraw()

func _draw() -> void:
	var left := Color(0.033, 0.031, 0.052, 0.90)
	var right := Color(0.031, 0.030, 0.049, 0.19 + 0.22 * (1.0 - float(State.settings.light)))
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x,0), size, Vector2(0,size.y)]),
		PackedColorArray([left,right,right,left])
	)
	draw_rect(Rect2(Vector2(0, size.y - 130), Vector2(size.x, 130)), Color(0.027, 0.026, 0.04, 0.27))
	if State.settings.quiet or not State.settings.background:
		return
	var amount: int = [9, 23, 51][clampi(int(State.settings.particles), 0, 2)]
	for index: int in amount:
		var point: Vector3 = grains[index]
		var y: float = fposmod(point.y - clock * (0.009 + point.z * 0.004), 1.0)
		draw_circle(Vector2(point.x * size.x, y * size.y), point.z, Color(tint, 0.15 + 0.1 * sin(clock + float(index))))
