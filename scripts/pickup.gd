extends Area3D

var pickup_type := "ammo"
var amount := 30
var pulse_time := 0.0
var mesh_node: MeshInstance3D

func _ready() -> void:
	add_to_group("pickups")
	var sphere := SphereMesh.new()
	sphere.radius = 0.32
	sphere.height = 0.64
	mesh_node = MeshInstance3D.new()
	mesh_node.mesh = sphere
	var material := StandardMaterial3D.new()
	if pickup_type == "ammo":
		material.albedo_color = Color(0.2,0.85,1.0)
	elif pickup_type == "health":
		material.albedo_color = Color(0.2,1.0,0.45)
	elif pickup_type == "armor":
		material.albedo_color = Color(0.95,0.72,0.18)
	else:
		material.albedo_color = Color(0.18,0.32,0.18)
	material.emission_enabled = true
	material.emission = material.albedo_color
	mesh_node.material_override = material
	add_child(mesh_node)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.0
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	pulse_time += delta
	mesh_node.position.y = 0.12 + sin(pulse_time*2.5)*0.12
	mesh_node.rotation.y += delta*1.2

func _on_body_entered(body: Node3D) -> void:
	if body.has_method("apply_pickup") and body.apply_pickup(pickup_type,amount):
		queue_free()
