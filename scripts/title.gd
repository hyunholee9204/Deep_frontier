# 타이틀 화면: 이어하기(가장 최근 저장 바로 시작), 새 게임, 불러오기, 설정, 종료
# 뒤에는 해 질 녘 광산 마을 풍경(BackdropLayer)이 천천히 움직이고, 마우스를 따라 살짝 기울어짐
extends Control

const GAME_TITLE := "딥 프런티어"
const LOGO_SHADER := preload("res://scripts/ui/title_logo.gdshader")

@onready var menu: VBoxContainer = %Menu
@onready var title_label: Label = %TitleLabel
@onready var continue_button: Button = %ContinueButton
@onready var new_game_button: Button = %NewGameButton
@onready var load_button: Button = %LoadButton
@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var slot_panel: SlotPanel = %SlotPanel
@onready var dim: ColorRect = %Dim

var _buttons: Array[Button] = []
var _latest_slot := -1
var _continue_info: Label
var _fade: ColorRect
var _time := 0.0
var _starting := false


func _ready() -> void:
	get_tree().paused = false
	Game.leave_game()
	Sound.play_music("title")
	DisplayServer.window_set_title(GAME_TITLE)

	_buttons = [continue_button, new_game_button, load_button, %SettingsButton, %QuitButton]
	continue_button.pressed.connect(_continue_latest)
	new_game_button.pressed.connect(_open_slots.bind(SlotPanel.Mode.NEW))
	load_button.pressed.connect(_open_slots.bind(SlotPanel.Mode.LOAD))
	%SettingsButton.pressed.connect(_open_settings)
	%QuitButton.pressed.connect(get_tree().quit)
	settings_panel.closed.connect(_show_menu)
	slot_panel.closed.connect(_show_menu)
	slot_panel.slot_chosen.connect(_on_slot_chosen)

	_style_logo()
	_style_buttons()
	_add_continue_info()
	_add_footer()
	_show_menu()
	_intro()


func _process(delta: float) -> void:
	_time += delta
	for b in _buttons:
		if b.has_focus():
			b.queue_redraw()


# ---------- 꾸미기 ----------

# 제목: 굵은 글씨 + 금색 그라데이션 + 지나가는 빛 + 뒤쪽 후광
func _style_logo() -> void:
	var base: Font = title_label.get_theme_font("font")
	if base is SystemFont:
		var bold := (base as SystemFont).duplicate() as SystemFont
		bold.font_weight = 800
		title_label.add_theme_font_override("font", bold)
	title_label.add_theme_color_override("font_color", Color.WHITE)
	title_label.add_theme_color_override("font_outline_color", Color(0.22, 0.09, 0.03))
	title_label.add_theme_constant_override("outline_size", 20)
	var mat := ShaderMaterial.new()
	mat.shader = LOGO_SHADER
	title_label.material = mat
	title_label.resized.connect(func():
		mat.set_shader_parameter("width", title_label.size.x)
		mat.set_shader_parameter("text_top", title_label.size.y * 0.5 - 44.0)
		mat.set_shader_parameter("text_height", 92.0))
	var glow := _LogoGlow.new()
	glow.show_behind_parent = true
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_label.add_child(glow)
	var sub: Label = %Subtitle
	sub.add_theme_font_size_override("font_size", 21)
	sub.add_theme_color_override("font_color", Color(1, 0.93, 0.8))
	sub.add_theme_constant_override("outline_size", 7)


