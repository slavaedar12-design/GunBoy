extends Node

var joined := false

func _ready() -> void:
	NetworkClient.room_joined.connect(_on_room_joined)
	NetworkClient.status_changed.connect(_on_status_changed)
	NetworkClient.connect_and_create("127.0.0.1",2456,"CI-Network-Test","Дуэль 1 на 1")
	await get_tree().create_timer(10.0).timeout
	if not joined:
		push_error("Network smoke test timed out waiting for room_joined")
		NetworkClient.disconnect_from_server()
		get_tree().quit(1)

func _on_room_joined(info: Dictionary) -> void:
	joined = true
	print("GunBoy network smoke test passed; room=%s" % str(info.get("id","")))
	NetworkClient.disconnect_from_server()
	get_tree().quit(0)

func _on_status_changed(message: String) -> void:
	print("NETWORK: %s" % message)
