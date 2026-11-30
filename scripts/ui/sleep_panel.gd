# 침대에서 자기: 일어날 시각을 고르면 화면이 어두워졌다가 그 시각에 깨어남 (게임이 저장됨)
#   빠른 선택: 오전 6·7·9시, 정오, 오후 6·9시 / -1시간 +1시간으로 조절
#   자는 동안 지난 시간만큼 용광로도 구워짐
extends PanelContainer

var _wake := 7 * 60                   # 일어날 시각 (하루 중 몇 분)
var _now_label: Label
var _wake_label: Label
var _info_label: Label
var _sleeping := false
var _curtain: ColorRect
var _zzz: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(560, 0)
	offset_left = -280
	offset_right = 280
	offset_top = -200
	offset_bottom = 180
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var title := Label.new()
	title.text = "잠자기"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.75, 0.82, 1.0))
	root.add_child(title)
	_now_label = _label(root, 16, Color(0.85, 0.82, 0.75))
	root.add_child(HSeparator.new())

	var q := Label.new()
	q.text = "언제 일어날까요?"
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", 17)
	root.add_child(q)
	var quick := GridContainer.new()
	quick.columns = 3
	quick.add_theme_constant_override("h_separation", 8)
	quick.add_theme_constant_override("v_separation", 8)
	quick.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(quick)
	for h in [6, 7, 9, 12, 18, 21]:
		var b := Button.new()
		b.text = _hour_text(h * 60)
		b.custom_minimum_size = Vector2(150, 40)
		b.pressed.connect(func():
			_wake = h * 60
			_refresh())
		quick.add_child(b)

	var adjust := HBoxContainer.new()
	adjust.alignment = BoxContainer.ALIGNMENT_CENTER
	adjust.add_theme_constant_override("separation", 10)
	root.add_child(adjust)
	var minus := Button.new()
	minus.text = "- 1시간"
	minus.custom_minimum_size = Vector2(90, 40)
	minus.pressed.connect(func():
		_wake = posmod(_wake - 60, 1440)
		_refresh())
	adjust.add_child(minus)
	_wake_label = Label.new()
	_wake_label.custom_minimum_size = Vector2(180, 0)
	_wake_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wake_label.add_theme_font_size_override("font_size", 22)
	_wake_label.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	adjust.add_child(_wake_label)
	var plus := Button.new()
	plus.text = "+ 1시간"
	plus.custom_minimum_size = Vector2(90, 40)
	plus.pressed.connect(func():
		_wake = posmod(_wake + 60, 1440)
		_refresh())
	adjust.add_child(plus)
	_info_label = _label(root, 15, Color(0.8, 0.78, 0.7))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	root.add_child(buttons)
	var sleep := Button.new()
	sleep.text = "잠자기"
	sleep.custom_minimum_size = Vector2(160, 48)
	sleep.pressed.connect(_sleep)
	buttons.add_child(sleep)
	var cancel := Button.new()
	cancel.text = "그만두기"
	cancel.custom_minimum_size = Vector2(140, 48)
	cancel.pressed.connect(close)
	buttons.add_child(cancel)


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


static func _hour_text(minute: int) -> String:
	var h := minute / 60
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%s %d:%02d" % ["오전" if h < 12 else "오후", h12, minute % 60]


func open() -> void:
	show()
	Game.lock_input()
	_wake = Game.WAKE_TIME
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	if _sleeping:
		return
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _sleep_minutes() -> int:
	var passed := _wake - int(Game.day_minutes)
	if passed <= 0:
		passed += 1440
	return passed


func _refresh() -> void:
	_now_label.text = "지금: " + Game.time_text()
	_wake_label.text = _hour_text(_wake)
	var passed := _sleep_minutes()
	var tomorrow := _wake <= int(Game.day_minutes)
	_info_label.text = "%s %s에 일어나요   (%d시간 %d분 잠)" % ["내일" if tomorrow else "오늘", _hour_text(_wake), passed / 60, passed % 60]


# 화면이 어두워지고 "쿨쿨..." -> 시간이 지나고 -> 저장 -> 밝아지며 깨어남
func _sleep() -> void:
	if _sleeping:
		return
	_sleeping = true
	hide()
	var layer := CanvasLayer.new()
	layer.layer = 50
	get_tree().current_scene.add_child(layer)
	_curtain = ColorRect.new()
	_curtain.color = Color(0.02, 0.02, 0.06, 0.0)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(_curtain)
	_zzz = Label.new()
	_zzz.set_anchors_preset(Control.PRESET_CENTER)
	_zzz.offset_left = -200
	_zzz.offset_right = 200
	_zzz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zzz.add_theme_font_size_override("font_size", 36)
	_zzz.add_theme_color_override("font_color", Color(0.75, 0.82, 1.0))
	_zzz.modulate.a = 0.0
	_zzz.text = "쿨쿨..."
	layer.add_child(_zzz)
	var tween := create_tween()
	tween.tween_property(_curtain, "color:a", 1.0, 0.8)
	tween.parallel().tween_property(_zzz, "modulate:a", 1.0, 0.8)
	await tween.finished
	var passed := Game.advance_to(_wake)
	Sound.play("potion", 0.6)
	await get_tree().create_timer(1.0).timeout
	var saved := Game.save_game()
	var back := create_tween()
	back.tween_property(_curtain, "color:a", 0.0, 0.8)
	back.parallel().tween_property(_zzz, "modulate:a", 0.0, 0.5)
	await back.finished
	layer.queue_free()
	_sleeping = false
	Game.unlock_input()
	Game.hud.show_toast("%d시간 %d분 푹 잤다! %s%s" % [passed / 60, passed % 60, Game.time_text(), "   (저장됨)" if saved else ""], Color(0.8, 0.9, 1.0))
