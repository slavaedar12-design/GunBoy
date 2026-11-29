extends Node

var peer: ENetMultiplayerPeer
var rooms: Dictionary = {}
var players: Dictionary = {}
var next_room_number := 1
var broadcast_timer := 0.0
const MAX_ROOM_SIZE := 10
const MATCH_FRAG_LIMIT := 20
const WEAPON_STATS := {
	"rifle_ak":{"damage":34,"rate":0.105,"range":120.0},
	"pistol_glock":{"damage":21,"rate":0.19,"range":65.0},
	"sniper_awp":{"damage":100,"rate":1.05,"range":220.0},
	"pistol_deagle":{"damage":52,"rate":0.38,"range":85.0},
	"pistol_usp":{"damage":29,"rate":0.24,"range":75.0},
	"pistol_p250":{"damage":32,"rate":0.22,"range":70.0},
	"pistol_revolver":{"damage":68,"rate":0.55,"range":100.0},
	"smg_mp5":{"damage":25,"rate":0.075,"range":65.0},
	"smg_ump":{"damage":31,"rate":0.105,"range":70.0},
	"smg_p90":{"damage":23,"rate":0.065,"range":65.0},
	"smg_mac10":{"damage":24,"rate":0.06,"range":50.0},
	"rifle_m4":{"damage":31,"rate":0.095,"range":130.0},
	"rifle_famas":{"damage":29,"rate":0.09,"range":115.0},
	"rifle_aug":{"damage":32,"rate":0.10,"range":145.0},
	"rifle_scar":{"damage":36,"rate":0.12,"range":140.0},
	"sniper_svd":{"damage":78,"rate":0.48,"range":190.0},
	"sniper_scout":{"damage":75,"rate":0.72,"range":180.0},
	"shotgun_spas":{"damage":15,"rate":0.72,"range":28.0},
	"shotgun_m1014":{"damage":13,"rate":0.58,"range":25.0},
	"rifle_burst":{"damage":28,"rate":0.085,"range":120.0},
	"knife_default":{"damage":55,"rate":0.55,"range":2.6},
	"pistol_fiveseven":{"damage":27,"rate":0.16,"range":78.0},
	"smg_mp7":{"damage":26,"rate":0.07,"range":72.0},
	"rifle_m4a4":{"damage":32,"rate":0.095,"range":130.0},
	"rifle_galil":{"damage":30,"rate":0.10,"range":112.0},
	"rifle_sg553":{"damage":33,"rate":0.105,"range":145.0},
	"sniper_scar20":{"damage":70,"rate":0.28,"range":210.0}
}

func _ready() -> void:
	var port := int(OS.get_environment("GUNBOY_PORT"))
	if port <= 0:
		port = 2456
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(port,32)
	if error != OK:
		push_error("GunBoy server could not listen on UDP %d: %s" % [port,error_string(error)])
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	print("GunBoy dedicated server listening on UDP %d" % port)

func _process(delta: float) -> void:
	broadcast_timer += delta
	_process_room_restarts()
	if broadcast_timer >= 0.1:
		broadcast_timer = 0.0
		_broadcast_world_states()

func _arena_obstacles() -> Array[Dictionary]:
	return [
		{"center":Vector3(0,-0.5,0),"size":Vector3(48,1,48)},
		{"center":Vector3(0,2,-24),"size":Vector3(48,4,1)},
		{"center":Vector3(0,2,24),"size":Vector3(48,4,1)},
		{"center":Vector3(-24,2,0),"size":Vector3(1,4,48)},
		{"center":Vector3(24,2,0),"size":Vector3(1,4,48)},
		{"center":Vector3(-15,1,-13),"size":Vector3(8,2,7)},
		{"center":Vector3(15,1,-13),"size":Vector3(8,2,7)},
		{"center":Vector3(-15,1,13),"size":Vector3(8,2,7)},
		{"center":Vector3(15,1,13),"size":Vector3(8,2,7)},
		{"center":Vector3(-7,1,-2),"size":Vector3(4,2,3)},
		{"center":Vector3(7,1,2),"size":Vector3(4,2,3)},
		{"center":Vector3(0,1,-12),"size":Vector3(4,2,3)},
		{"center":Vector3(0,1,12),"size":Vector3(4,2,3)},
		{"center":Vector3(-12,1,0),"size":Vector3(4,2,3)},
		{"center":Vector3(12,1,0),"size":Vector3(4,2,3)},
		{"center":Vector3(0,2,0),"size":Vector3(6,4,5)}
	]

