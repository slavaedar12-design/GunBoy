extends Node3D

@export var map_id := 0
var map_name := "Старый квартал"

const PALETTES := [
	{"name":"Старый квартал","ground":Color(0.20,0.22,0.23),"wall":Color(0.48,0.43,0.36),"cover":Color(0.30,0.32,0.33),"accent":Color(0.72,0.42,0.19)},
	{"name":"Заводской узел","ground":Color(0.16,0.19,0.20),"wall":Color(0.31,0.36,0.37),"cover":Color(0.22,0.27,0.29),"accent":Color(0.92,0.52,0.12)},
	{"name":"Пыльный каньон","ground":Color(0.43,0.32,0.21),"wall":Color(0.62,0.47,0.30),"cover":Color(0.49,0.36,0.24),"accent":Color(0.82,0.66,0.38)},
	{"name":"Вертикаль","ground":Color(0.19,0.22,0.27),"wall":Color(0.35,0.40,0.48),"cover":Color(0.25,0.30,0.37),"accent":Color(0.27,0.66,0.88)},
	{"name":"Неоновый порт","ground":Color(0.055,0.075,0.12),"wall":Color(0.12,0.17,0.25),"cover":Color(0.16,0.21,0.29),"accent":Color(0.12,0.9,0.86)}
]

func _ready() -> void:
	map_id = clampi(map_id, 0, PALETTES.size() - 1)
	map_name = str(PALETTES[map_id].name)
	_build()

