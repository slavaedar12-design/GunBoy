extends SceneTree

const MAP_PATHS := [
	"res://scenes/maps/desert.tscn",
	"res://scenes/maps/city.tscn",
	"res://scenes/maps/inferno.tscn",
	"res://scenes/maps/factory.tscn",
	"res://scenes/maps/winter.tscn",
	"res://scenes/maps/urban.tscn",
	"res://scenes/maps/vertical.tscn",
	"res://scenes/maps/neon.tscn"
]
const WEAPON_CATALOG := preload("res://scripts/weapon_catalog.gd")

func _initialize() -> void:
	call_deferred("_run_smoke_tests")

func _run_smoke_tests() -> void:
	for map_path in MAP_PATHS:
		var packed: PackedScene = load(map_path)
		if packed == null:
			push_error("Cannot load map scene: %s" % map_path)
			quit(1)
			return
		var map_instance := packed.instantiate()
		root.add_child(map_instance)
		await process_frame
		if str(map_instance.get("map_name")).is_empty():
			push_error("Map did not set its display name: %s" % map_path)
			quit(1)
			return
		if map_instance.get_nodes_in_group("spawn_points").size() < 8:
			push_error("Map is missing spawn points: %s" % map_path)
			quit(1)
			return
		map_instance.queue_free()
		await process_frame

	var model_root := Node3D.new()
	root.add_child(model_root)
	var weapons: Array = WEAPON_CATALOG.get_all()
	if weapons.size() < 20:
		push_error("Weapon catalog is unexpectedly small")
		quit(1)
		return
	for weapon in weapons:
		var model := WEAPON_CATALOG.build_view_model(model_root,str(weapon.id),"neon_pulse")
		if model.get_child_count() < 3:
			push_error("Weapon view model is incomplete: %s" % str(weapon.id))
			quit(1)
			return
	print("GunBoy smoke tests passed: %d maps and %d weapon models" % [MAP_PATHS.size(),weapons.size()])
	quit(0)