func _ray_box_distance(origin: Vector3, direction: Vector3, center: Vector3, box_size: Vector3, max_distance: float) -> float:
	var t_min := 0.0
	var t_max := max_distance
	for axis in range(3):
		var relative_origin := origin[axis]-center[axis]
		var component := direction[axis]
		var half_extent := box_size[axis]*0.5
		if absf(component) < 0.00001:
			if relative_origin < -half_extent or relative_origin > half_extent:
				return max_distance
		else:
			var first := (-half_extent-relative_origin)/component
			var second := (half_extent-relative_origin)/component
			if first > second:
				var swap := first
				first = second
				second = swap
			t_min = maxf(t_min,first)
			t_max = minf(t_max,second)
			if t_max < t_min:
				return max_distance
	if t_min >= 0.0:
		return t_min
	return t_max if t_max >= 0.0 else max_distance

func _nearest_arena_blocker(origin: Vector3, direction: Vector3, max_distance: float) -> float:
	var nearest := max_distance
	for obstacle in _arena_obstacles():
		var hit_distance := _ray_box_distance(origin,direction,obstacle.center,obstacle.size,nearest)
		if hit_distance < nearest:
			nearest = hit_distance
	return nearest

func _position_blocked(position: Vector3) -> bool:
	for obstacle in _arena_obstacles():
		var half: Vector3 = obstacle.size*0.5
		var center: Vector3 = obstacle.center
		var horizontal_overlap := absf(position.x-center.x) < half.x+0.42 and absf(position.z-center.z) < half.z+0.42
		var vertical_overlap := position.y+0.9 > center.y-half.y and position.y-0.9 < center.y+half.y
		if horizontal_overlap and vertical_overlap:
			return true
	return false

func _process_room_restarts() -> void:
	var now := _now()
	for room_id in rooms.keys():
		var room: Dictionary = rooms[room_id]
		if bool(room.started):
			continue
		var restart_at := float(room.get("restart_at",0.0))
		if restart_at <= 0.0:
			continue
		if room.players.size() < _required_players(room):
			room.restart_at = 0.0
			rooms[room_id] = room
			continue
		if now >= restart_at:
			room.started = true
			room.started_at = now
			room.restart_at = 0.0
			room.scores = {"blue":0,"red":0}
			_assign_teams(room)
			rooms[room_id] = room
			_broadcast_room_info(str(room_id))

func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0

func _create_room_for(peer_id: int, room_name: String, nickname: String, mode: String, rating: int) -> void:
	var room_id := "GB-%04d" % next_room_number
	next_room_number += 1
	rooms[room_id] = {"id":room_id,"name":room_name,"mode":mode,"players":[],"started":false,"scores":{"blue":0,"red":0},"started_at":0.0,"restart_at":0.0,"created":_now()}
	_join_room(peer_id,room_id,nickname,rating)

func _join_room(peer_id: int, room_id: String, nickname: String, rating: int) -> void:
	if not rooms.has(room_id):
		rpc_id(peer_id,"client_server_message","Комната не найдена")
		return
	var room: Dictionary = rooms[room_id]
	if room.players.size() >= _room_capacity(room):
		rpc_id(peer_id,"client_server_message","Комната заполнена")
		return
	if players.has(peer_id):
		_leave_peer(peer_id)
	var team := "blue" if room.players.size() % 2 == 0 else "red"
	players[peer_id] = {
		"nickname":nickname.substr(0,20),
		"room_id":room_id,
		"position":Vector3(0,1,18 if team == "blue" else -18),
		"yaw":0.0,
		"pitch":0.0,
		"health":100,
		"kills":0,
		"deaths":0,
		"rating":rating,
		"team":team,
		"last_state":_now(),
		"last_shot":0.0
	}
	room.players.append(peer_id)
	if room.players.size() >= _required_players(room):
		room.started = true
		room.started_at = _now()
		_assign_teams(room)
	_broadcast_room_info(room_id)

func _assign_teams(room: Dictionary) -> void:
	for i in range(room.players.size()):
		var peer_id: int = room.players[i]
		if players.has(peer_id):
			players[peer_id].team = "blue" if i % 2 == 0 else "red"
			players[peer_id].position = Vector3(randf_range(-4,4),1,18 if i % 2 == 0 else -18)

func _broadcast_room_info(room_id: String) -> void:
	if not rooms.has(room_id):
		return
	var room: Dictionary = rooms[room_id]
	var snapshot := _room_snapshot(room)
	for peer_id in room.players:
		rpc_id(peer_id,"client_room_joined",snapshot)

