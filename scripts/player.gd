extends CharacterBody3D

const WeaponCatalogScript = preload("res://scripts/weapon_catalog.gd")
const GRENADE_SCRIPT = preload("res://scripts/grenade.gd")
const WALK_SPEED := 7.0
const SPRINT_SPEED := 10.0
const CROUCH_SPEED := 4.0
const JUMP_VELOCITY := 4.5
var weapons: Array = []
var weapon_index := 0
var ammo := 30
var reserve := 120
var ammo_cache: Dictionary = {}
var reserve_cache: Dictionary = {}
var health := 100
var armor := 0
var helmet := false
var weapon_name := "AKR"
var weapon_id := "rifle_ak"
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera: Camera3D
var body_collision: CollisionShape3D
var body_capsule: CapsuleShape3D
var shot_cooldown := 0.0
var reloading := false
var reload_anim_timer := 0.0
var reload_anim_total := 1.0
var reload_token := 0
var death_pending := false
var team := "blue"
var aiming := false
var aiming_mouse := false
var crouched := false
var recoil_return := Vector2.ZERO
var view_model: Node3D
var muzzle_light: OmniLight3D
var network_sync_timer := 0.0
var grenades := 2
var footstep_timer := 0.0
var inspecting := false

func _ready() -> void:
	add_to_group("player")
	weapons = WeaponCatalogScript.get_all()
	weapon_index = 0
	for i in range(weapons.size()):
		if ProfileData.inventory.has(str(weapons[i].id)):
			weapon_index = i
			break
	armor = 100 if bool(ProfileData.equipment.get("armor",false)) else 0
	helmet = bool(ProfileData.equipment.get("helmet",false))
	_apply_weapon()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	body_collision = CollisionShape3D.new()
	body_capsule = CapsuleShape3D.new()
	body_capsule.height = 1.8
	body_capsule.radius = 0.38
	body_collision.shape = body_capsule
	add_child(body_collision)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.62, 0)
	camera.current = true
	camera.fov = 75.0
	add_child(camera)
	muzzle_light = OmniLight3D.new()
	muzzle_light.position = Vector3(0.28, -0.22, -1.05)
	muzzle_light.light_color = Color(1.0, 0.68, 0.25)
	muzzle_light.light_energy = 2.8
	muzzle_light.omni_range = 4.0
	muzzle_light.visible = false
	camera.add_child(muzzle_light)
	_apply_weapon()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := float(ProfileData.settings.get("sensitivity", 1.0))
		rotate_y(-event.relative.x * 0.0025 * sens)
		camera.rotate_x(-event.relative.y * 0.0025 * sens)
		camera.rotation.x = clamp(camera.rotation.x, -1.5, 1.5)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_shoot()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			aiming_mouse = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_switch_owned_weapon(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_switch_owned_weapon(1)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R: _reload()
			KEY_1: _switch_owned_slot(0)
			KEY_2: _switch_owned_slot(1)
			KEY_3: _switch_owned_slot(2)
			KEY_4: _switch_owned_slot(3)
			KEY_5: _switch_owned_slot(4)
			KEY_6: _switch_owned_slot(5)
			KEY_Q: _switch_owned_weapon(1)
			KEY_G: _throw_grenade()
			KEY_F: _inspect_weapon()

func _process(delta: float) -> void:
	if not is_instance_valid(camera):
		return
	if NetworkClient.is_online():
		network_sync_timer -= delta
		if network_sync_timer <= 0.0:
			network_sync_timer = 0.1
			NetworkClient.send_player_state(global_position,rotation.y,camera.rotation.x)
	aiming = aiming_mouse or Input.is_action_pressed("aim")
	if Input.is_action_pressed("fire"):
		_shoot()
	if Input.is_action_just_pressed("reload"):
		_reload()
	if Input.is_action_just_pressed("switch_weapon"):
		_switch_owned_weapon(1)
	if Input.is_action_just_pressed("grenade"):
		_throw_grenade()
	var target_fov := 48.0 if aiming else 75.0
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 12.0))
	var target_y := 0.38 if crouched else 0.62
	camera.position.y = lerpf(camera.position.y, target_y, minf(1.0, delta * 12.0))
	if is_instance_valid(view_model) and not inspecting:
		var target_pos := Vector3(0.28,-0.25,-0.58) if not aiming else Vector3(0.08,-0.19,-0.48)
		var target_rotation := 0.0
		if reloading:
			reload_anim_timer = maxf(0.0,reload_anim_timer-delta)
			var progress := clampf(1.0-reload_anim_timer/maxf(0.01,reload_anim_total),0.0,1.0)
			var dip := sin(progress*PI)
			target_pos.y -= dip*0.24
			target_pos.z += dip*0.08
			target_rotation = dip*0.55
		else:
			var movement_amount := clampf(Vector2(velocity.x,velocity.z).length()/SPRINT_SPEED,0.0,1.0)
			var bob_phase := float(Time.get_ticks_msec())*0.012
			var weapon_bob := Vector3(sin(bob_phase)*0.012,absf(cos(bob_phase))*0.012,0.0)*movement_amount
			target_pos += weapon_bob
		view_model.position = view_model.position.lerp(target_pos,minf(1.0,delta*14.0))
		view_model.rotation.x = lerpf(view_model.rotation.x,target_rotation,minf(1.0,delta*12.0))

