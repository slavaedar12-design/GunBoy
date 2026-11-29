extends Node

const SAVE_PATH := "user://gunboy_profile.cfg"
var nickname := "Player"
var level := 1
var xp := 0
var credits := 800
var rating := 1000
var kills := 0
var headshots := 0
var deaths := 0
var wins := 0
var losses := 0
var matches_played := 0
var inventory := ["pistol_glock","knife_default"]
var skins := ["default"]
var equipped_skins := {"pistol_glock":"default","knife_default":"default"}
var equipment := {"armor":false,"helmet":false,"grenades":1}
var settings := {"quality":"Performance","sensitivity":1.0,"language":"ru","volume":0.8,"invert_y":false}
var match_history: Array = []
var friends: Array = []

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		save_profile()
		return
	nickname = str(cfg.get_value("profile","nickname",nickname))
	level = int(cfg.get_value("profile","level",level))
	xp = int(cfg.get_value("profile","xp",xp))
	credits = int(cfg.get_value("profile","credits",credits))
	rating = int(cfg.get_value("profile","rating",rating))
	kills = int(cfg.get_value("stats","kills",kills))
	headshots = int(cfg.get_value("stats","headshots",headshots))
	deaths = int(cfg.get_value("stats","deaths",deaths))
	wins = int(cfg.get_value("stats","wins",wins))
	losses = int(cfg.get_value("stats","losses",losses))
	matches_played = int(cfg.get_value("stats","matches_played",matches_played))
	inventory = cfg.get_value("inventory","weapons",inventory)
	skins = cfg.get_value("inventory","skins",skins)
	equipped_skins = cfg.get_value("inventory","equipped_skins",equipped_skins)
	equipment = cfg.get_value("inventory","equipment",equipment)
	settings = cfg.get_value("settings","values",settings)
	match_history = cfg.get_value("history","matches",match_history)
	friends = cfg.get_value("social","friends",friends)

func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile","nickname",nickname)
	cfg.set_value("profile","level",level)
	cfg.set_value("profile","xp",xp)
	cfg.set_value("profile","credits",credits)
	cfg.set_value("profile","rating",rating)
	cfg.set_value("stats","kills",kills)
	cfg.set_value("stats","headshots",headshots)
	cfg.set_value("stats","deaths",deaths)
	cfg.set_value("stats","wins",wins)
	cfg.set_value("stats","losses",losses)
	cfg.set_value("stats","matches_played",matches_played)
	cfg.set_value("inventory","weapons",inventory)
	cfg.set_value("inventory","skins",skins)
	cfg.set_value("inventory","equipped_skins",equipped_skins)
	cfg.set_value("inventory","equipment",equipment)
	cfg.set_value("settings","values",settings)
	cfg.set_value("history","matches",match_history)
	cfg.set_value("social","friends",friends)
	cfg.save(SAVE_PATH)

func add_kill(is_player: bool = false) -> void:
	kills += 1
	xp += 25
	credits += 300 if is_player else 150
	_update_level()
	save_profile()

func add_death() -> void:
	deaths += 1
	save_profile()

func finish_match(won: bool, mode: String, frag_count: int) -> void:
	matches_played += 1
	if won:
		wins += 1
		xp += 250
		credits += 500
		if mode == "Соревновательный 5v5": rating += 25
		elif mode == "Дуэль 1 на 1": rating += 12
	else:
		losses += 1
		xp += 80
		rating = maxi(0,rating-12)
	match_history.push_front({"mode":mode,"won":won,"kills":frag_count,"date":Time.get_datetime_string_from_system()})
	while match_history.size() > 20:
		match_history.pop_back()
	_update_level()
	save_profile()

func _update_level() -> void:
	while xp >= level*500:
		xp -= level*500
		level += 1
		credits += 250

func purchase_weapon(weapon_id: String, price: int) -> bool:
	if inventory.has(weapon_id) or credits < price:
		return false
	credits -= price
	inventory.append(weapon_id)
	save_profile()
	return true

func open_case() -> Dictionary:
	const CASE_COST := 700
	if credits < CASE_COST:
		return {"ok":false,"message":"Недостаточно кредитов"}
	credits -= CASE_COST
	var pool := [
		{"id":"camo_forest","name":"Лесной камуфляж","rarity":"Обычный","weight":55},
		{"id":"neon_pulse","name":"Неоновый импульс","rarity":"Редкий","weight":28},
		{"id":"crimson_edge","name":"Багровая грань","rarity":"Эпический","weight":13},
		{"id":"golden_core","name":"Золотое ядро","rarity":"Легендарный","weight":4}
	]
	var roll := randi_range(1,100)
	var total := 0
	var reward: Dictionary = pool[0]
	for item in pool:
		total += int(item.weight)
		if roll <= total:
			reward = item
			break
	if not skins.has(reward.id):
		skins.append(reward.id)
	save_profile()
	return {"ok":true,"reward":reward}

func equip_skin(weapon_id: String, skin_id: String) -> bool:
	if not inventory.has(weapon_id) or not skins.has(skin_id):
		return false
	equipped_skins[weapon_id] = skin_id
	save_profile()
	return true

func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	save_profile()

func purchase_equipment(item_id: String, price: int) -> bool:
	if credits < price:
		return false
	match item_id:
		"armor":
			if bool(equipment.get("armor",false)): return false
			equipment["armor"] = true
		"helmet":
			if bool(equipment.get("armor",false)) and bool(equipment.get("helmet",false)): return false
			equipment["armor"] = true
			equipment["helmet"] = true
		"grenade":
			if int(equipment.get("grenades",1)) >= 2: return false
			equipment["grenades"] = int(equipment.get("grenades",1))+1
		_:
			return false
	credits -= price
	save_profile()
	return true

func add_friend(friend_name: String) -> bool:
	var clean_name := friend_name.strip_edges()
	if clean_name.is_empty() or clean_name == nickname or friends.has(clean_name):
		return false
	friends.append(clean_name)
	save_profile()
	return true

func remove_friend(friend_name: String) -> void:
	friends.erase(friend_name)
	save_profile()

func purchase_ammo(price: int = 200) -> bool:
	if credits < price:
		return false
	credits -= price
	save_profile()
	return true
