extends SceneTree

var issues: Array[String] = []

func _initialize() -> void:
	check_assets.call_deferred()

func require(ok: bool, reason: String) -> void:
	if not ok:
		issues.append(reason)
		push_error(reason)

func check_assets() -> void:
	require(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == DisplayServer.SCREEN_LANDSCAPE,"La orientación debe ser horizontal desde el arranque")
	var state: Node = root.get_node("State")
	var zone: Control = load("res://scripts/ui/battle_stage.gd").new()
	root.add_child(zone)
	for year: int in range(2022,2027):
		require(ResourceLoader.exists("res://assets/characters/pillars/%d.webp" % year),"Retrato pintado de %d" % year)
		require(not state.visual(year).is_empty(),"Ficha visual de %d" % year)
		zone.select(year,(year-2022)%3,str(state.visual(year).effect))
		for label: String in ["pillar_%d" % year, "foe_%d" % zone.foe]:
			var pictures: Array[Texture2D] = []
			for frame: int in range(3):
				var path := "res://assets/characters/combat/%s_%s.webp" % [label,frame]
				require(ResourceLoader.exists(path),"Falta en el atlas: "+path)
				if ResourceLoader.exists(path):
					pictures.append(load(path) as Texture2D)
			if pictures.size() == 3:
				require(pictures[0].get_size() == pictures[1].get_size() and pictures[1].get_size() == pictures[2].get_size(),"Los tres fotogramas comparten el mismo encuadre")
				require(pictures[0].get_image().get_data() != pictures[2].get_image().get_data(),"La pose de impacto cambia respecto a la guardia")
		for actor: String in ["player","enemy"]:
			require(zone.play(actor),"Debe poder empezar la animación de "+actor)
			require(not zone.play(actor),"Pulsar rápido no duplica una animación activa")
			zone._process(0.22)
			zone._process(0.34)
			zone._process(0.55)
			require(zone.last_phases == [0,1,2,0] and zone.actor.is_empty(),"Guardia, preparación, golpe y vuelta")
	var editor: Control = load("res://scripts/ui/avatar.gd").new()
	root.add_child(editor)
	editor.look = state.avatar_of({"body":0,"face":0,"hair":0,"top":0})
	var before: Array[String] = editor.appearance_paths()
	editor.look = state.avatar_of({"body":3,"face":5,"hair":6,"top":5})
	var after: Array[String] = editor.appearance_paths()
	for index: int in before.size():
		require(before[index] != after[index] and editor.layer(after[index]) != null,"Sustitución de capa "+str(index))
	if "--touch-preview" in OS.get_cmdline_user_args():
		var kit: GDScript = load("res://scripts/ui/kit.gd")
		var button: Button = kit.button("Guardar",func() -> void: pass)
		require(button.custom_minimum_size.y >= 96,"Área táctil mínima de un botón")
		button.free()
	zone.queue_free()
	editor.queue_free()
	await process_frame
	if issues.is_empty():
		print("OK: orientación, editor con capas y ocho actores de combate con tres poses verificadas")
	quit(0 if issues.is_empty() else 1)
