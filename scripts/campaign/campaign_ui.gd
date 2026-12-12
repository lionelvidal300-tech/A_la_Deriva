extends RefCounted

const Kit = preload("res://scripts/ui/kit.gd")
const Game = preload("res://scripts/campaign/expedition.gd")
const Store = preload("res://scripts/campaign/campaign_save.gd")
const Arena = preload("res://scripts/ui/battle_stage.gd")
const TINTS := [Color("#e8cc95"),Color("#b8a6e5"),Color("#a7cdd8")]
const PLAY_ROUTES := ["expedition","exp_deck","exp_journal","exp_map"]
var app
var solo := Game.new()
var slot: int = 1
var playing_lan: bool = false
var year: int = 2024
var address: String = ""
var deck_pos: int = 0
var arena: Control
var busy: bool = false
var save_error: String = ""

func _init(owner: Control) -> void:
	app = owner
	year = int(State.profile.get("origin",2024))
	ExpeditionLAN.changed.connect(_lan_changed)

func build(route: String) -> Control:
	arena = null
	match route:
		"campaign": return _campaign()
		"lan": return _lan()
	var game := _game()
	if game.run.is_empty() or (playing_lan and not ExpeditionLAN.ready_to_play()):
		var view: VBoxContainer = app.page("Expedición cooperativa","Señal interrumpida")
		view.add_child(Kit.panel(Kit.label(ExpeditionLAN.status,30)))
		view.add_child(app.go("Volver a la sala","lan"))
		return view
	match route:
		"exp_deck": return _deck(game)
		"exp_journal": return _journal(game)
		"exp_map": return _map(game)
		_: return _expedition(game)

func _game() -> RefCounted:
	return ExpeditionLAN.game if playing_lan else solo

func _alias() -> String:
	return State.tag(State.profile) if not State.profile.is_empty() else ""

func _campaign() -> Control:
	var page: VBoxContainer = app.page("Campaña individual","Una vida sigue del otro lado")
	var intro := Kit.row(23)
	var entrance := _art("station",345)
	entrance.size_flags_stretch_ratio = 1.6
	intro.add_child(entrance)
	var text := Kit.column(10)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(Kit.label("La primera voz que oyes sale de un andén vacío. Es la tuya.",42,Kit.INK,true))
	text.add_child(Kit.label("Explora Vigilia y la Deriva, reúne las señales que las conectan y llévalas a tu mazo.",26,Kit.PAPER))
	text.add_child(_origins())
	text.add_child(app.go("Reproducir prólogo","story"))
	var description := Kit.panel(text,490)
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.add_child(description)
	page.add_child(intro)
	var paths := Kit.row(15)
	for index: int in range(1,4):
		var saved := Store.read(index)
		var panel := Kit.column(9)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_child(Kit.marked("Expedición %02d" % index))
		if saved.is_empty():
			panel.add_child(Kit.label("Todavía no has cruzado",29,Kit.INK,true))
			panel.add_child(Kit.primary(Kit.button("Empezar",_new.bind(index))))
		else:
			panel.add_child(Kit.label("%s · %d" % [saved.name if saved.name != "" else "Viajero",int(saved.year)],29,Kit.INK,true))
			var tagline := "Día %d · %s" % [int(saved.day),solo.chapters[int(saved.chapter)].name]
			panel.add_child(Kit.label(tagline,23,Kit.PAPER))
			panel.add_child(Kit.primary(Kit.button("Ver desenlace" if saved.mode == "ending" else "Continuar",_resume.bind(index))))
			panel.add_child(Kit.button("Reiniciar",_confirm_reset.bind(index)))
		var tile := Kit.panel(panel)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		paths.add_child(tile)
	page.add_child(paths)
	return page

func _origins() -> Control:
	var origins: Array = []
	for index: int in range(2022,2027):
		origins.append("Pilar %d · %s" % [index,State.pillar(index).name])
	return Kit.select(origins,year-2022,func(index: int) -> void: year = 2022+index)

func _confirm_reset(index: int) -> void:
	app.confirm("¿Volver al inicio?","Se reemplazará el progreso de esta expedición.",_new.bind(index),"Reiniciar")

