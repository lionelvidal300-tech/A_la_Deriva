extends RefCounted

const VERSION := 1
const MAX_HP := 48
const DECK_SIZE := 10
const BASE_DECK := ["resolve","resolve","resolve","cover","cover","pressure","pressure","glimpse","rest"]
const SIGNATURES := ["wall","root","skip","plan","mirror"]
const ENDINGS := ["Vigilia","Deriva","El umbral"]
const ART := "res://assets/backgrounds/"
var chapters: Array
var enemies: Dictionary
var cards: Dictionary = {}
var run: Dictionary = {}

func _init() -> void:
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/expeditions.json"))
	chapters = book.chapters
	enemies = book.enemies
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/expedition_cards.json"))
	for entry: Dictionary in catalog:
		cards[entry.id] = entry

func begin(year: int, alias: String, partner: int = 0) -> void:
	year = clampi(year,2022,2026)
	var deck: Array = BASE_DECK.duplicate()
	deck.append(SIGNATURES[year-2022])
	run = {"version":VERSION,"rev":0,"year":year,"name":alias.strip_edges().left(24),
		"partner":partner,"chapter":0,"step":0,"day":1,"hp":MAX_HP,"mode":"scene","side":"",
		"lens":0,"inspected":[],"journal":[],"done":[],"choices":{},"deck":deck,
		"unlocked":deck.duplicate(),"battle":{},"supplies":2,"ending":-1,
		"seed":randi_range(1,1000000),"battles":0,"message":"","lan":partner != 0}

func attach_partner(year: int) -> void:
	if run.is_empty() or not run.lan or year < 2022 or year > 2026 or year == int(run.year):
		return
	run.partner = year
	if run.mode == "battle":
		run.battle.actor = 0
		run.battle.hand.erase("guest_pulse")
	run.rev += 1

func chapter() -> Dictionary:
	return chapters[int(run.chapter)]

func scene() -> Dictionary:
	if not str(run.side).is_empty():
		for entry: Dictionary in chapter().side:
			if entry.id == run.side:
				return entry
	return chapter().scenes[int(run.step)]

func current_art() -> String:
	return str(scene().get("art",chapter().art))

func scene_choices() -> Array:
	return scene().get("options",[])

func side_available() -> Array:
	var found: Array = []
	if run.mode != "scene" or not str(run.side).is_empty():
		return found
	for entry: Dictionary in chapter().side:
		if int(entry.day) <= int(run.day) and entry.id not in run.done and int(run.day + entry.cost) < int(chapter().final_day):
			found.append(entry)
	return found

func actor() -> int:
	return int(run.battle.get("actor",0)) if run.mode == "battle" else 0

func active_year() -> int:
	return int(run.partner if actor() == 1 else run.year)

func can_end_together() -> bool:
	return ("booth" in run.done and "greenhouse" in run.done) or ("carriage" in run.choices and int(run.choices.carriage) == 0 and int(run.choices.get("beacon",-1)) == 0)

func apply(action: String, value: Variant = null, player: int = 0) -> bool:
	if run.is_empty() or player < 0 or player > 1 or (player == 1 and int(run.partner) == 0):
		return false
	if run.mode == "battle":
		if player != actor() or not _battle_action(action,value):
			return false
	elif player == 1 and action not in ["lens","inspect"]:
		return false
	elif not _travel_action(action,value):
		return false
	run.rev += 1
	return true

