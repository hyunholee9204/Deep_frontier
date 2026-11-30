# 던전 동굴 입구 창 (광산 창과 같은 구성)
#   위: 난이도 탭 (쉬움 / 어려움 / 매우 어려움) - 난이도마다 1-1 ~ 10-10 진행 기록이 따로 있음
#   왼쪽: 세계 10곳 (색 번호, 이름, 깬 수 / 잠김)
#   오른쪽: 세계 미리보기(몬스터·보스가 움직임) + 스테이지 10칸 + 핵심 정보 3칸(스테이지 · 함정 · 보상) + 입장 버튼
extends PanelContainer

var _world := 0
var _selected := 0
var _diff_buttons := {}
var _rows: Array[_WorldRow] = []
var _preview: _WorldPreview
var _world_name: Label
var _world_desc: Label
var _chip: Label
var _cells: Array[_StageCell] = []
var _stage_value: Label
var _stage_sub: Label
var _hazard_box: VBoxContainer
var _reward_value: Label
var _reward_items: HBoxContainer
var _status: Label
var _warning: Label
var _enter_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(960, 620)
	offset_left = -480
	offset_right = 480
	offset_top = -310
	offset_bottom = 310
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# 제목 + 닫기
	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "던전 동굴"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.55, 0.45))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.add_theme_color_override("font_hover_color", Color(1, 0.55, 0.45))
	close_button.pressed.connect(close)
	header.add_child(close_button)

	# 난이도 탭
	var diffs := HBoxContainer.new()
	diffs.alignment = BoxContainer.ALIGNMENT_CENTER
	diffs.add_theme_constant_override("separation", 8)
	root.add_child(diffs)
	for diff in DungeonData.DIFFICULTY_ORDER:
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(200, 40)
		b.add_theme_font_size_override("font_size", 16)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_select_difficulty.bind(diff))
		diffs.add_child(b)
		_diff_buttons[diff] = b

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	root.add_child(content)

	# ----- 왼쪽: 세계 목록 -----
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(250, 0)
	list.add_theme_constant_override("separation", 4)
	content.add_child(list)
	for w in DungeonData.WORLD_COUNT:
		var row := _WorldRow.new()
		row.index = w
		row.pressed.connect(_select_world.bind(w))
		list.add_child(row)
		_rows.append(row)

	# ----- 오른쪽 -----
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	content.add_child(right)

	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.1, 0.08, 0.07)
	frame_style.border_color = Color(0.5, 0.38, 0.22)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", frame_style)
	right.add_child(frame)
	_preview = _WorldPreview.new()
	_preview.custom_minimum_size = Vector2(0, 168)
	frame.add_child(_preview)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.5)
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -54
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.add_child(shade)
	_world_name = _overlay_label(_preview, 22, -54, -26, 6)
	_world_desc = _overlay_label(_preview, 14, -26, -4, 4)
	_world_desc.add_theme_color_override("font_color", Color(0.92, 0.9, 0.85))
	_chip = Label.new()
	_chip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_chip.offset_left = -150
	_chip.offset_right = -10
	_chip.offset_top = 8
	_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chip.add_theme_font_size_override("font_size", 15)
	var chip := StyleBoxFlat.new()
	chip.bg_color = Color(0, 0, 0, 0.6)
	chip.set_corner_radius_all(10)
	chip.set_content_margin_all(4)
	_chip.add_theme_stylebox_override("normal", chip)
	_preview.add_child(_chip)

	# 스테이지 10칸
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6)
	right.add_child(strip)
	for i in DungeonData.STAGES_PER_WORLD:
		var cell := _StageCell.new()
		cell.index = i
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.pressed.connect(_select_stage.bind(i))
		strip.add_child(cell)
		_cells.append(cell)

	# 핵심 정보 3칸
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 10)
	right.add_child(tiles)
	var stage_tile := _tile(tiles, "스테이지")
	_stage_value = _value_label(stage_tile, 20)
	_stage_sub = _value_label(stage_tile, 14)
	_stage_sub.add_theme_color_override("font_color", Color(0.85, 0.8, 0.72))
	var hazard_tile := _tile(tiles, "함정")
	_hazard_box = VBoxContainer.new()
	_hazard_box.add_theme_constant_override("separation", 2)
	hazard_tile.add_child(_hazard_box)
	var reward_tile := _tile(tiles, "클리어 보상")
	_reward_value = _value_label(reward_tile, 20)
	_reward_value.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	_reward_items = HBoxContainer.new()
	_reward_items.add_theme_constant_override("separation", 4)
	reward_tile.add_child(_reward_items)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)

	# 아래: 내 상태 + 입장
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	right.add_child(bottom)
	var status_box := VBoxContainer.new()
	status_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_box.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(status_box)
	_status = _value_label(status_box, 15)
	_status.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	_warning = _value_label(status_box, 14)
	_warning.add_theme_color_override("font_color", Color(1, 0.55, 0.45))
	_enter_button = Button.new()
	_enter_button.custom_minimum_size = Vector2(240, 54)
	_enter_button.add_theme_font_size_override("font_size", 21)
	_enter_button.pressed.connect(_enter)
	bottom.add_child(_enter_button)


