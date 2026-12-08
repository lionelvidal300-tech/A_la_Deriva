extends RefCounted

const Kit = preload("res://scripts/ui/kit.gd")
const Orbit = preload("res://scripts/ui/orbit.gd")
const CATEGORIES := ["Todas","Origen","Ataque básico","Ataque especial","Apoyo","Habilidad","Primordial","Alternative","N/Card","Habilidad natural"]
var app
var origin: int = 0
var category: int = 0
var query: String = ""
var rank: String = ""
var cost: String = ""
var picked: Dictionary = {}
var catalog: GridContainer
var inspection: VBoxContainer
var catalog_count: Label
var draft_year: int = 2024
var draft: Array = []
var draft_pos: int = -1
var draft_card: Dictionary = {}
var draft_loaded: bool = false
var filter_open: bool = false

func _init(owner: Control) -> void:
	app = owner

func build(route: String) -> Control:
	return deck() if route == "decks" else archive()

func card_widget(card: Dictionary, action: Callable) -> Control:
	var year: int = int(card.get("year",2024))
	var tone: Color = State.color_of(year)
	var shell := Button.new()
	var dossier: bool = card.category in ["N/Card","Habilidad natural"]
	var alternative: bool = card.get("type") == "B"
	shell.custom_minimum_size = Vector2(264 if Kit.touch() else 230,247 if dossier else 333)
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.tooltip_text = str(card.name)
	shell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var frame := Kit.box(Color("#101019") if dossier else Color("#15131e"),tone.darkened(0.30 if alternative else 0.48))
	if alternative:
		frame.border_width_left = 4
		frame.border_width_right = 4
	elif dossier:
		frame.border_width_bottom = 3
	shell.add_theme_stylebox_override("normal",frame)
	shell.add_theme_stylebox_override("hover",Kit.box(Color("#262032"),tone))
	shell.add_theme_stylebox_override("focus",Kit.box(Color.TRANSPARENT,Kit.INK))
	shell.add_theme_stylebox_override("pressed",Kit.box(Color("#322938"),tone))
	shell.pressed.connect(action)
	var stack := Kit.column(9)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 14
	stack.offset_right = -14
	stack.offset_top = 12
	stack.offset_bottom = -12
	var cap := Kit.label("%s   ·   %s" % [str(year) if card.has("year") else "Habilidad", str(card.get("type","") if card.get("type") != null else card.category)],18,tone)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(cap)
	if dossier:
		var orbs := Orbit.new()
		orbs.tones = [tone]
		orbs.custom_minimum_size.y = 70
		orbs.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stack.add_child(orbs)
		var fiche := Kit.label("HABILIDAD AUTOMÁTICA" if card.category == "N/Card" else "CATÁLOGO DE HABILIDADES",14,Kit.PAPER)
		fiche.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(fiche)
	else:
		var art: Array = ["earth","void","lives","room","lobby","fall","rift","paths","guide","eyes"]
		var index: int = posmod(year * 3 + int(card.get("number") if card.get("number") != null else (9 if alternative else 8)), art.size())
		var illustration := Kit.graphic("res://assets/backgrounds/%s.webp" % art[index])
		illustration.custom_minimum_size.y = 145
		illustration.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stack.add_child(illustration)
	var title := Kit.label(str(card.name),23,Kit.INK,true)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(title)
	var foot := Kit.label("Datos pendientes" if not card.get("documented",false) else str(card.get("rank","")),17,Kit.PAPER)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(foot)
	return shell

func _available() -> Array:
	var cards: Array = State.cards.duplicate()
	for entry: Dictionary in State.abilities:
		var natural: Dictionary = entry.duplicate()
		natural.category = "Habilidad natural"
		natural.documented = true
		cards.append(natural)
	return cards

func _matches(card: Dictionary) -> bool:
	if origin != 0 and int(card.get("year",0)) != origin:
		return false
	if category > 0:
		var kind: String = CATEGORIES[category]
		if kind == "Alternative":
			if card.get("type") != "B":
				return false
		elif card.category != kind:
			return false
	if not query.is_empty() and not str(card.name).to_lower().contains(query.to_lower()):
		return false
	if not rank.is_empty() and not str(card.get("rank","")).to_lower().contains(rank.to_lower()):
		return false
	if not cost.is_empty() and (card.get("cost") == null or not cost.is_valid_int() or int(card.cost) != int(cost)):
		return false
	return true

