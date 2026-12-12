extends Control

const Kit = preload("res://scripts/ui/kit.gd")
const Atmosphere = preload("res://scripts/ui/atmosphere.gd")
const Opening = preload("res://scripts/ui/opening.gd")
const Avatar = preload("res://scripts/ui/avatar.gd")
const Portal = preload("res://scripts/ui/portal.gd")
const Identity = preload("res://scripts/ui/identity.gd")
const Archive = preload("res://scripts/ui/archive.gd")
const Lab = preload("res://scripts/ui/lab.gd")
const Settings = preload("res://scripts/ui/settings.gd")
const Campaign = preload("res://scripts/campaign/campaign_ui.gd")
const QUOTE := "No todos los que buscan despertar desean volver a la realidad"
const BACKGROUNDS := {
	"lobby":"lobby", "campaign":"paths", "slots":"room", "story":"earth", "origin":"pillars",
	"editor":"room", "pillars":"void", "archive":"lives", "decks":"eyes", "lan":"meeting",
	"lan_create":"void", "lan_search":"paths", "lan_direct":"earth", "lan_wait":"meeting",
	"precover":"paths", "settings":"room", "credits":"zero", "lab":"rift", "map":"paths",
	"journal":"room", "collectibles":"lives", "companions":"meeting", "combat":"battle",
	"dialogue":"zero", "victory":"pillars", "defeat":"fall", "outcome":"paths",
	"expedition":"void", "exp_deck":"lives", "exp_journal":"room", "exp_map":"paths",
	"pause":"lobby", "synergy":"lives", "benefit":"rift", "natural":"eyes", "help":"void"
}

var stage: Control
var ambience: Control
var content: Control
var opening: Control
var modal: ConfirmationDialog
var history: Array[String] = []
var remembered_focus: Dictionary = {}
var active: String = "lobby"
var transitioning: bool = false
var portal: RefCounted
var identity: RefCounted
var archive: RefCounted
var lab: RefCounted
var settings: RefCounted
var campaign: RefCounted
var current_tween: Tween
var audio: AudioStreamPlayer
var quitting: bool = false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	if OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	theme = Kit.theme()
	portal = Portal.new(self)
	identity = Identity.new(self)
	archive = Archive.new(self)
	lab = Lab.new(self)
	settings = Settings.new(self)
	campaign = Campaign.new(self)
	settings.call("_apply_window", int(State.settings.window), int(State.settings.resolution))
	resized.connect(_apply_safe_margins)
	stage = Control.new()
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_render()
	_play_ambience()
	if not State.settings.skip and not "--test-ui" in OS.get_cmdline_user_args():
		play_opening()

func _play_ambience() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var player := AudioStreamPlayer.new()
	var path: String = "res://assets/backgrounds/ambience.wav"
	if ResourceLoader.exists(path):
		var music := load(path) as AudioStreamWAV
		music.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music.loop_begin = 0
		music.loop_end = int(music.get_length() * music.mix_rate)
		player.stream = music
		player.bus = "Música"
		player.volume_db = -12.0
		audio = player
		add_child(player)
		player.play()

func _exit_tree() -> void:
	if is_instance_valid(audio):
		audio.stop()
		audio.stream = null

func play_opening() -> void:
	if is_instance_valid(opening):
		return
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	opening = Opening.new()
	add_child(opening)
	opening.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening.complete.connect(func() -> void:
		opening.hide()
		opening = null
		stage.process_mode = Node.PROCESS_MODE_INHERIT
		_fade_content()
		_restore_focus.call_deferred()
	)

func open(route: String) -> void:
	if route == active or transitioning or is_instance_valid(opening):
		return
	_record_focus()
	history.append(active)
	active = route
	_render()
	_fade_content()

func home() -> void:
	_record_focus()
	history.clear()
	active = "lobby"
	_render()

func refresh() -> void:
	_record_focus()
	_render()

func enter_feature(feature: String, route: String) -> void:
	if State.allowed(feature):
		open(route)
	else:
		notice("Función bloqueada", "Disponible en una fase futura. Versión de prueba " + State.VERSION + ".")