func _travel_action(action: String, value: Variant) -> bool:
	match run.mode:
		"chapter_end":
			if action != "next_chapter":
				return false
			run.chapter += 1
			run.step = 0
			run.day = int(scene().day)
			run.hp = MAX_HP
			run.supplies = 3 if int(run.choices.get("carriage",-1)) == 0 else 2
			run.mode = "scene"
			run.message = "La persona del vagón dejó provisiones para el camino." if int(run.supplies) == 3 else ""
			return true
		"ending":
			return false
		"defeat":
			if action != "retry":
				return false
			run.mode = "scene"
			run.hp = MAX_HP
			run.battle = {}
			run.message = "Recuperaste el aliento. Puedes revisar el mazo antes de volver a intentarlo."
			return true
	var entry := scene()
	match action:
		"lens", "inspect":
			if entry.type not in ["trace","puzzle"] or not _range(value,2):
				return false
			run.lens = int(value)
			if action == "inspect" and int(value) not in run.inspected:
				run.inspected.append(int(value))
				_record("%s · %s" % [entry.title,["Vigilia","Deriva"][int(value)]],entry.views[int(value)])
		"answer":
			if entry.type != "puzzle" or run.inspected.size() < 2 or not _range(value,entry.options.size()):
				return false
			if int(value) != int(entry.answer):
				run.message = "Las dos pistas siguen abiertas en el diario. Compara lo que ocurre en ambos lados."
			else:
				_finish_scene("Las señales coincidieron.")
		"advance":
			if entry.type != "trace" or run.inspected.size() < 2:
				return false
			_finish_scene("")
		"choice":
			if entry.type != "choice" or not _range(value,entry.options.size()):
				return false
			var index := int(value)
			if entry.get("ending",false) and index == 2 and not can_end_together():
				return false
			run.choices[entry.id] = index
			_unlock(entry.rewards[index])
			var outcome: String = entry.outcomes[index]
			if not str(entry.rewards[index]).is_empty():
				outcome += " Carta hallada · " + str(cards[entry.rewards[index]].name)
			_finish_scene(outcome)
			if entry.get("ending",false):
				run.ending = index
				run.mode = "ending"
		"encounter":
			if entry.type != "battle":
				return false
			_begin_battle(entry.enemy)
		"side":
			for stop: Dictionary in side_available():
				if value == stop.id:
					run.side = stop.id
					run.day += int(stop.cost)
					run.lens = 0
					run.inspected = []
					run.message = ""
					return true
			return false
		"camp":
			if int(run.supplies) <= 0 or int(run.hp) >= MAX_HP:
				return false
			run.supplies -= 1
			run.hp = mini(MAX_HP,int(run.hp)+18)
			run.day = mini(int(chapter().final_day)-1,int(run.day)+3)
			run.message = "Descansaste tres días. Recuperaste hasta 18 de vida."
		"deck":
			if not value is Array or value.size() != 2 or not _range(value[0],DECK_SIZE) or not value[1] is String:
				return false
			var limit: int = run.unlocked.count(value[1])
			if limit == 0 or run.deck.count(value[1]) >= limit:
				return false
			var proposed: Array = run.deck.duplicate()
			proposed[int(value[0])] = value[1]
			if proposed.filter(func(id: String) -> bool: return cards[id].has("hit")).size() < 4:
				return false
			run.deck = proposed
		_:
			return false
	return true

func _range(value: Variant, limit: int) -> bool:
	return (value is int or value is float) and float(value) >= 0 and float(value) < limit and float(value) == floorf(float(value))

func _record(title: String, body: String) -> void:
	run.journal.append({"day":int(run.day),"title":title,"body":body})

func _unlock(id: String) -> void:
	if id.is_empty() or id in run.unlocked:
		return
	run.unlocked.append(id)
	_record("Carta hallada · " + str(cards[id].name),str(cards[id].lore))

func _finish_scene(outcome: String) -> void:
	var entry := scene()
	var side := not str(run.side).is_empty()
	run.done.append(entry.id)
	var message := outcome
	if entry.has("reward"):
		_unlock(entry.reward)
		message += (" " if not message.is_empty() else "") + "Carta hallada · " + str(cards[entry.reward].name)
	if not outcome.is_empty():
		_record(entry.title,outcome)
	run.side = ""
	run.inspected = []
	run.lens = 0
	run.mode = "scene"
	run.message = message
	if side:
		return
	if int(run.step) + 1 == chapter().scenes.size():
		run.day = int(chapter().final_day)
		run.mode = "chapter_end"
	else:
		run.step += 1
		run.day = maxi(int(run.day),int(scene().day))

func _begin_battle(enemy_id: String) -> void:
	var enemy: Dictionary = enemies[enemy_id]
	var hp := int(enemy.hp) + (8 if int(run.partner) != 0 else 0)
	run.battles += 1
	run.mode = "battle"
	run.message = ""
	run.battle = {"enemy":enemy_id,"hp":hp,"max_hp":hp,"block":0,"ward":0,"energy":3,"round":0,
		"hand":[],"draw":run.deck.duplicate(),"waste":[],"stagger":false,"mark":0,"charge":0,
		"last_hit":0,"actor":0,"cycles":0,"log":["El enemigo anuncia su primer movimiento."]}
	_shuffle(run.battle.draw,0)
	_draw_cards(5)

func _shuffle(pile: Array, cycle: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run.seed) + int(run.battles)*179 + cycle*271
	for index: int in range(pile.size()-1,0,-1):
		var other := rng.randi_range(0,index)
		var first: Variant = pile[index]
		pile[index] = pile[other]
		pile[other] = first

func _draw_cards(count: int) -> void:
	var battle: Dictionary = run.battle
	for i: int in count:
		if battle.hand.size() >= 8:
			return
		if battle.draw.is_empty():
			if battle.waste.is_empty():
				return
			battle.draw = battle.waste.duplicate()
			battle.waste.clear()
			battle.cycles += 1
			_shuffle(battle.draw,int(battle.cycles))
		battle.hand.append(battle.draw.pop_back())

func intent() -> Array:
	var battle: Dictionary = run.battle
	var turns: Array = enemies[battle.enemy].intents
	return turns[int(battle.round) % turns.size()]

