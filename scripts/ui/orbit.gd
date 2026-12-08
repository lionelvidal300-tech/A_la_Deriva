extends Control

var tones: Array[Color] = []
var connection: bool = false
var clock: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(not State.settings.motion and not State.settings.quiet)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	if tones.is_empty():
		return
	var span: float = size.x / float(tones.size() + 1)
	var radius: float = minf(size.y * 0.28, span * 0.24)
	var points := PackedVector2Array()
	for index: int in tones.size():
		points.append(Vector2(span * float(index + 1), size.y * 0.52))
	if connection and points.size() > 1:
		draw_polyline(points,Color("#674e72"),3.0,true)
		for i: int in points.size()-1:
			var step: float = fposmod(clock*0.57+float(i)*0.17,1.0)
			draw_circle(points[i].lerp(points[i+1],step),radius*0.11,tones[i].lerp(tones[i+1],step),true)
	for index: int in points.size():
		var center: Vector2 = points[index]
		var tone: Color = tones[index]
		for layer: int in 7:
			draw_circle(center,radius*(1.17-float(layer)*0.075),Color(tone,0.028 + float(layer)*0.011),true)
		draw_circle(center,radius*0.63,tone.darkened(0.76),true)
		draw_circle(center-vector_offset(radius),radius*0.18,tone.lightened(0.28),true)
		draw_arc(center,radius*0.66,0,TAU,64,tone,2.2,true)
		var angle: float = float(index)*1.22+clock*0.20
		draw_arc(center,radius*0.93,angle,angle+3.9,48,Color(tone,0.76),1.5,true)
		draw_arc(center,radius*1.15,-angle,-angle+2.4,40,Color(tone,0.45),1.1,true)

func vector_offset(radius: float) -> Vector2:
	return Vector2(radius*0.12,radius*0.15)
