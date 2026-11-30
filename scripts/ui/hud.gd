# 게임 화면 UI: 상태창(이름, 돈, 손에 든 도구), 단축키 칸, 인벤토리(Tab), 제작(C),
# 알림, 상호작용 안내, 대화창, 상점
extends CanvasLayer

signal dialogue_finished

const HOTBAR_HEIGHT := 92.0     # 단축키 칸 영역 높이 (크기 배율 1일 때)

@onready var status_card: StatusCard = %StatusPanel
@onready var hotbar_root: Control = %HotbarRoot
@onready var hotbar: HBoxContainer = %Hotbar
@onready var selected_name: Label = %SelectedName
@onready var inventory_panel: PanelContainer = %InventoryPanel
@onready var crafting_panel: PanelContainer = %CraftingPanel
@onready var toast: PanelContainer = %Toast
@onready var toast_label: Label = %ToastLabel
@onready var prompt_label: Label = %PromptLabel
@onready var dialogue_box: PanelContainer = %DialogueBox
@onready var name_label: Label = %NameLabel
@onready var text_label: Label = %TextLabel
@onready var shop_panel: PanelContainer = %ShopPanel
@onready var repair_panel: PanelContainer = %RepairPanel
@onready var storage_panel: PanelContainer = %StoragePanel
@onready var mine_panel: MinePanel = %MinePanel
@onready var build_shop_panel: PanelContainer = %BuildShopPanel
@onready var palette_panel: PanelContainer = %PalettePanel
@onready var furnace_panel: PanelContainer = %FurnacePanel
@onready var block_storage_panel: PanelContainer = %BlockStoragePanel
@onready var dungeon_panel: PanelContainer = %DungeonPanel
@onready var sleep_panel: PanelContainer = %SleepPanel
@onready var enchant_panel: PanelContainer = %EnchantPanel
@onready var restore_panel: PanelContainer = %RestorePanel

var _lines: PackedStringArray = []
var _line_index := 0
var _typing: Tween
var _hotbar_slots: Array[ItemSlot] = []
var _name_fade: Tween
var _toast_tween: Tween
var _portrait: DialoguePortrait
var _name_tag: PanelContainer
var _next_arrow: Control


func _ready() -> void:
	Game.hud = self
	for panel in [dialogue_box, prompt_label, shop_panel, inventory_panel, crafting_panel, toast, repair_panel, storage_panel, mine_panel, build_shop_panel, palette_panel, furnace_panel, block_storage_panel, dungeon_panel, sleep_panel, enchant_panel, restore_panel]:
		panel.hide()

	for i in Game.HOTBAR_SIZE:
		var slot := ItemSlot.new()
		slot.kind = ItemSlot.Kind.HOTBAR
		slot.hotbar_index = i
		slot.key_text = str((i + 1) % 10)
		slot.slot_clicked.connect(func(_s): Game.select_slot(i))
		hotbar.add_child(slot)
		_hotbar_slots.append(slot)

	Game.inventory_changed.connect(func(_item, _amount): _refresh())
	Game.coins_changed.connect(func(_coins): _refresh())
	Game.equipment_changed.connect(_refresh)
	Game.hotbar_changed.connect(_refresh)
	Game.selected_slot_changed.connect(_on_selected_slot_changed)
	Game.tool_broken.connect(func(_n): Sound.play("tool_break"))
	Game.tool_broken.connect(func(tool_name): show_toast(Game.josa(tool_name, "이", "가") + " 부서졌다!", Color(1, 0.55, 0.45)))
	Game.settings_changed.connect(_apply_hotbar_scale)
	hotbar_root.resized.connect(_apply_hotbar_scale)
	_refresh()
	_show_selected_name()
	_apply_hotbar_scale()
	_build_dialogue_box()


func _process(_delta: float) -> void:
	# 대화창·상점·수리점·창고가 열려 있으면 단축키 칸을 숨김
	hotbar_root.visible = not (dialogue_box.visible or shop_panel.visible or repair_panel.visible or storage_panel.visible or mine_panel.visible or build_shop_panel.visible or block_storage_panel.visible or dungeon_panel.visible or sleep_panel.visible or enchant_panel.visible or restore_panel.visible)


func _exit_tree() -> void:
	if Game.hud == self:
		Game.hud = null


func _refresh() -> void:
	status_card.refresh()
	for i in _hotbar_slots.size():
		_hotbar_slots[i].item = Game.hotbar[i]
		_hotbar_slots[i].selected = i == Game.selected_slot
		_hotbar_slots[i].queue_redraw()


