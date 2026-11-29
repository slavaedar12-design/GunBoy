extends Control

var joystick_index := -1
var joystick_center := Vector2.ZERO
var joystick_value := Vector2.ZERO
var touch_modes := {}
var button_actions := {
	"fire":Vector2(0.91,0.82),
	"jump":Vector2(0.76,0.85),
	"reload":Vector2(0.91,0.62),
	"aim":Vector2(0.76,0.63),
	"crouch":Vector2(0.61,0.84),
	"switch_weapon":Vector2(0.61,0.63),
	"grenade":Vector2(0.46,0.63)
}
var button_radius := 48.0
var button_scale := 1.0
var joystick_scale := 1.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = OS.has_feature("mobile")
	add_to_group("mobile_controls")
	apply_settings()
	queue_redraw()

func apply_settings() -> void:
	button_scale = clampf(float(ProfileData.settings.get("button_scale",1.0)),0.7,1.5)
	joystick_scale = clampf(float(ProfileData.settings.get("joystick_scale",1.0)),0.7,1.5)
	button_radius = 48.0*button_scale
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_touch(event.index,event.position)
		else:
			_end_touch(event.index)
		accept_event()
	elif event is InputEventScreenDrag:
		var mode: String = str(touch_modes.get(event.index,""))
		if mode == "joystick":
			_update_joystick(event.position)
		elif mode == "look":
			var player := get_tree().get_first_node_in_group("player")
			if is_instance_valid(player):
				player.look_by_touch(event.relative)
		accept_event()

func _begin_touch(index: int, position: Vector2) -> void:
	for action in button_actions:
		var center := Vector2(button_actions[action].x * size.x,button_actions[action].y * size.y)
		if position.distance_to(center) <= button_radius * 1.5:
			touch_modes[index] = action
			Input.action_press(action)
			queue_redraw()
			return
	if position.x < size.x * 0.42 and position.y > size.y * 0.42:
		joystick_index = index
		joystick_center = Vector2(size.x * 0.16,size.y * 0.78)
		touch_modes[index] = "joystick"
		_update_joystick(position)
	else:
		touch_modes[index] = "look"
	queue_redraw()

func _update_joystick(position: Vector2) -> void:
	var radius := 68.0*joystick_scale
	joystick_value = (position - joystick_center) / radius
	if joystick_value.length() > 1.0:
		joystick_value = joystick_value.normalized()
	_set_axis("move_left","move_right",joystick_value.x)
	_set_axis("move_forward","move_back",joystick_value.y)
	queue_redraw()

func _set_axis(negative_action: String, positive_action: String, value: float) -> void:
	Input.action_release(negative_action)
	Input.action_release(positive_action)
	if value < -0.08:
		Input.action_press(negative_action,-value)
	elif value > 0.08:
		Input.action_press(positive_action,value)

func _end_touch(index: int) -> void:
	var mode: String = str(touch_modes.get(index,""))
	if mode == "joystick":
		joystick_index = -1
		joystick_value = Vector2.ZERO
		for action in ["move_left","move_right","move_forward","move_back"]:
			Input.action_release(action)
	elif button_actions.has(mode):
		Input.action_release(mode)
	touch_modes.erase(index)
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	var base := Vector2(size.x * 0.16,size.y * 0.78)
	draw_circle(base,72.0*joystick_scale,Color(0.1,0.15,0.22,0.34))
	draw_arc(base,72.0*joystick_scale,0.0,TAU,48,Color(0.65,0.8,0.95,0.55),3.0)
	draw_circle(base+joystick_value*38.0*joystick_scale,34.0*joystick_scale,Color(0.45,0.75,0.95,0.48))
	for action in button_actions:
		var center := Vector2(button_actions[action].x*size.x,button_actions[action].y*size.y)
		var active := Input.is_action_pressed(action)
		draw_circle(center,button_radius,Color(0.08,0.14,0.22,0.58 if active else 0.34))
		draw_arc(center,button_radius,0.0,TAU,32,Color(0.72,0.88,1.0,0.7),2.0)
		var labels := {"fire":"ОГОНЬ","jump":"ПРЫЖОК","reload":"R","aim":"ПРИЦЕЛ","crouch":"НИЗКО","switch_weapon":"СМЕНА","grenade":"ГРАНАТА"}
		var font := ThemeDB.fallback_font
		draw_string(font,center+Vector2(-button_radius*0.68,5),labels[action],HORIZONTAL_ALIGNMENT_CENTER,button_radius*1.35,14,Color.WHITE)