func _material(color: Color, metallic: float = 0.0, glow: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72 if metallic < 0.2 else 0.32
	material.metallic = metallic
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.8
	return material

func _box(pos: Vector3, size: Vector3, color: Color, metallic: float = 0.0, glow: bool = false, rotation: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rotation
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	mesh.mesh = shape_mesh
	mesh.material_override = _material(color, metallic, glow)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func _cover_row(points: Array, size: Vector3, color: Color) -> void:
	for point in points:
		_box(point, size, color)

func _perimeter(palette: Dictionary) -> void:
	_box(Vector3(0,-0.5,0),Vector3(48,1,48),palette.ground)
	_box(Vector3(0,2,-24),Vector3(48,4,1),palette.wall)
	_box(Vector3(0,2,24),Vector3(48,4,1),palette.wall)
	_box(Vector3(-24,2,0),Vector3(1,4,48),palette.wall)
	_box(Vector3(24,2,0),Vector3(1,4,48),palette.wall)
	for x in [-18,-9,0,9,18]:
		_box(Vector3(x,0.015,-23.35),Vector3(5,0.03,0.08),palette.accent,0.2,map_id==4)
		_box(Vector3(x,0.015,23.35),Vector3(5,0.03,0.08),palette.accent,0.2,map_id==4)

func _build() -> void:
	var p: Dictionary = PALETTES[map_id]
	_perimeter(p)
	match map_id:
		0: _build_city(p)
		1: _build_factory(p)
		2: _build_desert(p)
		3: _build_vertical(p)
		4: _build_neon(p)
	_add_spawn_markers()

func _build_city(p: Dictionary) -> void:
	var wall: Color = p.wall
	var cover: Color = p.cover
	# Street blocks and alleys
	_box(Vector3(-15,2,-12),Vector3(10,4,8),wall)
	_box(Vector3(15,2,-12),Vector3(10,4,8),wall)
	_box(Vector3(-15,2,12),Vector3(10,4,8),wall)
	_box(Vector3(15,2,12),Vector3(10,4,8),wall)
	_box(Vector3(0,1,-9),Vector3(4,2,3),cover)
	_box(Vector3(0,1,9),Vector3(4,2,3),cover)
	_box(Vector3(-9,1,0),Vector3(3,2,5),cover)
	_box(Vector3(9,1,0),Vector3(3,2,5),cover)
	for x in [-18,-12,12,18]:
		_box(Vector3(x,3,-12),Vector3(1.8,0.12,0.3),p.accent,0.1)
		_box(Vector3(x,3,12),Vector3(1.8,0.12,0.3),p.accent,0.1)
	_box(Vector3(0,0.7,0),Vector3(2.5,1.4,2.5),p.accent,0.1)

func _build_factory(p: Dictionary) -> void:
	for x in [-15,-5,5,15]:
		_box(Vector3(x,1,-13),Vector3(5,2,3),p.cover,0.65)
		_box(Vector3(x,1,13),Vector3(5,2,3),p.cover,0.65)
	_box(Vector3(-11,2,0),Vector3(5,4,7),p.wall,0.55)
	_box(Vector3(11,2,0),Vector3(5,4,7),p.wall,0.55)
	_box(Vector3(0,0.6,0),Vector3(7,1.2,3),p.accent,0.5)
	_box(Vector3(0,3,-17),Vector3(15,0.35,2),p.wall,0.75)
	_box(Vector3(0,3,17),Vector3(15,0.35,2),p.wall,0.75)
	for x in [-19,19]:
		_box(Vector3(x,1.6,0),Vector3(1.2,3.2,18),p.accent,0.6)

func _build_desert(p: Dictionary) -> void:
	for pos in [Vector3(-15,1,-13),Vector3(15,1,-13),Vector3(-15,1,13),Vector3(15,1,13)]:
		_box(pos,Vector3(8,2,7),p.wall)
		_box(pos+Vector3(0,1.2,0),Vector3(8.5,0.4,7.5),p.accent)
	for pos in [Vector3(-7,1,-2),Vector3(7,1,2),Vector3(0,1,-12),Vector3(0,1,12),Vector3(-12,1,0),Vector3(12,1,0)]:
		_box(pos,Vector3(4,2,3),p.cover)
	_box(Vector3(0,2,0),Vector3(6,4,5),p.wall)
	_box(Vector3(0,4.2,0),Vector3(6.5,0.4,5.5),p.accent)

func _build_vertical(p: Dictionary) -> void:
	_box(Vector3(-12,2,-10),Vector3(10,4,8),p.wall)
	_box(Vector3(12,2,10),Vector3(10,4,8),p.wall)
	_box(Vector3(0,3,-10),Vector3(12,0.5,4),p.accent,0.25)
	_box(Vector3(0,3,10),Vector3(12,0.5,4),p.accent,0.25)
	_box(Vector3(-12,1.2,0),Vector3(5,2.4,4),p.cover)
	_box(Vector3(12,1.2,0),Vector3(5,2.4,4),p.cover)
	_box(Vector3(-6,1.5,0),Vector3(7,0.35,3),p.wall,0.2,false,Vector3(0,0,-12))
	_box(Vector3(6,1.5,0),Vector3(7,0.35,3),p.wall,0.2,false,Vector3(0,0,12))
	_box(Vector3(0,5,-10),Vector3(7,0.35,2),p.accent,0.3)

func _build_neon(p: Dictionary) -> void:
	for x in [-15,-5,5,15]:
		_box(Vector3(x,2,-13),Vector3(3,4,5),p.wall,0.35)
		_box(Vector3(x,2,13),Vector3(3,4,5),p.wall,0.35)
		_box(Vector3(x,3.2,-10),Vector3(2.6,0.12,0.12),p.accent,0.15,true)
		_box(Vector3(x,3.2,10),Vector3(2.6,0.12,0.12),p.accent,0.15,true)
	for pos in [Vector3(-9,1,0),Vector3(9,1,0),Vector3(0,1,-6),Vector3(0,1,6)]:
		_box(pos,Vector3(3,2,3),p.cover,0.45)
	_box(Vector3(0,0.08,0),Vector3(9,0.12,0.12),p.accent,0.2,true)
	_box(Vector3(0,0.08,0),Vector3(0.12,0.12,9),p.accent,0.2,true)

func _add_spawn_markers() -> void:
	for pos in [Vector3(-17,0.05,18),Vector3(-8,0.05,18),Vector3(8,0.05,18),Vector3(17,0.05,18),Vector3(-17,0.05,-18),Vector3(-8,0.05,-18),Vector3(8,0.05,-18),Vector3(17,0.05,-18)]:
		var marker := Marker3D.new()
		marker.position = pos
		marker.add_to_group("spawn_points")
		add_child(marker)
