extends Control

signal finished(actor: String)

const ROOT := "res://assets/characters/combat/"
const ENEMIES := ["Desfase","Testigo de sombra","Eco de ceniza"]
var year: int = 2024
var foe: int = 0
var effect: String = "dash"
var actor: String = ""
var pose: int = 0
var enemy_pose: int = 0
var progress: float = 0.0
var cue: int = 0
var backdrop: String = "battle"
var art: Texture2D
var frames: Dictionary = {}
var last_phases: Array[int] = []
var facing: float = 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var path := "res://assets/backgrounds/"+backdrop+".webp"
	if not ResourceLoader.exists(path):
		path = "res://assets/backgrounds/lobby.webp"
	art = load(path) as Texture2D
	resized.connect(queue_redraw)
	set_process(false)
	_prime()

func _prime() -> void:
	for index: int in 3:
		_picture("pillar_%d_%d" % [year,index])
		_picture("foe_%d_%d" % [foe,index])

func _picture(id: String) -> Texture2D:
	if not frames.has(id):
		var path := ROOT + id + ".webp"
		frames[id] = load(path) if ResourceLoader.exists(path) else null
	return frames[id] as Texture2D

func select(pillar: int, enemy: int, stance_effect: String) -> void:
	year = pillar
	foe = clampi(enemy,0,ENEMIES.size()-1)
	effect = stance_effect
	actor = ""
	pose = 0
	enemy_pose = 0
	progress = 0.0
	cue = 0
	set_process(false)
	_prime()
	queue_redraw()

func play(who: String) -> bool:
	if not actor.is_empty() or who not in ["player","enemy"]:
		return false
	actor = who
	progress = 0.0
	cue = 1
	last_phases = [0]
	State.sound("effects", 142.0 if who == "player" else 101.0, 0.23)
	set_process(true)
	return true

func _process(delta: float) -> void:
	progress += delta / (0.89 if actor == "player" else 1.02)
	var frame: int = 1 if progress > 0.13 else 0
	if progress >= 0.43:
		frame = 2
	if progress >= 0.86:
		frame = 0
	pose = frame if actor == "player" else 0
	enemy_pose = frame if actor == "enemy" else 0
	if frame != last_phases.back():
		last_phases.append(frame)
	if progress >= 0.44 and cue == 1:
		cue = 2
		State.sound("effects", 225.0 if actor == "player" else 88.0, 0.19)
	if progress >= 1.0:
		var completed := actor
		actor = ""
		pose = 0
		enemy_pose = 0
		progress = 0.0
		cue = 0
		set_process(false)
		finished.emit(completed)
	queue_redraw()

func _draw() -> void:
	if art:
		var scale_factor: float = maxf(size.x / art.get_width(),size.y / art.get_height())
		var region := size / scale_factor
		var region_offset := (art.get_size() - region) * Vector2(0.5,0.73)
		draw_texture_rect_region(art,Rect2(Vector2.ZERO,size),Rect2(region_offset,region))
	draw_rect(Rect2(Vector2.ZERO,size),Color("#16122231"))
	var baseline: float = size.y*0.88
	var character_height: float = size.y*0.76
	var player_x: float = size.x*0.28
	var enemy_x: float = size.x*0.72
	var swing: float = sin(PI * clampf((progress-0.13)/0.74,0.0,1.0))
	var advance: float = size.x * (0.095 if effect == "guard" else 0.17) * swing
	if State.settings.motion:
		advance *= 0.32
	if actor == "player":
		player_x += advance
	elif actor == "enemy":
		enemy_x -= advance*0.88
	var pillar: Color = State.color_of(year)
	_shadow(Vector2(player_x,baseline),character_height*0.30)
	_shadow(Vector2(enemy_x,baseline),character_height*0.37)
	_render_sprite("pillar_%d_%d" % [year,pose],Vector2(player_x,baseline),character_height)
	_render_sprite("foe_%d_%d" % [foe,enemy_pose],Vector2(enemy_x,baseline),character_height*1.08)
	if not actor.is_empty() and progress >= 0.30 and not State.settings.flashes:
		var direction: float = 1.0 if actor == "player" else -1.0
		var contact := Vector2(lerpf(player_x,enemy_x,0.52),baseline-character_height*0.50)
		var phase: float = clampf((progress-0.30)/0.59,0.0,1.0)
		var color := pillar if actor == "player" else Color("#cbb5bb")
		_effect(contact,phase,color,direction,character_height)

func _shadow(point: Vector2, radius: float) -> void:
	draw_set_transform(point,0.0,Vector2(1.0,0.19))
	for index: int in range(6,0,-1):
		draw_circle(Vector2.ZERO,radius*float(index)/6.0,Color("#0b08172d"),true)
	draw_set_transform(Vector2.ZERO)

func _render_sprite(id: String, feet: Vector2, height: float) -> void:
	var image := _picture(id)
	if not image:
		return
	var frame_size := image.get_size() * (height / image.get_height())
	draw_texture_rect(image,Rect2(feet-Vector2(frame_size.x*0.5,frame_size.y),frame_size),false)

func _effect(origin: Vector2, phase: float, color: Color, direction: float, extent: float) -> void:
	var alpha: float = sin(PI*phase) * (0.64 if State.settings.motion else 0.87)
	var kind: String = effect if actor == "player" else ["slash","echo","ground"][foe]
	var tint := Color(color,alpha)
	match kind:
		"guard":
			for ring: int in 3:
				draw_arc(origin-Vector2(0.22*extent,0),extent*(0.20 + ring*0.051 + phase*0.24),-1.22,1.25,36,Color(color,alpha/(1.0+ring*0.42)),7.0-ring*1.7,true)
		"ground":
			var points := PackedVector2Array()
			var floor_y := origin.y+extent*0.52
			for step: int in 7:
				points.append(Vector2(origin.x - 0.38*extent + float(step)*0.12*extent, floor_y + sin(float(step)*6.0)*extent*0.07))
			draw_polyline(points,tint,6.0,true)
			for spark: int in 10:
				var angle: float = float(spark)*1.9
				var offset := Vector2(cos(angle)*extent*0.39*phase,-absf(sin(angle))*extent*(0.08+phase*0.55))
				draw_circle(Vector2(origin.x,floor_y)+offset,3.1 + float(spark%2),tint,true)
		"echo":
			for ring: int in 4:
				var radius: float = extent*(0.10+phase*0.33+ring*0.04)
				var center := origin+Vector2(direction*extent*(phase-0.20),float(ring-1)*6.0)
				draw_arc(center,radius,-1.8+ring*0.21,2.2+ring*0.17,45,Color(color,alpha/(1.0+ring*0.62)),4.0,true)
		"dash":
			for line: int in 5:
				var start := origin+Vector2(-extent*0.42*direction, sin(float(line)*1.4)*extent*0.21)
				var reach := Vector2(extent*direction*(0.42+phase*0.48),-extent*0.09)
				draw_line(start,start+reach,Color(color,alpha*(0.33+line*0.09)),maxf(1.0,7.0-line),true)
		_:
			for band: int in 4:
				var radius: float = extent*(0.24+float(band)*0.06+phase*0.08)
				draw_arc(origin,radius,-1.1+phase*0.8,0.8+phase*0.8,42,Color(color,alpha/(1.0+band*0.31)),6.0-band,true)
	for sparkle: int in (8 if not State.settings.quiet else 3):
		var angle: float = float(sparkle)*2.39
		var point := origin + Vector2(cos(angle),sin(angle))*extent*phase*0.37
		draw_circle(point,maxf(1.2,4.2*(1.0-phase)),tint,true)