func _overlay_label(parent: Control, font_size: int, top: float, bottom: float, outline: int) -> Label:
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	l.offset_left = 14
	l.offset_top = top
	l.offset_bottom = bottom
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	parent.add_child(l)
	return l


func _tile(parent: Control, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 1.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.25)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.75, 0.7, 0.62))
	box.add_child(label)
	return box


func _value_label(parent: Control, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l


func open() -> void:
	show()
	Game.lock_input()
	if not DungeonData.difficulty_unlocked(Game.dungeon_difficulty):
		Game.dungeon_difficulty = "easy"
	_jump_to_next()
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


# 지금 난이도에서 다음에 깰 스테이지로
func _jump_to_next() -> void:
	var next := mini(Game.dungeon_cleared, DungeonData.STAGE_COUNT - 1)
	_world = DungeonData.world_of(next)
	_selected = next % DungeonData.STAGES_PER_WORLD


func _stage_index() -> int:
	return _world * DungeonData.STAGES_PER_WORLD + _selected


func _select_difficulty(diff: String) -> void:
	if not DungeonData.difficulty_unlocked(diff):
		return
	Game.dungeon_difficulty = diff
	_jump_to_next()
	_refresh()


func _select_world(w: int) -> void:
	_world = w
	var next := Game.dungeon_cleared
	_selected = next % DungeonData.STAGES_PER_WORLD if DungeonData.world_of(next) == w else 0
	_refresh()


func _select_stage(i: int) -> void:
	if not Game.dungeon_unlocked(_world * DungeonData.STAGES_PER_WORLD + i):
		return
	_selected = i
	_refresh()


func _refresh() -> void:
	var diff := Game.dungeon_difficulty
	var d := DungeonData.difficulty(diff)

	# 난이도 탭 (잠긴 탭은 마우스를 올리면 여는 조건이 보임)
	for key in _diff_buttons:
		var b: Button = _diff_buttons[key]
		var info: Dictionary = DungeonData.DIFFICULTIES[key]
		var open := DungeonData.difficulty_unlocked(key)
		b.text = ("%s   %d / %d" % [info["name"], Game.dungeon_progress_of(key), DungeonData.STAGE_COUNT]) if open else "%s   잠김" % info["name"]
		b.tooltip_text = info["desc"] if open else "%s 1-10 보스를 깨면 열려요" % DungeonData.difficulty_name(info["unlock"])
		b.disabled = not open
		b.button_pressed = key == diff
		var c: Color = info["color"]
		for state in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, c if state == "font_color" else c.lightened(0.25))

	# 세계 목록
	for row in _rows:
		row.selected = row.index == _world
		row.queue_redraw()

	# 미리보기
	var world: Dictionary = DungeonData.WORLDS[_world]
	_preview.set_world(_world, diff)
	_world_name.text = "%d. %s" % [_world + 1, world["name"]]
	_world_name.add_theme_color_override("font_color", world["accent"])
	_world_desc.text = world["desc"]
	var first_stage := _world * DungeonData.STAGES_PER_WORLD
	var cleared := clampi(Game.dungeon_cleared - first_stage, 0, DungeonData.STAGES_PER_WORLD)
	_chip.text = "%s  ·  %d / 10" % [d["name"], cleared]
	_chip.add_theme_color_override("font_color", d["color"])

	# 스테이지 칸
	for cell in _cells:
		cell.stage = first_stage + cell.index
		cell.selected = cell.index == _selected
		cell.disabled = not Game.dungeon_unlocked(cell.stage)
		cell.queue_redraw()

	_refresh_stage()


