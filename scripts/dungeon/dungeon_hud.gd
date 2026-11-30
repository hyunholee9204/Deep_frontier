# 던전 화면 UI: 체력 막대, 물약·구르기 안내, 스테이지·방 진행, 보스 체력, 큰 알림, 결과 창
extends CanvasLayer

var _dungeon: Node
var _hp_bar: _Bar
var _hp_label: Label
var _skills_label: Label
var _stage_label: Label
var _diff_label: Label
var _progress_label: Label
var _boss_box: VBoxContainer
var _boss_name: Label
var _boss_bar: _Bar
var _banner: Label
var _banner_tween: Tween
var _result: PanelContainer


func setup(dungeon: Node) -> void:
	_dungeon = dungeon
	layer = 2
	_build()
	refresh_info()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 왼쪽 위 (상태창 아래): 체력
	var hp_panel := PanelContainer.new()
	hp_panel.position = Vector2(12, 130)
	hp_panel.custom_minimum_size = Vector2(300, 0)
	hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hp_panel)
	var hp_box := VBoxContainer.new()
	hp_box.add_theme_constant_override("separation", 4)
	hp_panel.add_child(hp_box)
	_hp_label = _label(hp_box, "", 16, Color(1, 0.9, 0.85))
	_hp_bar = _Bar.new()
	_hp_bar.custom_minimum_size = Vector2(252, 14)
	_hp_bar.fill = Color(0.9, 0.25, 0.25)
	hp_box.add_child(_hp_bar)
	_skills_label = _label(hp_box, "", 14, Color(0.8, 0.76, 0.68))

	# 오른쪽 위: 스테이지, 방 진행
	var info := PanelContainer.new()
	info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info.offset_left = -260
	info.offset_right = -12
	info.offset_top = 12
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(info)
	var info_box := VBoxContainer.new()
	info.add_child(info_box)
	_diff_label = _label(info_box, "", 15, Color.WHITE)
	_stage_label = _label(info_box, "", 20, Color(1, 0.85, 0.4))
	_progress_label = _label(info_box, "", 15, Color(0.85, 0.82, 0.75))

	# 가운데 위: 보스 체력
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -270
	_boss_box.offset_right = 270
	_boss_box.offset_top = 76
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_box)
	_boss_name = _label(_boss_box, "", 18, Color(1, 0.6, 0.5))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar = _Bar.new()
	_boss_bar.custom_minimum_size = Vector2(540, 16)
	_boss_bar.fill = Color(0.85, 0.2, 0.3)
	_boss_box.add_child(_boss_bar)
	_boss_box.hide()

	# 가운데: 큰 알림
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.offset_left = -500
	_banner.offset_right = 500
	_banner.offset_top = -150
	_banner.offset_bottom = -90
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 40)
	_banner.add_theme_constant_override("outline_size", 10)
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	root.add_child(_banner)


func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _process(_delta: float) -> void:
	if _dungeon == null:
		return
	var fighter: Fighter = _dungeon.fighter
	_hp_label.text = "체력   %d / %d" % [fighter.hp, fighter.max_hp]
	_hp_bar.value = float(fighter.hp) / fighter.max_hp
	_hp_bar.queue_redraw()
	var dodge := "준비" if fighter.dodge_ready() >= 1.0 else "..."
	_skills_label.text = "[%s] 물약 %d개\n[%s] 구르기 %s\n공격력 %d     방어력 %d" % [Game.binding_text("potion"), fighter.potion_count(),
		Game.binding_text("dodge"), dodge, fighter.weapon_damage(), Game.total_defense()]
	var boss: Monster = _dungeon.boss
	_boss_box.visible = boss != null and is_instance_valid(boss) and not boss.is_dead()
	if _boss_box.visible:
		_boss_name.text = "%s   %d / %d" % [boss.display_name, maxi(boss.hp, 0), boss.max_hp]
		_boss_bar.value = float(maxi(boss.hp, 0)) / boss.max_hp
		_boss_bar.queue_redraw()


func refresh_info() -> void:
	if _stage_label == null:
		return
	_stage_label.text = "%s   %s" % [_dungeon.stage_name(), _dungeon.world["name"]]
	var diff: Dictionary = DungeonData.difficulty(_dungeon.difficulty)
	_diff_label.text = diff["name"]
	_diff_label.add_theme_color_override("font_color", diff["color"])
	var p: Vector2i = _dungeon.room_progress()
	var line := "방 %d / %d" % [mini(p.x + 1, p.y), p.y] if p.x < p.y else "모든 방 클리어"
	if _dungeon.fighting():
		line += "   ·   남은 몬스터 %d" % _dungeon.monster_count()
	line += "\n이번 판 전리품: %d G" % _dungeon.run_coins
	_progress_label.text = line


