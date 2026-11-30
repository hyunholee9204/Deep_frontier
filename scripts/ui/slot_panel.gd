# 저장 슬롯 목록 (최대 3개)
# NEW 모드: 새 게임을 저장할 슬롯 고르기 (이미 있으면 덮어쓰기 확인)
# LOAD 모드: 이어할 슬롯 고르기, 삭제
class_name SlotPanel
extends PanelContainer

signal slot_chosen(slot: int)
signal closed
signal _answered(yes: bool)

enum Mode { NEW, LOAD }

var mode := Mode.NEW

@onready var content: VBoxContainer = %Content
@onready var header: Label = %Header
@onready var slot_list: VBoxContainer = %SlotList
@onready var back_button: Button = %BackButton
@onready var confirm_box: VBoxContainer = %ConfirmBox
@onready var confirm_label: Label = %ConfirmLabel
@onready var confirm_yes: Button = %ConfirmYes
@onready var confirm_no: Button = %ConfirmNo


func _ready() -> void:
	back_button.pressed.connect(close)
	confirm_yes.pressed.connect(func(): _answered.emit(true))
	confirm_no.pressed.connect(func(): _answered.emit(false))
	confirm_box.hide()


func open(new_mode: Mode) -> void:
	mode = new_mode
	header.text = "저장 슬롯 선택" if mode == Mode.NEW else "이어하기"
	content.show()
	confirm_box.hide()
	_build()
	show()
	UiFx.pop_in(self)


func close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if confirm_box.visible:
			_answered.emit(false)
		else:
			close()


func _build() -> void:
	for child in slot_list.get_children():
		slot_list.remove_child(child)
		child.queue_free()

	var first_button: Button = null
	for slot in Game.SLOT_COUNT:
		var data := Game.read_slot(slot)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		slot_list.add_child(row)

		var card := _make_card(slot, data)
		card.disabled = data.is_empty() and mode == Mode.LOAD
		card.pressed.connect(_on_card_pressed.bind(slot, not data.is_empty()))
		row.add_child(card)
		if first_button == null and not card.disabled:
			first_button = card

		if mode == Mode.LOAD and not data.is_empty():
			var delete := Button.new()
			delete.text = "삭제"
			delete.custom_minimum_size = Vector2(76, 0)
			delete.add_theme_font_size_override("font_size", 16)
			delete.add_theme_color_override("font_color", Color(1, 0.55, 0.5))
			delete.add_theme_color_override("font_hover_color", Color(1, 0.4, 0.35))
			delete.pressed.connect(_on_delete_pressed.bind(slot))
			row.add_child(delete)

	if first_button:
		first_button.grab_focus()
	else:
		back_button.grab_focus()


# 슬롯 카드: 슬롯 번호 배지 + 풍경 액자 속 캐릭터 + 이름 + 마지막 플레이 시간 + 현재 상황
func _make_card(slot: int, data: Dictionary) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(600, 112)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if data.is_empty():
		# 빈 슬롯은 반투명하게
		for state in ["normal", "hover", "pressed", "disabled"]:
			var box := (get_theme_stylebox(state, "Button") as StyleBoxFlat).duplicate() as StyleBoxFlat
			box.bg_color = Color(box.bg_color, 0.35)
			if state == "normal" or state == "disabled":
				box.border_color = Color(0.4, 0.3, 0.2, 0.6)
			card.add_theme_stylebox_override(state, box)

	var inner := HBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 14
	inner.offset_right = -16
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 16)
	card.add_child(inner)

	inner.add_child(_SlotBadge.new(slot + 1, not data.is_empty()))
	inner.add_child(_Portrait.new(data))

	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_constant_override("separation", 3)
	inner.add_child(info)

	if data.is_empty():
		if mode == Mode.NEW:
			_add_label(info, "새로운 모험", 24, Color(0.95, 0.85, 0.6))
			_add_label(info, "이 슬롯에서 새 캐릭터를 만들어 시작합니다", 15, Color(0.7, 0.65, 0.58))
		else:
			_add_label(info, "비어 있음", 22, Color(0.55, 0.5, 0.45))
	else:
		_add_label(info, data.get("name", "광부"), 24, Color(1, 0.86, 0.45))
		var location_names := {"village": "마을", "house": "내 집", "mine": "광산 입구", "build": "건축 부지"}
		var location: String = location_names.get(data.get("location", "mine"), "광산 입구")
		if data.get("location") == "mine" and data.has("mine_index"):
			location = "%d번 광산" % (int(data["mine_index"]) + 1)
		var old_names := ["", "낡은 곡괭이", "돌 곡괭이", "철 곡괭이", "금 곡괭이"]   # 예전 저장 파일용
		var tool_name: String = data.get("tool_summary", old_names[clampi(int(data.get("pickaxe_level", 1)), 1, 4)])
		_add_label(info, "%s   ·   %s G   ·   %s" % [location, MinePanel._comma(int(data.get("coins", 0))), tool_name], 16, Color(0.8, 0.85, 0.95))
		_add_label(info, "마지막 플레이  %s   ·   총 %s" % [Game.format_datetime(int(data.get("saved_at", 0))),
			Game.format_play_time(float(data.get("play_time", 0)))], 14, Color(0.7, 0.66, 0.6))
	return card


