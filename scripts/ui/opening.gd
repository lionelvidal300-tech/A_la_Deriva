extends Control

signal complete

const Kit = preload("res://scripts/ui/kit.gd")
const COVER := "res://assets/covers/cover_origen.png"
const LOGO := "res://assets/branding/creative_revveal_logo.png"
var timer: Timer
var visible_panel: Control
var cover: TextureRect
var caption: Control
var stage: int = 0
var done: bool = false
var glass: Node2D
var advance_tween: Tween

func _ready() -> void:
	timer = Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(_advance)
	visible_panel = Control.new()
	visible_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(visible_panel)
	visible_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var skip := Kit.button("Omitir  →", finish, false, 58)
	add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -365 if Kit.touch() else -258
	skip.offset_top = -Kit.target() - 42
	skip.offset_right = -55
	skip.offset_bottom = -34
	skip.name = "Omitir"
	if not Kit.touch():
		skip.grab_focus()
	_advance.call_deferred()

func _status(top: String, bottom: String) -> void:
	var bg := ColorRect.new()
	bg.color = Color("#08090d")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible_panel.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centers := CenterContainer.new()
	centers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible_panel.add_child(centers)
	centers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack := Kit.column(22)
	centers.add_child(stack)
	if stage == 1:
		var marks := Kit.row(46)
		stack.add_child(marks)
		var game := Kit.label("A LA DERIVA\n[Origen]", 62, Kit.INK, true)
		game.autowrap_mode = TextServer.AUTOWRAP_OFF
		game.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		marks.add_child(game)
		var spacer := ColorRect.new()
		spacer.custom_minimum_size.x = 1
		spacer.color = Kit.GOLD.darkened(0.38)
		marks.add_child(spacer)
		if ResourceLoader.exists(LOGO):
			var studio := Kit.graphic(LOGO, false)
			studio.custom_minimum_size = Vector2(196, 150)
			marks.add_child(studio)
		else:
			var studio := Kit.label("Creative\nRevveal", 43, Kit.GOLD, true)
			studio.autowrap_mode = TextServer.AUTOWRAP_OFF
			studio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			marks.add_child(studio)
	elif not top.is_empty():
		var heading := Kit.label(top, 72, Kit.INK, true)
		heading.autowrap_mode = TextServer.AUTOWRAP_OFF
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(heading)
	var detail := Kit.marked(bottom)
	detail.autowrap_mode = TextServer.AUTOWRAP_OFF
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(detail)
	visible_panel.modulate.a = 1.0 if State.settings.motion else 0.0
	if not State.settings.motion:
		create_tween().tween_property(visible_panel, "modulate:a", 1.0, 0.45)

func _advance() -> void:
	if done:
		return
	stage += 1
	if stage < 4:
		_clear_status()
	match stage:
		1:
			_status("", "Preparando el origen")
			timer.start(0.95 if Kit.touch() else 1.45)
		2:
			_status("REVVEAL STUDIO", "PRESENTA")
			State.sound("effects", 105.0, 0.65)
			timer.start(1.25 if Kit.touch() else 1.8)
		3:
			_status("", "Entre la realidad y lo desconocido…")
			# The lobby is mounted before the opening. Request the remaining texture before revealing it.
			if ResourceLoader.exists(COVER):
				ResourceLoader.load_threaded_request(COVER)
			timer.start(0.35 if Kit.touch() else 0.55)
		4:
			if ResourceLoader.exists(COVER) and ResourceLoader.load_threaded_get_status(COVER) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				stage -= 1
				timer.start(0.10)
				return
			if size.x <= 1.0 or size.y <= 1.0:
				stage -= 1
				timer.start(0.12)
				return
			_clear_status()
			_reveal()
		5:
			_break_glass()
		_:
			finish()

func _clear_status() -> void:
	for child: Node in visible_panel.get_children():
		visible_panel.remove_child(child)
		child.queue_free()
	visible_panel.modulate.a = 1.0