func look_by_touch(relative: Vector2) -> void:
	if not is_instance_valid(camera):
		return
	var sens := float(ProfileData.settings.get("sensitivity",1.0))
	rotate_y(-relative.x*0.004*sens)
	camera.rotate_x(-relative.y*0.004*sens)
	camera.rotation.x = clamp(camera.rotation.x,-1.5,1.5)

func _physics_process(delta: float) -> void:
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor() and not crouched:
		velocity.y = JUMP_VELOCITY
		AudioManager.play_3d("jump",self,global_position)
	crouched = Input.is_action_pressed("crouch") or Input.is_key_pressed(KEY_CTRL)
	body_capsule.height = move_toward(body_capsule.height,1.2 if crouched else 1.8,delta*4.0)
	body_collision.position.y = -0.3 if crouched else 0.0
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := CROUCH_SPEED if crouched else (SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED)
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, WALK_SPEED)
		velocity.z = move_toward(velocity.z, 0, WALK_SPEED)
	move_and_slide()
	footstep_timer -= delta
	if is_on_floor() and Vector2(velocity.x,velocity.z).length() > 1.0 and footstep_timer <= 0.0:
		footstep_timer = 0.38 if Vector2(velocity.x,velocity.z).length() < 6.0 else 0.26
		AudioManager.play_3d("footstep",self,global_position,-12.0)

func _current_weapon() -> Dictionary:
	return weapons[weapon_index]

func _save_ammo() -> void:
	ammo_cache[weapon_id] = ammo
	reserve_cache[weapon_id] = reserve

func _apply_weapon() -> void:
	inspecting = false
	if weapons.is_empty():
		return
	var data: Dictionary = _current_weapon()
	weapon_id = str(data.id)
	weapon_name = str(data.name)
	ammo = int(ammo_cache.get(weapon_id, data.mag))
	reserve = int(reserve_cache.get(weapon_id, data.reserve))
	reloading = false
	reload_token += 1
	if is_instance_valid(camera):
		if is_instance_valid(view_model):
			view_model.queue_free()
		var skin_id := str(ProfileData.equipped_skins.get(weapon_id,"default"))
		view_model = WeaponCatalogScript.build_view_model(camera, weapon_id, skin_id)

func _switch_weapon(index: int) -> void:
	if index < 0 or index >= weapons.size():
		return
	var next_id := str(weapons[index].id)
	if not ProfileData.inventory.has(next_id):
		return
	if index == weapon_index:
		return
	_save_ammo()
	weapon_index = index
	_apply_weapon()

func _switch_owned_slot(slot: int) -> void:
	var owned_indices: Array[int] = []
	for i in range(weapons.size()):
		if ProfileData.inventory.has(str(weapons[i].id)):
			owned_indices.append(i)
	if slot >= 0 and slot < owned_indices.size():
		_switch_weapon(owned_indices[slot])

func _switch_owned_weapon(direction: int) -> void:
	for step in range(1, weapons.size() + 1):
		var next_index := posmod(weapon_index + direction * step, weapons.size())
		if ProfileData.inventory.has(str(weapons[next_index].id)):
			_switch_weapon(next_index)
			return

func equip_weapon_by_id(id: String) -> bool:
	if not ProfileData.inventory.has(id):
		return false
	for i in range(weapons.size()):
		if str(weapons[i].id) == id:
			_save_ammo()
			weapon_index = i
			_apply_weapon()
			return true
	return false

func _shoot() -> void:
	if shot_cooldown > 0.0 or ammo <= 0 or reloading or inspecting or health <= 0 or get_tree().paused:
		return
	var weapon: Dictionary = _current_weapon()
	shot_cooldown = float(weapon.rate)
	AudioManager.play_3d("hit" if str(weapon.type) == "Нож" else "shot",self,camera.global_position,-3.0)
	get_tree().call_group("bots","hear_noise",global_position,45.0)
	if str(weapon.type) != "Нож":
		ammo -= 1
		_save_ammo()
	var spread := float(weapon.spread) * (0.42 if aiming else 1.0)
	var pellets := int(weapon.get("pellets", 1))
	for pellet in range(pellets):
		var aim := -camera.global_transform.basis.z
		aim += camera.global_transform.basis.x * randf_range(-spread, spread)
		aim += camera.global_transform.basis.y * randf_range(-spread, spread)
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + aim.normalized() * float(weapon.range))
		query.exclude = [self]
		if NetworkClient.is_online():
			NetworkClient.send_shot(camera.global_position,aim.normalized(),weapon_id)
		else:
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			if hit and hit.collider.has_method("take_damage"):
				if hit.collider.is_in_group("bots") and str(hit.collider.get("team")) == team:
					continue
				var damage := int(weapon.damage)
				var headshot: bool = float(hit.position.y) > float(hit.collider.global_position.y) + 0.55
				if headshot:
					damage = int(damage * 1.5)
					ProfileData.headshots += 1
					ProfileData.save_profile()
				if pellets > 1:
					damage = maxi(1, int(damage / pellets))
				hit.collider.take_damage(damage,team,true)
	var recoil := 0.014 if aiming else 0.026
	camera.rotation.x = clamp(camera.rotation.x - recoil * (1.0 if pellets == 1 else 1.8), -1.5, 1.5)
	if is_instance_valid(view_model):
		view_model.rotation.x = -0.12
	if is_instance_valid(muzzle_light) and str(weapon.type) != "Нож":
		muzzle_light.visible = true
		_flash_off()

