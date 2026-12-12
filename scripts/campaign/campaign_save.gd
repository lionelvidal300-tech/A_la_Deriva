extends RefCounted

const Game = preload("res://scripts/campaign/expedition.gd")
const NUMBERS := ["year","partner","chapter","step","day","hp","seed","supplies","rev","lens","ending","battles"]
const BATTLE_NUMBERS := ["hp","max_hp","block","ward","energy","round","mark","charge","last_hit","actor","cycles"]
const MODES := ["scene","battle","chapter_end","ending","defeat"]
var catalog := Game.new()

static func path_for(slot: int) -> String:
	return "user://expedition-lan.json" if slot == 0 else "user://expedition-%d.json" % slot

static func read(slot: int) -> Dictionary:
	var reader := new()
	for suffix: String in ["",".bak"]:
		var data := reader._read_file(path_for(slot)+suffix,slot == 0)
		if not data.is_empty():
			return data
	return {}

static func write(slot: int, data: Dictionary) -> Error:
	var path := path_for(slot)
	var temp := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if temp == null:
		return FileAccess.get_open_error()
	temp.store_string(JSON.stringify(data))
	var saved := temp.get_error()
	temp.close()
	if saved != OK:
		return saved
	var root := DirAccess.open("user://")
	if root.file_exists(path) and not new()._read_file(path,slot==0).is_empty():
		var moved := root.rename(path,path+".bak")
		if moved != OK:
			return moved
	return root.rename(path+".tmp",path)

func _read_file(path: String, lan: bool) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null or file.get_length() > 262144:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	return data if _valid(data,lan) else {}

func _valid(data: Dictionary, lan: bool) -> bool:
	if data.get("version") != Game.VERSION or data.get("mode","") not in MODES or data.get("lan") != lan:
		return false
	if not _integers(data,NUMBERS):
		return false
	if data.year < 2022 or data.year > 2026 or data.chapter < 0 or data.chapter >= catalog.chapters.size():
		return false
	if lan and (data.partner < 2022 or data.partner > 2026 or data.partner == data.year):
		return false
	if not lan and data.partner != 0:
		return false
	var chapter: Dictionary = catalog.chapters[data.chapter]
	if data.step < 0 or data.step >= chapter.scenes.size() or data.day < 1 or data.day > int(chapter.final_day):
		return false
	if data.lens < 0 or data.lens > 1 or data.hp < 0 or data.hp > Game.MAX_HP or data.supplies < 0:
		return false
	if data.mode == "ending" and (data.ending < 0 or data.ending >= Game.ENDINGS.size()):
		return false
	for key: String in ["name","side","message"]:
		if not data.get(key) is String:
			return false
	for key: String in ["inspected","journal","done","deck","unlocked"]:
		if not data.get(key) is Array:
			return false
	if not data.get("choices") is Dictionary or not data.get("battle") is Dictionary:
		return false
	for key: String in data.choices:
		if not _integers(data.choices,[key]):
			return false
	for i: int in data.inspected.size():
		if data.inspected[i] not in [0.0,1.0]:
			return false
		data.inspected[i] = int(data.inspected[i])
	for record: Variant in data.journal:
		if not record is Dictionary or not record.has_all(["day","title","body"]) or not _integers(record,["day"]):
			return false
	for id: Variant in data.done:
		if not id is String:
			return false
	if data.deck.size() != Game.DECK_SIZE or not _card_list(data.deck,false) or not _card_list(data.unlocked,false):
		return false
	if data.mode == "battle" and not _battle(data.battle,lan):
		return false
	return true

func _battle(battle: Dictionary, lan: bool) -> bool:
	if not catalog.enemies.has(battle.get("enemy")) or not _integers(battle,BATTLE_NUMBERS) or not battle.get("stagger") is bool:
		return false
	if battle.actor < 0 or battle.actor > int(lan) or battle.round < 0:
		return false
	for key: String in ["hand","draw","waste"]:
		if not battle.get(key) is Array or not _card_list(battle[key],lan and key=="hand"):
			return false
	return battle.get("log") is Array and not battle.log.is_empty()

func _card_list(ids: Array, allow_guest: bool) -> bool:
	for id: Variant in ids:
		if not id is String or (not catalog.cards.has(id) and not (allow_guest and id == "guest_pulse")):
			return false
	return true

func _integers(data: Dictionary, keys: Array) -> bool:
	for key: String in keys:
		var value: Variant = data.get(key)
		if not (value is float or value is int) or float(value) != floorf(float(value)):
			return false
		data[key] = int(value)
	return true