func _battle_action(action: String, value: Variant) -> bool:
	var battle: Dictionary = run.battle
	match action:
		"play":
			if not _range(value,battle.hand.size()):
				return false
			var id: String = battle.hand[int(value)]
			var card: Dictionary = cards[id]
			if int(card.cost) > int(battle.energy):
				return false
			battle.hand.remove_at(int(value))
			if id != "guest_pulse":
				battle.waste.append(id)
			battle.energy -= int(card.cost)
			_cast(card)
		"resonate":
			if int(battle.charge) < 5:
				return false
			battle.charge = 0
			_hit(10,true)
			battle.block += 8
			_log("Resonancia · 10 de daño que atraviesa guardia y 8 de guardia.")
		"end_turn":
			_enemy_turn()
		_:
			return false
	if run.mode == "battle" and int(battle.hp) <= 0:
		var foe: String = enemies[battle.enemy].name
		run.hp = mini(MAX_HP,int(run.hp)+10)
		_finish_scene("Venciste a %s. Recuperaste hasta 10 de vida." % foe)
		run.battle = {}
	return true

func _cast(card: Dictionary) -> void:
	var battle: Dictionary = run.battle
	var hit := int(card.get("hit",0))
	if card.has("echo"):
		hit += ceili(float(battle.last_hit)*0.5)
	if hit > 0:
		_hit(hit,card.has("pierce"))
		battle.last_hit = hit
	battle.block += int(card.get("guard",0))
	run.hp = mini(MAX_HP,int(run.hp)+int(card.get("heal",0)))
	battle.mark += int(card.get("mark",0))
	battle.energy = mini(6,int(battle.energy)+int(card.get("energy",0)))
	battle.charge = mini(5,int(battle.charge)+1)
	if card.has("interrupt"):
		battle.stagger = true
	_draw_cards(int(card.get("draw",0)))
	_log(str(card.name) + " · " + card_effect(card))

func _hit(amount: int, pierce: bool) -> void:
	var battle: Dictionary = run.battle
	var impact := amount + int(battle.mark)
	battle.mark = 0
	if not pierce:
		var absorbed := mini(int(battle.ward),impact)
		battle.ward -= absorbed
		impact -= absorbed
	battle.hp = maxi(0,int(battle.hp)-impact)

func _enemy_turn() -> void:
	var battle: Dictionary = run.battle
	var planned := intent()
	var strength := int(planned[1])
	var drain := 0
	if battle.stagger:
		_log("Interrumpiste %s." % planned[0])
	elif planned[2] == "ward":
		battle.ward += strength
		_log("%s · el enemigo obtuvo %d de guardia." % [planned[0],strength])
	else:
		var lost := maxi(0,strength-int(battle.block))
		run.hp = maxi(0,int(run.hp)-lost)
		drain = int(planned[2] == "drain" and lost > 0)
		_log("%s · perdiste %d de vida." % [planned[0],lost])
	if int(run.hp) == 0:
		run.mode = "defeat"
		_record("Una retirada · "+str(enemies[battle.enemy].name),"Volviste al último umbral para recuperar el aliento.")
		run.message = "La última imagen quedó en el diario. Puedes volver al mismo encuentro con la vida llena."
		return
	battle.stagger = false
	battle.block = 0
	battle.energy = 3-drain
	battle.round += 1
	for id: String in battle.hand:
		if id != "guest_pulse":
			battle.waste.append(id)
	battle.hand.clear()
	_draw_cards(5)
	if int(run.partner) != 0:
		battle.actor = 1-int(battle.actor)
		if int(battle.actor) == 1:
			var imprint: Dictionary = cards[SIGNATURES[int(run.partner)-2022]].duplicate()
			imprint.name += " · Compañero"
			cards["guest_pulse"] = imprint
			battle.hand.append("guest_pulse")

func rebuild_guest_card() -> void:
	if run.is_empty() or int(run.partner) == 0:
		return
	var imprint: Dictionary = cards[SIGNATURES[int(run.partner)-2022]].duplicate()
	imprint.name += " · Compañero"
	cards["guest_pulse"] = imprint

func _log(message: String) -> void:
	run.battle.log.append(message)
	if run.battle.log.size() > 12:
		run.battle.log.pop_front()

static func card_effect(card: Dictionary) -> String:
	var result: Array[String] = []
	for pair: Array in [["hit","daño"],["guard","guardia"],["heal","vida"],["draw","robo"],["energy","energía"],["mark","marca"]]:
		if card.has(pair[0]):
			result.append("%d %s" % [int(card[pair[0]]),pair[1]])
	for pair: Array in [["interrupt","Interrumpe"],["pierce","Atraviesa guardia"],["echo","Repite mitad del último impacto"]]:
		if card.has(pair[0]):
			result.append(pair[1])
	return " · ".join(result)
