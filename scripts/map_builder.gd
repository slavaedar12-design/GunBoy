extends Node3D

@export var map_id := 0
var map_name := "Dust Zone"
var material_cache: Dictionary = {}

const PALETTES := [
	{"name":"Dust Zone","ground":Color(0.43,0.32,0.21),"wall":Color(0.62,0.47,0.30),"cover":Color(0.49,0.36,0.24),"accent":Color(0.82,0.66,0.38)},
	{"name":"Mirage City","ground":Color(0.20,0.22,0.23),"wall":Color(0.48,0.43,0.36),"cover":Color(0.30,0.32,0.33),"accent":Color(0.72,0.42,0.19)},
	{"name":"Inferno Streets","ground":Color(0.24,0.15,0.13),"wall":Color(0.48,0.25,0.20),"cover":Color(0.30,0.22,0.20),"accent":Color(0.95,0.29,0.08)},
	{"name":"Industrial","ground":Color(0.16,0.19,0.20),"wall":Color(0.31,0.36,0.37),"cover":Color(0.22,0.27,0.29),"accent":Color(0.92,0.52,0.12)},
	{"name":"Winter Base","ground":Color(0.68,0.76,0.82),"wall":Color(0.40,0.51,0.60),"cover":Color(0.28,0.39,0.48),"accent":Color(0.72,0.88,0.96)},
	{"name":"Urban Strike","ground":Color(0.19,0.22,0.27),"wall":Color(0.35,0.40,0.48),"cover":Color(0.25,0.30,0.37),"accent":Color(0.27,0.66,0.88)},
	{"name":"Vertical City","ground":Color(0.18,0.20,0.23),"wall":Color(0.39,0.43,0.48),"cover":Color(0.27,0.31,0.35),"accent":Color(0.72,0.78,0.84)},
	{"name":"Neon Port","ground":Color(0.045,0.055,0.10),"wall":Color(0.10,0.13,0.22),"cover":Color(0.13,0.16,0.25),"accent":Color(0.12,0.88,1.0)}
]

func _ready() -> void:
	map_id = clampi(map_id, 0, PALETTES.size() - 1)
	map_name = str(PALETTES[map_id].name)
	_build()

func _material(color: Color, metallic: float = 0.0, glow: bool = false) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(),str(metallic),str(glow)]
	if material_cache.has(key):
		return material_cache[key] as StandardMaterial3D
	var material := StandardMaterial3D.new()
	material.albedo_color = color.lightened(0.18)
	material.roughness = 0.78 if metallic < 0.2 else 0.34
	material.metallic = metallic
	var noise := FastNoiseLite.new()
	noise.frequency = 0.055
	noise.fractal_octaves = 3
	noise.seed = abs(hash(key))
	var texture := NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.seamless = true
	texture.noise = noise
	material.albedo_texture = texture
	material.uv1_scale = Vector3(3.0,3.0,3.0)
	if glow:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.8
	material_cache[key] = material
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
		_box(Vector3(x,0.015,-23.35),Vector3(5,0.03,0.08),palette.accent,0.2,map_id==2)
		_box(Vector3(x,0.015,23.35),Vector3(5,0.03,0.08),palette.accent,0.2,map_id==4)

func _build() -> void:
	var p: Dictionary = PALETTES[map_id]
	_perimeter(p)
	match map_id:
		0: _build_desert(p)
		1: _build_city(p)
		2: _build_inferno(p)
		3: _build_factory(p)
		4: _build_winter(p)
		5: _build_urban(p)
		6: _build_vertical(p)
		7: _build_neon(p)
	_add_spawn_markers()
	if map_id == 7:
		_add_neon_lighting()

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
	# Two traversable ramps connect the lower lanes to the raised crosswalks.
	_box(Vector3(-7,1.35,-5.7),Vector3(4.0,0.35,8.0),p.cover,0.18,false,Vector3(-18,0,0))
	_box(Vector3(7,1.35,5.7),Vector3(4.0,0.35,8.0),p.cover,0.18,false,Vector3(18,0,0))
	_box(Vector3(0,4.2,-17),Vector3(10,0.35,2.5),p.wall,0.25)
	_box(Vector3(0,4.2,17),Vector3(10,0.35,2.5),p.wall,0.25)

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

