extends CharacterBody3D

var health := 100
var move_timer := 0.0
var move_dir := Vector3.ZERO
var body_mesh: MeshInstance3D

func _ready() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.19, 0.14)
	body_mesh.material_override = mat
	add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.8
	collision.shape = shape
	add_child(collision)

func _physics_process(delta: float) -> void:
	move_timer -= delta
	if move_timer <= 0.0:
		move_timer = randf_range(1.0, 3.0)
		move_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	velocity.x = move_dir.x * 1.2
	velocity.z = move_dir.z * 1.2
	move_and_slide()

func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()
