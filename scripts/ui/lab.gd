extends RefCounted

const Kit = preload("res://scripts/ui/kit.gd")
const Orbit = preload("res://scripts/ui/orbit.gd")
const ROUTES := {
	"exploration":"Exploración","dimension":"Dimensiones","map":"Mapa","dialogue":"Diálogos y decisiones",
	"journal":"Diario","collectibles":"Coleccionables","companions":"Compañeros","combat":"Combate por turnos",
	"victory":"Victoria","defeat":"Derrota","outcome":"Resultado narrativo","pause":"Pausa",
	"synergy":"Sinergias","benefit":"Límite y desgracias","natural":"Habilidades naturales","help":"Ayuda"
}
var app
var selected: int = -1
var targeted: bool = false
var ability: int = 0
var variant: int = 0
var spectrum: int = 0
var source: int = 1
var destination: int = 4
var choice: String = ""
var journal_tab: int = 0

func _init(owner: Control) -> void:
	app = owner

func build(route: String) -> Control:
	match route:
		"lab": return index()
		"exploration", "dimension", "combat": return hud(route)
		"map", "journal", "collectibles", "companions": return records(route)
		"dialogue": return dialogue()
		"synergy", "benefit", "natural": return mechanisms(route)
		"victory", "defeat", "outcome": return outcomes(route)
		"pause": return pause_menu()
		_: return help()

func index() -> Control:
	var root: VBoxContainer = app.page("Desarrollo / Compilación de prueba","Pruebas de interfaces","Cada vista es local. El panel no guarda ni modifica progreso de campaña.")
	var stats := Kit.row(16)
	stats.add_child(Kit.label("Motor  ·  Godot "+str(Engine.get_version_info().string),20,Kit.PAPER))
	var fps := Kit.label("%d FPS  /  %d × %d" % [Engine.get_frames_per_second(),app.size.x, app.size.y],20,Kit.PAPER)
	stats.add_child(fps)
	var timer := Timer.new()
	timer.autostart = true
	timer.wait_time = 0.5
	timer.timeout.connect(func() -> void: fps.text = "%d FPS  /  %d × %d" % [Engine.get_frames_per_second(),app.size.x,app.size.y])
	root.add_child(timer)
	root.add_child(stats)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",17)
	grid.add_theme_constant_override("v_separation",15)
	grid.add_child(Kit.button("Reproducir apertura y ruptura",app.play_opening,false,65))
	for pair: Array in [["Abrir lobby","lobby"],["Reproducir prólogo","story"],["Selección de origen","origin"],
		["Editor de identidad","editor"],["Archivo de cartas","archive"],["Borradores de mazos","decks"],
		["Preportada individual","precover"],["Sala de espera local","lan_wait"]]:
		grid.add_child(app.go(pair[0],pair[1],65))
	for route: String in ROUTES:
		grid.add_child(app.go(ROUTES[route],route,65))
	grid.add_child(Kit.button("Probar advertencia",func() -> void:
		app.notice("Recurso pendiente","Esta demostración muestra un estado recuperable de la interfaz.")
	,false,65))
	root.add_child(Kit.scroll(grid))
	return root

