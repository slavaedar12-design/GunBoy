extends Node

var test_action := ""
var test_passed := false
var match_started := false
var latest_state: Dictionary = {}

func _ready() -> void:
	test_action = OS.get_environment("GUNBOY_TEST_ACTION")
	NetworkClient.room_joined.connect(_on_room_joined)
	NetworkClient.room_updated.connect(_on_room_updated)
	NetworkClient.world_state_received.connect(_on_world_state)
	NetworkClient.status_changed.connect(_on_status_changed)
	if test_action == "create":
		NetworkClient.connect_and_create("127.0.0.1",2456,"CI-Host","Дуэль 1 на 1")
	elif test_action == "join":
		var room_id := OS.get_environment("GUNBOY_ROOM_ID")
		if room_id.is_empty():
			_fail("GUNBOY_ROOM_ID is empty")
			return
		NetworkClient.connect_and_join("127.0.0.1",2456,room_id,"CI-Guest")
	else:
		_fail("Unknown GUNBOY_TEST_ACTION: %s" % test_action)
		return
	await get_tree().create_timer(25.0).timeout
	if not test_passed:
		_fail("Timed out waiting for an authoritative online hit")

func _on_room_joined(info: Dictionary) -> void:
	if test_action == "create":
		var room_id := str(info.get("id",""))
		if room_id.is_empty():
			_fail("Server returned an empty room id")
			return
		print("ROOM_CREATED:%s" % room_id)
	_check_started(info)

func _on_room_updated(info: Dictionary) -> void:
	_check_started(info)

func _check_started(info: Dictionary) -> void:
	var players: Array = info.get("players",[])
	if bool(info.get("started",false)) and players.size() >= 2 and not match_started:
		match_started = true
		print("GunBoy 1v1 room started; syncing test positions")
		_run_hit_test()

func _run_hit_test() -> void:
	var desired_position := Vector3(4,1,18) if test_action == "create" else Vector3(4,1,-18)
	var desired_yaw := 0.0 if test_action == "create" else PI
	var positions_synced := false
	for attempt in range(60):
		NetworkClient.send_player_state(desired_position,desired_yaw,0.0)
		await get_tree().create_timer(0.1).timeout
		if _both_test_positions_synced():
			positions_synced = true
			break
	if not positions_synced:
		_fail("Server did not accept both test player positions")
		return
	print("Both test players reached clear firing lane")
	if test_action == "create":
		await get_tree().create_timer(0.2).timeout
		NetworkClient.send_shot(Vector3(4,1.62,18),Vector3(0,0,-1),"rifle_ak")

func _both_test_positions_synced() -> bool:
	var blue_found := false
	var red_found := false
	for data in latest_state.get("players",[]):
		var position: Vector3 = data.get("position",Vector3.ZERO)
		var team := str(data.get("team",""))
		if team == "blue" and position.distance_to(Vector3(4,1,18)) < 0.5:
			blue_found = true
		elif team == "red" and position.distance_to(Vector3(4,1,-18)) < 0.5:
			red_found = true
	return blue_found and red_found

func _on_world_state(state: Dictionary) -> void:
	latest_state = state
	if test_passed:
		return
	var own_id := NetworkClient.multiplayer.get_unique_id()
	for data in state.get("players",[]):
		var peer_id := int(data.get("id",-1))
		var health := int(data.get("health",100))
		if health < 100 and ((test_action == "join" and peer_id == own_id) or (test_action == "create" and peer_id != own_id)):
			_complete()

func _complete() -> void:
	if test_passed:
		return
	test_passed = true
	print("GunBoy 1v1 authoritative hit smoke test passed")
	await get_tree().create_timer(0.5).timeout
	NetworkClient.disconnect_from_server()
	get_tree().quit(0)

func _on_status_changed(message: String) -> void:
	print("NETWORK: %s" % message)

func _fail(message: String) -> void:
	if test_passed:
		return
	push_error(message)
	NetworkClient.disconnect_from_server()
	get_tree().quit(1)
