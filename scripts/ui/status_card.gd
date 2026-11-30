# 왼쪽 위 상태 카드: 캐릭터 얼굴 + 이름, 골드(오르내릴 때 숫자가 굴러감), 손에 든 물건 + 내구도 막대
class_name StatusCard
extends PanelContainer

const WIDTH := 300.0

var _look: CharacterLook
var _name: Label
var _coins: Label
var _coin_icon: _Coin
var _item_icon: _ItemIcon
var _item_name: Label
var _item_extra: Label
var _bar: _Bar
var _day: Label
var _clock: Label
var _time_icon: _TimeIcon
var _shown_coins := 0.0
var _coin_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(12, 12)
	custom_minimum_size = Vector2(WIDTH, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.07, 0.9)
	style.border_color = Color(0.62, 0.47, 0.26)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 10
	style.content_margin_right = 12
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)

	# 얼굴 (캐릭터 그림을 크게 확대해서 윗몸만 보이게)
	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.32, 0.45, 0.62)
	frame_style.bg_color = frame_style.bg_color.darkened(0.25)
	frame_style.border_color = Color(0.85, 0.68, 0.35)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	var clip := Control.new()
	clip.custom_minimum_size = Vector2(64, 64)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)
	var sky := _Sky.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.add_child(sky)
	_look = CharacterLook.new()
	_look.scale = Vector2(5.2, 5.2)
	_look.position = Vector2(30, 74)
	clip.add_child(_look)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var name_row := HBoxContainer.new()
	info.add_child(name_row)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 17)
	_name.add_theme_color_override("font_color", Color(0.97, 0.94, 0.88))
	_name.clip_text = true
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name)
	_day = Label.new()
	_day.add_theme_font_size_override("font_size", 13)
	_day.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	_day.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_day)
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 1)
	line.color = Color(0.62, 0.47, 0.26, 0.7)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(line)

	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 6)
	info.add_child(coin_row)
	_coin_icon = _Coin.new()
	_coin_icon.custom_minimum_size = Vector2(18, 18)
	_coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_row.add_child(_coin_icon)
	_coins = Label.new()
	_coins.add_theme_font_size_override("font_size", 21)
	_coins.add_theme_color_override("font_color", Color(1, 0.84, 0.35))
	_coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coin_row.add_child(_coins)
	# 시계 (해 / 달)
	_time_icon = _TimeIcon.new()
	_time_icon.custom_minimum_size = Vector2(16, 16)
	_time_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_row.add_child(_time_icon)
	_clock = Label.new()
	_clock.add_theme_font_size_override("font_size", 14)
	_clock.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_row.add_child(_clock)

	var item_row := HBoxContainer.new()
	item_row.add_theme_constant_override("separation", 6)
	info.add_child(item_row)
	_item_icon = _ItemIcon.new()
	_item_icon.custom_minimum_size = Vector2(20, 20)
	_item_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	item_row.add_child(_item_icon)
	_item_name = Label.new()
	_item_name.add_theme_font_size_override("font_size", 14)
	_item_name.add_theme_color_override("font_color", Color(0.82, 0.86, 0.95))
	_item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_name.clip_text = true
	_item_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item_row.add_child(_item_name)
	_item_extra = Label.new()
	_item_extra.add_theme_font_size_override("font_size", 13)
	_item_extra.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
	item_row.add_child(_item_extra)
	_bar = _Bar.new()
	_bar.custom_minimum_size = Vector2(0, 6)
	info.add_child(_bar)

	_shown_coins = Game.coins
	Game.minute_changed.connect(func(_m): _update_clock())
	_update_clock()
	refresh()


func _update_clock() -> void:
	var text := Game.time_text()                 # "3일째  오후 7:30"
	var split := text.find("  ")
	_day.text = text.substr(0, split)
	_clock.text = text.substr(split + 2)
	_time_icon.night = Game.is_night() or Game.darkness().a > 0.45
	_time_icon.queue_redraw()


