extends Node3D

var body: MeshInstance3D
var label: Label3D
var target_position := Vector3.ZERO
var team_color := ""
var body_material: StandardMaterial3D

func _ready() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	body = MeshInstance3D.new()
	body.mesh = capsule
	add_child(body)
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

func _process(delta: float) -> void:
	global_position = global_position.lerp(target_position,minf(1.0,delta*12.0))
