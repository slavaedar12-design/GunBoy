extends Node

var sounds: Dictionary = {}
var ui_player: AudioStreamPlayer

func _ready() -> void:
	randomize()
	sounds["shot"] = _make_noise(0.16,105.0,0.88,24.0)
	sounds["bot_shot"] = _make_noise(0.13,145.0,0.68,29.0)
	sounds["reload"] = _make_clank(0.42,620.0)
	sounds["footstep"] = _make_clank(0.10,85.0)
	sounds["jump"] = _make_clank(0.18,190.0)
	sounds["hit"] = _make_noise(0.075,320.0,0.35,55.0)
	sounds["bomb"] = _make_clank(0.35,430.0)
	sounds["ui"] = _make_clank(0.055,880.0)
	ui_player = AudioStreamPlayer.new()
	ui_player.volume_db = -12.0
	add_child(ui_player)
	apply_settings()

func _make_noise(duration: float, frequency: float, noise_amount: float, decay: float) -> AudioStreamWAV:
	return _build_wave(duration,frequency,noise_amount,decay)

func _make_clank(duration: float, frequency: float) -> AudioStreamWAV:
	return _build_wave(duration,frequency,0.12,12.0)

func _build_wave(duration: float, frequency: float, noise_amount: float, decay: float) -> AudioStreamWAV:
	const RATE := 22050
	var count := maxi(1,int(RATE*duration))
	var bytes := PackedByteArray()
	bytes.resize(count*2)
	for i in range(count):
		var time := float(i)/float(RATE)
		var envelope := exp(-time*decay)
		var tone := sin(TAU*frequency*time)*0.45
		var noise := randf_range(-1.0,1.0)*noise_amount
		var sample := clampf((tone+noise)*envelope,-1.0,1.0)
		bytes.encode_s16(i*2,int(sample*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream

func play_3d(sound_name: String, parent: Node3D, world_position: Vector3, volume_db: float = -4.0) -> void:
	if not sounds.has(sound_name) or not is_instance_valid(parent):
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = sounds[sound_name]
	player.volume_db = volume_db
	player.unit_size = 8.0
	player.max_distance = 55.0
	parent.add_child(player)
	player.global_position = world_position
	player.finished.connect(player.queue_free)
	player.play()

func play_ui(sound_name: String = "ui") -> void:
	if sounds.has(sound_name) and is_instance_valid(ui_player):
		ui_player.stream = sounds[sound_name]
		ui_player.play()

func apply_settings() -> void:
	var volume := clampf(float(ProfileData.settings.get("volume",0.8)),0.0,1.0)
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(volume,0.001)))
		AudioServer.set_bus_mute(bus,volume <= 0.001)
