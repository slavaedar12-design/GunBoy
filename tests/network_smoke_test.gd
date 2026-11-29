extends Node

var test_action := ""
var test_passed := false
const ROOM_FILE := "/tmp/gunboy-ci-room-id.txt"

func _ready() -> void:
	test_action = OS.get_environment("GUNBOY_TEST_ACTION")
	NetworkClient.room_joined.connect(_on_room_joined)
	NetworkClient.room_updated.connect(_on_room_updated)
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
	await get_tree().create_timer(15.0).timeout
	if not test_passed:
		_fail("Timed out waiting for a two-player started room")

func _on_room_joined(info: Dictionary) -> void:
	if test_action == "create":
		var room_id := str(info.get("id",""))
		if room_id.is_empty():
			_fail("Server returned an empty room id")
			return
		var file := FileAccess.open_absolute(ROOM_FILE,FileAccess.WRITE)
		if file == null:
			_fail("Could not write room id for the second client")
			return
		file.store_string(room_id)
		file.close()
		print("ROOM_CREATED:%s" % room_id)
	_check_started(info)

func _on_room_updated(info: Dictionary) -> void:
	_check_started(info)

func _check_started(info: Dictionary) -> void:
	var players: Array = info.get("players",[])
	if bool(info.get("started",false)) and players.size() >= 2:
		test_passed = true
		print("GunBoy 1v1 room-start smoke test passed")
		await get_tree().create_timer(1.0).timeout
		NetworkClient.disconnect_from_server()
		get_tree().quit(0)

func _on_status_changed(message: String) -> void:
	print("NETWORK: %s" % message)

func _fail(message: String) -> void:
	push_error(message)
	NetworkClient.disconnect_from_server()
	get_tree().quit(1)