func _new(index: int) -> void:
	slot = index
	solo.begin(year,_alias())
	playing_lan = false
	deck_pos = 0
	_save_solo()
	app.open("expedition")

func _resume(index: int) -> void:
	solo.run = Store.read(index)
	if solo.run.is_empty():
		app.notice("Guardado inaccesible","No se encontró una expedición válida.")
		return
	slot = index
	playing_lan = false
	deck_pos = 0
	save_error = ""
	app.open("expedition")

func _lan() -> Control:
	var page: VBoxContainer = app.page("Multijugador en red local","Dos viajeros, un mismo umbral")
	var layout := Kit.row(22)
	var visual := _art("suspended",435)
	visual.size_flags_stretch_ratio = 1.2
	layout.add_child(visual)
	var controls := Kit.column(12)
	controls.add_child(Kit.label("Una partida compartida para dos",38,Kit.INK,true))
	controls.add_child(Kit.label("PC y Android en la misma red. Usen Pilares distintos, compartan pistas y alternen turnos. El anfitrión guarda la expedición.",25,Kit.PAPER))
	if not ExpeditionLAN.status.is_empty():
		controls.add_child(Kit.label(ExpeditionLAN.status,25,Kit.GOLD))
	if ExpeditionLAN.ready_to_play():
		controls.add_child(Kit.primary(Kit.button("Abrir expediente compartido",_go_lan)))
	if ExpeditionLAN.role.is_empty():
		controls.add_child(_origins())
		controls.add_child(Kit.primary(Kit.button("Crear sala",_host.bind(false))))
		if not Store.read(0).is_empty():
			controls.add_child(Kit.button("Reabrir partida guardada",_host.bind(true)))
		var input := Kit.field("IP del anfitrión",address,45)
		input.text_changed.connect(func(value: String) -> void: address = value)
		controls.add_child(input)
		controls.add_child(Kit.button("Unirme por IP",func() -> void: ExpeditionLAN.join(address,year)))
	else:
		controls.add_child(Kit.button("Cerrar conexión",ExpeditionLAN.leave))
	var panel := Kit.panel(controls,490)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(panel)
	page.add_child(layout)
	return page

func _host(resume: bool) -> void:
	if not resume and not Store.read(0).is_empty():
		app.confirm("¿Crear otra expedición?","Cuando entre el segundo viajero, se reemplazará el guardado cooperativo anterior.",func() -> void: ExpeditionLAN.host(year,_alias(),false),"Crear sala")
	else:
		ExpeditionLAN.host(year,_alias(),resume)

func _go_lan() -> void:
	if ExpeditionLAN.ready_to_play():
		playing_lan = true
		deck_pos = 0
		app.open("expedition")

func _lan_changed() -> void:
	if app.active == "lan" or (playing_lan and app.active in PLAY_ROUTES):
		if not busy or not ExpeditionLAN.ready_to_play():
			app.refresh()

func _save_solo() -> void:
	save_error = "" if Store.write(slot,solo.run) == OK else "El progreso sigue en memoria. No se pudo escribir el guardado."

func _act(action: String, value: Variant = null) -> void:
	if busy:
		return
	var game := _game()
	var who := ""
	var visual := ""
	if is_instance_valid(arena) and game.run.mode == "battle":
		if action == "play" or action == "resonate":
			who = "player"
			if action == "resonate":
				visual = "echo"
			else:
				var card: Dictionary = game.cards[game.run.battle.hand[int(value)]]
				if not card.has("hit"):
					visual = "guard"
				elif card.has("echo"):
					visual = "echo"
		elif action == "end_turn" and not game.run.battle.stagger and game.intent()[2] != "ward":
			who = "enemy"
	if playing_lan:
		if who.is_empty():
			ExpeditionLAN.dispatch(action,value)
			return
		busy = true
		ExpeditionLAN.dispatch(action,value)
	elif solo.apply(action,value):
		_save_solo()
		busy = not who.is_empty()
	else:
		return
	if busy:
		if is_instance_valid(arena):
			if not visual.is_empty():
				arena.set("effect",visual)
			arena.call("play",who)
		await app.get_tree().create_timer(0.94 if not State.settings.motion else 0.28).timeout
		busy = false
	if app.active in PLAY_ROUTES:
		app.refresh()

