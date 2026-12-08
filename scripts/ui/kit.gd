extends RefCounted

const INK := Color("#eee7da")
const PAPER := Color("#a6a7af")
const GOLD := Color("#c7a66b")
const DARK := Color("#101116")
const HEADING: Font = preload("res://assets/fonts/Titulo.ttf")
const BODY: Font = preload("res://assets/fonts/Texto.ttf")

static func box(color: Color, rim: Color, padding: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = rim
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

static func theme() -> Theme:
	var result := Theme.new()
	result.default_font = BODY
	result.default_font_size = 24
	var base := Color(0.073, 0.076, 0.104, State.settings.panels)
	result.set_stylebox("normal", "Button", box(base, Color("#393542"), 11))
	result.set_stylebox("hover", "Button", box(Color("#25212c"), GOLD.darkened(0.18), 11))
	result.set_stylebox("pressed", "Button", box(Color("#36303b"), GOLD, 11))
	result.set_stylebox("focus", "Button", box(Color.TRANSPARENT, GOLD, 11))
	result.set_stylebox("disabled", "Button", box(Color("#17171e"), Color("#2d2d36"), 11))
	result.set_stylebox("normal", "LineEdit", box(Color("#12121b"), Color("#4c4353"), 12))
	result.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, GOLD, 12))
	result.set_stylebox("panel", "PopupMenu", box(Color("#17151e"), GOLD.darkened(0.3), 12))
	result.set_stylebox("hover", "PopupMenu", box(Color("#37303c"), GOLD, 7))
	result.set_stylebox("panel", "PanelContainer", box(Color(0.067, 0.063, 0.09, State.settings.panels), Color("#3b3544"), 20))
	result.set_stylebox("panel", "AcceptDialog", box(Color("#16141e"), GOLD.darkened(0.20), 20))
	for cls: String in ["Label", "Button", "LineEdit", "OptionButton", "PopupMenu"]:
		result.set_color("font_color", cls, INK)
	result.set_color("font_disabled_color", "Button", Color("#9595a0"))
	result.set_color("font_hover_color", "Button", Color("#f4dab0"))
	result.set_color("font_pressed_color", "Button", Color("#f4dab0"))
	result.set_color("font_focus_color", "Button", GOLD.lightened(0.3))
	result.set_stylebox("scroll", "VScrollBar", box(Color("#15151d"), Color.TRANSPARENT, 4))
	result.set_stylebox("grabber", "VScrollBar", box(Color("#716274"), Color.TRANSPARENT, 4))
	return result

static func label(content: String, points: int = 24, tone: Color = INK, serif: bool = false) -> Label:
	var node := Label.new()
	node.text = content
	node.add_theme_font_override("font", HEADING if serif else BODY)
	node.add_theme_font_size_override("font_size", maxi(14, roundi(float(points) * float(State.settings.text) * float(State.settings.scale))))
	node.add_theme_color_override("font_color", INK if State.settings.contrast and tone == PAPER else tone)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node

static func button(content: String, action: Callable, disabled: bool = false, tall: int = 54) -> Button:
	var node := Button.new()
	node.text = content
	node.custom_minimum_size.y = maxi(72, tall) if OS.has_feature("android") else tall
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.disabled = disabled
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var press_tween: Array[Tween] = []
	var press := func(amount: float) -> void:
		if State.settings.motion or node.disabled:
			return
		if not press_tween.is_empty() and is_instance_valid(press_tween[0]):
			press_tween[0].kill()
		press_tween.clear()
		node.pivot_offset = node.size * 0.5
		var tween := node.create_tween()
		tween.tween_property(node,"scale",Vector2.ONE*amount,0.10).set_ease(Tween.EASE_OUT)
		press_tween.append(tween)
	node.button_down.connect(func() -> void: press.call(0.986))
	node.button_up.connect(func() -> void: press.call(1.0))
	node.add_theme_font_size_override("font_size", maxi(16, roundi(23.0 * float(State.settings.text) * float(State.settings.scale))))
	if action.is_valid() and not disabled:
		node.pressed.connect(func() -> void:
			State.sound()
			action.call()
		)
	return node

static func marked(content: String, tone: Color = GOLD) -> Label:
	return label(content.to_upper(), 19, tone)

static func row(gap: int = 18) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	return node

static func column(gap: int = 12) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	return node

static func space() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func line() -> ColorRect:
	var node := ColorRect.new()
	node.color = Color("#56485a")
	node.custom_minimum_size.y = 1
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func panel(child: Control, min_width: float = 0.0) -> PanelContainer:
	var node := PanelContainer.new()
	node.custom_minimum_size.x = min_width
	node.add_child(child)
	return node

static func scroll(child: Control, height: float = 0.0) -> ScrollContainer:
	var node := ScrollContainer.new()
	node.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	node.follow_focus = true
	node.custom_minimum_size.y = height
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_child(child)
	return node

static func field(placeholder: String, value: String = "", length: int = 24) -> LineEdit:
	var node := LineEdit.new()
	node.text = value
	node.placeholder_text = placeholder
	node.max_length = length
	node.custom_minimum_size.y = 72 if OS.has_feature("android") else 54
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node

static func select(values: Array, chosen: int, action: Callable) -> OptionButton:
	var node := OptionButton.new()
	node.custom_minimum_size.y = 72 if OS.has_feature("android") else 54
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for value: Variant in values:
		node.add_item(str(value))
	node.selected = clampi(chosen, 0, maxi(0, values.size() - 1))
	node.item_selected.connect(action)
	return node

static func graphic(path: String, fill: bool = true) -> TextureRect:
	var node := TextureRect.new()
	if ResourceLoader.exists(path):
		node.texture = load(path) as Texture2D
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if fill else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node