# 버튼: 반투명 어두운 판 + 금색 테두리. 고른 버튼은 밝아지고 양옆에 금색 마름모
func _style_buttons() -> void:
	var normal := _box(Color(0.1, 0.07, 0.06, 0.62), Color(0.78, 0.6, 0.32, 0.45), 2)
	var focus := _box(Color(0.3, 0.19, 0.09, 0.9), Color(1, 0.82, 0.42), 2)
	focus.shadow_color = Color(1, 0.7, 0.3, 0.25)
	focus.shadow_size = 10
	var pressed := _box(Color(0.2, 0.12, 0.06, 0.95), Color(1, 0.82, 0.42), 2)
	for b in _buttons:
		b.custom_minimum_size = Vector2(290, 50)
		b.add_theme_font_size_override("font_size", 22)
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", focus)
		b.add_theme_stylebox_override("pressed", pressed)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Color(0.93, 0.87, 0.76))
		b.focus_entered.connect(func():
			b.add_theme_stylebox_override("normal", focus)
			Sound.play("pet", 1.6))
		b.focus_exited.connect(func(): b.add_theme_stylebox_override("normal", normal))
		b.mouse_entered.connect(func(): if not b.has_focus(): b.grab_focus())
		b.draw.connect(_draw_marker.bind(b))
		UiFx.hover_grow(b, 1.04)


func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(8)
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _draw_marker(b: Button) -> void:
	if not b.has_focus():
		return
	var y := b.size.y / 2.0
	var off := 4.0 + sin(_time * 5.0) * 3.0
	var gold := Color(1, 0.82, 0.4)
	for side in [-1.0, 1.0]:
		var x: float = (-off - 8.0) if side < 0.0 else (b.size.x + off + 8.0)
		var pts := PackedVector2Array([Vector2(x, y - 7), Vector2(x + 6, y), Vector2(x, y + 7), Vector2(x - 6, y)])
		b.draw_colored_polygon(pts, gold)
		b.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 3), Vector2(x + 2.5, y), Vector2(x, y + 3), Vector2(x - 2.5, y)]), Color(1, 0.97, 0.8))


# 이어하기 버튼 아래: 가장 최근 저장 정보
func _add_continue_info() -> void:
	_continue_info = Label.new()
	_continue_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_info.add_theme_font_size_override("font_size", 14)
	_continue_info.add_theme_color_override("font_color", Color(0.95, 0.85, 0.7, 0.85))
	_continue_info.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02, 0.8))
	_continue_info.add_theme_constant_override("outline_size", 5)
	menu.add_child(_continue_info)
	menu.move_child(_continue_info, continue_button.get_index() + 1)


func _refresh_latest() -> void:
	_latest_slot = -1
	var best := -1
	var data := {}
	for slot in Game.SLOT_COUNT:
		var d := Game.read_slot(slot)
		if d.is_empty():
			continue
		var t := int(d.get("saved_at", 0))
		if t > best:
			best = t
			_latest_slot = slot
			data = d
	continue_button.visible = _latest_slot >= 0
	load_button.visible = _latest_slot >= 0
	_continue_info.visible = _latest_slot >= 0
	if _latest_slot >= 0:
		_continue_info.text = "슬롯 %d  ·  %s  ·  %d일째  ·  %s" % [_latest_slot + 1, data.get("name", "광부"),
			int(data.get("day", 1)), Game.format_play_time(float(data.get("play_time", 0)))]


# 화면 아래: 조작 안내 / 버전
func _add_footer() -> void:
	var hint := Label.new()
	hint.text = "↑ ↓  고르기     Enter  확인"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.85, 0.78, 0.7, 0.6))
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	hint.add_theme_constant_override("outline_size", 4)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_top = -38
	hint.offset_bottom = -16
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(hint)
	move_child(hint, %Version.get_index())
	var credit := Label.new()
	credit.text = "%s  ·  Made with Godot" % GAME_TITLE
	credit.add_theme_font_size_override("font_size", 14)
	credit.add_theme_color_override("font_color", Color(0.85, 0.75, 0.65, 0.6))
	credit.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	credit.add_theme_constant_override("outline_size", 4)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	credit.offset_left = 18
	credit.offset_top = -38
	credit.offset_bottom = -16
	credit.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(credit)
	move_child(credit, %Version.get_index())


# ---------- 등장 연출 ----------