func _viewer() -> int:
	return ExpeditionLAN.local_player() if playing_lan else 0

func _frame(game: RefCounted, title: String) -> VBoxContainer:
	var state: Dictionary = game.run
	var page: VBoxContainer = app.page(game.chapter().name,title)
	var status := Kit.row(14)
	var header := Kit.marked("Día %03d / 300" % int(state.day),TINTS[int(state.chapter)])
	header.custom_minimum_size.x = 230
	status.add_child(header)
	status.add_child(Kit.label("Vida %d / %d" % [int(state.hp),Game.MAX_HP],25))
	status.add_child(Kit.label("Descansos %d" % int(state.supplies),25,Kit.PAPER))
	if playing_lan:
		status.add_child(Kit.label("LAN · %d / %d" % [int(state.year),int(state.partner)],25,Kit.GOLD))
	page.add_child(status)
	if not save_error.is_empty() and not playing_lan:
		page.add_child(Kit.label(save_error,23,Color("#ffc394")))
	if playing_lan and ExpeditionLAN.status != "Expedición cooperativa":
		page.add_child(Kit.label(ExpeditionLAN.status,23,Kit.GOLD))
	return page

func _tools(page: VBoxContainer, allow_deck: bool) -> void:
	var row := Kit.row(12)
	row.add_child(app.go("Rutas","exp_map"))
	row.add_child(app.go("Diario","exp_journal"))
	if allow_deck:
		row.add_child(app.go("Mazo","exp_deck"))
	page.add_child(row)

func _expedition(game: RefCounted) -> Control:
	var state: Dictionary = game.run
	match state.mode:
		"battle": return _battle(game)
		"chapter_end","ending","defeat": return _result(game)
	var entry: Dictionary = game.scene()
	var page := _frame(game,entry.title)
	var layout := Kit.row(22)
	var illustration := _scene_art(game,entry)
	illustration.size_flags_stretch_ratio = 1.05
	layout.add_child(illustration)
	var events := Kit.column(11)
	events.add_child(Kit.label(entry.body,31,Kit.INK,true))
	match entry.type:
		"trace","puzzle": _lenses(events,game,entry)
		"choice": _choices(events,game,entry)
		"battle":
			var foe: Dictionary = game.enemies[entry.enemy]
			events.add_child(Kit.marked(foe.name,Color("#f8a6a9")))
			events.add_child(Kit.primary(Kit.button("Iniciar combate",_act.bind("encounter",null),_viewer()!=0)))
	if not str(state.message).is_empty():
		events.add_child(Kit.label(str(state.message),26,Kit.GOLD))
	var pane := Kit.panel(events,465)
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(pane)
	page.add_child(layout)
	_tools(page,_viewer()==0)
	return page

func _lenses(events: VBoxContainer, game: RefCounted, entry: Dictionary) -> void:
	var state: Dictionary = game.run
	var lens := int(state.lens)
	var toggle := Kit.row(10)
	for index: int in range(2):
		var found := " · ✓" if index in state.inspected else ""
		var tab := Kit.button(["Vigilia","Deriva"][index]+found,_act.bind("lens",index))
		toggle.add_child(Kit.primary(tab) if lens == index else tab)
	events.add_child(toggle)
	events.add_child(Kit.label(entry.views[lens],27,Color("#f2ddba") if lens == 0 else Color("#ded1f7")))
	if lens not in state.inspected:
		events.add_child(Kit.button("Anotar pista",_act.bind("inspect",lens)))
	if state.inspected.size() == 2 and entry.type == "trace":
		events.add_child(Kit.primary(Kit.button("Seguir la señal",_act.bind("advance",null),_viewer()!=0)))
	if entry.type == "puzzle" and state.inspected.size() == 2:
		events.add_child(Kit.line())
		events.add_child(Kit.label(entry.question,28,Kit.INK,true))
		for i: int in entry.options.size():
			events.add_child(Kit.button(entry.options[i],_act.bind("answer",i),_viewer()!=0))

