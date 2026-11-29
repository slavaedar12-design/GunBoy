extends CharacterBody3D

var health := 100
var move_speed := 2.4
var attack_range := 24.0
var attack_timer := 0.0
var strafe_timer := 0.0
var strafe_dir := 1.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var player: Node3D

func _ready() -> void:
	add_to_group("bots")
	player = get_tree().get_first_node_in_group("player")
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.20, 0.14)
	mat.roughness = 0.65
	body_mesh.material_override = mat
	add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	collision.shape = shape
	add_child(collision)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	var to_player := player.global_position - global_position
	to_player.y = 0
	var distance := to_player.length()
	if distance > 0.1:
		look_at(global_position + to_player, Vector3.UP)
	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_timer = randf_range(1.0, 2.5)
		strafe_dir = -1.0 if randf() < 0.5 else 1.0
	var move_dir := Vector3.ZERO
	if distance > 8.0:
		move_dir = to_player.normalized()
	elif distance < 4.0:
		move_dir = -to_player.normalized()
	else:
		move_dir = global_transform.basis.x * strafe_dir * 0.65
	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed
	move_and_slide()
	attack_timer -= delta
	if distance < attack_range and attack_timer <= 0.0 and _has_line_of_sight():
		attack_timer = randf_range(0.8, 1.35)
		if player.has_method("take_damage"):
			player.take_damage(8)

func _has_line_of_sight() -> bool:
	var from := global_position + Vector3.UP * 0.65
	var to := player.global_position + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == player

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		var manager := get_tree().get_first_node_in_group("game_manager")
		if manager:
			manager.register_kill()
		var spawn_position := Vector3(randf_range(-16, 16), 1, randf_range(-16, -5))
		queue_free()
		if manager:
			manager.call_deferred("_spawn_bot", randi_range(0, 99))