func _refresh_stage() -> void:
	var diff := Game.dungeon_difficulty
	var d := DungeonData.difficulty(diff)
	var stage := _stage_index()
	var world: Dictionary = DungeonData.WORLDS[_world]
	var boss := DungeonData.is_boss_stage(stage)
	var rng := RandomNumberGenerator.new()
	rng.seed = stage
	var rooms := DungeonData.stage_rooms(stage, rng, diff)

	# 스테이지: 이름 · 레벨 / 방 · 몬스터 수 (· 보스)
	_stage_value.text = "%s   레벨 %d" % [DungeonData.stage_name(stage), DungeonData.level(stage)]
	var sub := "방 %d개  ·  몬스터 약 %d마리" % [rooms.size(), DungeonData.monster_total(rooms)]
	if boss:
		sub = "방 %d개  ·  보스 %s" % [rooms.size(), world["boss"]["name"]]
	if float(d["elite"]) > 0.0:
		sub += "  ·  정예 %d%%" % int(float(d["elite"]) * 100)
	_stage_sub.text = sub

	# 함정
	for child in _hazard_box.get_children():
		_hazard_box.remove_child(child)
		child.queue_free()
	var hazards: Array = world["layout"]["hazards"]
	if hazards.is_empty():
		var none := _value_label(_hazard_box, 17)
		none.text = "없음"
		none.add_theme_color_override("font_color", Color(0.7, 0.68, 0.62))
	for kind in hazards:
		var info: Dictionary = DungeonData.HAZARDS[kind]
		var name_label := _value_label(_hazard_box, 17)
		name_label.text = "■ " + info["name"]
		name_label.add_theme_color_override("font_color", info["color"])
		var desc := _value_label(_hazard_box, 13)
		desc.text = info["desc"]
		desc.add_theme_color_override("font_color", Color(0.82, 0.78, 0.7))

	# 보상: 골드 + 재료 그림
	var first_clear := stage >= Game.dungeon_cleared
	var reward := DungeonData.clear_reward(stage, first_clear, rng, diff)
	_reward_value.text = "약 %s G%s" % [MinePanel._comma(reward["coins"]), "  (첫 클리어 x2)" if first_clear else ""]
	for child in _reward_items.get_children():
		_reward_items.remove_child(child)
		child.queue_free()
	for item in reward["items"]:
		var icon := _ItemIcon.new()
		icon.item = item
		icon.custom_minimum_size = Vector2(28, 28)
		icon.tooltip_text = "%s  x%d" % [item, reward["items"][item]]
		_reward_items.add_child(icon)

	# 내 상태 · 경고 · 입장
	_status.text = "내 상태   체력 %d  ·  공격력 %d  ·  방어력 %d  ·  물약 %d개" % [
		DungeonData.player_max_hp(), _best_damage(), Game.total_defense(), _potions()]
	var has_sword := Game.has_sword()
	var open := Game.dungeon_unlocked(stage)
	_enter_button.text = ("보스 도전" if boss else "입장하기") if open else "잠김"
	_enter_button.disabled = not open or not has_sword
	if not has_sword:
		_warning.text = "검이 없어요! C 제작에서 나무 검을 만들어 오세요"
	elif _potions() == 0:
		_warning.text = "회복 물약이 없어요. 약초로 만들 수 있어요"
	else:
		_warning.text = "추천 장비: " + _recommend(stage, diff)
		_warning.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
		return
	_warning.add_theme_color_override("font_color", Color(1, 0.55, 0.45))


