extends Control

const HAIR_TINTS := ["#778098","#82736b","#a18a80","#b87f63","#cf9860","#c0a584","#d4bf9c","#a2a5b7","#dedce5","#a385c0","#68a599","#c47988"]
const SKIN_TINTS := ["#fff1e2","#fbe0d1","#f3d2b7","#ffffff","#dbb29b","#c69a85","#a67b6d","#805e5a"]
const CLOTH_TINTS := ["#ffffff","#c1b8d4","#95c6ce","#d8b19c","#c0bdc4","#cfc19f","#aabc9f","#d1a8c6"]
const EYE_TINTS := ["#c39677","#a7b186","#85bed9","#dcc080","#c4a0d1","#8c88a0"]
const BOTTOM_TINTS := ["#fffafa","#a6aeba","#b3ad99","#817590"]
const SHOES_TINTS := ["#d6d2d3","#ffffff","#dd948c","#84839b"]
const DIR := "res://assets/characters/identity/"
const FRAME := Vector2(360,720)
const HEAD := Rect2(122,8,116,124)
var look: Dictionary = {}
var astral: bool = false
var close_up: bool = false
var zoom: float = 1.0
var side: int = 1
var idle: float = 0.0
var elapsed: float = 0.0
var textures: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(not State.settings.motion and State.settings.background)

func _process(delta: float) -> void:
	idle += delta
	elapsed += delta
	if elapsed > 0.065:
		elapsed = 0.0
		queue_redraw()

func layer(name: String) -> Texture2D:
	if not textures.has(name):
		var path := DIR + name + ".webp"
		textures[name] = load(path) if ResourceLoader.exists(path) else null
	return textures[name] as Texture2D

func stamp(name: String, bounds: Rect2 = Rect2(Vector2.ZERO,FRAME), tone: Color = Color.WHITE) -> void:
	var image := layer(name)
	if image:
		draw_texture_rect(image,bounds,false,tone)

func appearance_paths() -> Array[String]:
	var data: Dictionary = State.AVATAR if look.is_empty() else look
	return ["body_%d" % posmod(int(data.body),4), "face_%d" % posmod(int(data.face),6),
		"hair_%d" % posmod(int(data.hair),8), "coat_%d" % posmod(int(data.top),6)]

func _draw() -> void:
	var data: Dictionary = State.AVATAR if look.is_empty() else look
	var paths := appearance_paths()
	var base: int = posmod(int(data.body),4)
	var pillar: Color = State.color_of(int(data.origin))
	var dye := Color.html(CLOTH_TINTS[posmod(int(data.clothing_color),CLOTH_TINTS.size())])
	var wear := Color.html(BOTTOM_TINTS[posmod(int(data.bottom),4)])
	var boots := Color.html(SHOES_TINTS[posmod(int(data.shoes),4)])
	var skin := Color.html(SKIN_TINTS[posmod(int(data.skin),8)])
	var hair_dye := Color.html(HAIR_TINTS[posmod(int(data.hair_color),12)])
	var height: float = float(data.height) * lerpf(0.88,1.0,clampf(float(data.age)/21.0,0,1))
	var scale_px: float = minf(size.x / FRAME.x, size.y / FRAME.y)
	var magnification: float = scale_px * zoom * (2.46 if close_up else 1.0)
	var center: Vector2 = size * Vector2(0.50,0.50)
	var lean: float = 0.0
	if not close_up:
		center.y += (1.0 - height) * 245.0 * scale_px
		lean = float(posmod(int(data.pose),6)-2)*0.013
	else:
		center.y += 279.0 * magnification
	var origin: Vector2 = center + Vector2(0,sin(idle*1.55)*2.0)
	draw_set_transform(origin,lean,Vector2(magnification*float(side),magnification*height))
	var canvas := Rect2(-FRAME*0.5,FRAME)
	var glow: float = float(data.glow) * (0.85 if astral else 0.30)
	var aura := posmod(int(data.aura),4)
	var halo_name := "aura_%d" % aura
	var bounds := Rect2(Vector2(-234.0,-341.0),Vector2(468.0,679.0))
	if not State.settings.flashes:
		stamp(halo_name,bounds,Color(pillar,glow))
	var body_tone: Color = Color.WHITE.lerp(pillar.lightened(0.30),0.13) if astral else Color.WHITE
	if not close_up:
		draw_set_transform(origin + Vector2(0,338*magnification*height),0.0,Vector2(magnification,magnification*0.18))
		for index: int in 7:
			draw_circle(Vector2.ZERO,112.0 - float(index)*8.0,Color("#0b0a1227"),true)
		draw_set_transform(origin,lean,Vector2(magnification*float(side),magnification*height))
	stamp(paths[0],canvas,body_tone)
	stamp("hands_%d" % base,canvas,skin)
	stamp("pants_%d" % base,canvas,wear.lerp(pillar,0.12 if astral else 0))
	stamp("shoes_%d" % base,canvas,boots)
	var coat_bounds: Array[Rect2] = [
		Rect2(66,123,228,304), Rect2(55,124,251,306),
		Rect2(51,125,259,329), Rect2(54,123,252,319)
	]
	var coat: Rect2 = coat_bounds[base]
	if posmod(int(data.top),6) in [2,5]:
		coat.size.y *= 1.11
	coat.position += canvas.position
	stamp(paths[3],coat,dye.lerp(pillar.lightened(0.35),0.20 if astral else 0.0))
	var face_box := HEAD
	face_box.position += canvas.position
	stamp(paths[1],face_box,skin.lerp(pillar,0.13 if astral else 0.0))
	var hair: int = posmod(int(data.hair),8)
	if hair != 7:
		stamp(paths[2],Rect2(canvas.position+Vector2(120,6),Vector2(120,108 if hair in [2,3,6] else 83)),hair_dye)
	var elder: bool = int(data.age) >= 58
	if elder:
		stamp("age",face_box,Color(0.49,0.35,0.30,0.40))
	var eye: int = posmod(int(data.eyes),6)
	if eye != 0 or int(data.eye_color) != 0 or astral:
		var pigment := Color.html(EYE_TINTS[posmod(int(data.eye_color),6)])
		stamp("eyes_%d" % eye,Rect2(canvas.position+Vector2(145,49),Vector2(70,25)),Color(pillar if astral else pigment,0.82 if astral else 0.59))
	var accessory := posmod(int(data.accessory),7)
	if accessory > 0:
		var locations: Array[Rect2] = [Rect2(),Rect2(111,127,155,144),Rect2(139,57,82,31),Rect2(124,29,112,91),
			Rect2(136,133,88,77),Rect2(59,329,240,55),Rect2(80,145,200,283)]
		var piece: Rect2 = locations[accessory]
		piece.position += canvas.position
		stamp("item_%d" % accessory,piece)