func refresh() -> void:
	_name.text = Game.player_name
	_look.apply(Game.appearance)
	_look.apply_armor(Game.equipped_tiers())
	_look.helmet = false
	# 골드: 바뀌면 숫자가 굴러가듯 변함 (늘면 반짝)
	if int(_shown_coins) != Game.coins:
		if _coin_tween:
			_coin_tween.kill()
		var gained := Game.coins > int(_shown_coins)
		_coin_tween = create_tween()
		_coin_tween.tween_method(_set_coins, _shown_coins, float(Game.coins), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if gained:
			_coin_icon.shine = 1.0
	else:
		_set_coins(Game.coins)

	# 손에 든 물건
	var ref := Game.held_item()
	_item_icon.item = ref
	_item_icon.queue_redraw()
	var e := Game.get_equipment(ref)
	if not e.is_empty():
		_item_name.text = Items.equipment_name(e)
		_item_name.add_theme_color_override("font_color", Items.GRADE_COLORS[int(e.get("grade", 0))])
		_item_extra.text = "%d / %d" % [e["durability"], e["max_durability"]]
		_bar.value = float(e["durability"]) / maxf(1.0, float(e["max_durability"]))
		_bar.visible = true
	else:
		_item_name.add_theme_color_override("font_color", Color(0.82, 0.86, 0.95))
		if ref == "":
			_item_name.text = "맨손"
			_item_extra.text = ""
		else:
			_item_name.text = ref
			_item_extra.text = "x%d" % Game.get_count(ref)
		_bar.visible = false
	_bar.queue_redraw()


func _set_coins(value: float) -> void:
	_shown_coins = value
	_coins.text = "%s G" % MinePanel._comma(int(round(value)))


# 해 / 달 아이콘
class _TimeIcon extends Control:
	var night := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		if night:
			draw_circle(c, size.x * 0.42, Color(0.95, 0.93, 0.75))
			draw_circle(c + Vector2(size.x * 0.22, -size.x * 0.15), size.x * 0.36, Color(0.1, 0.08, 0.07))
		else:
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0)
				draw_line(c + d * size.x * 0.32, c + d * size.x * 0.48, Color(1, 0.8, 0.3), 1.5)
			draw_circle(c, size.x * 0.26, Color(1, 0.85, 0.3))


# 얼굴 뒤 배경 (하늘색 그라데이션)
class _Sky extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var top := Color(0.45, 0.62, 0.85)
		var bottom := Color(0.2, 0.28, 0.42)
		for i in 8:
			var t := i / 7.0
			draw_rect(Rect2(0, size.y * i / 8.0, size.x, size.y / 8.0 + 1), top.lerp(bottom, t))


# 금화 그림 (골드가 늘면 반짝임)
class _Coin extends Control:
	var shine := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if shine > 0.0:
			shine = maxf(0.0, shine - delta * 2.0)
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_circle(c + Vector2(0, 1), r, Color(0.55, 0.36, 0.08))
		draw_circle(c, r, Color(1, 0.78, 0.22).lerp(Color.WHITE, shine * 0.6))
		draw_circle(c, r * 0.68, Color(0.92, 0.66, 0.15))
		draw_rect(Rect2(c.x - 1, c.y - r * 0.45, 2, r * 0.9), Color(1, 0.88, 0.45))
		draw_circle(c + Vector2(-r * 0.35, -r * 0.35), r * 0.22, Color(1, 1, 0.9, 0.8))


# 손에 든 물건 그림
class _ItemIcon extends Control:
	var item := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if item == "":
			# 맨손: 주먹 모양
			draw_circle(size / 2.0, size.x * 0.32, Color(0.98, 0.8, 0.64))
			draw_line(size / 2.0 + Vector2(-3, -1), size / 2.0 + Vector2(3, -1), Color(0.75, 0.55, 0.42), 1.0)
			return
		ItemIcon.draw(self, Rect2(Vector2.ZERO, size), item)


# 내구도 막대 (많이 남으면 초록, 적으면 빨강)
class _Bar extends Control:
	var value := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.05, 0.04, 0.03, 0.9))
		var color := Color(0.9, 0.3, 0.25).lerp(Color(0.95, 0.8, 0.25), clampf(value * 2.0, 0.0, 1.0))
		if value > 0.5:
			color = Color(0.95, 0.8, 0.25).lerp(Color(0.45, 0.85, 0.35), (value - 0.5) * 2.0)
		draw_rect(Rect2(Vector2(1, 1), Vector2(maxf(0.0, (size.x - 2) * value), size.y - 2)), color)
		draw_rect(Rect2(Vector2(1, 1), Vector2(maxf(0.0, (size.x - 2) * value), 1)), color.lightened(0.35))
