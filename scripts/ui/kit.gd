extends RefCounted

const INK := Color("#f7efe3")
const PAPER := Color("#c7c4ce")
const GOLD := Color("#e6c68b")
const DARK := Color("#101017")
const HEADING: Font = preload("res://assets/fonts/Titulo.ttf")
const BODY: Font = preload("res://assets/fonts/Texto.ttf")

static func touch() -> bool:
	return OS.has_feature("android") or "--touch-preview" in OS.get_cmdline_user_args()

static func target() -> int:
	if not touch():
		return 58
	if OS.has_feature("android"):
		var pixels := DisplayServer.screen_get_size()
		var density := float(DisplayServer.screen_get_dpi()) / 160.0
		if density > 0.0 and mini(pixels.x,pixels.y) > 0:
			return clampi(ceili(48.0 * 1080.0 * density / float(mini(pixels.x,pixels.y))), 96, 163)
	return 118

static func box(color: Color, rim: Color, padding: int = 14) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = rim
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style

static func _action_style(color: Color, rim: Color, raised: bool = false) -> StyleBoxFlat:
	var style := box(color,rim,16 if touch() else 13)
	style.border_width_bottom = 3
	style.shadow_color = Color("#07060e82")
	style.shadow_size = 5 if raised else 2
	style.shadow_offset = Vector2(0,3)
	return style

static func theme() -> Theme:
	var result := Theme.new()
	result.default_font = BODY
	result.default_font_size = 32 if touch() else 25
	for class_name_text: String in ["Button","OptionButton","CheckButton"]:
		result.set_stylebox("normal",class_name_text,_action_style(Color("#28252f"),Color("#83717e"),true))
		result.set_stylebox("hover",class_name_text,_action_style(Color("#373140"),GOLD,true))
		result.set_stylebox("pressed",class_name_text,_action_style(Color("#463b51"),GOLD))
		result.set_stylebox("focus",class_name_text,box(Color.TRANSPARENT,GOLD,0))
		result.set_stylebox("disabled",class_name_text,_action_style(Color("#211e28"),Color("#5b5262")))
		result.set_color("font_color",class_name_text,INK)
		result.set_color("font_disabled_color",class_name_text,Color("#b6adbd"))
		result.set_color("font_hover_color",class_name_text,Color("#ffe9bb"))
		result.set_color("font_pressed_color",class_name_text,Color("#ffe9bb"))
		result.set_color("font_focus_color",class_name_text,INK)
	result.set_stylebox("normal","LineEdit",box(Color("#18161f"),Color("#887784"),15))
	result.set_stylebox("focus","LineEdit",box(Color.TRANSPARENT,GOLD,0))
	result.set_stylebox("panel","PopupMenu",box(Color("#211c28"),GOLD.darkened(0.2),16))
	result.set_stylebox("hover","PopupMenu",box(Color("#40374a"),GOLD,10))
	result.set_constant("v_separation","PopupMenu",38 if touch() else 9)
	var alpha := 1.0 if State.settings.contrast else clampf(float(State.settings.panels) + 0.09,0.87,1.0)
	var surface := box(Color(0.103,0.088,0.135,alpha),Color("#66566e"),22 if touch() else 20)
	surface.border_width_top = 2
	result.set_stylebox("panel","PanelContainer",surface)
	result.set_stylebox("panel","AcceptDialog",box(Color("#201b29"),GOLD.darkened(0.15),22))
	for cls: String in ["Label","LineEdit","PopupMenu"]:
		result.set_color("font_color",cls,INK)
	result.set_color("font_placeholder_color","LineEdit",Color("#bab0c3"))
	for cls: String in ["HScrollBar","VScrollBar"]:
		result.set_stylebox("scroll",cls,box(Color("#15121c"),Color.TRANSPARENT,7 if touch() else 4))
		result.set_stylebox("grabber",cls,box(Color("#88768d"),Color.TRANSPARENT,7 if touch() else 4))
	result.set_stylebox("slider","HSlider",box(Color("#3a3043"),Color("#67556d"),8))
	result.set_stylebox("grabber_area","HSlider",box(Color("#9a775c"),Color.TRANSPARENT,8))
	return result

static func label(content: String, points: int = 24, tone: Color = INK, serif: bool = false) -> Label:
	var node := Label.new()
	node.text = content
	node.add_theme_font_override("font",HEADING if serif else BODY)
	var mobile_points := maxi(26,points) if touch() else points
	node.add_theme_font_size_override("font_size",maxi(14,roundi(float(mobile_points)*float(State.settings.text)*float(State.settings.scale))))
	node.add_theme_color_override("font_color",INK if State.settings.contrast and tone == PAPER else tone)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node

static func button(content: String, action: Callable, disabled: bool = false, tall: int = 54) -> Button:
	var node := Button.new()
	node.text = content
	node.custom_minimum_size.y = maxi(target(),tall)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.disabled = disabled
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.tooltip_text = content
	node.add_theme_font_size_override("font_size",maxi(20,roundi(float(32 if touch() else 24)*float(State.settings.text)*float(State.settings.scale))))
	if action.is_valid():
		node.pressed.connect(func() -> void:
			State.sound()
			action.call()
		)
	return node

static func primary(node: Button) -> Button:
	if node.disabled:
		return node
	node.add_theme_stylebox_override("normal",_action_style(Color("#dec18d"),Color("#f9dca5"),true))
	node.add_theme_stylebox_override("hover",_action_style(Color("#f0d3a0"),Color("#ffe4b5"),true))
	node.add_theme_stylebox_override("pressed",_action_style(Color("#cba675"),Color("#fff0ca")))
	for property: String in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		node.add_theme_color_override(property,Color("#211a21"))
	return node

static func marked(content: String, tone: Color = GOLD) -> Label:
	return label(content.to_upper(),19,tone)

static func row(gap: int = 18) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation",gap)
	return node

static func column(gap: int = 12) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation",gap)
	return node

static func flow(gap: int = 12) -> HFlowContainer:
	var node := HFlowContainer.new()
	node.add_theme_constant_override("h_separation",gap)
	node.add_theme_constant_override("v_separation",gap)
	return node

static func space() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

static func line() -> ColorRect:
	var node := ColorRect.new()
	node.color = Color("#988088")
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
	node.follow_focus = not touch()
	node.scroll_deadzone = 16 if touch() else 0
	node.custom_minimum_size.y = height
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.add_child(child)
	return node

static func rail(child: Control) -> ScrollContainer:
	var node := scroll(child)
	node.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	node.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	node.custom_minimum_size.y = target()+12
	node.size_flags_vertical = Control.SIZE_FILL
	return node

static func field(placeholder: String, value: String = "", length: int = 24) -> LineEdit:
	var node := LineEdit.new()
	node.text = value
	node.placeholder_text = placeholder
	node.max_length = length
	node.custom_minimum_size.y = target()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node

static func select(values: Array, chosen: int, action: Callable) -> OptionButton:
	var node := OptionButton.new()
	node.custom_minimum_size.y = target()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.fit_to_longest_item = false
	for value: Variant in values:
		node.add_item(str(value))
	node.selected = clampi(chosen,0,maxi(0,values.size()-1))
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