func _room_snapshot(room: Dictionary) -> Dictionary:
	var members: Array = []
	for peer_id in room.players:
		if players.has(peer_id):
			var p: Dictionary = players[peer_id]
			members.append({"id":peer_id,"nickname":p.nickname,"team":p.team,"kills":p.kills,"position":p.position})
	return {"id":room.id,"name":room.name,"player_count":room.players.size(),"started":room.started,"mode":room.mode,"time_left":maxf(0.0,300.0-(_now()-float(room.get("started_at",_now())))),"players":members}

func _leave_peer(peer_id: int) -> void:
	if not players.has(peer_id):
		return
	var room_id: String = players[peer_id].room_id
	players.erase(peer_id)
	if rooms.has(room_id):
		rooms[room_id].players.erase(peer_id)
		if rooms[room_id].players.is_empty():
			rooms.erase(room_id)
		else:
			rooms[room_id].started = rooms[room_id].players.size() >= _required_players(rooms[room_id])
			if not rooms[room_id].started:
				rooms[room_id].restart_at = 0.0
			_broadcast_room_info(room_id)

func _on_peer_disconnected(peer_id: int) -> void:
	_leave_peer(peer_id)

func _broadcast_world_states() -> void:
	for room_id in rooms:
		var room: Dictionary = rooms[room_id]
		if not room.started:
			continue
		if _now()-float(room.get("started_at",_now())) >= 300.0:
			var blue_score := int(room.scores.get("blue",0))
			var red_score := int(room.scores.get("red",0))
			var time_winner := "draw" if blue_score == red_score else ("blue" if blue_score > red_score else "red")
			_finish_match(room_id,time_winner)
			continue
		var snapshot := {"room_id":room_id,"players":[],"scores":room.scores,"time_left":maxf(0.0,300.0-(_now()-float(room.started_at)))}
		for peer_id in room.players:
			if players.has(peer_id):
				var p: Dictionary = players[peer_id]
				snapshot.players.append({
					"id":peer_id,
					"nickname":p.nickname,
					"team":p.team,
					"position":p.position,
					"yaw":p.yaw,
					"pitch":p.pitch,
					"health":p.health,
					"kills":p.kills,
					"deaths":p.deaths,
					"rating":p.rating
				})
		for peer_id in room.players:
			rpc_id(peer_id,"client_world_state",snapshot)

func _finish_match(room_id: String, winner: String) -> void:
	if not rooms.has(room_id):
		return
	var room: Dictionary = rooms[room_id]
	for peer_id in room.players:
		var player_data: Dictionary = players[peer_id]
		rpc_id(peer_id,"client_match_result",{"winner":winner,"room_id":room_id,"mode":room.mode,"kills":player_data.kills})
		player_data.kills = 0
		player_data.deaths = 0
		player_data.health = 100
		players[peer_id] = player_data
	room.started = false
	room.started_at = 0.0
	room.restart_at = _now()+8.0
	room.scores = {"blue":0,"red":0}
	for peer_id in room.players:
		if players.has(peer_id):
			var player_data: Dictionary = players[peer_id]
			player_data.position = Vector3(randf_range(-4,4),1,18 if player_data.team == "blue" else -18)
			player_data.last_state = _now()
			player_data.last_shot = 0.0
			players[peer_id] = player_data
	_broadcast_room_info(room_id)

@rpc("any_peer","call_remote","reliable")
func server_list_rooms() -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var public_rooms: Array = []
	for room_id in rooms:
		var room: Dictionary = rooms[room_id]
		public_rooms.append({
			"id":str(room_id),
			"name":str(room.get("name","GunBoy Room")),
			"mode":str(room.get("mode","Обычный 5v5")),
			"player_count":room.players.size(),
			"max_players":_room_capacity(room),
			"started":bool(room.started)
		})
	rpc_id(peer_id,"client_room_list",public_rooms)

@rpc("any_peer","call_remote","reliable")
func server_create_room(room_name: String, nickname: String, mode: String, rating: int) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	_create_room_for(peer_id,room_name.substr(0,28),nickname,mode,rating)

@rpc("any_peer","call_remote","reliable")
func server_join_room(room_id: String, nickname: String, rating: int) -> void:
	_join_room(multiplayer.get_remote_sender_id(),room_id,nickname,rating)