## 설정의 "단축키 칸 크기"를 적용 (아래 가운데를 기준으로 커지거나 작아짐)
func _apply_hotbar_scale() -> void:
	var s := Game.hotbar_scale()
	hotbar_root.pivot_offset = Vector2(hotbar_root.size.x / 2.0, hotbar_root.size.y)
	hotbar_root.scale = Vector2(s, s)
	# 상호작용 안내 문구가 단축키 칸에 가리지 않도록 위로 올림
	prompt_label.offset_bottom = -(12.0 + HOTBAR_HEIGHT * s + 8.0)
	prompt_label.offset_top = prompt_label.offset_bottom - 38.0


func _on_selected_slot_changed(_index: int) -> void:
	_refresh()
	_show_selected_name()


# 칸을 바꾸면 위에 아이템 이름을 잠깐 보여줌
func _show_selected_name() -> void:
	var ref := Game.held_item()
	if ref == "":
		selected_name.text = "맨손"
	elif Game.is_equipment_ref(ref):
		selected_name.text = Game.ref_name(ref)
	else:
		selected_name.text = "%s  (%d개)" % [ref, Game.get_count(ref)]
	if _name_fade:
		_name_fade.kill()
	selected_name.modulate.a = 1.0
	_name_fade = create_tween()
	_name_fade.tween_interval(1.5)
	_name_fade.tween_property(selected_name, "modulate:a", 0.0, 0.5)


## 화면 위쪽에 잠깐 뜨는 알림
func show_toast(text: String, color: Color = Color(1, 0.95, 0.8)) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override("font_color", color)
	toast.show()
	toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(toast.hide)


# ---------- 상호작용 안내 ----------

func set_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = text != ""


## 대화창, 상점, 인벤토리, 제작 창 중 하나라도 열려 있는지
func is_busy() -> bool:
	return dialogue_box.visible or shop_panel.visible or inventory_panel.visible or crafting_panel.visible \
		or repair_panel.visible or storage_panel.visible or mine_panel.visible or build_shop_panel.visible \
		or palette_panel.visible or furnace_panel.visible or block_storage_panel.visible or dungeon_panel.visible or sleep_panel.visible or enchant_panel.visible or restore_panel.visible


# ---------- 단축키 칸 선택 (1~0, 마우스 휠) ----------