func _choices(events: VBoxContainer, game: RefCounted, entry: Dictionary) -> void:
	for i: int in entry.options.size():
		var locked: bool = entry.get("ending",false) and i==2 and not game.can_end_together()
		events.add_child(Kit.button(entry.options[i],_act.bind("choice",i),locked or _viewer()!=0))
		if locked:
			events.add_child(Kit.label("Para sostener el paso, alguien debe responder desde el otro lado.",22,Kit.PAPER))
	if _viewer() != 0:
		events.add_child(Kit.label("La persona anfitriona confirma la decisión.",23,Kit.PAPER))

func _battle(game: RefCounted) -> Control:
	var state: Dictionary = game.run
	var clash: Dictionary = state.battle
	var foe: Dictionary = game.enemies[clash.enemy]
	var intention: Array = game.intent()
	var page := _frame(game,foe.name)
	var composition := Kit.row(16)
	arena = Arena.new()
	arena.custom_minimum_size = Vector2(0,320 if Kit.touch() else 418)
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.size_flags_stretch_ratio = 2.6
	arena.set("backdrop",game.current_art())
	arena.call("select",game.active_year(),int(foe.sprite),State.visual(game.active_year()).get("effect","dash"))
	composition.add_child(arena)
	var tactical := Kit.column(8)
	tactical.add_child(Kit.marked("Turno %d · Pilar %d" % [int(clash.round)+1,game.active_year()]))
	tactical.add_child(Kit.label("%d / %d vida · %d guardia" % [int(clash.hp),int(clash.max_hp),int(clash.ward)],27))
	var health := ProgressBar.new()
	health.max_value = float(clash.max_hp)
	health.value = float(clash.hp)
	health.show_percentage = false
	health.custom_minimum_size.y = 9
	health.add_theme_stylebox_override("background",Kit.box(Color("#3c2a32"),Color("#624750"),0))
	health.add_theme_stylebox_override("fill",Kit.box(Color("#d5777f"),Color("#ffacac"),0))
	tactical.add_child(health)
	tactical.add_child(Kit.label("%d energía · %d guardia propia" % [int(clash.energy),int(clash.block)],24,Kit.PAPER))
	tactical.add_child(Kit.marked("Próximo movimiento",Color("#ffa3a8")))
	var detail: String = ["Daño","Daño y drena energía al herirte","Guardia"][["strike","drain","ward"].find(intention[2])]
	tactical.add_child(Kit.label("%s · %d
%s" % [intention[0],int(intention[1]),detail] if not clash.stagger else "Movimiento interrumpido",27,Kit.INK,true))
	if int(clash.mark) > 0:
		tactical.add_child(Kit.label("Marca · +%d al próximo impacto" % int(clash.mark),22,Kit.GOLD))
	tactical.add_child(Kit.label(str(clash.log.back()),23,Kit.PAPER))
	var forecast := Kit.panel(tactical,450)
	forecast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composition.add_child(forecast)
	page.add_child(composition)
	var available: bool = _viewer() == game.actor()
	var actions := Kit.row(10)
	actions.add_child(Kit.button("Resonancia %d/5" % int(clash.charge),_act.bind("resonate",null),not available or int(clash.charge)<5))
	actions.add_child(Kit.primary(Kit.button("Terminar turno" if available else "Turno de tu compañero",_act.bind("end_turn",null),not available)))
	page.add_child(actions)
	var hand := GridContainer.new()
	hand.columns = 4 if not Kit.touch() else 3
	hand.add_theme_constant_override("h_separation",10)
	hand.add_theme_constant_override("v_separation",10)
	for index: int in clash.hand.size():
		var card: Dictionary = game.cards[clash.hand[index]]
		var button := Kit.button("%s · %d E\n%s" % [card.name,int(card.cost),Game.card_effect(card)],_act.bind("play",index),not available or int(card.cost)>int(clash.energy),100)
		button.tooltip_text = "%s\n%s" % [str(card.lore),Game.card_effect(card)]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if not button.disabled:
			var tone := _card_tone(card)
			var surface := Kit.box(tone.darkened(0.76),tone,15)
			surface.border_width_left = 4
			button.add_theme_stylebox_override("normal",surface)
		hand.add_child(button)
	page.add_child(hand)
	page.add_child(Kit.button("Consultar mano e historial",_combat_reference.bind(game)))
	return page

func _card_tone(card: Dictionary) -> Color:
	if card.has("year"):
		return State.color_of(int(card.year))
	if card.has("interrupt") or card.has("energy") or card.has("echo"):
		return Color("#b3a0e5")
	if card.has("guard") or card.has("heal"):
		return Color("#8fc9b2")
	return Color("#dfa794")

func _combat_reference(game: RefCounted) -> void:
	var lines: Array[String] = []
	var log: Array = game.run.battle.log.duplicate()
	log.reverse()
	for id: String in _unique(game.run.battle.hand):
		var card: Dictionary = game.cards[id]
		lines.append("%s · %d energía\n%s\n%s" % [card.name,int(card.cost),Game.card_effect(card),card.lore])
	lines.append("Últimos movimientos")
	for entry: String in log:
		lines.append(entry)
	app.notice_scroll("Mano e historial",lines)

func _result(game: RefCounted) -> Control:
	var state: Dictionary = game.run
	var title := "Recuperar el aliento"
	if state.mode == "chapter_end":
		title = "La siguiente señal"
	elif state.mode == "ending":
		title = Game.ENDINGS[int(state.ending)]
	var page := _frame(game,title)
	var panorama := _art(game.current_art(),355)
	page.add_child(panorama)
	var text: String = str(state.message)
	if state.mode == "chapter_end":
		text += "\n\nEl capítulo terminó. Tu diario y las cartas que hallaste viajarán contigo."
	elif state.mode == "ending":
		if int(state.choices.get("carriage",-1)) == 0:
			text += "\n\nEn el andén queda una luz encendida. La persona del vagón la deja así para que sepas dónde encontrarla."
		else:
			text += "\n\nQuien lea la señal del vagón encontrará otra al otro lado, dibujada por una mano que nunca viste."
		if int(state.choices.get("beacon",-1)) == 0:
			text += " Al amanecer, las ventanas del refugio responden una por una."
		else:
			text += " En el canal abierto alguien respira, espera y finalmente dice tu nombre."
	page.add_child(Kit.panel(Kit.label(text,31,Kit.INK,true)))
	if state.mode == "chapter_end":
		page.add_child(Kit.primary(Kit.button("Abrir el capítulo siguiente",_act.bind("next_chapter",null),_viewer()!=0)))
	elif state.mode == "defeat":
		page.add_child(Kit.primary(Kit.button("Volver al encuentro",_act.bind("retry",null),_viewer()!=0)))
	else:
		page.add_child(Kit.primary(Kit.button("Regresar al inicio",app.home)))
	_tools(page,false)
	return page

func _deck(game: RefCounted) -> Control:
	var state: Dictionary = game.run
	var page := _frame(game,"Mazo de expedición")
	var body := Kit.row(22)
	var selected := Kit.column(8)
	selected.add_child(Kit.marked("%d cartas equipadas" % state.deck.size()))
	var names: Array = []
	for id: String in state.deck:
		names.append(str(game.cards[id].name))
	selected.add_child(Kit.select(names,deck_pos,func(index: int) -> void: deck_pos=index; app.refresh()))
	var slot_card: Dictionary = game.cards[state.deck[deck_pos]]
	selected.add_child(Kit.label(slot_card.name,41,Kit.INK,true))
	selected.add_child(Kit.label(Game.card_effect(slot_card),26,Kit.GOLD))
	selected.add_child(Kit.label(slot_card.lore,25,Kit.PAPER))
	selected.add_child(Kit.label("Elige un espacio y reemplaza la carta con un hallazgo. El mazo conserva al menos cuatro cartas de impacto.",23,Kit.PAPER))
	var left := Kit.panel(selected,420)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	var library := Kit.column(9)
	library.add_child(Kit.marked("Cartas encontradas · %d" % _unique(state.unlocked).size()))
	for id: String in _unique(state.unlocked):
		var card: Dictionary = game.cards[id]
		var count: int = state.unlocked.count(id)-state.deck.count(id)
		var choice := Kit.button("%s · %d E\n%s" % [card.name,int(card.cost),Game.card_effect(card)],_act.bind("deck",[deck_pos,id]),count==0 or state.mode!="scene" or not _can_swap(game,id),76)
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		library.add_child(choice)
	var right := Kit.panel(library,420)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	page.add_child(body)
	return page

func _can_swap(game: RefCounted, id: String) -> bool:
	var equipped: Array = game.run.deck.duplicate()
	equipped[deck_pos] = id
	return equipped.filter(func(card: String) -> bool: return game.cards[card].has("hit")).size() >= 4

func _unique(list: Array) -> Array[String]:
	var results: Array[String] = []
	for item: String in list:
		if item not in results:
			results.append(item)
	return results

func _journal(game: RefCounted) -> Control:
	var page := _frame(game,"Diario de señales")
	var entries: Array = game.run.journal.duplicate()
	entries.reverse()
	if entries.is_empty():
		page.add_child(Kit.panel(Kit.label("Anota una pista de Vigilia o de la Deriva para conservarla aquí.",28,Kit.PAPER)))
	for entry: Dictionary in entries:
		var note := Kit.column(6)
		note.add_child(Kit.marked("Día %03d" % int(entry.day)))
		note.add_child(Kit.label(entry.title,33,Kit.INK,true))
		note.add_child(Kit.label(entry.body,26,Kit.PAPER))
		page.add_child(Kit.panel(note))
	return page

func _map(game: RefCounted) -> Control:
	var page := _frame(game,"Rutas de la expedición")
	var timeline := Kit.row(14)
	for i: int in game.chapters.size():
		var chapter: Dictionary = game.chapters[i]
		var column := Kit.column(8)
		column.add_child(Kit.marked("Días %d–%d" % [i*100+1,int(chapter.final_day)],TINTS[i]))
		column.add_child(Kit.label(chapter.name,31,Kit.INK,true))
		var visited: int = chapter.scenes.filter(func(entry: Dictionary) -> bool: return entry.id in game.run.done).size()
		column.add_child(Kit.label("%d / %d pasos principales" % [visited,chapter.scenes.size()],23,Kit.PAPER))
		var tile := Kit.panel(column)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		timeline.add_child(tile)
	page.add_child(timeline)
	var available: Array = game.side_available()
	var paths := Kit.column(7)
	paths.add_child(Kit.marked("Desvíos abiertos"))
	if available.is_empty():
		paths.add_child(Kit.label("Todavía no hay un desvío disponible en este tramo.",25,Kit.PAPER))
	for entry: Dictionary in available:
		paths.add_child(Kit.button("%s · %d días" % [entry.title,int(entry.cost)],_side.bind(entry.id),_viewer()!=0))
	paths.add_child(Kit.button("Descansar · 3 días  /  +18 vida",_act.bind("camp",null),_viewer()!=0 or game.run.mode!="scene" or int(game.run.hp)==Game.MAX_HP or int(game.run.supplies)==0))
	page.add_child(Kit.panel(paths))
	return page

func _side(id: String) -> void:
	_act("side",id)
	app.back()

func _scene_art(game: RefCounted, entry: Dictionary) -> Control:
	var layer := Control.new()
	layer.custom_minimum_size.y = 445 if Kit.touch() else 540
	layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layer.clip_contents = true
	var is_observation: bool = entry.type in ["trace","puzzle"]
	var other_side: bool = is_observation and int(game.run.lens) == 1
	var alternate := {"crossing":"rift","platform":"suspended","horizon":"paths","elevator":"rift","room":"threshold","door":"zero"}
	var id: String = alternate.get(entry.id,game.current_art()) if other_side else game.current_art()
	var picture := _art(id,0)
	layer.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if other_side and not alternate.has(entry.id):
		picture.modulate = Color("#c6badc")
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("#110f1900"),Color("#110f19ee")])
	shade.fill_from = Vector2(0,0.45)
	shade.fill_to = Vector2(0,1)
	var veil := TextureRect.new()
	veil.texture = shade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_observation:
		var caption := Kit.marked("Deriva" if other_side else "Vigilia",Color("#d2baed") if other_side else Kit.GOLD)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(caption)
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_left = 25
		caption.offset_top = -59
	return layer

func _art(id: String, height: float) -> Control:
	var picture := Kit.graphic(Game.ART+id+".webp")
	picture.custom_minimum_size = Vector2(0,height)
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.clip_contents = true
	return picture
