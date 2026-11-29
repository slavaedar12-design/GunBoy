extends RefCounted
class_name WeaponCatalog

const DATA := [
	{"id":"rifle_ak","name":"AKR","type":"Автомат","damage":34,"rate":0.105,"mag":30,"reserve":120,"reload":1.8,"price":2700,"range":120.0,"spread":0.010,"color":Color(0.55,0.28,0.13)},
	{"id":"pistol_glock","name":"G22","type":"Пистолет","damage":21,"rate":0.19,"mag":17,"reserve":68,"reload":1.25,"price":200,"range":65.0,"spread":0.018,"color":Color(0.18,0.20,0.23)},
	{"id":"sniper_awp","name":"M7 AWP","type":"Снайперская","damage":100,"rate":1.05,"mag":5,"reserve":25,"reload":2.5,"price":4750,"range":220.0,"spread":0.001,"color":Color(0.18,0.32,0.27)},
	{"id":"pistol_deagle","name":"D50","type":"Пистолет","damage":52,"rate":0.38,"mag":7,"reserve":35,"reload":1.55,"price":700,"range":85.0,"spread":0.012,"color":Color(0.45,0.43,0.39)},
	{"id":"pistol_usp","name":"USP","type":"Пистолет","damage":29,"rate":0.24,"mag":12,"reserve":48,"reload":1.35,"price":300,"range":75.0,"spread":0.010,"color":Color(0.25,0.29,0.32)},
	{"id":"pistol_p250","name":"P250","type":"Пистолет","damage":32,"rate":0.22,"mag":13,"reserve":52,"reload":1.4,"price":500,"range":70.0,"spread":0.013,"color":Color(0.34,0.32,0.29)},
	{"id":"pistol_revolver","name":"R8","type":"Револьвер","damage":68,"rate":0.55,"mag":6,"reserve":36,"reload":1.8,"price":850,"range":100.0,"spread":0.008,"color":Color(0.52,0.38,0.2)},
	{"id":"smg_mp5","name":"MP5","type":"ПП","damage":25,"rate":0.075,"mag":30,"reserve":120,"reload":1.65,"price":1200,"range":65.0,"spread":0.018,"color":Color(0.25,0.29,0.33)},
	{"id":"smg_ump","name":"UMP45","type":"ПП","damage":31,"rate":0.105,"mag":25,"reserve":100,"reload":1.7,"price":1500,"range":70.0,"spread":0.016,"color":Color(0.28,0.31,0.34)},
	{"id":"smg_p90","name":"P90","type":"ПП","damage":23,"rate":0.065,"mag":50,"reserve":150,"reload":2.15,"price":2000,"range":65.0,"spread":0.020,"color":Color(0.20,0.25,0.29)},
	{"id":"smg_mac10","name":"MAC10","type":"ПП","damage":24,"rate":0.06,"mag":30,"reserve":120,"reload":1.75,"price":1600,"range":50.0,"spread":0.024,"color":Color(0.31,0.25,0.20)},
	{"id":"rifle_m4","name":"M4A1","type":"Автомат","damage":31,"rate":0.095,"mag":30,"reserve":120,"reload":1.8,"price":3000,"range":130.0,"spread":0.008,"color":Color(0.22,0.29,0.25)},
	{"id":"rifle_famas","name":"FAMAS","type":"Автомат","damage":29,"rate":0.09,"mag":25,"reserve":100,"reload":1.8,"price":2250,"range":115.0,"spread":0.012,"color":Color(0.29,0.32,0.27)},
	{"id":"rifle_aug","name":"AUG","type":"Автомат","damage":32,"rate":0.10,"mag":30,"reserve":90,"reload":1.9,"price":3300,"range":145.0,"spread":0.007,"color":Color(0.24,0.31,0.28)},
	{"id":"rifle_scar","name":"SCAR","type":"Автомат","damage":36,"rate":0.12,"mag":20,"reserve":100,"reload":1.9,"price":3500,"range":140.0,"spread":0.009,"color":Color(0.31,0.31,0.28)},
	{"id":"sniper_svd","name":"SVD","type":"Снайперская","damage":78,"rate":0.48,"mag":10,"reserve":40,"reload":2.1,"price":3900,"range":190.0,"spread":0.004,"color":Color(0.38,0.28,0.19)},
	{"id":"sniper_scout","name":"SSG 08","type":"Снайперская","damage":75,"rate":0.72,"mag":10,"reserve":40,"reload":1.9,"price":3500,"range":180.0,"spread":0.003,"color":Color(0.25,0.32,0.34)},
	{"id":"shotgun_spas","name":"SPAS","type":"Дробовик","damage":15,"rate":0.72,"mag":8,"reserve":32,"reload":2.2,"price":2300,"range":28.0,"spread":0.075,"pellets":8,"color":Color(0.35,0.27,0.20)},
	{"id":"shotgun_m1014","name":"M1014","type":"Дробовик","damage":13,"rate":0.58,"mag":7,"reserve":35,"reload":2.0,"price":1900,"range":25.0,"spread":0.085,"pellets":9,"color":Color(0.29,0.25,0.21)},
	{"id":"rifle_burst","name":"VX-9","type":"Автомат","damage":28,"rate":0.085,"mag":30,"reserve":120,"reload":1.7,"price":2900,"range":120.0,"spread":0.011,"color":Color(0.17,0.27,0.35)},
	{"id":"knife_default","name":"Tactical Knife","type":"Нож","damage":55,"rate":0.55,"mag":1,"reserve":0,"reload":0.55,"price":0,"range":2.6,"spread":0.0,"color":Color(0.42,0.45,0.48)},
	{"id":"pistol_fiveseven","name":"Five-Seven","type":"Пистолет","damage":27,"rate":0.16,"mag":20,"reserve":80,"reload":1.4,"price":750,"range":78.0,"spread":0.012,"color":Color(0.27,0.30,0.32)},
	{"id":"smg_mp7","name":"MP7","type":"ПП","damage":26,"rate":0.07,"mag":30,"reserve":120,"reload":1.6,"price":1800,"range":72.0,"spread":0.016,"color":Color(0.20,0.24,0.29)},
	{"id":"rifle_m4a4","name":"M4A4","type":"Автомат","damage":32,"rate":0.095,"mag":30,"reserve":90,"reload":1.8,"price":3100,"range":130.0,"spread":0.008,"color":Color(0.20,0.28,0.23)},
	{"id":"rifle_galil","name":"Galil AR","type":"Автомат","damage":30,"rate":0.10,"mag":35,"reserve":105,"reload":1.9,"price":2300,"range":112.0,"spread":0.013,"color":Color(0.31,0.34,0.26)},
	{"id":"rifle_sg553","name":"SG553","type":"Автомат","damage":33,"rate":0.105,"mag":30,"reserve":90,"reload":1.9,"price":3500,"range":145.0,"spread":0.007,"color":Color(0.26,0.31,0.28)},
	{"id":"sniper_scar20","name":"SCAR-20","type":"Снайперская","damage":70,"rate":0.28,"mag":20,"reserve":60,"reload":2.5,"price":5000,"range":210.0,"spread":0.004,"color":Color(0.28,0.31,0.33)},
]

