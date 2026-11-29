extends Node3D

var body: MeshInstance3D
var label: Label3D
var target_position := Vector3.ZERO
var team_color := ""
var body_material: StandardMaterial3D
var team_parts: Array[MeshInstance3D] = []

func _ready() -> void:
	add_to_group("remote_players")
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	body = MeshInstance3D.new()
	body.mesh = capsule
	add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0,0.88,0)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.52,0.37,0.27)
	head.material_override = skin
	add_child(head)
	var armor := StandardMaterial3D.new()
	armor.albedo_color = Color(0.055,0.07,0.085)
	armor.metallic = 0.28
	_add_box(Vector3(0,0.12,0.14),Vector3(0.42,0.4,0.18),armor)
	_add_box(Vector3(0,0.13,-0.12),Vector3(0.58,0.43,0.22),armor,true)
	_add_box(Vector3(0,0.88,-0.19),Vector3(0.30,0.09,0.035),armor)
	for side in [-1.0,1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.105
		arm_mesh.height = 0.68
		arm.mesh = arm_mesh
		arm.position = Vector3(side*0.40,-0.02,-0.015)
		arm.rotation.z = side*0.16
		arm.material_override = armor
		add_child(arm)
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.14
		leg_mesh.height = 0.72
		leg.mesh = leg_mesh
		leg.position = Vector3(side*0.17,-0.70,0.015)
		leg.material_override = armor
		add_child(leg)
	_add_box(Vector3(0,0.28,0.25),Vector3(0.40,0.46,0.20),armor)
	_add_box(Vector3(0.35,-0.02,-0.30),Vector3(0.10,0.11,0.48),armor)
	_add_box(Vector3(0.35,-0.04,-0.55),Vector3(0.045,0.045,0.34),armor)
	label = Label3D.new()
	label.position = Vector3(0,1.35,0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	add_child(label)

func apply_state(data: Dictionary) -> void:
	target_position = data.get("position",Vector3.ZERO)
	rotation.y = float(data.get("yaw",0.0))
	label.text = "%s  %d HP" % [str(data.get("nickname","Player")),int(data.get("health",100))]
	var new_team := str(data.get("team","blue"))
	if new_team != team_color:
		team_color = new_team
		body_material = StandardMaterial3D.new()
		body_material.albedo_color = Color(0.12,0.38,0.9) if team_color == "blue" else Color(0.82,0.18,0.12)
		body.material_override = body_material
		for part in team_parts:
			part.material_override = body_material

func _process(delta: float) -> void:
	global_position = global_position.lerp(target_position,minf(1.0,delta*12.0))

func _add_box(pos: Vector3, size: Vector3, material: Material, is_team: bool = false) -> void:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.position = pos
	mesh.material_override = material
	add_child(mesh)
	if is_team:
		team_parts.append(mesh)