func archive() -> Control:
	var root: VBoxContainer = app.page("Colección","Archivo de cartas","Consulta orígenes, primordiales, N/Card y habilidades naturales.")
	var layout := Kit.row(19)
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(layout)
	var tools := Kit.column(12)
	tools.custom_minimum_size.x = 264
	tools.add_child(Kit.marked("Origen"))
	tools.add_child(Kit.select(["Todos","2022","2023","2024","2025","2026"],0 if origin == 0 else origin-2021,func(index: int) -> void:
		origin = 0 if index == 0 else 2021+index
		_filter()
	))
	tools.add_child(Kit.marked("Categoría"))
	tools.add_child(Kit.select(CATEGORIES,category,func(index: int) -> void: category = index; _filter()))
	for field: Array in [["Buscar por nombre",query],["Rango",rank],["Coste de energía",cost]]:
		var node := Kit.field(field[0],field[1],40)
		var key: String = field[0]
		node.text_changed.connect(func(text: String) -> void:
			match key:
				"Rango": rank = text.strip_edges()
				"Coste de energía": cost = text.strip_edges()
				_: query = text.strip_edges()
			_filter()
		)
		tools.add_child(node)
	var filter_panel := Kit.panel(Kit.scroll(tools),375 if Kit.touch() else 325)
	filter_panel.visible = not Kit.touch() or filter_open
	layout.add_child(filter_panel)
	var center := Kit.column(11)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(center)
	var bar := Kit.row(14)
	catalog_count = Kit.marked("")
	bar.add_child(catalog_count)
	if Kit.touch():
		var filter_button := Kit.button("Cerrar filtros" if filter_open else "Filtros",func() -> void:
			filter_open = not filter_open
			filter_panel.visible = filter_open
			filter_button_name.call_deferred(bar)
		)
		filter_button.custom_minimum_size.x = 255
		filter_button.size_flags_horizontal = Control.SIZE_SHRINK_END
		filter_button.name = "Filtros"
		bar.add_child(filter_button)
	center.add_child(bar)
	catalog = GridContainer.new()
	catalog.columns = 4 if Kit.touch() else 3
	catalog.add_theme_constant_override("h_separation", 11)
	catalog.add_theme_constant_override("v_separation", 13)
	center.add_child(Kit.scroll(catalog))
	inspection = Kit.column(13)
	var inspector := Kit.scroll(inspection)
	inspector.custom_minimum_size.x = 470
	inspector.size_flags_horizontal = Control.SIZE_FILL
	var detail_panel := Kit.panel(inspector)
	layout.add_child(detail_panel)
	detail_panel.visible = not Kit.touch()
	root.add_child(Kit.primary(app.go("Borradores de mazos  →","decks")))
	_filter()
	return root

func _filter() -> void:
	for child: Node in catalog.get_children():
		catalog.remove_child(child)
		child.queue_free()
	var matches: Array = _available().filter(_matches)
	for card: Dictionary in matches:
		catalog.add_child(card_widget(card,func() -> void: _select_card(card)))
	catalog_count.text = "%d  REGISTROS" % matches.size()
	if matches.is_empty():
		catalog.add_child(Kit.label("Sin coincidencias.",24,Kit.PAPER))
		picked = {}
	elif picked.is_empty() or not matches.has(picked):
		picked = matches[0]
	_inspect()

func filter_button_name(parent: Control) -> void:
	var button := parent.get_node_or_null("Filtros") as Button
	if button:
		button.text = "Cerrar filtros" if filter_open else "Filtros"

func _select_card(card: Dictionary) -> void:
	picked = card
	_inspect()
	if not Kit.touch():
		return
	var lines: Array[String] = [str(card.category)]
	if card.has("year"):
		lines.append("Pilar " + str(int(card.year)))
	if card.get("documented",false):
		lines.append(str(card.get("text","")))
		lines.append(str(card.get("status","")))
	else:
		lines.append("Rango · Por definir")
		lines.append("Coste · Por definir")
		lines.append("Datos oficiales pendientes.")
	app.notice_scroll(str(card.name),lines)

func _inspect() -> void:
	for child: Node in inspection.get_children():
		inspection.remove_child(child)
		child.queue_free()
	if picked.is_empty():
		inspection.add_child(Kit.label("Selecciona un registro",31,Kit.INK,true))
		return
	inspection.add_child(Kit.marked(str(picked.category)))
	inspection.add_child(Kit.label(str(picked.name),38,Kit.INK,true))
	if picked.has("year"):
		inspection.add_child(Kit.label("Pilar "+str(int(picked.year)),26,State.color_of(int(picked.year))))
		if picked.category not in ["N/Card","Habilidad natural"]:
			for pair: Array in [["Rango","rank"],["Coste","cost"],["Tipo","type"]]:
				var value: Variant = picked.get(pair[1])
				inspection.add_child(Kit.label(str(pair[0]) + "  /  " + ("Por definir" if value == null else str(value)),23,Kit.PAPER))
	if picked.get("documented", false):
		inspection.add_child(Kit.label(str(picked.get("text","")),25))
		inspection.add_child(Kit.label(str(picked.get("status","")),21,Kit.PAPER))
	else:
		inspection.add_child(Kit.label("Espacio del catálogo. El nombre y los detalles oficiales están pendientes de incorporar.",23,Kit.PAPER))
		inspection.add_child(Kit.label("Animación  /  Recurso pendiente",21,Kit.PAPER))

