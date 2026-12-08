extends RefCounted

const Kit = preload("res://scripts/ui/kit.gd")
const STATS := ["Vitalidad","Ataque","Defensa","Agilidad","Control","Vida máxima","Energía","Daño básico","Escudo básico","Aguante de cordura","Creatividad","Aprendizaje","Rango de habilidades"]
const CATEGORIES := ["Identidad","Origen","Cuerpo","Rostro","Ojos","Cabello","Vestimenta","Accesorios","Aura astral","Postura","Resumen"]
var app
var selected_year: int = 2024
var origin_year: int = 2024
var category: int = 0
var encyclopedia: int = 0
var draft: Dictionary = {}
var baseline: Dictionary = {}
var changes: Array[Dictionary] = []
var future: Array[Dictionary] = []
var display: Control
var fields: VBoxContainer
var name_tag: Label
var undo_button: Button
var redo_button: Button
var astral: bool = false
var face_up: bool = false
var facing: int = 1
var zoom: float = 1.0

func _init(owner: Control) -> void:
	app = owner

func build(route: String) -> Control:
	match route:
		"origin": return origins()
		"pillars": return pillars()
		_: return editor()

func has_changes() -> bool:
	return not draft.is_empty() and draft != baseline

func discard() -> void:
	draft.clear()
	baseline.clear()
	changes.clear()
	future.clear()

func pick(year: int) -> void:
	draft = State.avatar_of({"origin":year})
	baseline = draft.duplicate()
	changes.clear()
	future.clear()
	category = 0
	app.open("editor")

