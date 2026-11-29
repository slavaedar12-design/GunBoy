extends CharacterBody3D

const GRENADE_SCRIPT = preload("res://scripts/grenade.gd")

var health := 100
var move_speed := 2.8
var attack_range := 28.0
var attack_timer := 0.0
var strafe_timer := 0.0
var strafe_dir := 1.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var team := "red"
var target: Node3D
var target_refresh := 0.0
var reload_timer := 0.0
var magazine := 24
var difficulty := 1
var navigation_agent: NavigationAgent3D
var defuse_timer := 0.0
var plant_timer := 0.0
var grenade_cooldown := 0.0
var cover_target := Vector3.ZERO
var cover_timer := 0.0
var heard_position := Vector3.ZERO
var hearing_timer := 0.0

func _ready() -> void:
	add_to_group("bots")
	var manager := get_tree().get_first_node_in_group("game_manager")
	if manager:
		difficulty = int(manager.get("bot_difficulty"))
	move_speed = [1.8,2.2,2.7,3.2,3.7][clampi(difficulty,0,4)]
	health = [75,85,100,115,130][clampi(difficulty,0,4)]
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82,0.19,0.13) if team == "red" else Color(0.12,0.38,0.9)
	mat.roughness = 0.58
	body_mesh.material_override = mat
	add_child(body_mesh)
	_build_character_details(mat.albedo_color)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	collision.shape = shape
	add_child(collision)
	navigation_agent = NavigationAgent3D.new()
	navigation_agent.path_desired_distance = 0.6
	navigation_agent.target_desired_distance = 1.3
	navigation_agent.radius = 0.42
	add_child(navigation_agent)
	target = _find_target()
	grenade_cooldown = randf_range(9.0,16.0)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	target_refresh -= delta
	grenade_cooldown -= delta
	hearing_timer = maxf(0.0,hearing_timer-delta)
	cover_timer = maxf(0.0,cover_timer-delta)
	if target_refresh <= 0.0 or not _is_enemy(target):
		target_refresh = 0.35
		target = _find_target()
	var manager := get_tree().get_first_node_in_group("game_manager")
	if manager and str(manager.get("game_mode")) == "Защита бомбы" and team == "blue" and not bool(manager.get("bomb_planted")):
		var site: Vector3 = manager.call("get_nearest_bomb_site",global_position)
		var to_site: Vector3 = site - global_position
		to_site.y = 0
		if to_site.length() < 2.8:
			plant_timer += delta
			if plant_timer >= 2.8:
				manager.call("plant_bomb",global_position)
				plant_timer = 0.0
		else:
			plant_timer = 0.0
			_move_toward(site, delta)
			return
	if manager and bool(manager.get("bomb_planted")) and team == "red":
		var bomb_pos: Vector3 = manager.get("bomb_position")
		var to_bomb := bomb_pos - global_position
		to_bomb.y = 0
		if to_bomb.length() < 2.0:
			defuse_timer += delta
			if defuse_timer >= 4.0:
				manager.call("defuse_bomb","bot")
				defuse_timer = 0.0
		else:
			defuse_timer = 0.0
			_move_toward(bomb_pos, delta)
			return
	if manager and str(manager.get("game_mode")) == "Тренировка стрельбы":
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	if not is_instance_valid(target):
		if hearing_timer > 0.0 and heard_position != Vector3.ZERO:
			_move_toward(heard_position,delta)
			return
		velocity.x = move_toward(velocity.x,0,move_speed)
		velocity.z = move_toward(velocity.z,0,move_speed)
		move_and_slide()
		return
	var to_target := target.global_position - global_position
	to_target.y = 0
	if not _has_line_of_sight(target) and hearing_timer > 0.0 and heard_position != Vector3.ZERO:
		_move_toward(heard_position,delta)
		return
	var distance := to_target.length()
	if health < 40 and cover_target == Vector3.ZERO:
		_choose_cover()
	if cover_target != Vector3.ZERO:
		var cover_distance := global_position.distance_to(cover_target)
		if cover_distance > 1.4:
			_move_toward(cover_target,delta)
			return
		elif cover_timer <= 0.0:
			cover_target = Vector3.ZERO
	if distance > 0.1:
		look_at(global_position + to_target, Vector3.UP)
	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(0.8,2.0)
		strafe_dir = -1.0 if randf() < 0.5 else 1.0
	var move_dir := Vector3.ZERO
	if distance > 10.0:
		move_dir = _path_direction(target.global_position, to_target)
	elif distance < 5.0:
		move_dir = -to_target.normalized()
	else:
		move_dir = global_transform.basis.x * strafe_dir * 0.7
	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed
	move_and_slide()
	attack_timer -= delta
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			magazine = 24
	if distance >= 7.0 and distance <= 18.0 and grenade_cooldown <= 0.0 and _has_line_of_sight(target):
		_throw_grenade_at(target)
	if distance < attack_range and attack_timer <= 0.0 and reload_timer <= 0.0 and _has_line_of_sight(target):
		if magazine <= 0:
			reload_timer = 1.8
		else:
			attack_timer = [1.7,1.3,0.95,0.72,0.52][clampi(difficulty,0,4)]
			magazine -= 1
			_fire_at_target(target)