func _set_year(index: int) -> void:
	draft_year = 2022+index
	draft_loaded = true
	draft = State.decks.get(str(draft_year),[]).duplicate()
	draft_pos = -1
	draft_card = {}
	app.refresh()

func _add_draft(id: String) -> void:
	if draft.has(id):
		app.notice("Carta en el borrador","Este espacio ya está representado.")
		return
	draft.append(id)
	draft_pos = draft.size()-1
	app.refresh()

func _move(offset: int) -> void:
	var target: int = draft_pos+offset
	if draft_pos < 0 or target < 0 or target >= draft.size():
		return
	var id: Variant = draft.pop_at(draft_pos)
	draft.insert(target,id)
	draft_pos = target
	app.refresh()

func _save_draft() -> void:
	var key: String = str(draft_year)
	var old: Array = State.decks.get(key,[])
	State.decks[key]=draft.duplicate()
	if State.save() != OK:
		State.decks[key] = old
		app.notice("Error al guardar","Intenta guardar de nuevo.")
		return
	app.notice("Borrador guardado","El borrador local se conservará al volver a abrir el juego.")

func deck() -> Control:
	if not draft_loaded:
		draft = State.decks.get(str(draft_year),[]).duplicate()
		draft_loaded = true
	var root: VBoxContainer = app.page("Colección / Prueba local","Constructor de mazos","Los espacios se pueden ordenar y guardar. Las reglas de combate siguen pendientes.")
	var spread := Kit.row(20)
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(spread)
	var library := Kit.column(10)
	library.custom_minimum_size.x = 475
	library.add_child(Kit.select(["2022","2023","2024","2025","2026"],draft_year-2022,_set_year))
	var current: Dictionary = {}
	for card: Dictionary in State.cards:
		if int(card.year) == draft_year:
			current[card.id] = card
			if card.category == "N/Card":
				continue
			library.add_child(Kit.button(str(card.name),func() -> void: draft_card = card; app.refresh(),false,46))
	library.add_child(Kit.marked("N/Card · Ficha independiente"))
	spread.add_child(Kit.panel(Kit.scroll(library)))
	var draft_list := Kit.column(12)
	draft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draft_list.add_child(Kit.marked("Borrador   /   %d espacios" % draft.size()))
	for i: int in draft.size():
		var index := i
		var data: Dictionary = current.get(draft[index],{})
		var title: String = str(data.get("name","Por definir"))
		draft_list.add_child(Kit.button(("◆  " if draft_pos == index else "") + title,func() -> void: draft_pos = index; app.refresh(),false,46))
	if draft.is_empty():
		draft_list.add_child(Kit.label("Aún está vacío.",24,Kit.PAPER))
	var listing := Kit.panel(Kit.scroll(draft_list))
	listing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.add_child(listing)
	var actions := Kit.column(12)
	actions.custom_minimum_size.x = 449
	actions.add_child(Kit.label(str(draft_card.get("name","Inspección")),33,Kit.INK,true))
	if not draft_card.is_empty():
		actions.add_child(Kit.label("Coste y rango  /  Por definir",23,Kit.PAPER))
		actions.add_child(Kit.button("Añadir al borrador",func() -> void: _add_draft(draft_card.id)))
	var tally: Dictionary = {}
	for id: String in draft:
		var group: String = current.get(id,{}).get("category","Pendiente")
		tally[group]=int(tally.get(group,0))+1
	for key: String in tally:
		actions.add_child(Kit.label("%s   /   %d" % [key,tally[key]],21,Kit.PAPER))
	actions.add_child(Kit.label("Distribución de costes  /  Por definir",21,Kit.PAPER))
	actions.add_child(Kit.button("Subir  ↑",func() -> void: _move(-1),draft_pos <= 0))
	actions.add_child(Kit.button("Bajar  ↓",func() -> void: _move(1),draft_pos < 0 or draft_pos >= draft.size()-1))
	actions.add_child(Kit.button("Retirar",func() -> void:
		draft.remove_at(draft_pos)
		draft_pos = mini(draft_pos,draft.size()-1)
		draft_card = {}
		app.refresh()
	,draft_pos < 0))
	actions.add_child(Kit.button("Restablecer borrador",func() -> void:
		draft = []
		draft_pos = -1
		draft_card = {}
		_save_draft()
		app.refresh()
	))
	actions.add_child(Kit.button("Guardar borrador",_save_draft))
	spread.add_child(Kit.panel(Kit.scroll(actions)))
	return root
