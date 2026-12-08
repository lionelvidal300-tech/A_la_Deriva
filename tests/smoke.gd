extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		push_error(description)

func find_label(node: Node, text: String) -> Label:
	if node is Label and node.text == text:
		return node
	for child: Node in node.get_children():
		var match_text := find_label(child,text)
		if match_text:
			return match_text
	return null

func run() -> void:
	var state: Node = root.get_node("State")
	state.set("settings",state.get("DEFAULTS").duplicate())
	state.settings.motion = true
	state.settings.skip = true
	state.profile = {}
	state.decks = {}
	var instance: Node = load("res://scenes/origen.tscn").instantiate()
	root.add_child(instance)
	await process_frame
	var routes: Array[String] = ["lobby","campaign","slots","story","origin","editor","pillars","archive","decks",
		"lan","lan_create","lan_search","lan_direct","lan_wait","precover","settings","credits",
		"lab","exploration","dimension","map","dialogue","journal","collectibles","companions","combat",
		"victory","defeat","outcome","pause","synergy","benefit","natural","help"]
	for route: String in routes:
		instance.home()
		if route != "lobby":
			instance.open(route)
		await process_frame
		check(instance.active == route and instance.content.get_child_count() == 1, "Ruta sin contenido: " + route)
		if route not in ["lobby", "editor"]:
			instance.back()
			check(instance.active == "lobby", "Regreso desde " + route)
	check(state.pillars.size() == 5,"Cantidad de Pilares")
	check(state.lore.size() == 16,"Escenas del prólogo")
	check(state.cards.size() == 45 and state.abilities.size()==4,"Categorías del archivo")
	for feature: String in ["campaign","combat","lan","exploration","travel","rewards"]:
		check(not state.allowed(feature),"Bloqueo de " + feature)
	instance.home()
	instance.open("origin")
	await process_frame
	instance.identity.pick(2025)
	await process_frame
	instance.identity.update("name","Iris de la Prueba")
	instance.identity.update("hair",5)
	instance.identity.update("skin",7)
	var appearance: Dictionary = instance.identity.display.get("look")
	check(int(appearance.hair)==5 and int(appearance.skin)==7,"Personalización visible")
	instance.identity.undo()
	check(int(instance.identity.draft.skin)!=7,"Deshacer")
	instance.identity.redo()
	check(int(instance.identity.draft.skin)==7,"Rehacer")
	instance.identity.save_profile()
	check(instance.active=="lobby" and state.profile.name=="Iris de la Prueba","Identidad guardada y lobby")
	state.profile = {}
	state.call("_load_saved")
	check(state.profile.name=="Iris de la Prueba" and int(state.profile.origin)==2025,"Recuperación de identidad")
	instance.open("archive")
	await process_frame
	instance.archive.origin = 2025
	instance.archive.query = "primordial"
	instance.archive._filter()
	check(instance.archive.catalog.get_child_count()==2,"Búsqueda y filtro de cartas")
	instance.open("decks")
	await process_frame
	instance.archive._set_year(3)
	instance.archive._add_draft("2025-origen-01")
	check(instance.archive.draft.has("2025-origen-01"),"Edición de mazos")
	state.set_option("fps",30)
	check(Engine.max_fps==30,"Ajuste gráfico aplicado")
	state.settings.fps = 60
	state.call("_load_saved")
	check(int(state.settings.fps)==30,"Ajuste persistido")
	instance.home()
	instance.play_opening()
	await process_frame
	check(is_instance_valid(instance.opening),"Apertura inicial")
	var wordmark := find_label(instance.opening,"A LA DERIVA\n[Origen]")
	check(wordmark != null and wordmark.autowrap_mode == TextServer.AUTOWRAP_OFF,"El título de apertura conserva la composición horizontal")
	instance.opening.call("finish")
	await process_frame
	check(instance.active=="lobby" and not is_instance_valid(instance.opening),"Omisión de apertura")
	instance.queue_free()
	await process_frame
	if failures.is_empty():
		print("OK: %d rutas, navegación, identidad, guardado, archivo, mazos, ajustes y apertura" % routes.size())
	quit(0 if failures.is_empty() else 1)
