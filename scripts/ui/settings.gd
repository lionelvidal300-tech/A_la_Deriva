extends RefCounted

const Kit = preload("res://scripts/ui/kit.gd")
const CATEGORIES := ["General","Gráficos","Audio","Controles","Accesibilidad","Datos locales"]
const SIZES := [Vector2i(1024,576),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
var app
var section: int = 0
var fields: VBoxContainer
var restore: Timer

func _init(owner: Control) -> void:
	app = owner

func build() -> Control:
	var root: VBoxContainer = app.page("Preferencias","Ajustes")
	var body := Kit.row(22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var sidebar: BoxContainer = Kit.row(12) if Kit.touch() else Kit.column(13)
	if not Kit.touch():
		sidebar.custom_minimum_size.x = 381
	for i: int in CATEGORIES.size():
		var index := i
		var button := Kit.button(CATEGORIES[i],func() -> void: section = index; app.refresh(),false,62)
		if i == section:
			Kit.primary(button)
		sidebar.add_child(button)
	if Kit.touch():
		root.remove_child(body)
		root.add_child(sidebar)
		root.add_child(body)
	else:
		body.add_child(sidebar)
	fields = Kit.column(17)
	var surface := Kit.panel(Kit.scroll(fields))
	surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(surface)
	fields.add_child(Kit.label(CATEGORIES[section],43,Kit.INK,true))
	match section:
		0:
			fields.add_child(Kit.label("Idioma  ·  Español",27))
			_slider("speed","Intervalo de avance narrativo",3,15,1," s")
			_check("auto","Avance automático de diálogos")
			_check("hints","Mostrar explicaciones de interfaz")
			_check("skip","Omitir apertura cinematográfica")
		1: _graphics()
		2:
			for pair: Array in [["master","Volumen general"],["music","Música"],["effects","Efectos"],["interface","Sonidos de interfaz"],["narration","Narración · Audio provisional"]]:
				_slider(pair[0],pair[1],0,1,0.05)
				var key: String = pair[0]
				fields.add_child(Kit.button("Probar "+str(pair[1]).to_lower(),func() -> void: State.sound(key,290.0,0.35)))
		3:
			if OS.has_feature("android"):
				fields.add_child(Kit.label("Toca para seleccionar. Usa el gesto de retroceso para cerrar ventanas o regresar.",22,Kit.PAPER))
				_check("vibration","Vibración táctil")
				fields.add_child(Kit.label("Sensibilidad de gestos  ·  Pendiente",22,Kit.PAPER))
			else:
				fields.add_child(Kit.label("Ratón · Seleccionar\nTab y flechas · Mover foco\nEnter · Confirmar\nEscape · Regresar",28))
				fields.add_child(Kit.label("Mando  ·  Configuración pendiente",22,Kit.PAPER))
		4:
			_slider("text","Tamaño de texto",0.9,1.25,0.05)
			for pair: Array in [["motion","Reducir movimiento"],["quiet","Reducir partículas"],["flashes","Reducir destellos"],["contrast","Aumentar contraste"],["vibration","Vibración"],["icons","Indicadores con apoyo de texto"]]:
				_check(pair[0],pair[1])
		5:
			fields.add_child(Kit.label("Identidad  /  " + ("Sin crear" if State.profile.is_empty() else State.tag(State.profile)),27))
			fields.add_child(Kit.label("Borradores guardados  /  " + str(State.decks.size()),24))
			fields.add_child(Kit.button("Borrar identidad local",func() -> void:
				app.confirm("¿Borrar la identidad?","Se eliminará el personaje guardado en este dispositivo.",func() -> void:
					State.profile = {}
					State.save()
					app.identity.call("discard")
					app.refresh()
				,"Borrar")
			,State.profile.is_empty()))
			fields.add_child(Kit.button("Restablecer configuración",func() -> void:
				app.confirm("¿Restablecer los ajustes?","Se aplicarán los valores predeterminados.",func() -> void:
					State.settings = State.DEFAULTS.duplicate()
					State.apply()
					State.save()
					app.refresh()
				,"Restablecer")
			))
	return root

func _graphics() -> void:
	fields.add_child(Kit.marked("Perfil gráfico"))
	fields.add_child(Kit.select(["Bajo","Medio","Alto","Personalizado"],["Bajo","Medio","Alto","Personalizado"].find(State.settings.profile),_set_profile))
	for pair: Array in [["particles","Calidad de partículas"],["fracture","Calidad de ruptura"]]:
		fields.add_child(Kit.marked(pair[1]))
		var key: String = pair[0]
		fields.add_child(Kit.select(["Baja","Media","Alta"],int(State.settings[key]),func(value: int) -> void: _custom(key,value)))
	_slider("light","Intensidad de iluminación",0,1,0.05)
	_slider("panels","Opacidad de superficies",0.70,1,0.05)
	_check("background","Efectos de fondo")
	fields.add_child(Kit.marked("Límite de fotogramas"))
	fields.add_child(Kit.select(["30","45","60","90","120"],[30,45,60,90,120].find(int(State.settings.fps)),func(index: int) -> void:
		State.set_option("fps",[30,45,60,90,120][index])
	))
	_slider("scale","Escala de interfaz",0.85,1.20,0.05)
	if not OS.has_feature("android"):
		_check("vsync","Sincronización vertical")
		fields.add_child(Kit.marked("Modo de pantalla"))
		fields.add_child(Kit.select(["Ventana","Pantalla completa","Sin bordes"],int(State.settings.window),func(index: int) -> void:
			_display_change(index,int(State.settings.resolution))
		))
		fields.add_child(Kit.marked("Resolución de ventana"))
		var labels: Array = SIZES.map(func(size: Vector2i) -> String: return "%d × %d" % [size.x,size.y])
		fields.add_child(Kit.select(labels,int(State.settings.resolution),func(index: int) -> void:
			_display_change(int(State.settings.window),index)
		))

func _set_profile(index: int) -> void:
	State.settings.profile = ["Bajo","Medio","Alto","Personalizado"][index]
	if index < 3:
		State.settings.particles = index
		State.settings.fracture = index
		State.settings.light = [0.45,0.65,0.83][index]
		State.settings.background = index > 0
		State.settings.fps = [30,60,60][index]
	State.apply()
	State.save()
	app.refresh()

func _custom(key: String, value: Variant) -> void:
	State.settings.profile = "Personalizado"
	State.set_option(key,value)
	app.refresh()

func _check(key: String, title: String) -> void:
	var control := CheckButton.new()
	control.text = title
	control.button_pressed = bool(State.settings[key])
	control.custom_minimum_size.y = Kit.target()
	control.toggled.connect(func(value: bool) -> void:
		State.set_option(key,value)
		if key in ["motion","quiet","contrast","background","flashes"]:
			app.refresh()
		if key == "vibration" and value and OS.has_feature("android"):
			Input.vibrate_handheld(35)
	)
	fields.add_child(control)

func _slider(key: String, title: String, lower: float, upper: float, precision: float, suffix: String = "") -> void:
	var value := Kit.marked("")
	var slider := HSlider.new()
	slider.min_value = lower
	slider.max_value = upper
	slider.step = precision
	slider.value = float(State.settings[key])
	slider.custom_minimum_size.y = Kit.target() if Kit.touch() else 52
	var set_caption := func(amount: float) -> void: value.text = "%s   /   %s" % [title.to_upper(),str(roundi(amount*100.0))+"%" if suffix.is_empty() else str(roundi(amount))+suffix]
	set_caption.call(slider.value)
	slider.value_changed.connect(func(amount: float) -> void:
		set_caption.call(amount)
		if key in ["light","panels"]:
			State.settings.profile = "Personalizado"
		State.set_option(key,amount)
	)
	if key in ["light","panels","scale","text"]:
		slider.drag_ended.connect(func(changed: bool) -> void:
			if changed:
				app.refresh()
		)
	fields.add_child(value)
	fields.add_child(slider)

func _apply_window(mode: int,res: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if mode == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,mode == 2)
	if mode != 1:
		DisplayServer.window_set_size(SIZES[clampi(res,0,SIZES.size()-1)])

func _display_change(next_mode: int,next_size: int) -> void:
	var old_mode: int = int(State.settings.window)
	var old_size: int = int(State.settings.resolution)
	_apply_window(next_mode,next_size)
	app.confirm("¿Conservar esta pantalla?","Se restaurará la resolución anterior en 12 segundos si no confirmas.",func() -> void:
		restore.stop()
		State.settings.window = next_mode
		State.set_option("resolution",next_size)
		app.refresh()
	)
	restore = Timer.new()
	restore.one_shot = true
	app.add_child(restore)
	var revert := func() -> void:
		_apply_window(old_mode,old_size)
		if is_instance_valid(app.modal):
			app.modal.hide()
		app.refresh()
	restore.timeout.connect(revert)
	restore.start(12.0)
	app.modal.canceled.connect(func() -> void: restore.stop(); revert.call())