func _intro() -> void:
	# 검은 화면에서 밝아짐
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.01, 0.03)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	create_tween().tween_property(_fade, "modulate:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE)

	await get_tree().process_frame
	# 문양·제목은 위에서 내려오며, 버튼은 하나씩 차례로
	var parts: Array[Control] = []
	for child in menu.get_children():
		if child is Control and (child as Control).visible:
			parts.append(child)
	var i := 0
	for part in parts:
		part.modulate.a = 0.0
		var is_button := part is Button or part == _continue_info
		var delay := 0.35 + (0.6 + i * 0.08 if is_button else i * 0.12)
		var tween := create_tween().set_parallel()
		tween.tween_property(part, "modulate:a", 1.0, 0.6).set_delay(delay)
		if part == title_label:
			part.pivot_offset = part.size / 2.0
			part.scale = Vector2(1.25, 1.25)
			tween.tween_property(part, "scale", Vector2.ONE, 0.7).set_delay(delay) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


# ---------- 메뉴 ----------

func _show_menu() -> void:
	_refresh_latest()
	_set_dim(false)
	menu.show()
	menu.modulate.a = 1.0
	(continue_button if continue_button.visible else new_game_button).grab_focus()


func _continue_latest() -> void:
	if _latest_slot < 0 or _starting:
		return
	_starting = true
	Sound.play("pet", 1.0)
	_fade.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.35)
	await tween.finished
	Game.load_slot(_latest_slot)


func _open_slots(mode: SlotPanel.Mode) -> void:
	menu.hide()
	_set_dim(true)
	slot_panel.open(mode)


func _open_settings() -> void:
	menu.hide()
	_set_dim(true)
	settings_panel.open()


# 창이 열리면 뒤 풍경을 살짝 어둡게
func _set_dim(on: bool) -> void:
	dim.show()
	var tween := create_tween()
	tween.tween_property(dim, "modulate:a", 1.0 if on else 0.0, 0.2)
	if not on:
		tween.tween_callback(dim.hide)


func _on_slot_chosen(slot: int) -> void:
	if slot_panel.mode == SlotPanel.Mode.LOAD:
		Game.load_slot(slot)
	else:
		Game.pending_slot = slot
		Game.go_to(Game.CUSTOMIZE_SCENE)


# 제목 뒤 후광: 천천히 도는 빛줄기 + 따뜻한 빛 + 떠오르는 금가루
class _LogoGlow extends Control:
	var _t := 0.0
	var _dust: Array[Vector4] = []     # (x, y, 속도, 위상)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 22:
			_dust.append(Vector4(rng.randf_range(-0.42, 0.42), rng.randf(), rng.randf_range(0.05, 0.12), rng.randf() * TAU))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		# 빛줄기
		for k in 12:
			var a := _t * 0.08 + k * TAU / 12.0
			var w := 0.07
			var r := 300.0
			var alpha := 0.035 + 0.02 * sin(_t * 1.3 + k)
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - w) * r * Vector2(1.0, 0.55),
				c + Vector2.from_angle(a + w) * r * Vector2(1.0, 0.55)]), Color(1, 0.85, 0.5, alpha))
		# 둥근 빛
		for k in 5:
			draw_set_transform(c, 0.0, Vector2(2.2, 0.8))
			draw_circle(Vector2.ZERO, 30.0 + k * 22.0, Color(1, 0.7, 0.35, 0.035))
		draw_set_transform(Vector2.ZERO)
		# 금가루
		for d in _dust:
			var y := fposmod(d.y - _t * d.z, 1.0)
			var p := c + Vector2(d.x * size.x, (y - 0.5) * size.y * 1.4)
			var alpha := sin(y * PI) * (0.5 + 0.5 * sin(_t * 3.0 + d.w))
			var s := 1.5 + 1.0 * sin(d.w)
			draw_rect(Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), Color(1, 0.9, 0.55, alpha * 0.9))