static func _recommend(stage: int, diff: String) -> String:
	var w := DungeonData.world_of(stage)
	var gears := ["나무 검", "돌 검 + 나무 방어구", "구리 검 + 구리 방어구", "철 검 + 구리 방어구", "철 검 + 철 방어구",
		"금 검 + 철 방어구", "금 검 + 철·금 방어구", "금 검 + 금 방어구", "다이아몬드 검 + 금 방어구", "다이아몬드 검 + 다이아몬드 방어구"]
	var gear: String = gears[w]
	match diff:
		"hard":
			return gear + ", 물약 넉넉히"
		"very_hard":
			return gear + " (명품), 큰 회복 물약"
	return gear


static func _best_damage() -> int:
	var sword := Game.held_sword()
	if sword.is_empty():
		sword = Game.get_equipment(Game.best_sword_ref())
	return Items.damage(sword) if not sword.is_empty() else Items.FIST_DAMAGE


static func _potions() -> int:
	var total := 0
	for p in Items.POTIONS:
		total += Game.get_count(p)
	return total


func _enter() -> void:
	var stage := _stage_index()
	if not Game.dungeon_unlocked(stage) or not Game.has_sword():
		return
	hide()
	Game.unlock_input()
	Game.enter_dungeon(stage)


# 아이템 그림만
class _ItemIcon extends Control:
	var item := ""

	func _draw() -> void:
		ItemIcon.draw(self, Rect2(Vector2.ZERO, size), item)


# 왼쪽 목록 한 줄: 세계 색 번호 배지 + 이름 + 상태 (깬 수 / 완료 / 잠김)
class _WorldRow extends Button:
	var index := 0
	var selected := false

	func _init() -> void:
		custom_minimum_size = Vector2(0, 42)
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var info: Dictionary = DungeonData.WORLDS[index]
		var first := index * DungeonData.STAGES_PER_WORLD
		var open := Game.dungeon_unlocked(first)
		var done := clampi(Game.dungeon_cleared - first, 0, DungeonData.STAGES_PER_WORLD)
		var accent: Color = info["accent"]
		if selected:
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(accent, 0.12))
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), accent, false, 2.0)
		var font := get_theme_default_font()
		var c := Vector2(22, size.y / 2.0)
		draw_circle(c, 12, accent.darkened(0.45) if open else Color(0.3, 0.28, 0.26))
		draw_circle(c, 10, accent if open else Color(0.42, 0.4, 0.37))
		draw_string(font, c + Vector2(-12, 5.5), str(index + 1), HORIZONTAL_ALIGNMENT_CENTER, 24, 14, Color(0.12, 0.1, 0.08))
		draw_string(font, Vector2(42, size.y / 2.0 + 6), info["name"], HORIZONTAL_ALIGNMENT_LEFT, size.x - 110, 17,
			Color(0.95, 0.92, 0.85) if open else Color(0.55, 0.52, 0.48))
		var status := "잠김"
		var color := Color(0.55, 0.5, 0.45)
		if open and done >= DungeonData.STAGES_PER_WORLD:
			status = "완료 ✓"
			color = Color(0.6, 0.95, 0.6)
		elif open:
			status = "%d / 10" % done
			color = Color(0.85, 0.82, 0.75)
		draw_string(font, Vector2(size.x - 78, size.y / 2.0 + 5), status, HORIZONTAL_ALIGNMENT_RIGHT, 68, 14, color)


# 스테이지 한 칸: 번호 + 상태 (깸 = 초록 체크 / 다음 도전 = 금색 / 잠김 = 어둡게), 10번째는 왕관
class _StageCell extends Button:
	var index := 0
	var stage := 0
	var selected := false

	func _init() -> void:
		custom_minimum_size = Vector2(0, 48)
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
		var cleared := stage < Game.dungeon_cleared
		var open := Game.dungeon_unlocked(stage)
		var font := get_theme_default_font()
		var bg := Color(0.25, 0.5, 0.25, 0.35) if cleared else (Color(0.55, 0.42, 0.15, 0.35) if open else Color(0, 0, 0, 0.2))
		draw_rect(r, bg)
		if selected:
			draw_rect(r, Color(1, 0.85, 0.4), false, 2.5)
		var boss := DungeonData.is_boss_stage(stage)
		var text_color := Color(0.95, 0.92, 0.85) if open else Color(0.45, 0.43, 0.4)
		draw_string(font, Vector2(0, size.y / 2.0 + (1 if boss else 6)), str(index + 1), HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, text_color)
		if boss:              # 왕관
			var c := Vector2(size.x / 2.0, size.y - 11)
			var gold := Color(1, 0.8, 0.3) if open else Color(0.45, 0.4, 0.3)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 4), c + Vector2(-7, -3), c + Vector2(-3.5, 0), c + Vector2(0, -5),
				c + Vector2(3.5, 0), c + Vector2(7, -3), c + Vector2(7, 4)]), gold)
		if cleared:           # 체크 표시
			draw_polyline(PackedVector2Array([Vector2(size.x - 16, 10), Vector2(size.x - 12, 14), Vector2(size.x - 6, 7)]), Color(0.6, 1, 0.6), 2.0)


