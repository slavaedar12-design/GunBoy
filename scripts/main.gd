extends Node3D
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BOT_SCRIPT = preload("res://scripts/bot.gd")
const PICKUP_SCRIPT = preload("res://scripts/pickup.gd")
const MENU_SCRIPT = preload("res://scripts/menu.gd")
const MOBILE_SCRIPT = preload("res://scripts/mobile_controls.gd")
const REMOTE_SCRIPT = preload("res://scripts/remote_avatar.gd")
const MINIMAP_SCRIPT = preload("res://scripts/minimap.gd")
const MAP_SCENES = [preload("res://scenes/maps/desert.tscn"), preload("res://scenes/maps/city.tscn"), preload("res://scenes/maps/inferno.tscn"), preload("res://scenes/maps/factory.tscn"), preload("res://scenes/maps/winter.tscn"), preload("res://scenes/maps/urban.tscn"), preload("res://scenes/maps/vertical.tscn"), preload("res://scenes/maps/neon.tscn")]
var player: CharacterBody3D
var score := 0
var kills := 0
var match_time := 300.0
var game_mode := "Тренировка"
var hud: Label
var status_label: Label
var bot_count := 6
var round_over := false
var pickup_timer := 0.0
var menu_ui: CanvasLayer
var map_root: Node3D
var map_index := 0
var map_name := "Старый квартал"
var sun_light: DirectionalLight3D
var bot_difficulty := 2
var team_scores := {"blue":0,"red":0}
var bomb_planted := false
var bomb_timer := 35.0
var bomb_position := Vector3.ZERO
var bomb_visual: MeshInstance3D
var remote_avatars: Dictionary = {}
var online_room_id := ""
var online_mode := "Обычный 5v5"
var network_kills := 0
var network_deaths := 0
var scoreboard_panel: PanelContainer
var scoreboard_label: Label
var scoreboard_refresh_timer := 0.0

func _ready() -> void:
	add_to_group("game_manager")
	randomize()
	_build_environment()
	_build_arena()
	_spawn_player()
	_spawn_bots()
	_spawn_pickups()
	_build_hud()
	_build_menu()
	if not NetworkClient.room_joined.is_connected(_on_network_room_joined):
		NetworkClient.room_joined.connect(_on_network_room_joined)
	if not NetworkClient.room_updated.is_connected(_on_network_room_updated):
		NetworkClient.room_updated.connect(_on_network_room_updated)
	if not NetworkClient.world_state_received.is_connected(_on_network_world_state):
		NetworkClient.world_state_received.connect(_on_network_world_state)
	if not NetworkClient.match_result_received.is_connected(_on_network_match_result):
		NetworkClient.match_result_received.connect(_on_network_match_result)

func _process(delta: float) -> void:
	if bomb_planted and not round_over:
		bomb_timer = maxf(0.0,bomb_timer-delta)
		if bomb_timer <= 0.0:
			bomb_planted = false
			round_over = true
			ProfileData.finish_match(game_mode == "Закладка бомбы",game_mode,kills)
			status_label.text = "БОМБА ВЗОРВАНА — ПОБЕДА АТАКУЮЩИХ"
	if not ["Тренировка","Свободная тренировка","Тренировка стрельбы","Онлайн"].has(game_mode) and not round_over:
		match_time = maxf(0.0, match_time - delta)
		if match_time <= 0.0:
			round_over = true
			var won := false
			if game_mode in ["Командный бой","Дуэль 1 на 1"]:
				won = int(team_scores["blue"]) > int(team_scores["red"])
			elif game_mode == "Защита бомбы":
				won = true
			ProfileData.finish_match(won,game_mode,kills)
			status_label.text = "ВРЕМЯ ВЫШЛО — %s — F5: новый раунд" % ("ПОБЕДА" if won else "ПОРАЖЕНИЕ")
	if game_mode != "Онлайн":
		pickup_timer -= delta
		if pickup_timer <= 0.0:
			pickup_timer = 18.0
			_spawn_pickup()
	if is_instance_valid(scoreboard_panel) and scoreboard_panel.visible:
		scoreboard_refresh_timer -= delta
		if scoreboard_refresh_timer <= 0.0:
			scoreboard_refresh_timer = 0.5
			_refresh_scoreboard()
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_TAB:
		if event.pressed:
			_refresh_scoreboard()
			if is_instance_valid(scoreboard_panel):
				scoreboard_panel.visible = true
		elif is_instance_valid(scoreboard_panel):
			scoreboard_panel.visible = false
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not get_tree().paused:
		menu_ui.open()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			handle_bomb_interaction()
			return
		match event.keycode:
			KEY_F1: start_mode("Тренировка")
			KEY_F2: start_mode("Бой насмерть")
			KEY_F3: start_mode("Бой с ботами")
			KEY_F4: start_mode("Командный бой")
			KEY_F6: start_mode("Закладка бомбы")
			KEY_F7: start_mode("Защита бомбы")
			KEY_F8: start_mode("Дуэль 1 на 1")
			KEY_F9: start_mode("Тренировка стрельбы")
			KEY_F10: start_mode("Свободная тренировка")
			KEY_F5: restart_round()
			KEY_M: _build_arena_variant()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.78)
	env.ambient_light_energy = 0.7
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun_light = sun
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = str(ProfileData.settings.get("quality","Performance")) == "High Quality"
	add_child(sun)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	mesh.mesh = shape_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