func back() -> void:
	if is_instance_valid(modal) and modal.visible:
		modal.hide()
		return
	if is_instance_valid(opening):
		opening.call("finish")
		return
	if active == "editor" and identity.call("has_changes"):
		confirm("¿Descartar los cambios?", "Tu identidad guardada se conservará.", func() -> void: identity.call("discard"); _go_back(), "Descartar")
		return
	_go_back()

func _go_back() -> void:
	if history.is_empty():
		confirm("¿Deseas regresar a la realidad?", "Los ajustes y la identidad guardada estarán aquí cuando vuelvas.", _exit, "Despertar", "Permanecer")
	else:
		active = history.pop_back()
		_render()

func _exit() -> void:
	if quitting:
		return
	quitting = true
	State.save()
	if is_instance_valid(audio):
		audio.stop()
		audio.stream = null
		await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2 and OS.is_debug_build():
		open("lab")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(identity) and identity.call("has_changes"):
			confirm("¿Salir y descartar los cambios?", "La identidad guardada se conservará.", _exit, "Despertar", "Permanecer")
		else:
			_exit()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		State.save()
		if is_instance_valid(audio):
			audio.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if OS.has_feature("android"):
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
		_apply_safe_margins.call_deferred()
		if is_instance_valid(audio):
			audio.stream_paused = false

func _apply_safe_margins() -> void:
	if not is_instance_valid(content) or not OS.has_feature("android"):
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var physical: Vector2i = DisplayServer.screen_get_size()
	if safe.size.x == 0 or physical.x == 0 or physical.y == 0:
		return
	if (physical.x > physical.y) != (size.x > size.y):
		return
	var scale: Vector2 = size / Vector2(physical)
	content.add_theme_constant_override("margin_left",maxi(60,roundi(safe.position.x*scale.x)+20))
	content.add_theme_constant_override("margin_right",maxi(60,roundi((physical.x-safe.end.x)*scale.x)+20))
	content.add_theme_constant_override("margin_top",maxi(37,roundi(safe.position.y*scale.y)+14))
	content.add_theme_constant_override("margin_bottom",maxi(35,roundi((physical.y-safe.end.y)*scale.y)+14))

func notice_scroll(title: String, lines: Array[String]) -> void:
	notice(title,"")
	var transcript := Kit.column(14)
	for line: String in lines:
		transcript.add_child(Kit.label(line,24))
	var scroll := Kit.scroll(transcript)
	scroll.custom_minimum_size = Vector2(minf(1130.0,size.x - 160.0),minf(410.0,size.y * 0.43))
	modal.add_child(scroll)
	modal.reset_size()

func notice(title: String, text: String) -> void:
	confirm(title, text, Callable(), "Entendido", "", true)

func confirm(title: String, text: String, action: Callable, yes: String = "Confirmar", no: String = "Cancelar", one: bool = false) -> void:
	if is_instance_valid(modal):
		var previous := modal
		previous.hide()
		previous.queue_free()
	var dialog := ConfirmationDialog.new()
	dialog.title = title
	dialog.theme = Kit.theme()
	dialog.dialog_text = text
	dialog.ok_button_text = yes
	dialog.cancel_button_text = no
	dialog.get_cancel_button().visible = not one
	dialog.min_size = Vector2i(800,250) if Kit.touch() else Vector2i(600,200)
	for action_button: Button in [dialog.get_ok_button(), dialog.get_cancel_button()]:
		action_button.custom_minimum_size.y = Kit.target()
	dialog.transient = true
	dialog.exclusive = true
	dialog.confirmed.connect(func() -> void:
		if action.is_valid():
			action.call()
	)
	var previous_focus: Control = get_viewport().gui_get_focus_owner()
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible and is_instance_valid(previous_focus) and previous_focus.is_inside_tree():
			previous_focus.grab_focus()
	)
	add_child(dialog)
	modal = dialog
	dialog.popup_centered()

