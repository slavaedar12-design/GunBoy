extends CanvasLayer

const WeaponCatalogScript = preload("res://scripts/weapon_catalog.gd")
var manager: Node
var backdrop: ColorRect
var center: CenterContainer
var panel: PanelContainer
var message := ""
var online_status: Label
var online_mode_select: OptionButton
var online_address_input: LineEdit
var online_port_input: LineEdit
var online_nickname_input: LineEdit
var rooms_container: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	backdrop = ColorRect.new()
	backdrop.color = Color(0.015, 0.025, 0.045, 0.92)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_show_home()
	if not NetworkClient.room_joined.is_connected(_on_room_joined):
		NetworkClient.room_joined.connect(_on_room_joined)
	if not NetworkClient.room_list_received.is_connected(_on_room_list_received):
		NetworkClient.room_list_received.connect(_on_room_list_received)
	if not NetworkClient.status_changed.is_connected(_on_network_status):
		NetworkClient.status_changed.connect(_on_network_status)

func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_home()

func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _show_page(title: String, subtitle: String = "") -> VBoxContainer:
	if is_instance_valid(panel):
		panel.queue_free()
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", Color(0.42, 0.86, 1.0))
	column.add_child(heading)
	if not subtitle.is_empty():
		var note := Label.new()
		note.text = subtitle
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(note)
	return column