func _flash_off() -> void:
	await get_tree().create_timer(0.045).timeout
	if is_instance_valid(muzzle_light):
		muzzle_light.visible = false

func _throw_grenade() -> void:
	if grenades <= 0 or NetworkClient.is_online():
		return
	grenades -= 1
	var grenade := RigidBody3D.new()
	grenade.set_script(GRENADE_SCRIPT)
	grenade.set("team",team)
	var scene := get_tree().current_scene
	scene.add_child(grenade)
	var direction := -camera.global_transform.basis.z
	grenade.global_position = camera.global_position + direction*0.8
	grenade.linear_velocity = direction*17.0 + Vector3.UP*5.0
	AudioManager.play_3d("reload",self,global_position,-8.0)

func _reload() -> void:
	if str(_current_weapon().type) == "Нож" or reloading or inspecting or ammo >= int(_current_weapon().mag) or reserve <= 0:
		return
	reloading = true
	inspecting = true
	if is_instance_valid(view_model):
		var reload_tween := create_tween()
		reload_tween.tween_property(view_model,"position",Vector3(0.30,-0.43,-0.48),0.22)
		reload_tween.parallel().tween_property(view_model,"rotation",Vector3(-0.28,0.0,0.08),0.22)
	AudioManager.play_3d("reload",self,global_position,-7.0)
	reload_token += 1
	var this_token := reload_token
	await get_tree().create_timer(float(_current_weapon().reload)).timeout
	if this_token != reload_token:
		return
	var needed := int(_current_weapon().mag) - ammo
	var amount := mini(needed, reserve)
	ammo += amount
	reserve -= amount
	_save_ammo()
	reloading = false
	inspecting = false
	_animate_weapon_idle()

func _inspect_weapon() -> void:
	if inspecting or reloading or not is_instance_valid(view_model) or str(_current_weapon().type) == "Нож":
		return
	inspecting = true
	var tween := create_tween()
	tween.tween_property(view_model,"rotation",Vector3(-0.42,0.34,0.68),0.28)
	tween.parallel().tween_property(view_model,"position",Vector3(0.34,-0.40,-0.52),0.28)
	tween.tween_property(view_model,"rotation",Vector3.ZERO,0.32)
	tween.parallel().tween_property(view_model,"position",Vector3(0.28,-0.25,-0.58),0.32)
	tween.finished.connect(func(): inspecting = false)

func _animate_weapon_idle() -> void:
	if not is_instance_valid(view_model):
		return
	var tween := create_tween()
	tween.tween_property(view_model,"rotation",Vector3.ZERO,0.18)
	tween.parallel().tween_property(view_model,"position",Vector3(0.28,-0.25,-0.58),0.18)

func take_damage(amount: int, attacker_team: String = "red", is_headshot: bool = false) -> void:
	AudioManager.play_3d("hit",self,global_position,-4.0)
	var final_damage := amount
	if is_headshot:
		final_damage = int(amount*0.65) if helmet else int(amount*1.5)
	var absorbed := mini(armor, int(final_damage * 0.65))
	armor -= absorbed
	health = max(0, health - (final_damage - absorbed))
	if health <= 0 and not death_pending:
		death_pending = true
		var manager := get_tree().get_first_node_in_group("game_manager")
		if manager:
			manager.register_player_death()

func respawn() -> void:
	health = 100
	armor = 100 if bool(ProfileData.equipment.get("armor",false)) else 0
	helmet = bool(ProfileData.equipment.get("helmet",false))
	grenades = int(ProfileData.equipment.get("grenades",1))
	death_pending = false
	var manager := get_tree().get_first_node_in_group("game_manager")
	if is_instance_valid(manager) and manager.has_method("get_player_spawn_position"):
		global_position = manager.get_player_spawn_position(team)
	else:
		global_position = Vector3(0,1,16)
	velocity = Vector3.ZERO
	aiming = false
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
			_save_ammo()
		"grenade":
			if grenades >= 4: return false
			grenades = mini(4,grenades+amount)
	return true