func apply_quality_settings() -> void:
	if is_instance_valid(sun_light):
		sun_light.shadow_enabled = str(ProfileData.settings.get("quality","Performance")) == "High Quality"

func _build_arena() -> void:
	_load_map(0)

func change_map(index: int) -> void:
	if NetworkClient.is_online():
		return
	_load_map(clampi(index,0,MAP_SCENES.size()-1))
	if is_instance_valid(player):
		player.respawn()
	for node in get_tree().get_nodes_in_group("bots"):
		node.queue_free()
	for node in get_tree().get_nodes_in_group("pickups"):
		node.queue_free()
	_spawn_bots()
	_spawn_pickups()

func _build_arena_variant() -> void:
	if NetworkClient.is_online():
		return
	_load_map((map_index + 1) % MAP_SCENES.size())
	if is_instance_valid(player):
		player.respawn()
	for node in get_tree().get_nodes_in_group("bots"):
		node.queue_free()
	for node in get_tree().get_nodes_in_group("pickups"):
		node.queue_free()
	_spawn_bots()
	_spawn_pickups()

func _load_map(index: int) -> void:
	map_index = index
	if is_instance_valid(map_root):
		remove_child(map_root)
		map_root.queue_free()
	map_root = MAP_SCENES[map_index].instantiate()
	add_child(map_root)
	map_name = str(map_root.get("map_name"))
	if is_instance_valid(status_label):
		status_label.text = "КАРТА: %s" % map_name

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = get_player_spawn_position("blue")
	add_child(player)

func _spawn_bots() -> void:
	if game_mode == "Онлайн":
		return
	for i in range(bot_count):
		_spawn_bot(i)

func _spawn_bot(index: int) -> void:
	var bot := CharacterBody3D.new()
	bot.name = "Bot_%d" % index
	bot.set_script(BOT_SCRIPT)
	if game_mode == "Командный бой":
		bot.set("team","red" if index % 2 == 0 else "blue")
	elif game_mode == "Защита бомбы":
		bot.set("team","blue")
	else:
		bot.set("team","red")
	var spawn_z := -17.0 if str(bot.get("team")) == "red" else 13.0
	bot.position = get_player_spawn_position(str(bot.get("team")))
	add_child(bot)

func get_player_spawn_position(team_name: String = "blue") -> Vector3:
	var candidates: Array[Node3D] = []
	for marker in get_tree().get_nodes_in_group("spawn_points"):
		if not (marker is Node3D):
			continue
		var point: Node3D = marker
		if (team_name == "blue" and point.global_position.z > 0.0) or (team_name == "red" and point.global_position.z < 0.0):
			candidates.append(point)
	if candidates.is_empty():
		return Vector3(0,1,16 if team_name == "blue" else -16)
	var chosen: Node3D = candidates[randi() % candidates.size()]
	return chosen.global_position + Vector3(randf_range(-1.0,1.0),0.95,randf_range(-1.0,1.0))

func _spawn_pickups() -> void:
	for i in range(6):
		_spawn_pickup()

func _spawn_pickup() -> void:
	var pickup := Area3D.new()
	pickup.set_script(PICKUP_SCRIPT)
	var types := ["ammo", "health", "armor", "grenade"]
	pickup.pickup_type = types[randi() % types.size()]
	pickup.amount = 30 if pickup.pickup_type == "ammo" else (1 if pickup.pickup_type == "grenade" else 35)
	pickup.position = Vector3(randf_range(-17, 17), 0.65, randf_range(-17, 17))
	add_child(pickup)