## 화면 가운데 큰 글자 (잠깐 보였다가 사라짐)
func banner(text: String, color: Color = Color.WHITE, small: bool = false) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.add_theme_font_size_override("font_size", 28 if small else 40)
	if _banner_tween:
		_banner_tween.kill()
	_banner.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_interval(1.2)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.6)


# ---------- 결과 창 ----------

func show_result(cleared: bool, data: Dictionary) -> void:
	Game.lock_input()
	_result = PanelContainer.new()
	_result.set_anchors_preset(Control.PRESET_CENTER)
	_result.offset_left = -300
	_result.offset_right = 300
	_result.offset_top = -210
	_result.offset_bottom = 210
	add_child(_result)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_result.add_child(box)
	var title := _label(box, "", 34, Color(1, 0.85, 0.35) if cleared else Color(1, 0.45, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = ("%s 클리어!" % _dungeon.stage_name()) if cleared else "쓰러졌다..."
	var diff_name := DungeonData.difficulty_name(_dungeon.difficulty)
	var sub := _label(box, "", 16, Color(0.85, 0.8, 0.72))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(HSeparator.new())

	var lines: Array[String] = []
	var items: Dictionary = data.get("items", {})
	if cleared:
		sub.text = "[%s]  %s" % [diff_name, _dungeon.world["name"]] + ("   ·   첫 클리어 보너스 골드 x2" if data.get("first", false) else "")
		lines.append("몬스터에게서 얻은 골드   +%d G" % data["run_coins"])
		lines.append("클리어 보상   +%d G" % data["reward_coins"])
		for item in items:
			lines.append("%s   x%d" % [item, items[item]])
		if data.get("first", false) and DungeonData.is_boss_stage(_dungeon.stage) and _dungeon.stage + 1 < DungeonData.STAGE_COUNT:
			lines.append("새로운 세계가 열렸어요: %s" % DungeonData.WORLDS[DungeonData.world_of(_dungeon.stage) + 1]["name"])
		if data.get("first", false) and _dungeon.stage == 9:
			for diff in DungeonData.DIFFICULTY_ORDER:
				var info: Dictionary = DungeonData.DIFFICULTIES[diff]
				if info["unlock"] == _dungeon.difficulty:
					lines.append("새 난이도가 열렸어요: %s" % info["name"])
		if data.get("first", false):
			lines.append("최대 체력 +1  (지금 %d)" % DungeonData.player_max_hp())
	else:
		sub.text = "이번 판에서 모은 전리품을 잃었어요"
		var lost := "%d G" % data["run_coins"]
		for item in items:
			lost += ",  %s x%d" % [item, items[item]]
		lines.append("잃은 전리품:  " + lost)
		lines.append("장비와 가방 속 물건은 그대로예요.")
		lines.append("더 좋은 무기·방어구를 만들거나 물약을 챙겨 다시 도전하세요!")
	var body := _label(box, "\n".join(lines), 17, Color(0.95, 0.92, 0.85))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)
	var stage: int = _dungeon.stage
	if cleared and stage + 1 < DungeonData.STAGE_COUNT:
		_button(buttons, "다음 스테이지  (%s)" % DungeonData.stage_name(stage + 1), func(): _leave(func(): Game.enter_dungeon(stage + 1)))
	elif not cleared:
		_button(buttons, "다시 도전", func(): _leave(func(): Game.enter_dungeon(stage)))
	_button(buttons, "마을로 돌아가기", func(): _leave(func(): Game.go_to(Game.VILLAGE_SCENE, "dungeon")))
	UiFx.pop_in(_result)
	buttons.get_child(0).grab_focus()


func _button(parent: Control, text: String, on_pressed: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 50)
	b.pressed.connect(on_pressed)
	parent.add_child(b)


func _leave(action: Callable) -> void:
	Game.unlock_input()
	action.call()


func result_visible() -> bool:
	return _result != null and _result.visible


# 체력 막대
class _Bar extends Control:
	var value := 1.0
	var fill := Color.RED

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.08, 0.05, 0.05, 0.9))
		var w := size.x * clampf(value, 0.0, 1.0)
		draw_rect(Rect2(Vector2(1, 1), Vector2(maxf(w - 2, 0), size.y - 2)), fill)
		draw_rect(Rect2(Vector2(1, 1), Vector2(maxf(w - 2, 0), (size.y - 2) * 0.4)), fill.lightened(0.3))
		draw_rect(r, Color(0.45, 0.35, 0.25), false, 1.5)
