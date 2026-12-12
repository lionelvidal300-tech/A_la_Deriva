extends SceneTree

const Game = preload("res://scripts/campaign/expedition.gd")
const Store = preload("res://scripts/campaign/campaign_save.gd")
var failed := false

func _initialize() -> void:
	run.call_deferred()

func require(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)

func run() -> void:
	for i: int in 5:
		journey(2022+i,i%3,i==2)
	check_save()
	print("Expedición · cinco Pilares, tres finales, 27 escenas, mazo y recuperación comprobados")
	quit(int(failed))

func journey(year: int, ending: int, detours: bool) -> void:
	var game := Game.new()
	game.begin(year,"Viajero de prueba")
	game.run.seed = year
	require(not game.apply("advance"),"No debe omitir las dos pistas")
	require(not game.apply("inspect",0.5),"Rechaza un índice parcial")
	require(not game.apply("deck",[0,"last_notice"]),"Rechaza una carta que no encontró")
	var defeats := 0
	for step: int in 140:
		var state: Dictionary = game.run
		if state.mode == "ending":
			require(int(state.day)==300 and int(state.ending)==ending,"Debe llegar al final elegido en el día 300")
			require(state.done.size()==(27 if detours else 18),"Debe completar la ruta prevista")
			require("last_notice" in state.unlocked,"La pista debe otorgar una carta")
			require(defeats < 3,"La campaña debe poder completarse sin derrotas repetidas")
			return
		if state.mode == "chapter_end":
			require(int(state.day)==100*(int(state.chapter)+1),"Cada capítulo tiene un cierre temporal exacto")
			require(game.apply("next_chapter"),"Apertura del capítulo siguiente")
			continue
		if state.mode == "defeat":
			defeats += 1
			require(game.apply("retry"),"Recuperar un encuentro")
			continue
		if state.mode == "battle":
			battle(game)
			continue
		if not game.side_available().is_empty() and detours:
			require(game.apply("side",game.side_available()[0].id),"Abrir desvío")
		var entry := game.scene()
		match str(entry.type):
			"puzzle","trace":
				require(game.apply("inspect",0) and game.apply("inspect",1),"Anotar las dos perspectivas")
				if entry.type == "puzzle":
					require(game.apply("answer",(int(entry.answer)+1)%3) and game.scene().id==entry.id,"Una respuesta incorrecta conserva la escena")
					require(game.apply("answer",int(entry.answer)),"Resolver el acertijo")
				else:
					require(game.apply("advance"),"Resolver la observación")
			"choice":
				if entry.get("ending",false) and ending != 2:
					require(not game.apply("choice",2),"El tercer final requiere señales previas")
				var choice: int = ending if entry.get("ending",false) else int(not detours)
				require(game.apply("choice",choice),"Elegir un camino")
			"battle":
				if int(state.hp) < 30 and int(state.supplies) > 0:
					require(game.apply("camp"),"Descansar entre encuentros")
				equip(game)
				require(game.apply("encounter"),"Abrir encuentro")
				require(not game.apply("play",98),"Rechazar una carta inexistente")
	require(false,"La expedición no llegó a una conclusión")

func equip(game: RefCounted) -> void:
	var fit: Array = ["afterglow","open_door","uncharted","fold","return_path","threshold","last_notice","signal","second_wind","shelter","regrowth","rupture"]
	for i: int in fit.size():
		var id: String = fit[i]
		if id in game.run.unlocked and id not in game.run.deck:
			game.apply("deck",[i % 6,id])

func battle(game: RefCounted) -> void:
	var clash: Dictionary = game.run.battle
	var intent: Array = game.intent()
	if int(clash.charge) == 5:
		game.apply("resonate")
	for played: int in 9:
		if game.run.mode != "battle":
			return
		var best := -1
		var score := 0.0
		for i: int in clash.hand.size():
			var card: Dictionary = game.cards[clash.hand[i]]
			if int(card.cost)>int(clash.energy):
				continue
			var rank: float = float(card.get("hit",0))
			if int(clash.hp) <= rank + int(clash.mark) and (card.has("pierce") or int(clash.ward)==0):
				rank += 80
			var dangerous: bool = intent[2] != "ward" and not clash.stagger and int(clash.block) < int(intent[1])
			rank += (minf(float(intent[1])-float(clash.block),float(card.get("guard",0)))*1.1 if dangerous else 0.0)
			rank += (13.0 if dangerous and card.has("interrupt") else 0.0)
			rank += minf(48.0-float(game.run.hp),float(card.get("heal",0))) * (1.3 if int(game.run.hp)<20 else 0.5)
			rank += 7.0*int(card.get("draw",0))+9.0*int(card.get("energy",0))+int(card.get("mark",0))
			rank += 3.0 if card.has("echo") else 0.0
			rank += 3.0 if card.has("pierce") and int(clash.ward)>0 else 0.0
			rank /= maxi(1,int(card.cost))
			if rank > score:
				score = rank
				best = i
		if best == -1:
			break
		require(game.apply("play",best),"Aplicar carta")
	if game.run.mode == "battle":
		require(game.apply("end_turn"),"Resolver el turno")

func check_save() -> void:
	var game := Game.new()
	game.begin(2025,"Prueba")
	game.apply("inspect",0)
	require(Store.write(2,game.run)==OK,"Guardar")
	require(Store.read(2).journal[0].body==game.run.journal[0].body,"Leer cuaderno guardado")
	game.apply("inspect",1)
	require(Store.write(2,game.run)==OK,"Actualizar")
	game.apply("advance")
	require(Store.write(2,game.run)==OK,"Rotar la copia anterior")
	var invalid := FileAccess.open(Store.path_for(2),FileAccess.WRITE)
	invalid.store_string("{}")
	invalid.close()
	require(Store.read(2).inspected.size()==2,"Recuperar la copia anterior")
	require(Store.read(1).is_empty(),"Aislamiento de ranuras")