func register_kill() -> void:
	kills += 1
	ProfileData.add_kill(true)
	score += 100
	if game_mode == "Командный бой":
		team_scores["blue"] += 1
		_check_team_score()
	if game_mode == "Бой насмерть" and kills >= 20:
		round_over = true
		ProfileData.finish_match(true,game_mode,kills)
		status_label.text = "ПОБЕДА! 20 ФРАГОВ — F5: новый раунд"

func register_bot_kill(attacker_team: String, victim_team: String, attacker_is_player: bool = false) -> void:
	if attacker_team == victim_team:
		return
	if game_mode in ["Командный бой","Дуэль 1 на 1"]:
		team_scores[attacker_team] += 1
		if attacker_is_player:
			kills += 1
			ProfileData.add_kill(false)
			score += 100
		_check_team_score()
	elif attacker_is_player:
		kills += 1
		ProfileData.add_kill(true)
		score += 100
		if game_mode == "Бой насмерть" and kills >= 20:
			round_over = true
			ProfileData.finish_match(true,game_mode,kills)
			status_label.text = "ПОБЕДА! 20 ФРАГОВ — F5: новый раунд"

func _check_team_score() -> void:
	var score_limit := 10 if game_mode == "Дуэль 1 на 1" else 30
	if int(team_scores["blue"]) >= score_limit or int(team_scores["red"]) >= score_limit:
		round_over = true
		var blue_won := int(team_scores["blue"]) > int(team_scores["red"])
		var winner := "СИНЯЯ" if blue_won else "КРАСНАЯ"
		ProfileData.finish_match(blue_won,game_mode,kills)
		status_label.text = "ПОБЕДА: %s — F5: новый матч" % winner

func get_nearest_bomb_site(from: Vector3) -> Vector3:
	var site_a := Vector3(-13,0,-12)
	var site_b := Vector3(13,0,-12)
	return site_a if from.distance_to(site_a) < from.distance_to(site_b) else site_b

func handle_bomb_interaction() -> void:
	if game_mode != "Закладка бомбы" and game_mode != "Защита бомбы":
		return
	if not bomb_planted:
		if game_mode == "Закладка бомбы" and player.global_position.distance_to(get_nearest_bomb_site(player.global_position)) < 3.5:
			plant_bomb(player.global_position)
	else:
		if game_mode == "Защита бомбы" and player.global_position.distance_to(bomb_position) < 3.0:
			defuse_bomb("player")

func plant_bomb(position: Vector3) -> void:
	if bomb_planted or round_over:
		return
	bomb_planted = true
	bomb_timer = 35.0
	bomb_position = position
	bomb_position.y = 0.35
	bomb_visual = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.45,0.25,0.3)
	bomb_visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.85,0.12,0.08)
	material.emission_enabled = true
	material.emission = Color(0.9,0.08,0.04)
	bomb_visual.material_override = material
	bomb_visual.position = bomb_position
	add_child(bomb_visual)
	status_label.text = "БОМБА УСТАНОВЛЕНА — %d СЕК. До взрыва" % int(bomb_timer)

func defuse_bomb(source: String) -> void:
	if not bomb_planted or round_over:
		return
	bomb_planted = false
	round_over = true
	if is_instance_valid(bomb_visual):
		bomb_visual.queue_free()
	ProfileData.finish_match(game_mode == "Защита бомбы",game_mode,kills)
	status_label.text = "БОМБА ОБЕЗВРЕЖЕНА (%s) — ПОБЕДА ЗАЩИТНИКОВ" % source


func register_player_death() -> void:
	ProfileData.add_death()
	if game_mode == "Командный бой":
		team_scores["red"] += 1
		_check_team_score()
	elif game_mode == "Дуэль 1 на 1":
		team_scores["red"] += 1
		_check_team_score()
	if ["Тренировка","Свободная тренировка","Тренировка стрельбы"].has(game_mode):
		status_label.text = "ВОЗРОЖДЕНИЕ ЧЕРЕЗ 1.5 СЕКУНДЫ"
		await get_tree().create_timer(1.5).timeout
		if is_instance_valid(player):
			player.respawn()
		return
	status_label.text = "ТЫ УСТРАНЁН — возрождение через 3 секунды"
	await get_tree().create_timer(3.0).timeout
	if is_instance_valid(player) and not round_over:
		player.respawn()