func _add_button(parent: VBoxContainer, caption: String, action: Callable, disabled: bool = false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(420, 42)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.pressed.connect(func():
		AudioManager.play_ui()
		action.call()
	)
	parent.add_child(button)
	return button

func _show_home() -> void:
	var column := _show_page("GUNBOY", "Тактический FPS • Локальная версия\nКредиты: %d   Уровень: %d   Рейтинг: %d" % [ProfileData.credits, ProfileData.level, ProfileData.rating])
	_add_button(column, "СВОБОДНАЯ ТРЕНИРОВКА", func(): _launch("Свободная тренировка"))
	_add_button(column, "ТРЕНИРОВКА СТРЕЛЬБЫ", func(): _launch("Тренировка стрельбы"))
	_add_button(column, "ДУЭЛЬ 1 НА 1 С БОТОМ", func(): _launch("Дуэль 1 на 1"))
	_add_button(column, "ТРЕНИРОВКА", func(): _launch("Тренировка"))
	_add_button(column, "БОЙ НАСМЕРТЬ — 20 ФРАГОВ", func(): _launch("Бой насмерть"))
	_add_button(column, "БОЙ С БОТАМИ", func(): _launch("Бой с ботами"))
	_add_button(column, "КОМАНДНЫЙ БОЙ", func(): _launch("Командный бой"))
	_add_button(column, "ЗАКЛАДКА БОМБЫ — АТАКА", func(): _launch("Закладка бомбы"))
	_add_button(column, "ЗАКЛАДКА БОМБЫ — ЗАЩИТА", func(): _launch("Защита бомбы"))
	_add_button(column, "СЕТЕВАЯ ИГРА", _show_online)
	_add_button(column, "ДРУЗЬЯ И ПРИГЛАШЕНИЯ", _show_friends)
	_add_button(column, "ВЫБРАТЬ КАРТУ", _show_maps)
	_add_button(column, "АРСЕНАЛ И МАГАЗИН", _show_armory)
	_add_button(column, "ЭКИПИРОВКА И ЭКОНОМИКА", _show_equipment)
	_add_button(column, "ИНВЕНТАРЬ И СКИНЫ", _show_inventory)
	_add_button(column, "ОТКРЫТЬ КЕЙС — 700 КРЕДИТОВ", _open_case)
	_add_button(column, "ПРОФИЛЬ И СТАТИСТИКА", _show_profile)
	_add_button(column, "НАСТРОЙКИ", _show_settings)
	_add_button(column, "СЛОЖНОСТЬ БОТОВ: %s" % ["Новичок","Лёгкая","Обычная","Сложная","Эксперт"][manager.bot_difficulty], func():
		manager.bot_difficulty = (manager.bot_difficulty + 1) % 5
		_show_home()
	)
	_add_button(column, "ПРОДОЛЖИТЬ", close)

func _launch(mode: String) -> void:
	close()
	if mode != "Онлайн" and NetworkClient.is_online():
		NetworkClient.disconnect_from_server()
	if is_instance_valid(manager):
		manager.start_mode(mode)

func _show_armory() -> void:
	var column := _show_page("АРСЕНАЛ", "Покупай оружие за кредиты. Уже приобретённое можно экипировать.")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(480, 360)
	column.add_child(scroll)
	var list := VBoxContainer.new()
	scroll.add_child(list)
	for item in WeaponCatalogScript.get_all():
		var id := str(item.id)
		var owned := ProfileData.inventory.has(id)
		var label := "%s  •  %s  •  %d кр." % [item.name, item.type, int(item.price)]
		var button := Button.new()
		button.text = label + ("  [ЭКИПИРОВАТЬ]" if owned else "  [КУПИТЬ]")
		button.custom_minimum_size = Vector2(450, 38)
		button.disabled = not owned and ProfileData.credits < int(item.price)
		button.pressed.connect(func():
			if ProfileData.inventory.has(id):
				if is_instance_valid(manager) and is_instance_valid(manager.player):
					manager.player.equip_weapon_by_id(id)
				message = "Экипировано: " + str(item.name)
			else:
				if ProfileData.purchase_weapon(id, int(item.price)):
					message = "Куплено: " + str(item.name)
			_show_armory()
		)
		list.add_child(button)
	var balance := Label.new()
	balance.text = "Баланс: %d кредитов" % ProfileData.credits
	column.add_child(balance)
	if not message.is_empty():
		var msg := Label.new()
		msg.text = message
		column.add_child(msg)
	_add_button(column, "НАЗАД", _show_home)

func _show_inventory() -> void:
	var lines := "Оружие: " + ", ".join(PackedStringArray(ProfileData.inventory))
	lines += "\n\nСкины: " + ", ".join(PackedStringArray(ProfileData.skins))
	var column := _show_page("ИНВЕНТАРЬ", lines + "\n\nВыбери скин для текущего оружия:")
	var weapon_id := "rifle_ak"
	if is_instance_valid(manager) and is_instance_valid(manager.player):
		weapon_id = manager.player.weapon_id
	for skin_value in ProfileData.skins:
		var skin_id := str(skin_value)
		_add_button(column,"НАДЕТЬ: "+skin_id,func():
			ProfileData.equip_skin(weapon_id,skin_id)
			if is_instance_valid(manager) and is_instance_valid(manager.player):
				manager.player.equip_weapon_by_id(weapon_id)
			_show_inventory()
		)
	_add_button(column, "НАЗАД", _show_home)

func _open_case() -> void:
	var reward := ProfileData.open_case()
	if bool(reward.ok):
		var item: Dictionary = reward.reward
		message = "ВЫПАЛО: %s — %s" % [item.name, item.rarity]
	else:
		message = str(reward.message)
	var column := _show_page("КЕЙС", message)
	_add_button(column, "ОТКРЫТЬ ЕЩЁ", _open_case, ProfileData.credits < 700)
	_add_button(column, "НАЗАД", _show_home)

func _show_profile() -> void:
	var kd := float(ProfileData.kills) / maxf(1.0, float(ProfileData.deaths))
	var subtitle := "%s\nУровень: %d   Опыт: %d\nКредиты: %d   MMR: %d\nУбийства: %d   Хедшоты: %d   Смерти: %d   K/D: %.2f\nПобеды: %d   Поражения: %d   Матчи: %d" % [ProfileData.nickname, ProfileData.level, ProfileData.xp, ProfileData.credits, ProfileData.rating, ProfileData.kills, ProfileData.headshots, ProfileData.deaths, kd, ProfileData.wins, ProfileData.losses, ProfileData.matches_played]
	var column := _show_page("ПРОФИЛЬ", subtitle)
	_add_button(column, "НАЗАД", _show_home)

func _show_settings() -> void:
	var quality := str(ProfileData.settings.get("quality","Performance"))
	var sensitivity := float(ProfileData.settings.get("sensitivity",1.0))
	var button_scale := float(ProfileData.settings.get("button_scale",1.0))
	var joystick_scale := float(ProfileData.settings.get("joystick_scale",1.0))
	var volume := float(ProfileData.settings.get("volume",0.8))
	var invert_y := bool(ProfileData.settings.get("invert_y",false))
	var column := _show_page("НАСТРОЙКИ", "Качество: %s\nЧувствительность мыши: %.2f" % [quality, sensitivity])
	_add_button(column, "ПЕРЕКЛЮЧИТЬ ГРАФИКУ", func():
		ProfileData.set_setting("quality", "High Quality" if quality == "Performance" else "Performance")
		if is_instance_valid(manager): manager.apply_quality_settings()
		_show_settings()
	)
	_add_button(column, "ЧУВСТВИТЕЛЬНОСТЬ +", func():
		ProfileData.set_setting("sensitivity", minf(3.0, sensitivity + 0.1))
		_show_settings()
	)
	_add_button(column, "ЧУВСТВИТЕЛЬНОСТЬ −", func():
		ProfileData.set_setting("sensitivity", maxf(0.2, sensitivity - 0.1))
		_show_settings()
	)
	_add_button(column,"ИНВЕРСИЯ МЫШИ ПО Y: %s" % ("ВКЛ" if invert_y else "ВЫКЛ"),func():
		ProfileData.set_setting("invert_y",not invert_y)
		_show_settings()
	)
	_add_button(column, "КНОПКИ +", func():
		ProfileData.set_setting("button_scale",minf(1.5,button_scale+0.1))
		get_tree().call_group("mobile_controls","apply_settings")
		_show_settings()
	)
	_add_button(column, "КНОПКИ −", func():
		ProfileData.set_setting("button_scale",maxf(0.7,button_scale-0.1))
		get_tree().call_group("mobile_controls","apply_settings")
		_show_settings()
	)
	_add_button(column, "ДЖОЙСТИК +", func():
		ProfileData.set_setting("joystick_scale",minf(1.5,joystick_scale+0.1))
		get_tree().call_group("mobile_controls","apply_settings")
		_show_settings()
	)
	_add_button(column, "ДЖОЙСТИК −", func():
		ProfileData.set_setting("joystick_scale",maxf(0.7,joystick_scale-0.1))
		get_tree().call_group("mobile_controls","apply_settings")
		_show_settings()
	)
	_add_button(column,"ГРОМКОСТЬ +",func():
		ProfileData.set_setting("volume",minf(1.0,volume+0.1))
		AudioManager.apply_settings()
		_show_settings()
	)
	_add_button(column,"ГРОМКОСТЬ −",func():
		ProfileData.set_setting("volume",maxf(0.0,volume-0.1))
		AudioManager.apply_settings()
		_show_settings()
	)
	_add_button(column, "НАЗАД", _show_home)

func _show_online() -> void:
	var column := _show_page("СЕТЕВАЯ ИГРА", "Реальный ENet-мультиплеер. Введи IP выделенного сервера и UDP-порт 2456.")
	online_address_input = LineEdit.new()
	online_address_input.placeholder_text = "IP сервера (например 127.0.0.1)"
	online_address_input.text = "127.0.0.1"
	column.add_child(online_address_input)
	online_port_input = LineEdit.new()
	online_port_input.text = "2456"
	online_port_input.placeholder_text = "UDP порт"
	column.add_child(online_port_input)
	online_nickname_input = LineEdit.new()
	online_nickname_input.text = ProfileData.nickname
	online_nickname_input.placeholder_text = "Никнейм"
	column.add_child(online_nickname_input)
	online_mode_select = OptionButton.new()
	for mode_name in ["Обычный 5v5","Соревновательный 5v5","Дуэль 1 на 1"]:
		online_mode_select.add_item(mode_name)
	column.add_child(online_mode_select)
	var room_id := LineEdit.new()
	room_id.placeholder_text = "Код комнаты для подключения"
	column.add_child(room_id)
	online_status = Label.new()
	online_status.text = "Статус: не подключено"
	online_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(online_status)
	_add_button(column,"СОЗДАТЬ КОМНАТУ",func():
		ProfileData.nickname = online_nickname_input.text
		ProfileData.save_profile()
		NetworkClient.connect_and_create(online_address_input.text,int(online_port_input.text),online_nickname_input.text,online_mode_select.get_item_text(online_mode_select.selected))
	)
	_add_button(column,"БЫСТРЫЙ ПОИСК МАТЧА",func():
		ProfileData.nickname = online_nickname_input.text
		ProfileData.save_profile()
		NetworkClient.connect_and_quick_match(online_address_input.text,int(online_port_input.text),online_nickname_input.text,online_mode_select.get_item_text(online_mode_select.selected))
	)
	_add_button(column,"ПОДКЛЮЧИТЬСЯ ПО КОДУ",func():
		ProfileData.nickname = online_nickname_input.text
		ProfileData.save_profile()
		NetworkClient.connect_and_join(online_address_input.text,int(online_port_input.text),room_id.text,online_nickname_input.text)
	)
	_add_button(column,"ОБНОВИТЬ СПИСОК КОМНАТ",func(): NetworkClient.request_room_list(online_address_input.text,int(online_port_input.text)))
	rooms_container = VBoxContainer.new()
	column.add_child(rooms_container)
	_add_button(column,"ОТКЛЮЧИТЬСЯ",func(): NetworkClient.disconnect_from_server())
	_add_button(column,"НАЗАД",_show_home)

func _on_network_status(value: String) -> void:
	if is_instance_valid(online_status):
		online_status.text = value

func _on_room_joined(info: Dictionary) -> void:
	message = "Комната: %s • код: %s" % [str(info.get("name","GunBoy")),str(info.get("id",""))]
	if is_instance_valid(manager):
		close()
		manager.start_mode("Онлайн")

func _show_equipment() -> void:
	var armor_owned := bool(ProfileData.equipment.get("armor",false))
	var helmet_owned := bool(ProfileData.equipment.get("helmet",false))
	var grenade_count := int(ProfileData.equipment.get("grenades",1))
	var column := _show_page("ЭКИПИРОВКА", "Броня и гранаты покупаются за кредиты перед матчем. Броня поглощает часть урона, шлем снижает урон в голову.")
	_add_button(column,"КЕВЛАР — 650 КР.",func():
		if ProfileData.purchase_equipment("armor",650):
			if is_instance_valid(manager) and is_instance_valid(manager.player):
				manager.player.armor = 100
			message = "Броня куплена"
		_show_equipment()
	,armor_owned)
	_add_button(column,"КЕВЛАР + ШЛЕМ — 1000 КР.",func():
		if ProfileData.purchase_equipment("helmet",1000):
			if is_instance_valid(manager) and is_instance_valid(manager.player):
				manager.player.armor = 100
				manager.player.helmet = true
			message = "Броня и шлем куплены"
		_show_equipment()
	,armor_owned and helmet_owned)
	_add_button(column,"ПАТРОНЫ +60 — 200 КР.",func():
		if is_instance_valid(manager) and is_instance_valid(manager.player) and ProfileData.purchase_ammo(200):
			manager.player.reserve = mini(240,manager.player.reserve+60)
			manager.player._save_ammo()
			message = "Боеприпасы куплены"
		_show_equipment()
	)
	_add_button(column,"ДОПОЛНИТЕЛЬНАЯ ГРАНАТА — 300 КР.",func():
		if ProfileData.purchase_equipment("grenade",300):
			if is_instance_valid(manager) and is_instance_valid(manager.player):
				manager.player.grenades = int(ProfileData.equipment.get("grenades",1))
			message = "Граната куплена"
		_show_equipment()
	,grenade_count >= 2)
	var balance := Label.new()
	balance.text = "Кредиты: %d • Гранаты в раунде: %d" % [ProfileData.credits,grenade_count]
	column.add_child(balance)
	if not message.is_empty():
		var note := Label.new()
		note.text = message
		column.add_child(note)
	_add_button(column,"НАЗАД",_show_home)

func _show_maps() -> void:
	var column := _show_page("ВЫБОР КАРТЫ","Выбери арену для следующего раунда.")
	var names := ["Dust Zone","Mirage City","Inferno Streets","Industrial","Winter Base","Urban Strike","Vertical City","Neon Port"]
	var online_lock := NetworkClient.is_online()
	if online_lock:
		var note := Label.new()
		note.text = "Смена карты отключена во время сетевого матча"
		column.add_child(note)
	for i in range(names.size()):
		var map_index := i
		_add_button(column,names[i],func():
			if is_instance_valid(manager):
				manager.change_map(map_index)
			close()
		,online_lock)
	_add_button(column,"НАЗАД",_show_home)

func _on_room_list_received(rooms: Array) -> void:
	if not is_instance_valid(rooms_container):
		return
	for child in rooms_container.get_children():
		child.queue_free()
	if rooms.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Открытых комнат пока нет."
		rooms_container.add_child(empty_label)
		return
	for item in rooms:
		var room_data: Dictionary = item
		var room_code := str(room_data.get("id",""))
		var room_count := int(room_data.get("player_count",0))
		var max_players := int(room_data.get("max_players",10))
		var room_button := Button.new()
		room_button.text = "%s • %s • %d/%d" % [str(room_data.get("mode","Матч")),str(room_data.get("name","GunBoy")),room_count,max_players]
		room_button.disabled = bool(room_data.get("started",false)) or room_count >= max_players
		room_button.pressed.connect(func():
			if is_instance_valid(online_address_input) and is_instance_valid(online_port_input) and is_instance_valid(online_nickname_input):
				NetworkClient.connect_and_join(online_address_input.text,int(online_port_input.text),room_code,online_nickname_input.text)
		)
		rooms_container.add_child(room_button)

func _show_friends() -> void:
	var column := _show_page("ДРУЗЬЯ И ПРИГЛАШЕНИЯ","Список друзей хранится локально. Чтобы пригласить друга в онлайн, отправь ему код комнаты.")
	var friend_input := LineEdit.new()
	friend_input.placeholder_text = "Никнейм друга"
	column.add_child(friend_input)
	_add_button(column,"ДОБАВИТЬ ДРУГА",func():
		if ProfileData.add_friend(friend_input.text):
			message = "Друг добавлен"
		else:
			message = "Не удалось добавить: проверь никнейм или дубликат"
		_show_friends()
	)
	for friend_name in ProfileData.friends:
		var friend_row := HBoxContainer.new()
		var friend_label := Label.new()
		friend_label.text = str(friend_name)
		friend_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		friend_row.add_child(friend_label)
		var remove_button := Button.new()
		remove_button.text = "УДАЛИТЬ"
		remove_button.pressed.connect(func():
			ProfileData.remove_friend(str(friend_name))
			_show_friends()
		)
		friend_row.add_child(remove_button)
		column.add_child(friend_row)
	var invite_button := Button.new()
	invite_button.text = "СКОПИРОВАТЬ КОД КОМНАТЫ"
	invite_button.disabled = not NetworkClient.in_room
	invite_button.pressed.connect(func():
		var invite_code := str(NetworkClient.room_info["id"] if NetworkClient.room_info.has("id") else "")
		DisplayServer.clipboard_set("GunBoy • %s • сервер: %s:2456" % [invite_code,online_address_input.text if is_instance_valid(online_address_input) else "IP сервера"])
		message = "Приглашение скопировано"
	)
	column.add_child(invite_button)
	_add_button(column,"НАЗАД",_show_home)
