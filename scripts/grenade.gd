extends RigidBody3D

var team := "blue"
var owner_is_player := true
var base_damage := 95
var fuse_seconds := 2.4
var exploded := false

func _ready() -> void:
	add_to_group("projectiles")
	continuous_cd = true
	mass = 0.55
	gravity_scale = 1.0
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18,0.28,0.18)
	material.metallic = 0.55
	material.roughness = 0.42
	mesh.material_override = material
	add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.16
	collision.shape = shape
	add_child(collision)
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = fuse_seconds
	timer.timeout.connect(_explode)
	add_child(timer)
	timer.start()

func _explode() -> void:
	if exploded:
		return
	exploded = true
	AudioManager.play_3d("bomb",self,global_position,-1.0)
	for bot in get_tree().get_nodes_in_group("bots"):
		var bot_distance := global_position.distance_to(bot.global_position)
		if bot_distance < 8.0 and bot.has_method("take_damage") and str(bot.get("team")) != team:
			var damage := maxi(1,int(base_damage*(1.0-bot_distance/8.0)))
			bot.take_damage(damage,team,owner_is_player)
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and str(player.get("team")) != team:
		var player_distance := global_position.distance_to(player.global_position)
		if player_distance < 8.0:
			player.take_damage(maxi(1,int(base_damage*(1.0-player_distance/8.0))),team)
	_create_blast_visual()
	queue_free()

func _create_blast_visual() -> void:
	var scene := get_tree().current_scene
	if not (scene is Node3D):
		return
	var blast := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	blast.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0,0.38,0.08,0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = Color(1.0,0.24,0.04)
	blast.material_override = material
	scene.add_child(blast)
	blast.global_position = global_position
	var tween := scene.create_tween()
	tween.tween_property(blast,"scale",Vector3.ONE*7.0,0.28)
	tween.parallel().tween_property(material,"albedo_color",Color(1.0,0.2,0.02,0.0),0.28)
	tween.tween_callback(blast.queue_free)
