extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var score := 0
var hud: Label

func _ready() -> void:
	_build_environment()
	_build_arena()
	_spawn_player()
	_spawn_bots()
	_build_hud()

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
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.4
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

func _build_arena() -> void:
	_box(self, Vector3(0, -0.5, 0), Vector3(42, 1, 42), Color(0.19, 0.23, 0.27))
	_box(self, Vector3(0, 2, -21), Vector3(42, 4, 1), Color(0.27, 0.31, 0.36))
	_box(self, Vector3(0, 2, 21), Vector3(42, 4, 1), Color(0.27, 0.31, 0.36))
	_box(self, Vector3(-21, 2, 0), Vector3(1, 4, 42), Color(0.27, 0.31, 0.36))
	_box(self, Vector3(21, 2, 0), Vector3(1, 4, 42), Color(0.27, 0.31, 0.36))
	for p in [Vector3(-8, 1, -7), Vector3(7, 1, -5), Vector3(-7, 1, 8), Vector3(8, 1, 8), Vector3(0, 1, 0)]:
		_box(self, p, Vector3(3, 2, 3), Color(0.35, 0.39, 0.43))

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0, 1, 15)
	add_child(player)

func _spawn_bots() -> void:
	for i in range(5):
		var bot := CharacterBody3D.new()
		bot.name = "Bot_%d" % i
		bot.set_script(preload("res://scripts/bot.gd"))
		bot.position = Vector3(-12 + i * 6, 1, -10 + (i % 2) * 5)
		add_child(bot)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.text = "GUNBOY  |  TRAINING ARENA\nWASD — движение   ЛКМ — огонь   R — перезарядка   Esc — курсор"
	hud.position = Vector2(22, 18)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_color", Color(0.9, 0.95, 1))
	layer.add_child(hud)
	var cross := Label.new()
	cross.text = "+"
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-8, -20)
	cross.add_theme_font_size_override("font_size", 32)
	cross.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(cross)