func hud(route: String) -> Control:
	var combat: bool = route == "combat"
	var root: VBoxContainer = app.page("Vista demostrativa",str(ROUTES[route]))
	app.ambience.call_deferred("show_art","room" if variant == 1 and not combat else ("lobby" if combat else "void"))
	var top := Kit.row(14)
	for value: String in (["Ronda —   /   Turno —","Vida —   /   Escudo —","Energía —   /   Cordura —","Luz y sombra —"] if combat else ["Vida —   /   Cordura —","Nivel —   /   Día —","Hora —   /   Clima —","Dimensión  /  "+("Vigilia" if variant==1 else "Astral")]):
		var meter := Kit.panel(Kit.label(value,20,Kit.PAPER),290)
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(meter)
	root.add_child(top)
	var arena := Kit.row(24)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(arena)
	arena.add_child(app.portrait(State.profile,variant != 1))
	if combat:
		var monster := Kit.column(10)
		monster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var target: Control = app.portrait(State.avatar_of({"origin":2022,"body":2,"top":2,"hair":7,"glow":0.30}),true)
		target.modulate = Color("#bfb3b4") if targeted else Color("#747582")
		monster.add_child(target)
		monster.add_child(Kit.button("Objetivo de prueba seleccionado" if targeted else "Resaltar objetivo de prueba",func() -> void:
			targeted = not targeted
			app.refresh()
		, selected < 0))
		arena.add_child(monster)
		var context := Kit.column(13)
		context.custom_minimum_size.x = 406
		context.add_child(Kit.marked("Escenario de demostración"))
		context.add_child(Kit.label("Mazo —   /   Descarte —",24))
		context.add_child(Kit.label("Primordiales · N/Card\nBeneficio · Desgracias\nSinergias · Condiciones",21,Kit.PAPER))
		if selected >= 0:
			context.add_child(Kit.label("Carta de origen %02d" % (selected+1),32,Kit.GOLD,true))
			context.add_child(Kit.label("Coste · Por definir\nDescripción y acción pendientes.",22,Kit.PAPER))
			context.add_child(Kit.button("Cancelar selección",func() -> void: selected = -1; targeted = false; app.refresh()))
		arena.add_child(Kit.panel(context))
		var hand := Kit.row(12)
		for i: int in 5:
			var index := i
			hand.add_child(Kit.button(("◆  " if selected == i else "")+"Carta %02d" % (i+1),func() -> void:
				selected = index
				app.refresh()
			,false,92))
		hand.add_child(Kit.button("Terminar turno  ·  Bloqueado",Callable(),true,92))
		root.add_child(hand)
	else:
		var details := Kit.column(15)
		details.custom_minimum_size.x = 430
		details.add_child(Kit.marked("Dimensión actual"))
		details.add_child(Kit.label("Vigilia" if variant==1 else "Astral",46,Kit.INK,true))
		details.add_child(Kit.label("Visualización de iluminación y de la información del personaje.",24,Kit.PAPER))
		details.add_child(Kit.button("Demostrar cambio de mirada",func() -> void: variant = 1-variant; app.refresh()))
		details.add_child(Kit.button("Viajar  ·  Bloqueado",Callable(),true))
		arena.add_child(Kit.panel(details))
		var footer := Kit.row(10)
		for pair: Array in [["Mapa","map"],["Diario","journal"],["Compañeros","companions"],["Pausa","pause"]]:
			footer.add_child(app.go(pair[0],pair[1]))
		root.add_child(footer)
	return root

func records(route: String) -> Control:
	var root: VBoxContainer = app.page("Registro / Demostración",str(ROUTES[route]))
	var body := Kit.column(19)
	if route == "map":
		body.add_child(Kit.marked("Dimensión   /   Por descubrir"))
		var grid := Kit.row()
		for step: String in ["Ubicación actual","Lugares descubiertos","Caminos disponibles","Rutas alternativas"]:
			var card := Kit.column(14)
			card.add_child(Kit.label("◇",46,Kit.GOLD))
			card.add_child(Kit.label(step,25))
			card.add_child(Kit.label("Sin registro",20,Kit.PAPER))
			grid.add_child(Kit.panel(card))
		body.add_child(grid)
	elif route == "journal":
		var tabs := ["Historia","Conversaciones","Decisiones","Lugares","Personajes"]
		body.add_child(Kit.select(tabs,journal_tab,func(i: int) -> void: journal_tab = i; app.refresh()))
		body.add_child(Kit.label(tabs[journal_tab],41,Kit.INK,true))
		body.add_child(Kit.label("Esta sección comienza con una página vacía.",26,Kit.PAPER))
	elif route == "collectibles":
		var display := Kit.row(25)
		for i: int in 4:
			var item := Kit.column(14)
			item.add_child(Kit.label("◇",62,Kit.GOLD))
			item.add_child(Kit.label("Sin descubrir",30,Kit.INK,true))
			display.add_child(Kit.panel(item,265))
		body.add_child(display)
	else:
		var line := Kit.row(18)
		var moods := ["Juntos","Separados","En descanso","En otra dimensión","Sin ubicación"]
		body.add_child(Kit.select(moods,variant%5,func(index: int) -> void: variant = index; app.refresh()))
		for p: Dictionary in State.pillars:
			var info := Kit.column(10)
			info.add_child(Kit.label(str(int(p.year)),37,State.color_of(int(p.year)),true))
			info.add_child(Kit.label(str(moods[variant%5]) + " · Muestra\nVida —\nDimensión —\nSinergia —",21,Kit.PAPER))
			line.add_child(Kit.panel(info,210))
		body.add_child(line)
	root.add_child(Kit.panel(Kit.scroll(body)))
	return root