# 슬롯 번호 배지 (동그란 메달)
class _SlotBadge extends Control:
	var number: int
	var filled: bool

	func _init(n: int, has_data: bool) -> void:
		number = n
		filled = has_data
		custom_minimum_size = Vector2(34, 0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y / 2.0)
		var gold := Color(0.85, 0.63, 0.28) if filled else Color(0.45, 0.38, 0.3)
		draw_circle(c, 15.0, gold.darkened(0.45))
		draw_circle(c, 13.0, gold)
		draw_circle(c + Vector2(-3, -3), 6.0, Color(1, 1, 1, 0.12))
		var font := get_theme_default_font()
		draw_string(font, Vector2(c.x - 15, c.y + 7), str(number), HORIZONTAL_ALIGNMENT_CENTER, 30, 19, Color(0.2, 0.12, 0.05))


# 캐릭터 액자: 작은 하늘·잔디 풍경 위에 캐릭터 (빈 슬롯은 + 표시)
class _Portrait extends Control:
	var data: Dictionary

	func _init(slot_data: Dictionary) -> void:
		data = slot_data
		custom_minimum_size = Vector2(76, 0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		if data.is_empty():
			return
		var look := CharacterLook.new()
		look.apply(data.get("appearance", {}))
		look.scale = Vector2(4, 4)
		add_child(look)
		resized.connect(func(): look.position = Vector2(size.x / 2.0, size.y / 2.0 + 10))
		look.position = Vector2(size.x / 2.0, size.y / 2.0 + 10)

	func _draw() -> void:
		var r := Rect2(Vector2(2, 8), Vector2(size.x - 4, size.y - 16))
		if data.is_empty():
			draw_rect(r, Color(0, 0, 0, 0.25))
			draw_rect(r, Color(0.55, 0.45, 0.32, 0.6), false, 2.0)
			var c := r.get_center()
			draw_rect(Rect2(c - Vector2(12, 2), Vector2(24, 4)), Color(0.85, 0.7, 0.45, 0.8))
			draw_rect(Rect2(c - Vector2(2, 12), Vector2(4, 24)), Color(0.85, 0.7, 0.45, 0.8))
			return
		var sky_top := Color(0.42, 0.65, 0.92)
		var sky_bottom := Color(0.78, 0.9, 0.98)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)]),
			PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
		draw_rect(Rect2(r.position.x, r.end.y - 14, r.size.x, 14), Color(0.45, 0.3, 0.18))
		draw_rect(Rect2(r.position.x, r.end.y - 16, r.size.x, 4), Color(0.36, 0.63, 0.3))
		draw_rect(r, Color(0.3, 0.2, 0.1), false, 2.0)
		draw_rect(r.grow(-2), Color(0.85, 0.63, 0.28, 0.7), false, 1.0)


func _add_label(parent: Control, text: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)


func _on_card_pressed(slot: int, has_data: bool) -> void:
	if mode == Mode.NEW and has_data:
		if not await _ask("슬롯 %d의 저장 데이터를 지우고\n새 게임을 시작할까요?" % (slot + 1)):
			return
	slot_chosen.emit(slot)


func _on_delete_pressed(slot: int) -> void:
	if await _ask("슬롯 %d의 저장 데이터를 삭제할까요?\n삭제하면 되돌릴 수 없습니다." % (slot + 1)):
		Game.delete_slot(slot)
		if not Game.has_any_save():
			close()
			return
	_build()


# 예/아니오 확인창을 띄우고 답을 기다림
func _ask(question: String) -> bool:
	confirm_label.text = question
	content.hide()
	confirm_box.show()
	confirm_no.grab_focus()
	var yes: bool = await _answered
	confirm_box.hide()
	content.show()
	return yes