@rpc("any_peer","call_remote","reliable")
func server_quick_match(nickname: String, mode: String, rating: int) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	for room_id in rooms:
		var room: Dictionary = rooms[room_id]
		if str(room.mode) != mode or room.players.size() >= _room_capacity(room) or room.started:
			continue
		if mode == "Соревновательный 5v5" and room.players.size() > 0:
			var rating_sum := 0
			for member_id in room.players:
				rating_sum += int(players[member_id].rating)
			var average_rating := float(rating_sum)/float(room.players.size())
			if absf(average_rating-float(rating)) > 300.0:
				continue
		_join_room(peer_id,room_id,nickname,rating)
		return
	_create_room_for(peer_id,"Quick Match",nickname,mode,rating)

@rpc("any_peer","call_remote","reliable")
func server_leave_room() -> void:
	_leave_peer(multiplayer.get_remote_sender_id())

@rpc("any_peer","call_remote","unreliable_ordered")
func server_submit_state(position: Vector3, yaw: float, pitch: float) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not players.has(peer_id):
		return
	var p: Dictionary = players[peer_id]
	var now := _now()
	var elapsed := maxf(0.02,now-float(p.last_state))
	var old_position: Vector3 = p.position
	if absf(position.x) > 24.0 or absf(position.z) > 24.0 or position.y < -0.5 or position.y > 4.0:
		return
	if position.distance_to(old_position) > 18.0*elapsed+0.65:
		return
	if _position_blocked(position):
		return
	p.position = position
	p.yaw = yaw
	p.pitch = clampf(pitch,-1.5,1.5)
	p.last_state = now
	players[peer_id] = p

@rpc("any_peer","call_remote","reliable")
func server_submit_shot(origin: Vector3, direction: Vector3, weapon_id: String) -> void:
	var shooter_id := multiplayer.get_remote_sender_id()
	if not players.has(shooter_id):
		return
	var shooter: Dictionary = players[shooter_id]
	var room_id: String = shooter.room_id
	if not rooms.has(room_id) or not bool(rooms[room_id].started):
		return
	if not WEAPON_STATS.has(weapon_id):
		return
	var weapon: Dictionary = WEAPON_STATS[weapon_id]
	var now := _now()
	if origin.distance_to(shooter.position+Vector3.UP*0.62) > 2.5:
		return
	if now-float(shooter.last_shot) < float(weapon.rate)*0.8:
		return
	if direction.length() < 0.8 or direction.length() > 1.2:
		return
	shooter.last_shot = now
	players[shooter_id] = shooter
	var ray := direction.normalized()
	var best_target := -1
	var best_distance := _nearest_arena_blocker(origin,ray,float(weapon.range))
	for target_id in rooms[room_id].players:
		if target_id == shooter_id or not players.has(target_id):
			continue
		var target: Dictionary = players[target_id]
		if target.team == shooter.team:
			continue
		var offset: Vector3 = target.position+Vector3.UP*0.9-origin
		var along := offset.dot(ray)
		if along <= 0.0 or along >= best_distance:
			continue
		var perpendicular := (offset-ray*along).length()
		if perpendicular < 0.9:
			best_distance = along
			best_target = target_id
	if best_target > 0:
		var victim: Dictionary = players[best_target]
		victim.health -= int(weapon.damage)
		if victim.health <= 0:
			shooter.kills += 1
			victim.health = 100
			victim.deaths += 1
			victim.position = Vector3(randf_range(-4,4),1,18 if victim.team == "blue" else -18)
			players[shooter_id] = shooter
			players[best_target] = victim
			if str(rooms[room_id].mode) == "Дуэль 1 на 1":
				if shooter.kills >= 10:
					_finish_match(room_id,shooter.team)
			else:
				rooms[room_id].scores[shooter.team] += 1
				if int(rooms[room_id].scores[shooter.team]) >= 30:
					_finish_match(room_id,shooter.team)

@rpc("authority","call_remote","reliable")
func client_room_list(_rooms: Array) -> void:
	pass

@rpc("authority","call_remote","reliable")
func client_room_joined(_info: Dictionary) -> void:
	pass

@rpc("authority","call_remote","unreliable_ordered")
func client_world_state(_state: Dictionary) -> void:
	pass

@rpc("authority","call_remote","reliable")
func client_match_result(_result: Dictionary) -> void:
	pass

@rpc("authority","call_remote","reliable")
func client_server_message(_message: String) -> void:
	pass

func _room_capacity(room: Dictionary) -> int:
	return 2 if str(room.get("mode","")) == "Дуэль 1 на 1" else MAX_ROOM_SIZE

func _required_players(room: Dictionary) -> int:
	return 2 if str(room.get("mode","")) == "Дуэль 1 на 1" else MAX_ROOM_SIZE