# 세계 미리보기: 그 세계의 벽·횃불 색에 몬스터와 보스가 제자리에서 움직임
class _WorldPreview extends Control:
	var _world := -1
	var _diff := ""
	var _monsters: Array[Monster] = []
	var _time := 0.0

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(_place)

	func set_world(w: int, diff: String) -> void:
		if w == _world and diff == _diff:
			return
		_world = w
		_diff = diff
		for m in _monsters:
			m.queue_free()
		_monsters.clear()
		var info: Dictionary = DungeonData.WORLDS[w]
		var stage := w * DungeonData.STAGES_PER_WORLD
		for id in info["monsters"]:
			_add_monster(DungeonData.monster_stats(id, stage, diff), 2.6)
		_add_monster(DungeonData.boss_stats(stage + 9, diff), 1.7)
		_place()
		queue_redraw()

	func _add_monster(stats: Dictionary, s: float) -> void:
		var m := Monster.new()
		m.setup(stats, null)
		m.preview = true
		m.scale = Vector2(s, s)
		add_child(m)
		move_child(m, 0)                  # 글자 그림자보다 뒤에
		_monsters.append(m)

	func _place() -> void:
		var floor_y := size.y - 56.0
		var normal := 0
		for m in _monsters:
			if m.boss:
				m.position = Vector2(size.x - 90.0, floor_y - Monster.SIZES[m.shape].y * Monster.BOSS_SCALE * m.scale.y / 2.0)
				m.facing = -1.0
			else:
				var h: float = Monster.SIZES[m.shape].y * m.scale.y / 2.0
				m.position = Vector2(50.0 + normal * 74.0, floor_y - 40.0 if m.shape == "bat" else floor_y - h)
				m.facing = 1.0
				normal += 1

	func _process(delta: float) -> void:
		_time += delta
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		if _world < 0:
			return
		var info: Dictionary = DungeonData.WORLDS[_world]
		var bg: Color = info["bg"]
		var wall: Color = info["wall"]
		var accent: Color = info["accent"]
		draw_rect(Rect2(Vector2.ZERO, size), bg.lightened(0.08))
		for row in int(size.y / 12.0) + 1:
			var y := row * 12.0
			draw_line(Vector2(0, y), Vector2(size.x, y), bg.lightened(0.02), 1.0)
			var x := 12.0 if row % 2 else 0.0
			while x < size.x:
				draw_line(Vector2(x, y), Vector2(x, y + 12.0), bg.lightened(0.02), 1.0)
				x += 24.0
		for tx in [size.x * 0.18, size.x * 0.5, size.x * 0.82]:
			var flicker := 0.85 + 0.15 * sin(_time * 9.0 + tx)
			var p := Vector2(tx, size.y * 0.22)
			draw_circle(p, 34.0 * flicker, Color(accent, 0.07))
			draw_circle(p, 18.0 * flicker, Color(accent, 0.1))
			draw_rect(Rect2(p.x - 2, p.y, 4, 12), Color(0.35, 0.24, 0.15))
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 4, p.y), Vector2(p.x, p.y - 14 * flicker), Vector2(p.x + 4, p.y)]), accent)
		var floor_y := size.y - 56.0
		draw_rect(Rect2(0, floor_y, size.x, size.y - floor_y), wall)
		draw_rect(Rect2(0, floor_y, size.x, 3.0), wall.lightened(0.15))