func origins() -> Control:
	var root: VBoxContainer = app.page("Identidad / Origen","Elige tu origen")
	var choices := Kit.row(11)
	for entry: Dictionary in State.pillars:
		var year: int = int(entry.year)
		var option := Kit.button(str(year),func() -> void: origin_year = year; app.refresh())
		option.add_theme_color_override("font_color",State.color_of(year))
		if year == origin_year:
			Kit.primary(option)
		choices.add_child(option)
	root.add_child(choices)
	var body := Kit.row(22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(app.pillar_art(origin_year))
	var info := Kit.column(20)
	var pillar: Dictionary = State.pillar(origin_year)
	var visual: Dictionary = State.visual(origin_year)
	info.add_child(Kit.marked("%d   /   %s" % [origin_year,visual.get("accent","")]))
	info.add_child(Kit.label(str(pillar.name),52,State.color_of(origin_year),true))
	info.add_child(Kit.label(str(visual.get("trait",pillar.description)),31,Kit.INK,true))
	info.add_child(Kit.label(str(visual.get("memory","")),27,Kit.PAPER))
	info.add_child(Kit.space())
	var locked: bool = not State.profile.is_empty()
	var use_label := "Origen confirmado" if locked else "Elegir " + str(origin_year)
	info.add_child(Kit.primary(Kit.button(use_label,func() -> void: pick(origin_year),locked,66)))
	var panel := Kit.panel(info,430)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	return root

func update(key: String, value: Variant) -> void:
	if draft.get(key) == value:
		return
	changes.append(draft.duplicate())
	if changes.size() > 80:
		changes.pop_front()
	future.clear()
	draft[key] = value
	_show()

func undo() -> void:
	if changes.is_empty():
		return
	future.append(draft.duplicate())
	draft = changes.pop_back()
	app.refresh()

func redo() -> void:
	if future.is_empty():
		return
	changes.append(draft.duplicate())
	draft = future.pop_back()
	app.refresh()

func randomize_look() -> void:
	changes.append(draft.duplicate())
	future.clear()
	for key: String in ["body","face","eyes","hair","hair_color","top","bottom","shoes","accessory","skin","aura","pose"]:
		var ranges: Dictionary = {"body":4,"face":6,"eyes":6,"hair":8,"hair_color":12,"top":6,"bottom":4,"shoes":4,"accessory":7,"skin":8,"aura":4,"pose":6}
		draft[key] = randi_range(0,int(ranges[key])-1)
	app.refresh()

func reset_category() -> void:
	var groups: Array = [
		["name","age","identity","pronouns"],["origin"],["body","height"],["face","skin"],
		["eyes","eye_color"],["hair","hair_color"],["top","bottom","shoes","clothing_color"],
		["accessory"],["aura","glow"],["pose"],[]
	]
	if category == 1:
		return
	changes.append(draft.duplicate())
	future.clear()
	for key: String in groups[category]:
		draft[key] = State.AVATAR[key]
	app.refresh()

func reset_all() -> void:
	changes.append(draft.duplicate())
	future.clear()
	draft = State.avatar_of({"origin":draft.origin})
	app.refresh()

func save_profile() -> void:
	var previous: Dictionary = State.profile
	State.profile = State.avatar_of(draft)
	if State.save() != OK:
		State.profile = previous
		app.notice("No se pudo guardar","La identidad anterior sigue disponible. Intenta guardar de nuevo.")
		return
	discard()
	app.home()

func editor() -> Control:
	if draft.is_empty():
		draft = State.avatar_of(State.profile)
		baseline = draft.duplicate()
	var root: VBoxContainer = app.page("Identidad local","Editor de personaje")
	var body := Kit.row(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sections: BoxContainer = Kit.row(10) if Kit.touch() else Kit.column(8)
	var active_chip: Control
	for index: int in CATEGORIES.size():
		var destination := index
		var button := Kit.button(CATEGORIES[index],func() -> void: category = destination; app.refresh())
		if Kit.touch():
			button.custom_minimum_size.x = 176 if CATEGORIES[index].length() < 9 else 224
		if index == category:
			Kit.primary(button)
			active_chip = button
		sections.add_child(button)
	if Kit.touch():
		var rail := Kit.rail(sections)
		root.add_child(rail)
		rail.ensure_control_visible.call_deferred(active_chip)
	else:
		var category_list := Kit.scroll(sections)
		category_list.custom_minimum_size.x = 275
		category_list.size_flags_horizontal = Control.SIZE_FILL
		body.add_child(category_list)
	root.add_child(body)
	var center := Kit.column(8)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	var view_controls := Kit.row(8)
	view_controls.add_child(Kit.button("Ver astral" if not astral else "Ver humano",func() -> void:
		astral = not astral
		app.refresh()
	))
	view_controls.add_child(Kit.button("Ver rostro" if not face_up else "Ver cuerpo",func() -> void:
		face_up = not face_up
		app.refresh()
	))
	if not Kit.touch():
		view_controls.add_child(Kit.button("Espejo",func() -> void: facing *= -1; _show()))
		view_controls.add_child(Kit.button("Centrar",func() -> void: zoom = 1.0; face_up = false; _show()))
	display = app.portrait(draft,astral)
	display.custom_minimum_size.y = 310 if Kit.touch() else 290
	display.mouse_filter = Control.MOUSE_FILTER_STOP
	display.gui_input.connect(_zoom_event)
	center.add_child(display)
	if not Kit.touch():
		center.add_child(view_controls)
	name_tag = Kit.label("",33,Kit.GOLD,true)
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(name_tag)
	fields = Kit.column(12)
	var right := Kit.scroll(fields)
	right.custom_minimum_size.x = (565 if Kit.touch() else 490)
	right.size_flags_horizontal = Control.SIZE_FILL
	var fields_panel := Kit.panel(right)
	fields_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if Kit.touch():
		var touch_panel := Kit.column(10)
		touch_panel.add_child(view_controls)
		touch_panel.add_child(fields_panel)
		touch_panel.custom_minimum_size.x = 620
		body.add_child(touch_panel)
	else:
		body.add_child(fields_panel)
	_fields()
	var controls := Kit.row(11)
	if not Kit.touch():
		controls.add_child(Kit.button("‹  Anterior",func() -> void: category = maxi(0,category-1); app.refresh(),category == 0))
		controls.add_child(Kit.button("Siguiente  ›",func() -> void: category = mini(CATEGORIES.size()-1,category+1); app.refresh(),category == CATEGORIES.size()-1))
	undo_button = Kit.button("Deshacer",undo,changes.is_empty())
	redo_button = Kit.button("Rehacer",redo,future.is_empty())
	controls.add_child(undo_button)
	controls.add_child(redo_button)
	controls.add_child(Kit.primary(Kit.button("Guardar identidad",save_profile,false,70)))
	root.add_child(controls)
	_show()
	return root

func _zoom_event(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom = clampf(zoom * (1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.90),0.72,2.0)
		_show()
	elif event is InputEventMagnifyGesture:
		zoom = clampf(zoom * event.factor,0.72,2.0)
		_show()

func _show() -> void:
	if not is_instance_valid(display):
		return
	display.set("look",draft)
	display.set("astral",astral)
	display.set("close_up",face_up)
	display.set("zoom",zoom)
	display.set("side",facing)
	display.queue_redraw()
	undo_button.disabled = changes.is_empty()
	redo_button.disabled = future.is_empty()
	name_tag.text = "%s   /   %s" % [State.tag(draft),State.pillar(int(draft.origin)).name]
	name_tag.add_theme_color_override("font_color",State.color_of(int(draft.origin)))

func _text(key: String, title: String) -> void:
	fields.add_child(Kit.marked(title))
	var node := Kit.field(title,str(draft[key]))
	node.text_changed.connect(func(text: String) -> void: update(key,text))
	fields.add_child(node)

func _values(key: String, title: String, values: Array) -> void:
	fields.add_child(Kit.marked(title))
	fields.add_child(Kit.select(values,int(draft[key]),func(index: int) -> void: update(key,index)))

func _slider(key: String, title: String, lower: float, upper: float, step: float) -> void:
	var label := Kit.marked("%s · %s" % [title,str(draft[key])])
	fields.add_child(label)
	var slider := HSlider.new()
	slider.min_value = lower
	slider.max_value = upper
	slider.step = step
	slider.value = float(draft[key])
	slider.custom_minimum_size.y = Kit.target() if Kit.touch() else 49
	slider.value_changed.connect(func(value: float) -> void:
		var next: Variant = int(value) if key == "age" else snappedf(value,0.01)
		label.text = "%s · %s" % [title,str(next)]
		update(key,next)
	)
	fields.add_child(slider)

func _fields() -> void:
	fields.add_child(Kit.label(CATEGORIES[category],34,Kit.INK,true))
	match category:
		0:
			_text("name","Nombre")
			_slider("age","Edad ficticia",5,95,1)
			_text("identity","Identidad de género · Opcional")
			_text("pronouns","Pronombres · Opcional")
		1:
			fields.add_child(Kit.label("%d   ·   %s" % [int(draft.origin),State.pillar(int(draft.origin)).name],30,State.color_of(int(draft.origin)),true))
			if State.profile.is_empty():
				fields.add_child(Kit.select(["2022","2023","2024","2025","2026"],int(draft.origin)-2022,func(index: int) -> void: update("origin",2022+index)))
			else:
				fields.add_child(Kit.label("Origen confirmado",21,Kit.PAPER))
		2:
			_values("body","Constitución",["Delgada","Equilibrada","Robusta","Atlética"])
			_slider("height","Altura visual",0.83,1.15,0.01)
		3:
			_values("face","Forma del rostro",["Oval","Cuadrada","Ancha","Alargada","Angular","Redonda"])
			_values("skin","Tono de piel",["Marfil","Rosa","Cálido","Canela","Caoba","Cobre","Marrón","Ébano"])
		4:
			_values("eyes","Forma de ojos",["Natural","Recta","Atenta","Alzada","Suave","Cerrada"])
			_values("eye_color","Color de ojos",["Café","Oliva","Azul","Ámbar","Violeta","Oscuro"])
		5:
			_values("hair","Peinado",["Corto","Volumen","Largo ondulado","Bob","Hacia atrás","Rizado","Recogido","Sin cabello"])
			_values("hair_color","Color de cabello",["Negro","Ébano","Castaño","Chocolate","Cobrizo","Dorado","Arena","Ceniza","Plata","Violeta","Verde","Vino"])
		6:
			_values("top","Prenda superior",["Camiseta","Chaqueta","Abrigo","Camisa","Sudadera","Viaje"])
			_values("bottom","Prenda inferior",["Oscura","Casual","Exploración","Formal"])
			_values("shoes","Calzado",["Urbano","Claro","Rojo","Botas"])
			_values("clothing_color","Paleta",["Índigo","Humo","Petróleo","Tierra","Ceniza","Arena","Musgo","Ciruela"])
		7:
			_values("accessory","Accesorio",["Ninguno","Bufanda","Gafas","Audífonos","Collar","Pulseras","Mochila"])
		8:
			_values("aura","Geometría del aura",["Órbita","Espiral","Arcos","Resonancia"])
			_slider("glow","Intensidad astral",0,1,0.05)
		9:
			_values("pose","Postura",["Neutral","Tranquila","Observadora","Decidida","Cautelosa","Curiosa"])
		10:
			fields.add_child(Kit.label(State.tag(draft)+" · "+str(int(draft.age))+" años",27))
			fields.add_child(Kit.label("Afinidad y color vinculados a " + str(int(draft.origin)),22,Kit.PAPER))
			fields.add_child(Kit.button("Comenzar aventura  ·  Bloqueado",Callable(),true))
	fields.add_child(Kit.line())
	fields.add_child(Kit.button("Restablecer categoría",func() -> void: app.confirm("¿Restablecer categoría?","Conservarás el resto de tu apariencia.",reset_category)))
	fields.add_child(Kit.button("Restablecer personaje",func() -> void: app.confirm("¿Restablecer personaje?","Se recuperará la apariencia de origen.",reset_all)))
	fields.add_child(Kit.button("Apariencia aleatoria",randomize_look))

func pillars() -> Control:
	var selected: Dictionary = State.pillar(selected_year)
	var root: VBoxContainer = app.page("Enciclopedia","Los Cinco Pilares")
	var body := Kit.row(20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var index: BoxContainer = Kit.row(10) if Kit.touch() else Kit.column(12)
	if not Kit.touch():
		index.custom_minimum_size.x = 298
	for p: Dictionary in State.pillars:
		var year: int = int(p.year)
		index.add_child(Kit.button("%d  /  %s" % [year,str(p.name)],func() -> void:
			selected_year = year
			app.refresh()
		,false,66))
	if Kit.touch():
		root.remove_child(body)
		root.add_child(index)
		root.add_child(body)
	else:
		body.add_child(index)
	var center := Kit.column(10)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	center.add_child(app.pillar_art(selected_year))
	var intro := Kit.label(str(selected_year),61,State.color_of(selected_year),true)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(intro)
	var details := Kit.column(12)
	var detail_scroll := Kit.scroll(details)
	detail_scroll.custom_minimum_size.x = 670 if Kit.touch() else 620
	detail_scroll.size_flags_horizontal = Control.SIZE_FILL
	body.add_child(Kit.panel(detail_scroll))
	details.add_child(Kit.select(["Información","Estadísticas","Cartas","Primordiales","N/Card","Sinergia","Viajeros humanos"],encyclopedia,func(tab: int) -> void:
		encyclopedia = tab
		app.refresh()
	))
	details.add_child(Kit.label(str(selected.name),39,State.color_of(selected_year),true))
	match encyclopedia:
		0:
			var visual: Dictionary = State.visual(selected_year)
			details.add_child(Kit.label(str(visual.get("trait",selected.description)),30,Kit.INK,true))
			details.add_child(Kit.label(str(selected.description),27))
			details.add_child(Kit.label(str(visual.get("memory","")),24,Kit.PAPER))
		1:
			for key: String in STATS:
				details.add_child(Kit.label(key + "   /   " + str(selected.stats.get(key,"Por definir")),24,Kit.PAPER))
		2, 3, 4:
			var kind: String = ["Origen","Primordial","N/Card"][encyclopedia-2]
			for card: Dictionary in State.cards:
				if int(card.year) == selected_year and card.category == kind:
					details.add_child(Kit.label(str(card.name) + "  /  Datos por incorporar",23,Kit.PAPER))
		5:
			details.add_child(Kit.label("Origen " + str(selected_year) + " · " + str(selected.color),26))
			details.add_child(Kit.label("Bonificador  /  Por definir",23,Kit.PAPER))
		6:
			details.add_child(Kit.label("Estudios visuales de los viajeros. La correspondencia con los años está por confirmar.",23,Kit.PAPER))
			var gallery := Kit.row(7)
			for i: int in range(1,6):
				var image := Kit.graphic("res://assets/characters/traveler_%d.webp" % i,false)
				image.custom_minimum_size = Vector2(86,270)
				image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				gallery.add_child(image)
			details.add_child(gallery)
	return root
