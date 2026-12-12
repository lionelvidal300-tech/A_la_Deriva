extends RefCounted

const Kit = preload("res://scripts/ui/kit.gd")
var app
var lobby_year: int = 2024
var entry: int = 0
var seen: int = 0
var story_text: Label
var story_title: Label
var story_index: Label
var story_prev: Button
var story_next: Button
var story_auto: bool = false
var story_paused: bool = false
var story_play: Button
var story_pause: Button
var story_timer: Timer
var writing: Tween
var mosaic: HBoxContainer
var room_name: String = ""
var seats: int = 2
var ready: bool = false
var waiting_states: Array[String] = ["Listo","Sin preparar","Desconectado"]
var waiting_state_index: int = 1
var waiting_look: Dictionary = {}

func _init(owner: Control) -> void:
	app = owner

func build(route: String) -> Control:
	match route:
		"lobby": return lobby()
		"campaign": return campaign()
		"slots": return slots()
		"story": return story()
		"credits": return credits()
		"precover": return precover(false)
		"lan_wait": return precover(true)
		_: return lan(route)

func lobby() -> Control:
	var stack := Kit.column(14)
	var top := Kit.row(18)
	var studio := Kit.marked("REVVEAL STUDIO")
	top.add_child(studio)
	var build := Kit.marked(State.VERSION)
	build.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(build)
	stack.add_child(top)
	stack.add_child(Kit.line())
	var composition := Kit.row(31)
	composition.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(composition)
	var navigation := Kit.column(14)
	navigation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navigation.size_flags_vertical = Control.SIZE_EXPAND_FILL
	navigation.size_flags_stretch_ratio = 1.35
	composition.add_child(navigation)
	navigation.add_child(Kit.label("A LA DERIVA",86 if Kit.touch() else 105,Kit.INK,true))
	navigation.add_child(Kit.label("[Origen]",35,Kit.GOLD,true))
	var menu := GridContainer.new()
	menu.columns = 2
	menu.add_theme_constant_override("h_separation",13)
	menu.add_theme_constant_override("v_separation",13)
	var my_path: String = ("origin" if State.intro_seen else "story") if State.profile.is_empty() else "editor"
	var entries: Array = [
		["Campaña","campaign"],["Multijugador LAN","lan"],
		["Crear identidad" if State.profile.is_empty() else "Mi personaje",my_path],["Los Cinco Pilares","pillars"],
		["Galería de combate","combat"],["Archivo de cartas","archive"],
		["Ajustes","settings"],["Créditos","credits"]
	]
	for pair: Array in entries:
		var button: Button = app.go(pair[0],pair[1],64)
		if pair[1] == "campaign":
			Kit.primary(button)
		menu.add_child(button)
	navigation.add_child(menu)
	navigation.add_child(Kit.label("«"+app.QUOTE+"»",24,Kit.PAPER,true))
	var display := Kit.column(10)
	display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	display.size_flags_vertical = Control.SIZE_EXPAND_FILL
	composition.add_child(display)
	if State.profile.is_empty():
		var year_choice := Kit.select(State.pillars.map(func(entry: Dictionary) -> String: return "%d · %s" % [int(entry.year),entry.name]),lobby_year-2022,func(index: int) -> void:
			lobby_year = index+2022
			app.refresh()
		)
		display.add_child(app.pillar_art(lobby_year))
		display.add_child(year_choice)
	else:
		display.add_child(app.portrait(State.profile,true))
		var profile_label := Kit.label(State.tag(State.profile),52,State.color_of(int(State.profile.origin)),true)
		profile_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		display.add_child(profile_label)
		var descriptor := Kit.marked("%d  /  %s" % [int(State.profile.origin),State.pillar(int(State.profile.origin)).name])
		descriptor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		display.add_child(descriptor)
	stack.add_child(Kit.line())
	var footer := Kit.row(15)
	var quit := Kit.button("Salir",app.back,false,50)
	quit.custom_minimum_size.x = 238 if Kit.touch() else 145
	quit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	footer.add_child(quit)
	footer.add_child(Kit.space())
	if OS.is_debug_build():
		var dev: Button = app.go("Pruebas de interfaces","lab",48)
		dev.custom_minimum_size.x = 380 if Kit.touch() else 285
		dev.size_flags_horizontal = Control.SIZE_SHRINK_END
		footer.add_child(dev)
	stack.add_child(footer)
	return stack