static func get_all() -> Array:
	return DATA.duplicate(true)

static func get_weapon(id: String) -> Dictionary:
	for item in DATA:
		if item.id == id:
			return item.duplicate(true)
	return DATA[0].duplicate(true)

static func build_view_model(parent: Node3D, weapon_id: String, skin_id: String = "default") -> Node3D:
	var data := get_weapon(weapon_id)
	var root := Node3D.new()
	root.name = "WeaponViewModel"
	root.position = Vector3(0.28, -0.25, -0.58)
	parent.add_child(root)
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = data.color
	match skin_id:
		"camo_forest": body_mat.albedo_color = Color(0.20,0.38,0.20)
		"neon_pulse": body_mat.albedo_color = Color(0.08,0.88,0.95)
		"crimson_edge": body_mat.albedo_color = Color(0.72,0.08,0.12)
		"golden_core": body_mat.albedo_color = Color(0.92,0.65,0.12)
	body_mat.metallic = 0.62
	body_mat.roughness = 0.34
	var surface_noise := FastNoiseLite.new()
	surface_noise.seed = abs(hash(weapon_id+skin_id))
	surface_noise.frequency = 0.16 if skin_id == "default" else 0.075
	surface_noise.fractal_octaves = 3
	var surface_texture := NoiseTexture2D.new()
	surface_texture.width = 128
	surface_texture.height = 128
	surface_texture.seamless = true
	surface_texture.noise = surface_noise
	body_mat.albedo_texture = surface_texture
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.055, 0.065, 0.075)
	dark_mat.metallic = 0.35
	dark_mat.roughness = 0.48
	var sleeve_mat := StandardMaterial3D.new()
	sleeve_mat.albedo_color = Color(0.075,0.09,0.11)
	var glove_mat := StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.22,0.20,0.17)
	_add_capsule(root,Vector3(-0.15,-0.16,0.12),0.055,0.36,sleeve_mat,Vector3(0,0,-0.55))
	_add_capsule(root,Vector3(0.16,-0.16,0.12),0.055,0.36,sleeve_mat,Vector3(0,0,0.55))
	_add_capsule(root,Vector3(-0.07,-0.11,-0.12),0.045,0.13,glove_mat)
	_add_capsule(root,Vector3(0.07,-0.11,-0.12),0.045,0.13,glove_mat)
	var weapon_type := str(data.type)
	if weapon_type == "Нож":
		_add_box(root,Vector3(0,-0.01,0.10),Vector3(0.085,0.075,0.20),dark_mat)
		_add_box(root,Vector3(0,0.015,-0.20),Vector3(0.055,0.035,0.48),body_mat)
		_add_box(root,Vector3(0,0.02,-0.42),Vector3(0.045,0.045,0.16),dark_mat)
	else:
		var receiver_size := Vector3(0.11,0.09,0.28) if weapon_type == "Пистолет" else Vector3(0.13,0.13,0.42)
		_add_box(root,Vector3(0,0,0),receiver_size,body_mat)
		_add_box(root,Vector3(0,-0.085,0.13),Vector3(0.11,0.19,0.13),dark_mat)
		_add_box(root,Vector3(0,-0.14,0.18),Vector3(0.09,0.15,0.10),body_mat)
		var barrel_length := 0.23 if weapon_type == "Пистолет" else (0.62 if weapon_type == "Снайперская" else (0.48 if weapon_type == "Дробовик" else 0.38))
		_add_cylinder(root,Vector3(0,0.015,-0.22-barrel_length*0.5),0.027,barrel_length,dark_mat)
		_add_box(root,Vector3(0,0.085,-0.02),Vector3(0.08,0.045,0.13),dark_mat)
		_add_box(root,Vector3(0,0.11,-0.04),Vector3(0.045,0.035,0.09),body_mat)
		if weapon_type == "Снайперская":
			_add_cylinder(root,Vector3(0,0.14,-0.03),0.045,0.24,dark_mat)
			_add_box(root,Vector3(0,0.20,-0.03),Vector3(0.12,0.07,0.12),body_mat)
			_add_box(root,Vector3(0,0.24,0.04),Vector3(0.055,0.035,0.10),dark_mat)
		elif weapon_type == "Дробовик":
			_add_box(root,Vector3(0,-0.12,-0.03),Vector3(0.075,0.07,0.30),dark_mat)
			_add_cylinder(root,Vector3(0,-0.10,-0.23),0.022,0.40,dark_mat)
		elif weapon_type == "ПП":
			_add_box(root,Vector3(0,-0.11,-0.015),Vector3(0.09,0.16,0.14),dark_mat)
			_add_box(root,Vector3(0,0.025,0.22),Vector3(0.07,0.07,0.20),dark_mat)
		elif weapon_type == "Автомат":
			_add_box(root,Vector3(0,0.0,0.29),Vector3(0.09,0.09,0.24),dark_mat)
			_add_box(root,Vector3(0,-0.19,-0.12),Vector3(0.10,0.19,0.15),dark_mat)
			_add_box(root,Vector3(0,0.12,-0.02),Vector3(0.08,0.035,0.34),dark_mat)
	return root

static func _add_box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)

static func _add_cylinder(parent: Node3D, pos: Vector3, radius: float, length: float, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = length
	mesh.mesh = shape
	mesh.position = pos
	mesh.rotation.x = PI / 2.0
	mesh.material_override = material
	parent.add_child(mesh)

static func _add_capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh := MeshInstance3D.new()
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = height
	mesh.mesh = shape
	mesh.position = pos
	mesh.rotation = rotation
	mesh.material_override = material
	parent.add_child(mesh)