func _is_enemy(candidate: Node3D) -> bool:
	if not is_instance_valid(candidate):
		return false
	if candidate == get_tree().get_first_node_in_group("player"):
		return team != str(candidate.get("team"))
	return candidate.is_in_group("bots") and str(candidate.get("team")) != team

func _find_target() -> Node3D:
	var nearest: Node3D
	var best_distance := INF
	var candidates: Array = []
	var player_node := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player_node):
		candidates.append(player_node)
	for bot in get_tree().get_nodes_in_group("bots"):
		if bot != self:
			candidates.append(bot)
	for candidate in candidates:
		if not _is_enemy(candidate):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = candidate
	return nearest

func _path_direction(destination: Vector3, direct_direction: Vector3) -> Vector3:
	if is_instance_valid(navigation_agent) and navigation_agent.get_navigation_map().is_valid():
		navigation_agent.target_position = destination
		if not navigation_agent.is_navigation_finished():
			var next_point := navigation_agent.get_next_path_position()
			var path := next_point - global_position
			path.y = 0
			if path.length() > 0.1:
				return path.normalized()
	var direction := direct_direction
	direction.y = 0
	if direction.length() < 0.1:
		return Vector3.ZERO
	direction = direction.normalized()
	var origin := global_position + Vector3.UP*0.7
	var space := get_world_3d().direct_space_state
	var forward_query := PhysicsRayQueryParameters3D.create(origin,origin+direction*1.8)
	forward_query.exclude = [self]
	if space.intersect_ray(forward_query).is_empty():
		return direction
	var left := direction.rotated(Vector3.UP,PI*0.5)
	var right := direction.rotated(Vector3.UP,-PI*0.5)
	var left_query := PhysicsRayQueryParameters3D.create(origin,origin+left*1.8+direction*0.5)
	left_query.exclude = [self]
	var right_query := PhysicsRayQueryParameters3D.create(origin,origin+right*1.8+direction*0.5)
	right_query.exclude = [self]
	var left_clear := space.intersect_ray(left_query).is_empty()
	var right_clear := space.intersect_ray(right_query).is_empty()
	if left_clear and right_clear:
		return (direction*0.35+(left if randf() < 0.5 else right)*0.9).normalized()
	if left_clear:
		return (direction*0.35+left*0.9).normalized()
	if right_clear:
		return (direction*0.35+right*0.9).normalized()
	return -direction