func _reveal() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#08090d")
	visible_panel.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var official: bool = ResourceLoader.exists(COVER)
	cover = Kit.graphic(COVER if official else "res://assets/backgrounds/pillars.webp", false)
	visible_panel.add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.pivot_offset = size * Vector2(0.50, 0.51)
	cover.scale = Vector2.ONE if State.settings.motion else Vector2.ONE * (1.24 if Kit.touch() else 1.44)
	if not official:
		var overlay := CenterContainer.new()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		move_child(overlay, get_child_count() - 2)
		caption = overlay
		var stack := Kit.column(16)
		overlay.add_child(stack)
		for entry: Array in [["A LA DERIVA",96 if Kit.touch() else 110],["[Origen]",40],["Creative Revveal    /    Revveal Studio",23]]:
			var line := Kit.label(entry[0], entry[1], Kit.INK, true)
			line.autowrap_mode = TextServer.AUTOWRAP_OFF
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stack.add_child(line)
	if not State.settings.motion:
		advance_tween = create_tween()
		advance_tween.tween_property(cover, "scale", Vector2.ONE, 1.95 if Kit.touch() else 2.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	timer.start(0.90 if State.settings.motion else (2.45 if Kit.touch() else 3.20))

func _break_glass() -> void:
	if is_instance_valid(caption):
		caption.hide()
	if State.settings.motion or not is_instance_valid(cover) or cover.texture == null:
		create_tween().tween_property(visible_panel, "modulate:a", 0.0, 0.38)
		timer.start(0.4)
		return
	var texture: Texture2D = cover.texture
	var native: Vector2 = texture.get_size()
	var fitted: Vector2 = native * minf(size.x / native.x, size.y / native.y)
	var corners: Vector2 = (size - fitted) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 14602
	var columns: int = [3, 4, 5][clampi(int(State.settings.fracture), 0, 2)]
	var rows: int = [4, 6, 8][clampi(int(State.settings.fracture), 0, 2)]
	var points := PackedVector2Array()
	for y: int in rows + 1:
		for x: int in columns + 1:
			var u := Vector2(float(x) / float(columns), float(y) / float(rows))
			if x != 0 and x != columns and y != 0 and y != rows:
				u += Vector2(rng.randf_range(-0.26, 0.26) / columns, rng.randf_range(-0.3, 0.3) / rows)
			points.append(u)
	var triangles := Geometry2D.triangulate_delaunay(points)
	glass = Node2D.new()
	add_child(glass)
	move_child(glass, 1)
	var flights: Array[Polygon2D] = []
	for index: int in range(0, triangles.size(), 3):
		var uv := PackedVector2Array()
		for j: int in 3:
			uv.append(points[triangles[index+j]])
		var positions := PackedVector2Array()
		var pixels := PackedVector2Array()
		var center := (uv[0] + uv[1] + uv[2]) / 3.0
		for p: Vector2 in uv:
			positions.append((p - center) * fitted)
			pixels.append(p * native)
		var piece := Polygon2D.new()
		piece.position = corners + center * fitted
		piece.polygon = positions
		piece.uv = pixels
		piece.texture = texture
		glass.add_child(piece)
		flights.append(piece)
		var edge := Line2D.new()
		edge.points = PackedVector2Array([positions[0], positions[1], positions[2], positions[0]])
		edge.width = 1.4
		edge.default_color = Color("#d9c69c38")
		piece.add_child(edge)
	visible_panel.hide()
	State.sound("effects", 180.0, 0.45)
	for piece: Polygon2D in flights:
		var direction: Vector2 = (piece.position - size * Vector2(0.49, 0.54)).normalized()
		var tween := create_tween().set_parallel(true)
		tween.tween_property(piece, "position", piece.position + direction * rng.randf_range(90, 500) + Vector2(0, 140), 1.06).set_delay(0.14)
		tween.tween_property(piece, "rotation", rng.randf_range(-1.15, 1.15), 1.06).set_delay(0.14)
		tween.tween_property(piece, "modulate:a", 0.0, 0.72).set_delay(0.35)
	timer.start(1.27)

func finish() -> void:
	if done:
		return
	done = true
	timer.stop()
	if is_instance_valid(advance_tween):
		advance_tween.kill()
	complete.emit()
	queue_free()