func start_mode(mode: String) -> void:
	if mode != "Онлайн" and NetworkClient.is_online():
		NetworkClient.disconnect_from_server()
	if mode == "Онлайн" and map_index != 0:
		_load_map(0)
	game_mode = mode
	match mode:
		"Онлайн", "Свободная тренировка": bot_count = 0
		"Дуэль 1 на 1": bot_count = 1
		"Тренировка стрельбы": bot_count = 5
		"Командный бой": bot_count = 8
		_: bot_count = 6
	if is_instance_valid(player):
		if mode == "Защита бомбы":
			player.set("team","red")
		elif mode != "Онлайн":
			player.set("team","blue")
	restart_round(mode == "Онлайн")

func restart_round(force_online_start: bool = false) -> void:
	if NetworkClient.is_online() and game_mode == "Онлайн" and not force_online_start:
		if is_instance_valid(status_label):
			status_label.text = "ОНЛАЙН: раунд управляется сервером"
		return
	kills = 0
	score = 0
	team_scores = {"blue":0,"red":0}
	bomb_planted = false
	bomb_timer = 35.0
	if is_instance_valid(bomb_visual):
		bomb_visual.queue_free()
	match_time = 300.0
	round_over = false
	for node in get_tree().get_nodes_in_group("bots"):
		node.queue_free()
	for node in get_tree().get_nodes_in_group("pickups"):
		node.queue_free()
	if is_instance_valid(player):
		player.respawn()
	for i in range(bot_count):
		_spawn_bot(i)
	if game_mode != "Онлайн":
		_spawn_pickups()
	if is_instance_valid(status_label):
		status_label.text = "ОНЛАЙН: %s" % online_room_id if game_mode == "Онлайн" else "РЕЖИМ: %s" % game_mode

func _on_network_room_joined(info: Dictionary) -> void:
	online_room_id = str(info.get("id",""))
	online_mode = str(info.get("mode","Обычный 5v5"))
	if is_instance_valid(status_label):
		status_label.text = "ОНЛАЙН • КОМНАТА %s • ИГРОКОВ: %d" % [online_room_id,int(info.get("player_count",1))]

func _on_network_room_updated(info: Dictionary) -> void:
	online_room_id = str(info.get("id",online_room_id))
	online_mode = str(info.get("mode",online_mode))
	if bool(info.get("started",false)) and round_over:
		round_over = false
		kills = 0
		score = 0
		team_scores = {"blue":0,"red":0}
		network_kills = 0
		network_deaths = 0
		match_time = float(info.get("time_left",300.0))
		if is_instance_valid(player):
			player.respawn()
	if is_instance_valid(status_label):
		status_label.text = "ОНЛАЙН • КОМНАТА %s • ИГРОКОВ: %d" % [online_room_id,int(info.get("player_count",1))]

func _on_network_world_state(state: Dictionary) -> void:
	match_time = float(state.get("time_left",match_time))
	var seen: Array[String] = []
	var scoreboard_members: Array = []
	if state.has("scores"):
		team_scores = state.get("scores")
	if state.has("time_left"):
		match_time = float(state.get("time_left",match_time))
	for data in state.get("players",[]):
		var peer_id := str(data.get("id",""))
		if peer_id == str(multiplayer.get_unique_id()):
			var own_player := get_tree().get_first_node_in_group("player")
			if is_instance_valid(own_player):
				var server_position: Vector3 = data.get("position",own_player.global_position)
				if own_player.global_position.distance_to(server_position) > 1.5:
					own_player.global_position = server_position
				own_player.health = int(data.get("health",own_player.health))
			kills = int(data.get("kills",kills))
			var server_kills := int(data.get("kills",network_kills))
			var server_deaths := int(data.get("deaths",network_deaths))
			if server_kills > network_kills:
				for kill_index in range(server_kills-network_kills):
					ProfileData.add_kill(true)
			if server_deaths > network_deaths:
				for death_index in range(server_deaths-network_deaths):
					ProfileData.add_death()
			network_kills = server_kills
			network_deaths = server_deaths
			continue
		scoreboard_members.append({"id":peer_id,"nickname":str(data.get("nickname","Player")),"team":str(data.get("team","red")),"kills":int(data.get("kills",0))})
		seen.append(peer_id)
		if not remote_avatars.has(peer_id):
			var avatar := Node3D.new()
			avatar.set_script(REMOTE_SCRIPT)
			add_child(avatar)
			remote_avatars[peer_id] = avatar
		remote_avatars[peer_id].apply_state(data)
	if NetworkClient.is_online():
		var own_data := {}
		for data in state.get("players",[]):
			if str(data.get("id","")) == str(multiplayer.get_unique_id()):
				own_data = {"id":str(data.get("id","")),"nickname":ProfileData.nickname,"team":str(data.get("team","blue")),"kills":int(data.get("kills",0))}
				break
		if not own_data.is_empty():
			scoreboard_members.append(own_data)
		NetworkClient.room_info["players"] = scoreboard_members
	for peer_id in remote_avatars.keys():
		if not seen.has(str(peer_id)):
			remote_avatars[peer_id].queue_free()
			remote_avatars.erase(peer_id)