func _has_line_of_sight(candidate: Node3D) -> bool:
	if not is_instance_valid(candidate):
		return false
	var from := global_position + Vector3.UP * 0.65
	var to := candidate.global_position + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(from,to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == candidate

func _fire_at_target(candidate: Node3D) -> void:
	var from := global_position + Vector3.UP * 0.65
	var to := candidate.global_position + Vector3.UP * 0.5
	var spread: float = [0.12,0.09,0.065,0.04,0.022][clampi(difficulty,0,4)]
	AudioManager.play_3d("bot_shot",self,global_position,-9.0)
	var aim := (to-from).normalized()
	aim += Vector3(randf_range(-spread,spread),randf_range(-spread,spread),randf_range(-spread,spread))
	var query := PhysicsRayQueryParameters3D.create(from,from+aim.normalized()*attack_range)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider == candidate and candidate.has_method("take_damage"):
		var damage: int = int([3,5,7,9,12][clampi(difficulty,0,4)])
		if candidate.is_in_group("player"):
			var headshot := float(hit.position.y) > candidate.global_position.y+0.55
			candidate.take_damage(damage,team,headshot)
		else:
			candidate.take_damage(damage,team,false)

func _move_toward(destination: Vector3, delta: float) -> void:
	var direction := _path_direction(destination,destination-global_position)
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	move_and_slide()

func take_damage(amount: int, attacker_team: String = "blue", attacker_is_player: bool = false) -> void:
	health -= amount
	if health <= 0:
		var manager := get_tree().get_first_node_in_group("game_manager")
		if manager:
			manager.call("register_bot_kill",attacker_team,team,attacker_is_player)
		queue_free()
		if manager:
			manager.call_deferred("_spawn_bot",randi_range(0,int(manager.get("bot_count"))-1))

func _build_character_details(team_color: Color) -> void:
	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color(0.055,0.075,0.09)
	armor_mat.metallic = 0.35
	var team_mat := StandardMaterial3D.new()
	team_mat.albedo_color = team_color.lightened(0.12)
	team_mat.metallic = 0.18
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.55,0.38,0.27)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0,0.88,0)
	head.material_override = skin_mat
	add_child(head)
	_add_detail_box(Vector3(0,0.88,-0.19),Vector3(0.30,0.09,0.035),armor_mat)
	_add_detail_box(Vector3(0,0.13,-0.12),Vector3(0.58,0.43,0.22),team_mat)
	_add_detail_box(Vector3(0,0.13,0.14),Vector3(0.42,0.40,0.18),armor_mat)
	for side in [-1.0,1.0]:
		var shoulder := MeshInstance3D.new()
		var shoulder_mesh := SphereMesh.new()
		shoulder_mesh.radius = 0.17
		shoulder_mesh.height = 0.30
		shoulder.mesh = shoulder_mesh
		shoulder.position = Vector3(side*0.39,0.32,0)
		shoulder.material_override = team_mat
		add_child(shoulder)
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.105
		arm_mesh.height = 0.68
		arm.mesh = arm_mesh
		arm.position = Vector3(side*0.40,-0.02,-0.015)
		arm.rotation.z = side*0.16
		arm.material_override = armor_mat
		add_child(arm)
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.14
		leg_mesh.height = 0.72
		leg.mesh = leg_mesh
		leg.position = Vector3(side*0.17,-0.70,0.015)
		leg.material_override = armor_mat
		add_child(leg)
	_add_detail_box(Vector3(0,0.28,0.25),Vector3(0.40,0.46,0.20),armor_mat)
	_add_detail_box(Vector3(0.35,-0.02,-0.30),Vector3(0.10,0.11,0.48),armor_mat)
	_add_detail_box(Vector3(0.35,-0.04,-0.55),Vector3(0.045,0.045,0.34),team_mat)

func _add_detail_box(pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = material
	add_child(mesh)

func hear_noise(position: Vector3, radius: float = 40.0) -> void:
	if global_position.distance_to(position) <= radius:
		heard_position = position
		hearing_timer = 5.0

func _choose_cover() -> void:
	if not is_instance_valid(target):
		return
	var best_distance := INF
	for marker in get_tree().get_nodes_in_group("cover_points"):
		if not (marker is Node3D):
			continue
		var candidate: Node3D = marker
		var distance := global_position.distance_to(candidate.global_position)
		if distance >= best_distance:
			continue
		var from := candidate.global_position+Vector3.UP*0.8
		var to := target.global_position+Vector3.UP*0.5
		var query := PhysicsRayQueryParameters3D.create(from,to)
		query.exclude = [self]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.collider != target:
			best_distance = distance
			cover_target = candidate.global_position
			cover_timer = randf_range(7.0,10.0)

func _throw_grenade_at(candidate: Node3D) -> void:
	grenade_cooldown = randf_range(15.0,23.0)
	var grenade := RigidBody3D.new()
	grenade.set_script(GRENADE_SCRIPT)
	grenade.set("team",team)
	grenade.set("owner_is_player",false)
	var scene := get_tree().current_scene
	scene.add_child(grenade)
	var direction := (candidate.global_position-global_position).normalized()
	grenade.global_position = global_position+Vector3.UP*0.7+direction*0.6
	grenade.linear_velocity = direction*13.0+Vector3.UP*4.5
	AudioManager.play_3d("reload",self,global_position,-8.0)