func campaign() -> Control:
	var page: VBoxContainer = app.page("Campaña individual", "El regreso", "Consulta los espacios de guardado o reproduce el prólogo.")
	var body := Kit.row(25)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var menu := Kit.column(15)
	menu.custom_minimum_size.x = 420
	menu.add_child(Kit.button("Nueva campaña  ·  Bloqueada", Callable(), true))
	menu.add_child(Kit.button("Continuar  ·  Bloqueado", Callable(), true))
	menu.add_child(app.go("Cargar campaña", "slots"))
	menu.add_child(app.go("Reproducir introducción", "story"))
	menu.add_child(app.go("Preportada individual", "precover"))
	body.add_child(Kit.panel(menu))
	body.add_child(app.pillar_art(2024,true) if State.profile.is_empty() else app.portrait(State.profile,true))
	return page

func slots() -> Control:
	var page: VBoxContainer = app.page("Campaña individual / Guardados","Espacios de guardado")
	var grid := Kit.row(24)
	page.add_child(grid)
	for i: int in 3:
		var card := Kit.column(18)
		card.add_child(Kit.marked("ESPACIO %02d" % (i+1)))
		card.add_child(Kit.label("Espacio vacío", 36, Kit.INK, true))
		for descriptor: String in ["Nombre · Pilar", "Capítulo · Dimensión", "Tiempo · Día · Fecha de guardado"]:
			card.add_child(Kit.label(descriptor + "   —",22,Kit.PAPER))
		var slot := Kit.panel(card)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(slot)
	return page

func story() -> Control:
	var root := Kit.column(15)
	var top := Kit.row(14)
	top.add_child(Kit.button("‹  Regresar",app.back))
	top.add_child(Kit.space())
	story_index = Kit.marked("")
	top.add_child(story_index)
	top.add_child(Kit.space())
	top.add_child(Kit.button("Omitir  →", _finish_story))
	root.add_child(top)
	root.add_child(Kit.space())
	mosaic = Kit.row(14)
	for kind: String in ["earth","room","lives","paths","zero"]:
		var image := Kit.graphic("res://assets/backgrounds/%s.webp" % kind)
		image.custom_minimum_size.y = 126 if Kit.touch() else 186
		image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mosaic.add_child(image)
	root.add_child(mosaic)
	var body := Kit.column(16)
	story_title = Kit.label("",43 if Kit.touch() else 54,Kit.INK,true)
	body.add_child(story_title)
	story_text = Kit.label("", 29)
	story_text.add_theme_font_override("font", Kit.HEADING)
	story_text.custom_minimum_size.y = 118
	story_text.mouse_filter = Control.MOUSE_FILTER_STOP
	story_text.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			story_text.accept_event()
			_next()
	)
	body.add_child(story_text)
	root.add_child(Kit.panel(body))
	var controls := Kit.row(13)
	story_prev = Kit.button("‹  Anterior", func() -> void: _step(-1))
	controls.add_child(story_prev)
	story_pause = Kit.button("Pausar", _toggle_pause)
	controls.add_child(story_pause)
	story_play = Kit.button("Automático", func() -> void:
		story_auto = not story_auto
		_arm_timer()
	)
	controls.add_child(story_play)
	controls.add_child(Kit.button("Historial", _show_history))
	story_next = Kit.primary(Kit.button("Siguiente  →",_next))
	controls.add_child(story_next)
	root.add_child(controls)
	var credit := Kit.label("Ilustraciones de apoyo provisionales", 18, Kit.PAPER)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(credit)
	story_timer = Timer.new()
	story_timer.one_shot = true
	story_timer.timeout.connect(func() -> void: _step(1))
	root.add_child(story_timer)
	story_auto = State.settings.auto
	story_paused = false
	_update_story.call_deferred()
	return root

func _update_story() -> void:
	if not is_instance_valid(story_text) or State.lore.is_empty() or app.active != "story":
		return
	var scene: Dictionary = State.lore[entry]
	app.ambience.call("show_art", scene.art)
	story_title.text = str(scene.title)
	story_text.text = str(scene.text)
	story_index.text = "PRÓLOGO   /   %02d DE %02d" % [entry+1,State.lore.size()]
	story_prev.disabled = entry == 0
	story_next.text = "Elegir origen  →" if entry + 1 == State.lore.size() else "Siguiente  →"
	mosaic.visible = bool(scene.get("mosaic",false))
	if is_instance_valid(writing):
		writing.kill()
	var duration: float = 0.0 if State.settings.motion else minf(5.0, float(story_text.text.length()) / 65.0)
	story_text.visible_ratio = 1.0 if duration == 0.0 else 0.0
	if duration > 0.0:
		writing = story_text.create_tween()
		writing.tween_property(story_text,"visible_ratio",1.0,duration)
		if story_paused:
			writing.pause()
	_arm_timer()

