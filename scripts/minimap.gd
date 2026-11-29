extends Control

const WORLD_SPAN := 48.0
var refresh_timer := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	position = Vector2(-198,18)
	custom_minimum_size = Vector2(180,180)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _process(delta: float) -> void:
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.08
		queue_redraw()

func _world_to_map(world_position: Vector3) -> Vector2:
	var normalized := Vector2(world_position.x/WORLD_SPAN+0.5,world_position.z/WORLD_SPAN+0.5)
	return Vector2(clampf(normalized.x,0.0,1.0)*size.x,clampf(normalized.y,0.0,1.0)*size.y)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.015,0.025,0.045,0.82),true)
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.35,0.65,0.82,0.9),false,2.0)
	for i in range(1,4):
		var offset := size.x*float(i)/4.0
		draw_line(Vector2(offset,0),Vector2(offset,size.y),Color(0.45,0.6,0.72,0.18),1.0)
		draw_line(Vector2(0,offset),Vector2(size.x,offset),Color(0.45,0.6,0.72,0.18),1.0)
	for marker in get_tree().get_nodes_in_group("cover_points"):
		if marker is Node3D:
			var point: Vector2 = _world_to_map(marker.global_position)
			draw_rect(Rect2(point-Vector2(2.5,2.5),Vector2(5,5)),Color(0.7,0.76,0.82,0.28),true)
	for bot in get_tree().get_nodes_in_group("bots"):
		if not (bot is Node3D):
			continue
		var bot_color := Color(0.95,0.22,0.16) if str(bot.get("team")) == "red" else Color(0.18,0.52,1.0)
		draw_circle(_world_to_map(bot.global_position),4.0,bot_color)
	for remote in get_tree().get_nodes_in_group("remote_players"):
		if not (remote is Node3D):
			continue
		var remote_color := Color(0.18,0.52,1.0) if str(remote.get("team_color")) == "blue" else Color(0.95,0.22,0.16)
		draw_circle(_world_to_map(remote.global_position),4.5,remote_color)
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		var player_point := _world_to_map(player.global_position)
		draw_circle(player_point,5.5,Color(0.35,1.0,0.72))
		var direction := Vector2(-sin(player.rotation.y),-cos(player.rotation.y))
		draw_line(player_point,player_point+direction*13.0,Color(0.35,1.0,0.72),2.0)
	draw_string(ThemeDB.fallback_font,Vector2(8,15),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(0.8,0.9,1.0))
