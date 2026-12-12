extends Node

signal changed

const Expedition = preload("res://scripts/campaign/expedition.gd")
const Store = preload("res://scripts/campaign/campaign_save.gd")
const PORT := 41842
const PROTOCOL := 1
var game := Expedition.new()
var role: String = ""
var status: String = ""
var guest_id: int = 0
var year: int = 2024
var alias: String = ""
var resume: bool = false
var pending: bool = false
var timeout: Timer

func _ready() -> void:
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_lost.bind("No se pudo conectar con el anfitrión."))
	multiplayer.server_disconnected.connect(_lost.bind("Se perdió la conexión. El progreso queda en el equipo anfitrión."))
	multiplayer.peer_disconnected.connect(_peer_left)
	timeout = Timer.new()
	timeout.one_shot = true
	timeout.timeout.connect(_join_timed_out)
	add_child(timeout)

func local_addresses() -> String:
	var addresses := PackedStringArray()
	for address: String in IP.get_local_addresses():
		if ":" not in address and not address.begins_with("127.") and not address.begins_with("169.254."):
			addresses.append(address)
	return " / ".join(addresses) if not addresses.is_empty() else "Sin dirección de red local"

func ready_to_play() -> bool:
	return not game.run.is_empty() and ((role == "host" and guest_id != 0) or role == "guest")

func local_player() -> int:
	return 1 if role == "guest" else 0

func host(origin: int, display_name: String, continue_session: bool) -> void:
	_close()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT,1)
	if error != OK:
		_lost("No se pudo abrir el puerto %d para la expedición." % PORT)
		return
	year = origin
	alias = display_name
	resume = continue_session
	if resume:
		game.run = Store.read(0)
		if game.run.is_empty():
			peer.close()
			_lost("No se encontró una partida cooperativa guardada.")
			return
		year = int(game.run.year)
	role = "host"
	multiplayer.multiplayer_peer = peer
	status = "Sala abierta · %s · Puerto %d. Elige otro Pilar en el segundo dispositivo." % [local_addresses(),PORT]
	changed.emit()

func join(address: String, origin: int) -> void:
	_close()
	address = address.strip_edges()
	if not address.is_valid_ip_address():
		_lost("Escribe la dirección IP que aparece en el equipo anfitrión.")
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address,PORT)
	if error != OK:
		_lost("No se pudo iniciar la conexión.")
		return
	role = "guest"
	year = origin
	multiplayer.multiplayer_peer = peer
	status = "Conectando con %s…" % address
	timeout.start(9.0)
	changed.emit()

func leave() -> void:
	_close()
	status = "Sesión cerrada."
	changed.emit()

func dispatch(action: String, value: Variant = null) -> void:
	if not ready_to_play():
		return
	if role == "guest":
		if not pending:
			pending = true
			_request.rpc_id(1,action,value,int(game.run.rev))
		return
	if game.apply(action,value):
		_publish()

func _connected() -> void:
	_hello.rpc_id(1,PROTOCOL,year)

func _join_timed_out() -> void:
	_lost("No hubo respuesta. Comprueba que ambos dispositivos estén en la misma red y revisa la dirección IP.")

func _close() -> void:
	if is_instance_valid(timeout):
		timeout.stop()
	role = ""
	guest_id = 0
	pending = false
	game.run = {}
	var peer := multiplayer.multiplayer_peer
	multiplayer.multiplayer_peer = null
	if peer is ENetMultiplayerPeer:
		peer.close()

func _lost(message: String) -> void:
	_close()
	status = message
	changed.emit()

func _peer_left(id: int) -> void:
	if role == "host" and guest_id == id:
		guest_id = 0
		status = "El compañero salió. La partida está guardada y se reanuda al reconectar."
		changed.emit()

func _publish() -> void:
	var error := Store.write(0,game.run)
	status = "Expedición cooperativa" if error == OK else "No se pudo escribir el guardado cooperativo."
	_snapshot.rpc_id(guest_id,game.run)
	changed.emit()

@rpc("any_peer","call_remote","reliable",0)
func _hello(protocol: int, guest_year: int) -> void:
	if role != "host":
		return
	var sender := multiplayer.get_remote_sender_id()
	if guest_id != 0:
		return
	if protocol != PROTOCOL or guest_year < 2022 or guest_year > 2026 or guest_year == year:
		_rejected.rpc_id(sender,"Elige otro Pilar. Ambos equipos deben usar la misma versión del juego.")
		return
	guest_id = sender
	if game.run.is_empty():
		game.begin(year,alias,guest_year)
	elif int(game.run.partner) != guest_year:
		game.attach_partner(guest_year)
	game.rebuild_guest_card()
	_publish()

@rpc("any_peer","call_remote","reliable",0)
func _request(action: String, value: Variant, revision: int) -> void:
	if role != "host" or guest_id != multiplayer.get_remote_sender_id() or guest_id == 0:
		return
	if revision == int(game.run.rev) and game.apply(action,value,1):
		_publish()
	else:
		_snapshot.rpc_id(guest_id,game.run)

@rpc("authority","call_remote","reliable",0)
func _snapshot(data: Dictionary) -> void:
	if role != "guest":
		return
	timeout.stop()
	pending = false
	game.run = data
	game.rebuild_guest_card()
	status = "Expedición cooperativa"
	changed.emit()

@rpc("authority","call_remote","reliable",0)
func _rejected(message: String) -> void:
	if role == "guest":
		_lost(message)
