extends Node

signal room_joined(info: Dictionary)
signal room_updated(info: Dictionary)
signal world_state_received(state: Dictionary)
signal status_changed(message: String)
signal match_result_received(result: Dictionary)
signal room_list_received(rooms: Array)

var peer: ENetMultiplayerPeer
var in_room := false
var room_info: Dictionary = {}
var pending_action := ""
var pending_nickname := "Player"
var pending_room_name := "GunBoy Room"
var pending_mode := "Обычный 5v5"
var pending_rating := 1000

func is_connected_to_server() -> bool:
	return peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func is_online() -> bool:
	return is_connected_to_server() and in_room

func request_room_list(address: String, port: int) -> void:
	pending_action = "list"
	if is_connected_to_server():
		rpc_id(1,"server_list_rooms")
	else:
		_connect(address,port)

func connect_and_create(address: String, port: int, nickname: String, match_mode: String = "Обычный 5v5") -> void:
	pending_action = "create"
	pending_nickname = nickname
	pending_mode = match_mode
	pending_rating = ProfileData.rating
	if is_connected_to_server():
		in_room = false
		rpc_id(1,"server_create_room",pending_room_name,pending_nickname,pending_mode,pending_rating)
		return
	_connect(address,port)

func connect_and_join(address: String, port: int, room_id: String, nickname: String) -> void:
	pending_action = "join"
	pending_nickname = nickname
	pending_room_name = room_id
	pending_rating = ProfileData.rating
	if is_connected_to_server():
		in_room = false
		rpc_id(1,"server_join_room",room_id,pending_nickname,pending_rating)
		return
	_connect(address,port)

func connect_and_quick_match(address: String, port: int, nickname: String, match_mode: String = "Обычный 5v5") -> void:
	pending_action = "quick"
	pending_nickname = nickname
	pending_mode = match_mode
	pending_rating = ProfileData.rating
	if is_connected_to_server():
		in_room = false
		rpc_id(1,"server_quick_match",pending_nickname,pending_mode,pending_rating)
		return
	_connect(address,port)

func _connect(address: String, port: int) -> void:
	if peer != null:
		peer.close()
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(address,port)
	if error != OK:
		status_changed.emit("Не удалось создать подключение: %s" % error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	status_changed.emit("Подключение к %s:%d..." % [address,port])

func _on_connected() -> void:
	status_changed.emit("Соединение установлено. Запрос комнаты...")
	if pending_action == "create":
		rpc_id(1,"server_create_room",pending_room_name,pending_nickname,pending_mode,pending_rating)
	elif pending_action == "quick":
		rpc_id(1,"server_quick_match",pending_nickname,pending_mode,pending_rating)
	elif pending_action == "join":
		rpc_id(1,"server_join_room",pending_room_name,pending_nickname,pending_rating)
	elif pending_action == "list":
		rpc_id(1,"server_list_rooms")

func _on_connection_failed() -> void:
	in_room = false
	status_changed.emit("Сервер недоступен. Проверь адрес, порт и UDP-доступ.")

func disconnect_from_server() -> void:
	if is_online():
		rpc_id(1,"server_leave_room")
	in_room = false
	room_info.clear()
	if peer != null:
		peer.close()
	peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status_changed.emit("Отключено от сервера")

func send_player_state(position: Vector3, yaw: float, pitch: float) -> void:
	if is_online():
		rpc_id(1,"server_submit_state",position,yaw,pitch)

func send_shot(origin: Vector3, direction: Vector3, weapon_id: String) -> void:
	if is_online():
		rpc_id(1,"server_submit_shot",origin,direction,weapon_id)

@rpc("any_peer","call_remote","reliable")
func server_list_rooms() -> void:
	pass

@rpc("any_peer","call_remote","reliable")
func server_create_room(_room_name: String, _nickname: String, _mode: String, _rating: int) -> void:
	pass

@rpc("any_peer","call_remote","reliable")
func server_join_room(_room_id: String, _nickname: String, _rating: int) -> void:
	pass

@rpc("any_peer","call_remote","reliable")
func server_quick_match(_nickname: String, _mode: String, _rating: int) -> void:
	pass

@rpc("any_peer","call_remote","reliable")
func server_leave_room() -> void:
	pass

@rpc("any_peer","call_remote","unreliable_ordered")
func server_submit_state(_position: Vector3, _yaw: float, _pitch: float) -> void:
	pass

@rpc("any_peer","call_remote","reliable")
func server_submit_shot(_origin: Vector3, _direction: Vector3, _weapon_id: String) -> void:
	pass

@rpc("authority","call_remote","reliable")
func client_room_joined(info: Dictionary) -> void:
	var was_in_room := in_room
	in_room = true
	room_info = info
	var local_id := multiplayer.get_unique_id()
	for member in info.get("players",[]):
		if int(member.get("id",-1)) == local_id:
			var local_player := get_tree().get_first_node_in_group("player")
			if is_instance_valid(local_player):
				local_player.set("team",str(member.get("team","blue")))
				if not was_in_room and member.has("position"):
					var server_spawn: Vector3 = member.position
					local_player.global_position = server_spawn
					local_player.velocity = Vector3.ZERO
	status_changed.emit("Комната %s • игроков: %d" % [str(info.get("name","GunBoy")),int(info.get("player_count",1))])
	if was_in_room:
		room_updated.emit(info)
	else:
		room_joined.emit(info)

@rpc("authority","call_remote","unreliable_ordered")
func client_world_state(state: Dictionary) -> void:
	world_state_received.emit(state)

@rpc("authority","call_remote","reliable")
func client_match_result(result: Dictionary) -> void:
	match_result_received.emit(result)

@rpc("authority","call_remote","reliable")
func client_server_message(message: String) -> void:
	status_changed.emit(message)

@rpc("authority","call_remote","reliable")
func client_room_list(rooms: Array) -> void:
	room_list_received.emit(rooms)