func _arm_timer() -> void:
	if not is_instance_valid(story_timer) or not story_timer.is_inside_tree():
		return
	story_play.text = "Automático · Sí" if story_auto else "Automático · No"
	story_timer.stop()
	if story_auto and not story_paused:
		story_timer.start(float(State.settings.speed))

func _toggle_pause() -> void:
	story_paused = not story_paused
	story_pause.text = "Reanudar" if story_paused else "Pausar"
	if is_instance_valid(writing) and writing.is_valid():
		if story_paused:
			writing.pause()
		else:
			writing.play()
	_arm_timer()

func _show_history() -> void:
	var lines: Array[String] = []
	for i: int in seen + 1:
		lines.append(str(State.lore[i].text))
	app.notice_scroll("Historial de narración", lines)

func _next() -> void:
	if is_instance_valid(story_text) and story_text.visible_ratio < 1.0:
		if is_instance_valid(writing):
			writing.kill()
		story_text.visible_ratio = 1.0
		return
	_step(1)

func _step(direction: int) -> void:
	if entry + direction >= State.lore.size():
		_finish_story()
		return
	entry = maxi(0, entry+direction)
	seen = maxi(entry, seen)
	_update_story()

func _finish_story() -> void:
	State.intro_seen = true
	State.save()
	entry = 0
	seen = 0
	app.open("origin")

func credits() -> Control:
	var root: VBoxContainer = app.page("Créditos", "A LA DERIVA", "Creative Revveal · Revveal Studio")
	var columns := Kit.row(26)
	root.add_child(columns)
	var identity_box := Kit.column(15)
	identity_box.add_child(Kit.label("[Origen]", 46, Kit.GOLD, true))
	identity_box.add_child(Kit.label(State.VERSION + " · Prueba de interfaces",28))
	var logo: String = "res://assets/branding/creative_revveal_logo.png"
	if ResourceLoader.exists(logo):
		var image := Kit.graphic(logo, false)
		image.custom_minimum_size.y = 215
		identity_box.add_child(image)
	else:
		identity_box.add_child(Kit.label("Monograma original pendiente de importar.", 21, Kit.PAPER))
	columns.add_child(Kit.panel(identity_box,485))
	var editorial := Kit.column(14)
	editorial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for text: String in ["Diseño y desarrollo · Creative Revveal", "Estudio · Revveal Studio",
		"Arte de apoyo · Recursos provisionales para esta prueba",
		"Sonido · Síntesis original", "Tipografía · DejaVu, licencia Bitstream Vera"]:
		editorial.add_child(Kit.label(text, 25))
	editorial.add_child(Kit.button("Licencia de Godot",func() -> void:
		var paragraphs: Array[String] = []
		for part: String in Engine.get_license_text().split("\n\n"):
			paragraphs.append(part)
		app.notice_scroll("Licencia de Godot Engine",paragraphs)
	))
	columns.add_child(Kit.panel(editorial))
	return root

