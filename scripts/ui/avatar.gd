extends Control

const SKIN := ["#f0cbb0","#d9a48c","#c89170","#a9755c","#895746","#754a39","#603a34","#472d29"]
const HAIR := ["#11121a","#2b211f","#4f3027","#764630","#a86c38","#bf996c","#d4c0a4","#908e99","#dfd9d2","#514268","#214743","#582d37"]
const CLOTH := ["#262534","#454156","#32474d","#584545","#746565","#8b8275","#3f514c","#674e65"]
const EYES := ["#3c2d29","#5b6155","#2c526b","#77614d","#4d3a60","#10111a"]
var look: Dictionary = {}
var astral: bool = false
var close_up: bool = false
var zoom: float = 1.0
var side: int = 1
var idle: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(not State.settings.motion and State.settings.background)

func _process(delta: float) -> void:
	idle += delta
	queue_redraw()

func _poly(points: Array, color: Color) -> void:
	var shape := PackedVector2Array()
	for p: Array in points:
		shape.append(Vector2(float(p[0]), float(p[1])))
	draw_colored_polygon(shape, color)

func _arc(radius: float, color: Color, width: float, start: float, finish: float) -> void:
	draw_arc(Vector2(0, -12), radius, start, finish, 70, color, width, true)

func _draw() -> void:
	var data: Dictionary = State.AVATAR if look.is_empty() else look
	var tone: Color = State.color_of(int(data.origin))
	var skin := Color.html(SKIN[posmod(int(data.skin), SKIN.size())])
	var hair := Color.html(HAIR[posmod(int(data.hair_color), HAIR.size())])
	var cloth := Color.html(CLOTH[posmod(int(data.clothing_color), CLOTH.size())])
	var iris := Color.html(EYES[posmod(int(data.eye_color), EYES.size())])
	var astral_gain: float = (0.20 + 0.28 * float(data.glow)) if astral else 0.0
	skin = skin.lerp(tone, astral_gain)
	cloth = cloth.lerp(tone.darkened(0.56), astral_gain)
	var dark: Color = cloth.darkened(0.58)
	var seam: Color = cloth.lightened(0.25)
	var shadow: Color = skin.darkened(0.35)
	var center := size * Vector2(0.5, 0.52)
	var scale_factor: float = minf(size.x / 320.0, size.y / 450.0) * zoom
	if close_up:
		center.y += 146.0 * scale_factor * 2.25
		scale_factor *= 2.25
	draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
	var ring: int = posmod(int(data.aura), 4)
	var glow: float = float(data.glow) * 0.57 if astral else float(data.glow) * 0.27
	if not State.settings.flashes:
		for i: int in 8:
			draw_circle(Vector2(0, -6), 111.0 - float(i) * 8.0, Color(tone, glow * 0.037))
	for i: int in [0, 1, 2]:
		var r: float = [100.0, 124.0, 143.0][i]
		var start: float = float(ring) * 0.67 + float(i) * 1.35
		_arc(r, Color(tone, glow * (0.35 if i != ring % 3 else 0.9)), 1.0, start + 0.5, start + 5.3)
	if not State.settings.quiet and astral:
		for i: int in 10 + ring * 3:
			var angle: float = float(i) * 2.4 + idle * 0.12
			var point := Vector2(cos(angle) * (96.0 + i * 2.0), sin(angle) * (115.0 + i * 3.0))
			draw_circle(point, 1.2 + float(i % 3), Color(tone, glow * 0.62))
	_poly([[-67,187],[-38,174],[43,174],[73,187],[30,198],[-42,198]], Color(0.03, 0.026, 0.04, 0.91))
	var breadth: float = [0.85, 1.0, 1.18, 1.09][posmod(int(data.body), 4)]
	var height: float = float(data.height) * (0.77 + 0.23 * clampf(float(data.age) / 19.0, 0.0, 1.0))
	var pose: float = float(posmod(int(data.pose), 6)) * 0.021 - 0.045
	draw_set_transform(center + Vector2(0, (1.0 - height) * 191.0 * scale_factor + sin(idle * 1.5) * 1.5), pose,
		Vector2(scale_factor * breadth * float(side), scale_factor * height))
	var bottom: int = posmod(int(data.bottom), 4)
	var lower := dark.lightened(0.09 + float(bottom) * 0.09)
	_poly([[-51,36],[52,36],[44,92],[34,171],[12,174],[1,83],[-10,174],[-35,171],[-46,94]], lower)
	_poly([[-39,61],[-25,74],[-21,163],[-31,169]], lower.lightened(0.14))
	_poly([[16,74],[37,64],[28,162],[20,169]], lower.darkened(0.24))
	var shoe: int = posmod(int(data.shoes), 4)
	var sole: Color = [Color("#514857"),Color("#a3978e"),Color("#783c42"),Color("#37363c")][shoe]
	_poly([[-35,163],[-13,164],[-9,184],[-51,184],[-48,176]], sole)
	_poly([[13,164],[35,163],[51,181],[49,185],[10,185]], sole)
	draw_line(Vector2(-51,184), Vector2(-9,184), sole.lightened(0.30), 2.0)
	draw_line(Vector2(10,185), Vector2(49,185), sole.lightened(0.30), 2.0)
	var top: int = posmod(int(data.top), 6)
	var hem: float = [47.0, 61.0, 80.0, 35.0, 53.0, 71.0][top]
	_poly([[-24,-91],[25,-91],[57,-77],[72,-51],[67,35],[49,39],[46,-23],[40,hem],[-41,hem],[-48,-20],[-51,36],[-69,40],[-75,-53],[-59,-78]], cloth)
	_poly([[-72,27],[-50,29],[-50,51],[-58,62],[-69,52]], shadow)
	_poly([[50,26],[68,27],[69,53],[57,62],[50,52]], skin)
	_poly([[-60,-75],[-45,-58],[-50,40],[-67,42],[-72,-54]], dark)
	_poly([[47,-60],[59,-73],[71,-50],[65,32],[54,35]], cloth.lightened(0.09))
	_poly([[-28,-87],[-7,-77],[10,-77],[32,-89],[38,-55],[22,hem-7],[-22,hem-7],[-35,-51]], dark)
	_poly([[-48,-78],[-30,-90],[-8,-71],[-22,-44],[-14,hem],[-43,hem]], cloth.lightened(0.07))
	_poly([[28,-90],[53,-77],[45,hem],[9,hem],[16,-37],[8,-69]], cloth)
	if top in [1, 2, 5]:
		draw_polyline(PackedVector2Array([Vector2(-29,-86),Vector2(-6,-62),Vector2(-15,-22),Vector2(-11,hem-4)]), seam, 2.0, true)
		draw_polyline(PackedVector2Array([Vector2(27,-86),Vector2(5,-62),Vector2(15,-23),Vector2(11,hem-4)]), seam.darkened(0.15), 2.0, true)
	else:
		draw_line(Vector2(-35,-7), Vector2(-16,-7), seam, 2.0)
		draw_line(Vector2(17,-7), Vector2(36,-7), seam, 2.0)
	draw_line(Vector2(-40,hem-7), Vector2(42,hem-7), dark, 2.0)
	var hair_kind: int = posmod(int(data.hair), 8)
	if hair_kind in [3, 4, 5]:
		_poly([[-31,-158],[-21,-177],[12,-172],[35,-148],[39,-78],[16,-89],[-3,-119],[-35,-87]], hair.darkened(0.40))
	_poly([[-13,-120],[15,-121],[17,-90],[8,-80],[-8,-80],[-19,-92]], shadow)
	var face: int = posmod(int(data.face), 6)
	var jaw: float = [12.0, 18.0, 22.0, 14.0, 16.0, 10.0][face]
	var cheek: float = [24.0, 25.0, 27.0, 22.0, 27.0, 22.0][face]
	_poly([[-cheek,-160],[-14,-170],[14,-170],[cheek,-157],[cheek+3,-138],[jaw,-116],[5,-108],[-8,-109],[-jaw,-116],[-cheek-2,-140]], skin)
	_poly([[5,-167],[18,-166],[cheek,-153],[cheek,-135],[jaw,-116],[5,-109],[9,-132],[3,-147]], shadow)
	_poly([[-19,-152],[-13,-163],[1,-165],[-4,-140],[-15,-128]], skin.lightened(0.12))
	var eye: int = posmod(int(data.eyes), 6)
	var eyelid: float = 0.0 if fposmod(idle + float(eye) * 0.13, 6.4) > 0.14 or State.settings.motion else 2.1
	for x: float in [-12.0, 10.0]:
		var y: float = -145 + float(eye) * 0.50
		_poly([[x-5,y],[x,y-2-eyelid],[x+4,y],[x,y+2-eyelid]], skin.lightened(0.36) if eyelid < 1.0 else shadow)
		if eyelid < 1.0:
			draw_circle(Vector2(x, y), 1.9, tone.lightened(0.1) if astral else iris)
		draw_line(Vector2(x-5,y-5), Vector2(x+4,y-6-float(eye%2)), hair, 1.8, true)
	draw_polyline(PackedVector2Array([Vector2(0,-145),Vector2(-2,-134),Vector2(3,-134)]), shadow, 1.6, true)
	draw_line(Vector2(-6,-124), Vector2(7,-124+float(face%2)), skin.darkened(0.53), 2.0, true)
	if int(data.age) >= 58:
		draw_line(Vector2(-17,-133), Vector2(-12,-131), shadow, 1.2)
		draw_line(Vector2(13,-132), Vector2(17,-133), shadow, 1.1)
		hair = hair.lerp(Color("#c1b4ab"), 0.65)
	if hair_kind != 7:
		var fringe: float = [5.0,14.0,10.0,4.0,12.0,7.0,2.0][hair_kind]
		_poly([[-27,-147],[-32,-162],[-24,-176],[-13,-181-fringe],[5,-179],[20,-182-fringe*0.5],[32,-170],[28,-143],[15,-158],[8,-152],[1,-166],[-12,-157],[-21,-146]], hair)
		draw_polyline(PackedVector2Array([Vector2(-24,-167),Vector2(-16,-176-fringe),Vector2(5,-173),Vector2(18,-176)]), hair.lightened(0.35), 2.0, true)
		draw_line(Vector2(12,-169), Vector2(27,-156), hair.lightened(0.21), 2.0, true)
	match posmod(int(data.accessory), 7):
		1:
			_poly([[-27,-92],[-19,-99],[21,-98],[29,-88],[17,-79],[14,-35],[0,-45],[-4,-82]], tone.darkened(0.52))
		2:
			for x: float in [-12.0,10.0]:
				draw_rect(Rect2(x-7,-149,13,9), seam, false, 2.0)
			draw_line(Vector2(-6,-147),Vector2(4,-147),seam,2.0)
		3:
			draw_arc(Vector2(0,-153), 29, -3.0, -0.13, 32, seam, 4.0, true)
			draw_rect(Rect2(-32,-158,8,23), dark)
			draw_rect(Rect2(24,-158,8,23), dark)
		4:
			draw_polyline(PackedVector2Array([Vector2(-22,-96),Vector2(0,-68),Vector2(22,-96)]), tone.darkened(0.16),2.0,true)
			draw_circle(Vector2(0,-68),3.5,tone)
		5:
			draw_line(Vector2(-69,38),Vector2(-50,38),tone,4.0)
			draw_line(Vector2(50,38),Vector2(67,38),tone,4.0)
		6:
			draw_line(Vector2(-47,-78),Vector2(-25,27),seam,9.0,true)
			draw_line(Vector2(45,-77),Vector2(27,25),seam,9.0,true)
	if astral:
		draw_polyline(PackedVector2Array([Vector2(-42,-76),Vector2(-23,-46),Vector2(-4,-57),Vector2(3,-22),Vector2(24,-8)]),Color(tone,glow),2.0,true)
		draw_line(Vector2(3,-22),Vector2(-11,19),Color(tone,glow*0.8),1.5,true)