func _add_neon_lighting() -> void:
	var colors := [Color(0.05,0.72,1.0),Color(1.0,0.12,0.62),Color(0.24,0.25,1.0)]
	var positions := [Vector3(-15,3.2,-10),Vector3(15,3.2,10),Vector3(-15,3.2,10),Vector3(15,3.2,-10),Vector3(0,3.0,0)]
	for i in range(positions.size()):
		var lamp := OmniLight3D.new()
		lamp.position = positions[i]
		lamp.light_color = colors[i % colors.size()]
		lamp.light_energy = 1.35
		lamp.omni_range = 13.0
		lamp.shadow_enabled = false
		add_child(lamp)

func _add_spawn_markers() -> void:
	for pos in [Vector3(-17,0.05,18),Vector3(-8,0.05,18),Vector3(8,0.05,18),Vector3(17,0.05,18),Vector3(-17,0.05,-18),Vector3(-8,0.05,-18),Vector3(8,0.05,-18),Vector3(17,0.05,-18)]:
		var marker := Marker3D.new()
		marker.position = pos
		marker.add_to_group("spawn_points")
		add_child(marker)
	for pos in [Vector3(-12,0.05,-8),Vector3(12,0.05,-8),Vector3(-12,0.05,8),Vector3(12,0.05,8),Vector3(-5,0.05,0),Vector3(5,0.05,0),Vector3(0,0.05,-15),Vector3(0,0.05,15)]:
		var cover_marker := Marker3D.new()
		cover_marker.position = pos
		cover_marker.add_to_group("cover_points")
		add_child(cover_marker)

func _build_inferno(p: Dictionary) -> void:
	for pos in [Vector3(-16,2,-13),Vector3(16,2,-13),Vector3(-16,2,13),Vector3(16,2,13)]:
		_box(pos,Vector3(9,4,8),p.wall)
		_box(pos+Vector3(0,2.15,0),Vector3(9.3,0.3,8.3),p.accent,0.15)
	for pos in [Vector3(-7,1,-2),Vector3(7,1,2),Vector3(0,1,-12),Vector3(0,1,12),Vector3(-12,1,0),Vector3(12,1,0)]:
		_box(pos,Vector3(3.8,2,3.2),p.cover,0.12)
	_box(Vector3(0,1.4,0),Vector3(7,2.8,4),p.wall)
	_box(Vector3(-20,1,0),Vector3(2,2,10),p.accent,0.2,true)
	_box(Vector3(20,1,0),Vector3(2,2,10),p.accent,0.2,true)

func _build_winter(p: Dictionary) -> void:
	for pos in [Vector3(-15,1,-14),Vector3(15,1,-14),Vector3(-15,1,14),Vector3(15,1,14)]:
		_box(pos,Vector3(8,2,7),p.wall,0.25)
	for pos in [Vector3(-8,1,-5),Vector3(8,1,5),Vector3(-8,1,5),Vector3(8,1,-5),Vector3(0,1,-14),Vector3(0,1,14)]:
		_box(pos,Vector3(4.5,2,3.5),p.cover,0.35)
	_box(Vector3(0,1.5,0),Vector3(7,3,5),p.wall,0.2)
	_box(Vector3(-20,2,0),Vector3(2,4,15),p.accent,0.3)
	_box(Vector3(20,2,0),Vector3(2,4,15),p.accent,0.3)
	for x in [-12,0,12]:
		_box(Vector3(x,0.45,-20),Vector3(3,0.9,1.2),Color(0.85,0.91,0.96))

func _build_urban(p: Dictionary) -> void:
	for x in [-16,16]:
		for z in [-14,14]:
			_box(Vector3(x,3,z),Vector3(10,6,8),p.wall,0.22)
	for pos in [Vector3(-9,1,-2),Vector3(9,1,2),Vector3(-2,1,-11),Vector3(2,1,11),Vector3(-14,1,0),Vector3(14,1,0)]:
		_box(pos,Vector3(4,2,3),p.cover,0.3)
	_box(Vector3(0,2,0),Vector3(6,4,5),p.wall,0.25)
	_box(Vector3(0,0.05,-20),Vector3(14,0.1,0.2),p.accent,0.2,true)
	_box(Vector3(0,0.05,20),Vector3(14,0.1,0.2),p.accent,0.2,true)
