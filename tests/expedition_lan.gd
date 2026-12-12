extends SceneTree

const Store = preload("res://scripts/campaign/campaign_save.gd")
var failed := false

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func await_state(condition: Callable, label: String) -> bool:
	for passed: int in 200:
		if condition.call():
			return true
		await create_timer(0.04).timeout
	require(false,"Tiempo agotado · "+label)
	return false

func run() -> void:
	var lan: Node = root.get_node("ExpeditionLAN")
	if "--host" in OS.get_cmdline_user_args():
		await host(lan)
	else:
		await guest(lan)
	lan.leave()
	await process_frame
	quit(int(failed))

func host(lan: Node) -> void:
	lan.host(2022,"Anfitrión",false)
	require(lan.role=="host","Abre el puerto nativo")
	if not await await_state(lan.ready_to_play,"enlace con el invitado"):
		return
	require(int(lan.game.run.partner)==2026,"Pilar del invitado")
	lan.dispatch("inspect",0)
	if not await await_state(func() -> bool: return 1 in lan.game.run.inspected,"pista escrita por el invitado"):
		return
	lan.dispatch("advance")
	lan.dispatch("inspect",0)
	lan.dispatch("inspect",1)
	lan.dispatch("answer",0)
	lan.dispatch("encounter")
	lan.dispatch("end_turn")
	if not await await_state(func() -> bool: return lan.game.run.mode == "battle" and int(lan.game.run.battle.round) >= 2,"turno remoto"):
		return
	require(int(lan.game.run.battle.actor)==0,"Devuelve el turno al anfitrión")
	require(int(Store.read(0).battle.round)==2 and Store.read(1).is_empty(),"Guardado LAN separado")
	if not await await_state(func() -> bool: return not lan.ready_to_play(),"desconexión del invitado"):
		return
	if not await await_state(lan.ready_to_play,"regreso del invitado"):
		return
	require(int(lan.game.run.battle.round)==2,"Mantiene el encuentro al reconectar")
	print("Anfitrión · pista, turno de invitado, guardado y reconexión sincronizados")
	await create_timer(0.25).timeout

func guest(lan: Node) -> void:
	lan.join("127.0.0.1",2022)
	if not await await_state(func() -> bool: return lan.role.is_empty(),"rechazo de un Pilar duplicado"):
		return
	require(lan.status.begins_with("Elige otro Pilar"),"Razón del rechazo")
	lan.join("127.0.0.1",2026)
	if not await await_state(lan.ready_to_play,"conexión cliente"):
		return
	if not await await_state(func() -> bool: return 0 in lan.game.run.inspected,"pista del anfitrión"):
		return
	lan.dispatch("inspect",1)
	if not await await_state(func() -> bool: return lan.game.run.mode == "battle" and int(lan.game.run.battle.actor)==1,"turno del segundo Pilar"):
		return
	require("guest_pulse" in lan.game.run.battle.hand,"Carta distintiva del compañero")
	lan.dispatch("play",lan.game.run.battle.hand.find("guest_pulse"))
	if not await await_state(func() -> bool: return not lan.pending,"carta aceptada"):
		return
	require("guest_pulse" not in lan.game.run.battle.hand,"Carta aplicada en el anfitrión")
	lan.dispatch("end_turn")
	if not await await_state(func() -> bool: return lan.game.run.mode == "battle" and int(lan.game.run.battle.round)==2,"estado tras finalizar el turno"):
		return
	require(Store.read(0).is_empty(),"El invitado no escribe el guardado del anfitrión")
	lan.leave()
	await create_timer(0.35).timeout
	lan.join("127.0.0.1",2026)
	if not await await_state(lan.ready_to_play,"recuperar la sesión"):
		return
	require(int(lan.game.run.battle.round)==2,"Invitado recibe el encuentro guardado")
	print("Invitado · rechazo duplicado, pista, carta cooperativa y reconexión comprobados")
