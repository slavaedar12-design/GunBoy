extends CharacterBody3D

const WALK_SPEED := 7.0
const SPRINT_SPEED := 10.0
const JUMP_VELOCITY := 4.5
const WEAPONS := [
	{"name": "RIFLE", "damage": 34, "rate": 0.12, "mag": 30, "reserve": 120, "reload": 1.7},
	{"name": "PISTOL", "damage": 22, "rate": 0.22, "mag": 12, "reserve": 60, "reload": 1.2},
	{"name": "SNIPER", "damage": 100, "rate": 0.9, "mag": 5, "reserve": 25, "reload": 2.3}
]
var weapon_index := 0
var ammo := 30
var reserve := 120
var health := 100
var armor := 100
var weapon_name := "RIFLE"
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera: Camera3D
var shot_cooldown := 0.0
var reloading := false
var reload_token := 0
var death_pending := false

func _ready() -> void:
	add_to_group("player")
	_apply_weapon()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.38
	collision.shape = capsule
	add_child(collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.62, 0)
	camera.current = true
	add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.0025)
		camera.rotate_x(-event.relative.y * 0.0025)
		camera.rotation.x = clamp(camera.rotation.x, -1.5, 1.5)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_shoot()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R: _reload()
			KEY_1: _switch_weapon(0)
			KEY_2: _switch_weapon(1)
			KEY_3: _switch_weapon(2)
			KEY_Q: _switch_weapon((weapon_index + 1) % WEAPONS.size())

func _physics_process(delta: float) -> void:
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, WALK_SPEED)
		velocity.z = move_toward(velocity.z, 0, WALK_SPEED)
	move_and_slide()

func _apply_weapon() -> void:
	var weapon: Dictionary = WEAPONS[weapon_index]
	weapon_name = str(weapon.name)
	ammo = int(weapon.mag)
	reserve = int(weapon.reserve)

func _switch_weapon(index: int) -> void:
	if index < 0 or index >= WEAPONS.size() or index == weapon_index:
		return
	weapon_index = index
	reload_token += 1
	reloading = false
	_apply_weapon()

func _shoot() -> void:
	if shot_cooldown > 0.0 or ammo <= 0 or reloading or health <= 0:
		return
	var weapon: Dictionary = WEAPONS[weapon_index]
	shot_cooldown = float(weapon.rate)
	ammo -= 1
	var spread := 0.0 if weapon_index == 2 else 0.008
	var aim := -camera.global_transform.basis.z
	aim += camera.global_transform.basis.x * randf_range(-spread, spread)
	aim += camera.global_transform.basis.y * randf_range(-spread, spread)
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + aim.normalized() * 180.0)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_method("take_damage"):
		hit.collider.take_damage(int(weapon.damage))

func _reload() -> void:
	if reloading or ammo >= int(WEAPONS[weapon_index].mag) or reserve <= 0:
		return
	reloading = true
	reload_token += 1
	var this_token := reload_token
	await get_tree().create_timer(float(WEAPONS[weapon_index].reload)).timeout
	if this_token != reload_token:
		return
	var needed := int(WEAPONS[weapon_index].mag) - ammo
	var amount := mini(needed, reserve)
	ammo += amount
	reserve -= amount
	reloading = false

func take_damage(amount: int) -> void:
	var absorbed := mini(armor, int(amount * 0.65))
	armor -= absorbed
	health = max(0, health - (amount - absorbed))
	if health <= 0 and not death_pending:
		death_pending = true
		var manager := get_tree().get_first_node_in_group("game_manager")
		if manager:
			manager.register_player_death()

func respawn() -> void:
	health = 100
	armor = 100
	death_pending = false
	global_position = Vector3(0, 1, 16)
	velocity = Vector3.ZERO
	_apply_weapon()

func apply_pickup(pickup_type: String, amount: int) -> bool:
	match pickup_type:
		"health":
			if health >= 100: return false
			health = mini(100, health + amount)
		"armor":
			if armor >= 100: return false
			armor = mini(100, armor + amount)
		"ammo":
			if reserve >= 240: return false
			reserve = mini(240, reserve + amount)
	return true