func dialogue() -> Control:
	var root: VBoxContainer = app.page("Conversación / Demostración","Número 0","Fragmento del prólogo")
	var art := Kit.graphic("res://assets/backgrounds/zero.webp")
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(art)
	var words := Kit.column(13)
	words.add_child(Kit.marked("Número 0"))
	words.add_child(Kit.label("Pueden llamarse por sus años. El nombre lo podrán elegir después." if choice.is_empty() else choice,29,Kit.INK,true))
	var actions := Kit.row(12)
	actions.add_child(Kit.button("¿Cómo te llamamos?",func() -> void: choice = "Si ustedes van a usar números, llámenme Cero."; app.refresh()))
	actions.add_child(Kit.button("¿Cómo puedo despertar?",func() -> void: choice = "El sueño es profundo. Nadie despierta de uno así tan fácil."; app.refresh()))
	actions.add_child(Kit.button("Historial",func() -> void: app.notice("Conversación","Pueden llamarse por sus años. El nombre lo podrán elegir después.\n\n"+choice)))
	words.add_child(actions)
	root.add_child(Kit.panel(words))
	return root

func mechanisms(route: String) -> Control:
	var root: VBoxContainer = app.page("Sistemas / Demostración",str(ROUTES[route]))
	var body := Kit.column(15)
	var panel := Kit.panel(Kit.scroll(body))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(panel)
	if route == "synergy":
		var line := Kit.row(14)
		var all := ["2022","2023","2024","2025","2026"]
		line.add_child(Kit.select(all,source,func(i: int) -> void: source = i; app.refresh()))
		line.add_child(Kit.select(all,destination,func(i: int) -> void: destination = i; app.refresh()))
		body.add_child(line)
		var stages: Array = ["Sin conexión","Disponible","Establecida","Reforzada","Interrumpida","Cinco colores"]
		body.add_child(Kit.select(stages,spectrum,func(i: int) -> void: spectrum = i; app.refresh()))
		var glyph := Orbit.new()
		glyph.custom_minimum_size.y = 230
		var tones: Array[Color] = []
		for year: int in (range(2022,2027) if spectrum == 5 else [2022+source,2022+destination]):
			tones.append(State.color_of(year))
		glyph.tones = tones
		glyph.connection = spectrum in [2,3,5]
		body.add_child(glyph)
		body.add_child(Kit.label("%s   /   Bonificadores de origen por definir" % stages[spectrum],25))
		var foil := Kit.row(18)
		for foil_data: Array in [["Rainbow", "+20 %", Color("#ae83e8")],["Platinado","+70 %",Color("#afb6c9")]]:
			var design := Kit.column(8)
			design.add_child(Kit.label(str(foil_data[0]),29,foil_data[2],true))
			design.add_child(Kit.label(str(foil_data[1]),38,Kit.INK,true))
			var card := Kit.panel(design,290)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			foil.add_child(card)
		body.add_child(foil)
		body.add_child(Kit.label("Valores documentados. Aplicación de beneficios bloqueada.",21,Kit.PAPER))
	elif route == "benefit":
		var states: Array = ["Normal","Cerca del límite","Límite excedido","Desgracia activa"]
		body.add_child(Kit.select(states,spectrum%4,func(i: int) -> void: spectrum = i; app.refresh()))
		var indicator := ProgressBar.new()
		indicator.custom_minimum_size.y = 38
		indicator.show_percentage = false
		indicator.value = [22,77,100,100][spectrum%4]
		indicator.add_theme_stylebox_override("fill",Kit.box([Kit.GOLD,Color("#ce9554"),Color("#aa565c"),Color("#5d4e6c")][spectrum%4],Kit.GOLD))
		body.add_child(indicator)
		body.add_child(Kit.label("%s  ·  Lectura visual" % states[spectrum%4],30,Kit.INK,true))
		body.add_child(Kit.label("Máximo —   /   Usado —   /   Disponible —   /   Exceso —   /   Fatiga —",24))
		if spectrum == 3:
			body.add_child(Kit.panel(Kit.label("◆   Desgracia demostrativa\nDuración, consecuencias y mitigación · Por definir",23,Kit.PAPER)))
	else:
		var labels: Array = State.abilities.map(func(entry: Dictionary) -> String: return str(entry.name))
		body.add_child(Kit.select(labels,ability,func(i: int) -> void: ability = i; app.refresh()))
		var data: Dictionary = State.abilities[ability]
		body.add_child(Kit.label(str(data.name),45,Kit.GOLD,true))
		body.add_child(Kit.label(str(data.text),29))
		body.add_child(Kit.label("Disponibilidad y recarga  /  Por definir",23,Kit.PAPER))
		if ability == 0:
			body.add_child(Kit.button("Alternar mirada de prueba",func() -> void:
				variant = 1-variant
				app.ambience.call("show_art","earth" if variant==1 else "void")
			))
		elif ability == 1:
			var target := Kit.label("◎",70,Kit.GOLD)
			body.add_child(target)
			body.add_child(Kit.button("Probar onda de radar",func() -> void:
				target.text = "◉ ┄ ┄ ◇"
				State.sound("effects",245.0,0.32)
			))
		elif ability == 3:
			body.add_child(Kit.label("Advertencia  ·  Límite de beneficio y desgracias",24,Color("#e0a56e")))
		body.add_child(Kit.button("Activar habilidad  ·  Bloqueado",Callable(),true))
	return root