func _render() -> void:
	if is_instance_valid(current_tween):
		current_tween.kill()
	transitioning = false
	for child: Node in stage.get_children():
		stage.remove_child(child)
		child.queue_free()
	theme = Kit.theme()
	ambience = Atmosphere.new()
	ambience.set("sky", BACKGROUNDS.get(active, "void"))
	ambience.set("tint", State.color_of(int(State.profile.get("origin",2024))) if active == "lobby" else Kit.GOLD)
	stage.add_child(ambience)
	ambience.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content = MarginContainer.new()
	content.name = "Contenido"
	content.add_theme_constant_override("margin_left", 44 if Kit.touch() else 64)
	content.add_theme_constant_override("margin_right", 44 if Kit.touch() else 64)
	content.add_theme_constant_override("margin_top", 27 if Kit.touch() else 38)
	content.add_theme_constant_override("margin_bottom", 25 if Kit.touch() else 38)
	stage.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_safe_margins()
	var base: Control
	if active in ["campaign","lan","expedition","exp_deck","exp_journal","exp_map"]:
		base = campaign.call("build",active)
	elif active in ["lobby","slots","story","lan_create","lan_search","lan_direct","lan_wait","credits","precover"]:
		base = portal.call("build", active)
	elif active in ["origin","editor","pillars"]:
		base = identity.call("build", active)
	elif active in ["archive","decks"]:
		base = archive.call("build", active)
	elif active == "settings":
		base = settings.call("build")
	else:
		base = lab.call("build", active)
	base.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(Kit.scroll(base))
	_restore_focus.call_deferred()

func _fade_content() -> void:
	if State.settings.motion or Kit.touch():
		return
	transitioning = true
	content.modulate.a = 0.80
	current_tween = create_tween()
	current_tween.tween_property(content,"modulate:a",1.0,0.23)
	current_tween.finished.connect(func() -> void: transitioning = false)

func _record_focus() -> void:
	var node: Control = get_viewport().gui_get_focus_owner()
	if node is Button and is_instance_valid(content) and content.is_ancestor_of(node):
		remembered_focus[active] = node.text

func _restore_focus() -> void:
	if Kit.touch() or not is_instance_valid(content) or not content.is_inside_tree():
		return
	if remembered_focus.has(active) and _focus_text(content,str(remembered_focus[active])):
		return
	_focus_first(content)

func _focus_text(root: Node, text: String) -> bool:
	if root is Button and not root.disabled and root.text == text and root.is_visible_in_tree():
		root.grab_focus()
		return true
	for node: Node in root.get_children():
		if _focus_text(node,text):
			return true
	return false

func _focus_first(root: Node) -> bool:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return false
	if root is BaseButton and not root.disabled and root.is_visible_in_tree():
		root.grab_focus()
		return true
	for branch: Node in root.get_children():
		if _focus_first(branch):
			return true
	return false

func page(section: String, title: String, note: String = "") -> VBoxContainer:
	var screen := Kit.column(12 if Kit.touch() else 19)
	var mast := Kit.row(20)
	var back_button := Kit.button("‹  Regresar",back,false,52)
	back_button.custom_minimum_size.x = 245 if Kit.touch() else 182
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mast.add_child(back_button)
	var heading := Kit.column(2)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not section.is_empty():
		heading.add_child(Kit.marked(section))
	heading.add_child(Kit.label(title,52 if Kit.touch() else 62,Kit.INK,true))
	mast.add_child(heading)
	if not Kit.touch():
		var brand := Kit.marked("A LA DERIVA   /   [Origen]")
		brand.size_flags_horizontal = Control.SIZE_SHRINK_END
		brand.autowrap_mode = TextServer.AUTOWRAP_OFF
		brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mast.add_child(brand)
	screen.add_child(mast)
	screen.add_child(Kit.line())
	if not note.is_empty():
		screen.add_child(Kit.label(note,23,Kit.PAPER))
	return screen

func go(label: String, route: String, height: int = 56) -> Button:
	return Kit.button(label, func() -> void: open(route), false, height)

func portrait(look: Dictionary, astral: bool = false) -> Control:
	var node := Avatar.new()
	node.set("look", look)
	node.set("astral", astral)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.custom_minimum_size = Vector2(120, 210) if Kit.touch() else Vector2(170, 240)
	node.clip_contents = true
	return node

func pillar_art(year: int, full: bool = false) -> TextureRect:
	var path := "res://assets/characters/combat/pillar_%d_0.webp" % year if full else "res://assets/characters/pillars/%d.webp" % year
	var node := Kit.graphic(path,false)
	node.custom_minimum_size = Vector2(112,205)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node
