extends Node

signal updated

const VERSION := "x0.1.1"
const PROGRESS := "user://origen.json"
const TEMP := "user://origen.tmp"
const BACKUP := "user://origen.bak"
const DEFAULTS := {
	"language": "Español", "speed": 7.0, "auto": false, "hints": true, "skip": false,
	"profile": "Medio", "particles": 1, "fracture": 1, "light": 0.65, "panels": 0.82,
	"background": true, "fps": 60, "scale": 1.0, "master": 0.72, "music": 0.40,
	"effects": 0.60, "interface": 0.65, "narration": 0.80, "text": 1.0, "motion": false,
	"quiet": false, "flashes": false, "vibration": true, "contrast": false,
	"icons": true, "window": 0, "resolution": 1, "vsync": true
}
const AVATAR := {
	"origin": 2024, "name": "", "age": 24, "identity": "", "pronouns": "",
	"body": 1, "height": 1.0, "face": 0, "eyes": 0, "eye_color": 0, "skin": 3,
	"hair": 2, "hair_color": 2, "top": 1, "bottom": 0, "shoes": 0,
	"clothing_color": 0, "accessory": 0, "aura": 2, "glow": 0.55, "pose": 0
}
const FEATURES := {"intro": true, "profile": true, "archive": true, "settings": true, "preview": true,
	"campaign": false, "combat": false, "lan": false, "exploration": false, "travel": false, "rewards": false}
const BUSES := { "master": "Master", "music": "Música", "effects": "Efectos", "interface": "Interfaz", "narration": "Narración" }
var settings: Dictionary = DEFAULTS.duplicate()
var profile: Dictionary = {}
var decks: Dictionary = {}
var intro_seen: bool = false
var pillars: Array = []
var cards: Array = []
var lore: Array = []
var abilities: Array = []
var visuals: Array = []

func _ready() -> void:
	pillars = load_array("pillars")
	cards = load_array("cards")
	lore = load_array("lore")
	abilities = load_array("abilities")
	visuals = load_array("visuals")
	_load_saved()
	for bus: String in BUSES.values():
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	apply()

func load_array(name: String) -> Array:
	var path: String = "res://data/%s.json" % name
	if not FileAccess.file_exists(path):
		push_warning("Recurso ausente: " + path)
		return []
	var result: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return result if result is Array else []

func allowed(feature: String) -> bool:
	return bool(FEATURES.get(feature, false))

func pillar(year: int) -> Dictionary:
	for entry: Dictionary in pillars:
		if int(entry.year) == year:
			return entry
	return pillars[0] if not pillars.is_empty() else {}

func visual(year: int) -> Dictionary:
	for entry: Dictionary in visuals:
		if int(entry.year) == year:
			return entry
	return {}

func color_of(year: int) -> Color:
	return Color.html(str(pillar(year).get("color", "#C7A66B")))

func avatar_of(value: Dictionary) -> Dictionary:
	var result: Dictionary = _merge_checked(AVATAR, value)
	result.origin = clampi(int(result.origin), 2022, 2026)
	result.age = clampi(int(result.age), 5, 95)
	result.height = clampf(float(result.height), 0.83, 1.15)
	result.glow = clampf(float(result.glow), 0.0, 1.0)
	for key: String in ["name", "identity", "pronouns"]:
		var clean := ""
		for c: String in str(result[key]).substr(0, 24):
			if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127:
				clean += c
		result[key] = clean.strip_edges()
	return result

func tag(value: Dictionary) -> String:
	var name_text: String = str(value.get("name", "")).strip_edges()
	return name_text if not name_text.is_empty() else str(int(value.get("origin", 2024)))

func _merge_checked(defaults: Dictionary, saved: Dictionary) -> Dictionary:
	var result: Dictionary = defaults.duplicate(true)
	for key: String in defaults:
		var value: Variant = saved.get(key)
		if typeof(value) == typeof(defaults[key]):
			result[key] = value
		elif typeof(defaults[key]) == TYPE_INT and value is float:
			result[key] = int(value)
		elif typeof(defaults[key]) == TYPE_FLOAT and value is int:
			result[key] = float(value)
	return result

func _load_saved() -> void:
	for path: String in [PROGRESS, BACKUP]:
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary or int(parsed.get("format", 0)) != 1:
			continue
		if parsed.get("settings") is Dictionary:
			settings = _merge_checked(DEFAULTS, parsed.settings)
		if parsed.get("profile") is Dictionary and not parsed.profile.is_empty():
			profile = avatar_of(parsed.profile)
		if parsed.get("decks") is Dictionary:
			for key: String in parsed.decks:
				if parsed.decks[key] is Array:
					decks[key] = parsed.decks[key].filter(func(id: Variant) -> bool: return id is String).slice(0, 100)
		intro_seen = parsed.get("intro_seen", false) == true
		break

func save() -> Error:
	var file := FileAccess.open(TEMP, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"format": 1, "settings": settings, "profile": profile, "decks": decks, "intro_seen": intro_seen}))
	file.close()
	var folder := DirAccess.open("user://")
	if folder.file_exists("origen.json"):
		var status := folder.rename("origen.json", "origen.bak")
		if status != OK:
			return status
	return folder.rename("origen.tmp", "origen.json")

func set_option(key: String, value: Variant) -> void:
	settings[key] = value
	apply()
	save()
	updated.emit()

func apply() -> void:
	Engine.max_fps = clampi(int(settings.fps), 30, 144)
	for key: String in BUSES:
		var channel := AudioServer.get_bus_index(BUSES[key])
		var volume := clampf(float(settings[key]), 0.0, 1.0)
		if channel >= 0:
			AudioServer.set_bus_volume_db(channel, linear_to_db(maxf(volume, 0.001)))
			AudioServer.set_bus_mute(channel, volume == 0.0)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("android"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)

func sound(kind: String = "interface", tone: float = 392.0, duration: float = 0.11) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var length := int(22050.0 * duration)
	var bytes := PackedByteArray()
	bytes.resize(length * 2)
	for index: int in length:
		var time := float(index) / 22050.0
		var envelope := minf(time * 120.0, 1.0) * pow(1.0 - float(index) / float(length), 2.0)
		var wave := sin(TAU * tone * time) + 0.30 * sin(TAU * tone * 1.5 * time)
		bytes.encode_s16(index * 2, int(wave * envelope * 4400.0))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 22050
	sample.data = bytes
	var player := AudioStreamPlayer.new()
	player.stream = sample
	player.bus = BUSES.get(kind, "Interfaz")
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