func outcomes(route: String) -> Control:
	var root: VBoxContainer = app.page("Resultados / Demostración",str(ROUTES[route]))
	var spread := Kit.row(24)
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(spread)
	spread.add_child(app.portrait(State.profile,route != "defeat"))
	var summary := Kit.column(19)
	summary.custom_minimum_size.x = 540
	summary.add_child(Kit.marked("Vista de resultado"))
	summary.add_child(Kit.label("La esencia permanece" if route == "victory" else ("La esencia se dispersa" if route == "defeat" else "El camino continúa"),39,Kit.INK,true))
	summary.add_child(Kit.label("Recompensas —\nProgreso —\nCartas —\nEstado del grupo —",26,Kit.PAPER))
	spread.add_child(Kit.panel(summary))
	return root

func pause_menu() -> Control:
	var root: VBoxContainer = app.page("Pausa / Demostración", "Entre un momento y otro")
	var menu := Kit.column(12)
	menu.add_child(Kit.button("Continuar",app.back))
	menu.add_child(app.go("Ajustes","settings"))
	menu.add_child(app.go("Diario","journal"))
	menu.add_child(Kit.button("Regresar al lobby",app.home))
	menu.add_child(Kit.button("Salir",func() -> void:
		app.confirm("¿Deseas regresar a la realidad?","Los datos locales se conservarán.",app._exit,"Despertar","Permanecer")
	))
	root.add_child(Kit.panel(menu))
	return root

func help() -> Control:
	var root: VBoxContainer = app.page("Consulta","Ayuda")
	var text := Kit.column(18)
	for pair: Array in [["Pilares","Cinco años de origen identificados por color y especialidad."],["Cartas","Las originales son de tipo A. Las Alternatives son de tipo B. Las N/Card son fichas separadas de la baraja."],["Primordiales","Consulta la carta original y la Alternative de cada origen."],["Habilidades naturales","Vistazo, Radar, Viajero dimensional y Futuro o pasado."],["Sinergias","Las conexiones reúnen colores de origen. Los valores de Rainbow y Platinado figuran en la vista de prueba."],["Límite y desgracias","La demostración presenta avisos, exceso y condiciones especiales."],["Exploración dimensional","El HUD y los cambios de mirada se pueden inspeccionar en el panel de pruebas."]]:
		text.add_child(Kit.marked(pair[0]))
		text.add_child(Kit.label(pair[1],24,Kit.PAPER))
	root.add_child(Kit.scroll(text))
	return root