func _on_network_match_result(result: Dictionary) -> void:
	round_over = true
	var winner := str(result.get("winner",""))
	var won := winner == str(player.get("team"))
	var match_kills := int(result.get("kills",kills))
	if winner != "draw":
		ProfileData.finish_match(won,online_mode,match_kills)
	status_label.text = "ОНЛАЙН-МАТЧ ЗАВЕРШЁН — победитель: %s" % str(result.get("winner","?"))

func _build_menu() -> void:
	menu_ui = MENU_SCRIPT.new()
	menu_ui.manager = self
	add_child(menu_ui)
	menu_ui.open()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(22, 18)
	hud.add_theme_font_size_override("font_size", 17)
	hud.add_theme_color_override("font_color", Color(0.92, 0.96, 1))
	layer.add_child(hud)
	status_label = Label.new()
	status_label.position = Vector2(22, 145)
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color(0.5, 0.9, 1))
	layer.add_child(status_label)
	var cross := Label.new()
	cross.text = "+"
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-8, -20)
	cross.add_theme_font_size_override("font_size", 32)
	cross.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(cross)
	var mobile_controls := MOBILE_SCRIPT.new()
	layer.add_child(mobile_controls)
	var minimap := MINIMAP_SCRIPT.new()
	layer.add_child(minimap)
	scoreboard_panel = PanelContainer.new()
	scoreboard_panel.set_anchors_preset(Control.PRESET_CENTER)
	scoreboard_panel.position = Vector2(-310,-220)
	scoreboard_panel.custom_minimum_size = Vector2(620,440)
	scoreboard_panel.visible = false
	layer.add_child(scoreboard_panel)
	scoreboard_label = Label.new()
	scoreboard_label.add_theme_font_size_override("font_size",18)
	scoreboard_label.add_theme_color_override("font_color",Color(0.9,0.95,1.0))
	scoreboard_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	scoreboard_panel.add_child(scoreboard_label)
	status_label.text = "F1 Тренировка | F2 Бой насмерть | F3 Боты | F4 Команды | F6 Атака | F7 Защита | E Бомба | TAB Таблица | F5 Рестарт | M Карта"
	_update_hud()

func _refresh_scoreboard() -> void:
	if not is_instance_valid(scoreboard_label):
		return
	var lines: Array[String] = [
		"GUNBOY  •  ТАБЛИЦА ИГРОКОВ",
		"Режим: %s    Карта: %s" % [game_mode,map_name],
		"СИНИЕ: %d       КРАСНЫЕ: %d" % [int(team_scores["blue"]),int(team_scores["red"])],
		""
	]
	if NetworkClient.is_online():
		var online_members: Array = NetworkClient.room_info["players"] if NetworkClient.room_info.has("players") else []
		for member in online_members:
			lines.append("%-7s  %-20s  Фраги: %d" % [str(member.get("team","?")).to_upper(),str(member.get("nickname","Player")),int(member.get("kills",0))])
	else:
		lines.append("BLUE   %-20s  Фраги: %d" % [ProfileData.nickname,kills])
		for bot in get_tree().get_nodes_in_group("bots"):
			lines.append("%-7s  %-20s  HP: %d" % [str(bot.get("team")).to_upper(),str(bot.name),int(bot.get("health"))])
	if lines.size() <= 4:
		lines.append("Ожидание игроков...")
	scoreboard_label.text = "\n".join(lines)

func _update_hud() -> void:
	if not is_instance_valid(hud) or not is_instance_valid(player):
		return
	var time_text := "∞" if game_mode == "Тренировка" else "%02d:%02d" % [int(match_time) / 60, int(match_time) % 60]
	hud.text = "GUNBOY  •  %s  •  %s  •  %s\nКомната: %s\nФраги: %d   Очки: %d   Команды: %d : %d\nЗдоровье: %d   Броня: %d\nОружие: %s   Патроны: %d / %d   Гранаты: %d" % [game_mode, time_text, map_name, online_room_id, kills, score, int(team_scores["blue"]), int(team_scores["red"]), player.health, player.armor, player.weapon_name, player.ammo, player.reserve, player.grenades]