func lan(route: String) -> Control:
	var data: Dictionary = {
		"lan": ["Multijugador LAN","Prepara una sala de prueba. Las conexiones están bloqueadas en esta versión."],
		"lan_create": ["Crear sala","Prepara una configuración de prueba y consulta la sala de espera local."],
		"lan_search": ["Buscar salas","La detección de dispositivos está pendiente."],
		"lan_direct": ["Conexión directa","Valida una dirección local de ejemplo. La conexión permanecerá bloqueada."]
	}
	var info: Array = data[route]
	var root: VBoxContainer = app.page("Red local / Demostración",info[0], info[1])
	var left := Kit.column(15)
	var pane := Kit.panel(left, 570)
	var layout := Kit.row(26)
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(layout)
	layout.add_child(pane)
	var right := Kit.column(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(right)
	if route == "lan":
		for pair: Array in [["Crear sala","lan_create"],["Buscar salas","lan_search"],["Conexión directa","lan_direct"]]:
			left.add_child(app.go(pair[0],pair[1]))
		left.add_child(Kit.button("Información sobre LAN", func() -> void: app.notice("Red local","La vista de prueba prepara tanto Android como PC para actuar como anfitrión o participante.")))
		right.add_child(app.pillar_art(2024,true) if State.profile.is_empty() else app.portrait(State.profile,true))
	elif route == "lan_create":
		left.add_child(Kit.marked("Nombre de la sala"))
		var room := Kit.field("Nombre de sala",room_name,28)
		room.text_changed.connect(func(value: String) -> void: room_name = value)
		left.add_child(room)
		left.add_child(Kit.marked("Espacios de prueba"))
		left.add_child(Kit.select([1,2,3,4,5], seats-1,func(index: int) -> void: seats = index+1))
		left.add_child(Kit.label("Anfitrión · " + State.tag(State.profile),24))
		left.add_child(app.go("Ver sala de espera de prueba", "lan_wait"))
		left.add_child(Kit.button("Crear conexión  ·  Bloqueada",Callable(),true))
		right.add_child(app.pillar_art(2024,true) if State.profile.is_empty() else app.portrait(State.profile,true))
	elif route == "lan_search":
		left.add_child(Kit.marked("Sala   /   Anfitrión   /   Participantes   /   Versión"))
		left.add_child(Kit.label("Sin salas disponibles", 40, Kit.INK, true))
		left.add_child(Kit.label("La búsqueda LAN se habilitará en una versión posterior.",23,Kit.PAPER))
	elif route == "lan_direct":
		var ip := Kit.field("192.168.1.10")
		var port := Kit.field("Puerto", "", 5)
		var validation := Kit.label("Introduce la dirección y el puerto.",22,Kit.PAPER)
		var validate := func(_text: String) -> void:
			var valid: bool = ip.text.strip_edges().is_valid_ip_address() and port.text.is_valid_int() and int(port.text) in range(1,65536)
			validation.text = "Formato válido · Conexión bloqueada" if valid else "Introduce una IP y un puerto de 1 a 65535."
		ip.text_changed.connect(validate)
		port.text_changed.connect(validate)
		left.add_child(ip)
		left.add_child(port)
		left.add_child(validation)
		left.add_child(Kit.button("Conectar  ·  Bloqueado",Callable(),true))
	return root

func precover(lan_mode: bool) -> Control:
	var title: String = room_name if lan_mode and not room_name.strip_edges().is_empty() else ("Sala de prueba" if lan_mode else "Un camino por escribir")
	var root: VBoxContainer = app.page("Preportada " + ("LAN / Simulación local" if lan_mode else "individual"), title)
	var gallery := Kit.row(9)
	gallery.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(gallery)
	var main_look: Dictionary = waiting_look if lan_mode and not waiting_look.is_empty() else (State.AVATAR if State.profile.is_empty() else State.profile)
	var origins: Array[int] = [int(main_look.origin)]
	for year: int in range(2022,2027):
		if year != int(main_look.origin):
			origins.append(year)
	for i: int in seats if lan_mode else 1:
		var part := Kit.column(12)
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var avatar: Dictionary = main_look if i == 0 else State.avatar_of({"origin":origins[i],"age":20+i*13,"body":i%4,"top":i,"hair":i,"aura":i})
		var model: Control = app.portrait(avatar,true) if i == 0 and not State.profile.is_empty() else app.pillar_art(int(avatar.origin),true)
		model.custom_minimum_size.x = 107
		part.add_child(model)
		var player := Kit.label(State.tag(avatar),32,State.color_of(int(avatar.origin)),true)
		player.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		part.add_child(player)
		var status: String = ("Anfitrión  ·  " + ("Listo" if ready else "Sin preparar")) if i == 0 else ("Participante simulado  ·  " + waiting_states[(waiting_state_index+i)%waiting_states.size()])
		var note := Kit.label(status if lan_mode else "Identidad local",19,Kit.PAPER)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		part.add_child(note)
		gallery.add_child(part)
	if lan_mode:
		var rail := Kit.row(10)
		for i: int in 5:
			var label: String = "%d  /  %s" % [i+1, str(origins[i]) if i < seats else "Espacio vacío"]
			var slot := Kit.panel(Kit.label(label,18,State.color_of(origins[i]) if i < seats else Kit.PAPER))
			slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rail.add_child(slot)
		root.add_child(rail)
		var actions := Kit.row(12)
		actions.add_child(Kit.select([1,2,3,4,5],seats-1,func(i: int) -> void: seats = i+1; app.refresh()))
		actions.add_child(Kit.button("Cambiar Pilar",func() -> void:
			waiting_look = main_look.duplicate()
			waiting_look.origin = 2022 + (int(main_look.origin) - 2021) % 5
			app.refresh()
		))
		actions.add_child(Kit.button("Cambiar estado",func() -> void: waiting_state_index += 1; app.refresh()))
		actions.add_child(Kit.button("Marcar listo",func() -> void: ready = not ready; app.refresh()))
		actions.add_child(Kit.button("Comenzar  ·  Bloqueado",Callable(),true))
		root.add_child(actions)
	return root