func _unhandled_input(event: InputEvent) -> void:
	if is_busy():
		return
	for i in Game.HOTBAR_SIZE:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			Game.select_slot(i)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			Game.select_slot(Game.selected_slot + 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			Game.select_slot(Game.selected_slot - 1)


# ---------- 대화창 ----------

## 대화창을 띄우고, 플레이어가 끝까지 넘기면 반환됨 (await 로 기다릴 수 있음)
## portrait: 말하는 사람 외형 (TopDownLook 형식). 비어 있으면 얼굴 칸을 숨김
func show_dialogue(speaker: String, lines: PackedStringArray, portrait: Dictionary = {}) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_line_index = 0
	name_label.text = speaker
	_name_tag.visible = speaker != ""
	_portrait.look = portrait
	_portrait.visible = not portrait.is_empty()
	set_prompt("")
	dialogue_box.show()
	Game.lock_input()
	_show_line()
	await dialogue_finished


func _show_line() -> void:
	text_label.text = _keep_words(_lines[_line_index])
	text_label.visible_ratio = 0.0
	if _typing:
		_typing.kill()
	_typing = create_tween()   # 한 글자씩 타이핑되는 효과
	_typing.tween_property(text_label, "visible_ratio", 1.0, maxf(0.1, _lines[_line_index].length() * 0.025))
	_portrait.talking = true
	_typing.finished.connect(func(): _portrait.talking = false)


func _advance() -> void:
	if text_label.visible_ratio < 1.0:      # 타이핑 중이면 먼저 전체 문장을 보여줌
		_typing.kill()
		text_label.visible_ratio = 1.0
		_portrait.talking = false
		return
	_line_index += 1
	if _line_index < _lines.size():
		_show_line()
	else:
		_close_dialogue()


func _close_dialogue() -> void:
	dialogue_box.hide()
	Game.unlock_input()
	dialogue_finished.emit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		_toggle_window(inventory_panel, crafting_panel)
		return
	if event.is_action_pressed("palette") and not palette_panel.visible:
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("is_build_area") and not is_busy() and Game.can_act():
			get_viewport().set_input_as_handled()
			set_prompt("")
			palette_panel.open()
		return
	if event.is_action_pressed("minimap"):
		get_viewport().set_input_as_handled()
		Game.toggle_minimap()
		return
	if event.is_action_pressed("craft"):
		get_viewport().set_input_as_handled()
		_toggle_window(crafting_panel, inventory_panel)
		return
	if not dialogue_box.visible:
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close_dialogue()
	elif clicked or event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		_advance()


# 인벤토리(Tab) / 제작(C) 창 열고 닫기. 다른 쪽이 열려 있으면 바로 바꿔서 열기
func _toggle_window(target: Control, other: Control) -> void:
	if target.visible:
		target.close()
	elif other.visible:
		other.hide()
		target.open()
	elif not is_busy() and Game.can_act():
		set_prompt("")
		target.open()


# ---------- 상점 ----------

func open_shop() -> void:
	shop_panel.open()


func open_repair() -> void:
	repair_panel.open()


func open_storage() -> void:
	set_prompt("")
	storage_panel.open()


func open_crafting() -> void:
	set_prompt("")
	crafting_panel.open()


func open_mine_select() -> void:
	set_prompt("")
	mine_panel.open(MinePanel.Mode.SELECT)


func open_redevelop() -> void:
	mine_panel.open(MinePanel.Mode.REDEVELOP)


func open_build_shop() -> void:
	set_prompt("")
	build_shop_panel.open()


func open_furnace(id: String = "house") -> void:
	set_prompt("")
	furnace_panel.open(id)


func open_block_storage() -> void:
	set_prompt("")
	block_storage_panel.open()


func open_dungeon_select() -> void:
	set_prompt("")
	dungeon_panel.open()


func open_sleep() -> void:
	set_prompt("")
	sleep_panel.open()


func open_enchant() -> void:
	set_prompt("")
	enchant_panel.open()


# 대화창 꾸미기: 왼쪽 얼굴 + 이름표 + 큰 글씨 + 다음 화살표
func _build_dialogue_box() -> void:
	dialogue_box.offset_top = -244.0
	dialogue_box.offset_bottom = -36.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.07, 0.95)
	style.border_color = Color(0.78, 0.6, 0.32)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 22
	style.content_margin_right = 26
	style.content_margin_top = 18
	style.content_margin_bottom = 14
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	dialogue_box.add_theme_stylebox_override("panel", style)

	var vbox: VBoxContainer = name_label.get_parent()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	dialogue_box.remove_child(vbox)
	dialogue_box.add_child(row)
	_portrait = DialoguePortrait.new()
	_portrait.custom_minimum_size = Vector2(150, 150)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_portrait)
	row.add_child(vbox)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)

	# 이름표 (금색 띠)
	_name_tag = PanelContainer.new()
	_name_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color(0.36, 0.25, 0.13)
	tag.border_color = Color(0.85, 0.66, 0.35)
	tag.border_width_bottom = 2
	tag.set_corner_radius_all(6)
	tag.content_margin_left = 14
	tag.content_margin_right = 14
	tag.content_margin_top = 3
	tag.content_margin_bottom = 4
	_name_tag.add_theme_stylebox_override("panel", tag)
	vbox.remove_child(name_label)
	vbox.add_child(_name_tag)
	vbox.move_child(_name_tag, 0)
	_name_tag.add_child(name_label)
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", Color(1, 0.88, 0.5))

	text_label.add_theme_font_size_override("font_size", 25)
	text_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.87))
	text_label.add_theme_constant_override("line_spacing", 8)
	text_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	text_label.add_theme_constant_override("shadow_offset_x", 1)
	text_label.add_theme_constant_override("shadow_offset_y", 2)

	var hint: Label = vbox.get_child(vbox.get_child_count() - 1)
	hint.text = "E · Space · 클릭  다음        Esc  닫기"
	hint.add_theme_color_override("font_color", Color(0.62, 0.56, 0.46))
	hint.add_theme_font_size_override("font_size", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	vbox.remove_child(hint)
	vbox.add_child(bottom)
	bottom.add_child(hint)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_arrow = _NextArrow.new()
	_next_arrow.custom_minimum_size = Vector2(18, 14)
	_next_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next_arrow.label = text_label
	bottom.add_child(_next_arrow)


# 문장이 다 나오면 오른쪽 아래에서 깜빡이는 ▼
class _NextArrow extends Control:
	var label: Label
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if label == null or label.visible_ratio < 1.0:
			return
		var y := sin(_t * 6.0) * 2.0
		var c := Color(1, 0.85, 0.45, 0.6 + 0.4 * absf(sin(_t * 3.0)))
		draw_colored_polygon(PackedVector2Array([Vector2(2, 2 + y), Vector2(size.x - 2, 2 + y), Vector2(size.x / 2.0, size.y - 1 + y)]), c)



## 한글 단어 중간에서 줄이 바뀌지 않도록 글자 사이에 보이지 않는 '단어 이음표'(U+2060)를 넣음
static func _keep_words(text: String) -> String:
	var out := ""
	var joiner := String.chr(0x2060)
	for i in text.length():
		out += text[i]
		if i + 1 < text.length() and text[i] != " " and text[i + 1] != " ":
			out += joiner
	return out


func open_restore(id: String, site: Node) -> void:
	set_prompt("")
	restore_panel.open(id, site)

