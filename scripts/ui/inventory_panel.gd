# 인벤토리 창 (Tab)
# 왼쪽: 장비 칸(투구, 갑옷, 바지, 신발) + 캐릭터 모습 / 오른쪽: 가진 아이템
# - 방어구를 클릭하거나 장비 칸으로 끌어다 놓으면 장착, 장비 칸을 클릭하면 해제
# - 아이템을 단축키 칸으로 끌어다 놓거나, 마우스를 올리고 1~0 키를 누르면 단축키 칸에 배치
class_name InventoryPanel
extends PanelContainer

const COLUMNS := 10
const ROWS := 4
const PART_NAMES := {"helmet": "투구", "chest": "갑옷", "legs": "바지", "boots": "신발"}
const PREVIEW_SCALE := 7.0

@onready var grid: GridContainer = %InventoryGrid
@onready var equip_column: VBoxContainer = %EquipColumn
@onready var preview_area: Control = %CharPreview
@onready var preview_look: CharacterLook = %PreviewLook
@onready var defense_label: Label = %DefenseLabel
@onready var info_label: Label = %InventoryInfo

var _slots: Array[ItemSlot] = []
var _equip_slots := {}          # 부위 -> ItemSlot
var _hovered: ItemSlot = null


func _ready() -> void:
	grid.columns = COLUMNS
	for i in COLUMNS * ROWS:
		var slot := ItemSlot.new()
		_connect_slot(slot)
		slot.slot_clicked.connect(_on_inventory_clicked)
		slot.slot_right_clicked.connect(_switch_enchant)
		grid.add_child(slot)
		_slots.append(slot)

	for part in Items.ARMOR_SLOTS:
		var slot := ItemSlot.new()
		slot.kind = ItemSlot.Kind.EQUIP
		slot.equip_part = part
		_connect_slot(slot)
		slot.slot_clicked.connect(func(_s): Game.unequip(part))
		slot.slot_right_clicked.connect(_switch_enchant)
		equip_column.add_child(slot)
		_equip_slots[part] = slot

	preview_look.scale = Vector2(PREVIEW_SCALE, PREVIEW_SCALE)
	preview_area.resized.connect(func():
		preview_look.position = Vector2(preview_area.size.x / 2.0, preview_area.size.y / 2.0 + 2.0 * PREVIEW_SCALE))

	Game.inventory_changed.connect(func(_i, _a): _refresh())
	Game.hotbar_changed.connect(_refresh)
	Game.equipment_changed.connect(_refresh)


func _connect_slot(slot: ItemSlot) -> void:
	slot.slot_hovered.connect(_on_hovered)
	slot.slot_unhovered.connect(func(s): if _hovered == s: _on_hovered(null))


func open() -> void:
	show()
	Game.lock_input()
	_refresh()
	_on_hovered(null)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
		return
	# 아이템에 마우스를 올리고 숫자 키를 누르면 그 번호 칸에 배치
	for i in Game.HOTBAR_SIZE:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			if _hovered != null and _hovered.item != "":
				Game.set_hotbar_slot(i, _hovered.item)
			return


func _on_inventory_clicked(slot: ItemSlot) -> void:
	var e := Game.get_equipment(slot.item)
	if not e.is_empty() and Items.is_armor(e["type"]):
		Game.equip(slot.item)


func _refresh() -> void:
	if not visible:
		return
	var refs: Array[String] = []
	for item in Items.MATERIAL_ORDER:
		if Game.get_count(item) > 0:
			refs.append(item)
	for item in Game.inventory:           # 목록에 없는 새 재료도 표시 (건축 블록은 B 블록 목록에서)
		if not refs.has(item) and Game.get_count(item) > 0 and not BuildBlocks.has_name(item):
			refs.append(item)
	refs.append_array(Game.unequipped_refs())

	for i in _slots.size():
		var ref := refs[i] if i < refs.size() else ""
		_slots[i].item = ref
		var index := Game.hotbar.find(ref) if ref != "" else -1
		_slots[i].key_text = str((index + 1) % 10) if index >= 0 else ""
		_slots[i].queue_redraw()

	for part in _equip_slots:
		_equip_slots[part].item = Game.equipped_ref(part)
		_equip_slots[part].queue_redraw()

	preview_look.apply(Game.appearance)
	preview_look.apply_armor(Game.equipped_tiers())
	defense_label.text = "방어력  %d" % Game.total_defense()
	_on_hovered(_hovered)


func _on_hovered(slot: ItemSlot) -> void:
	_hovered = slot
	if slot == null:
		info_label.text = "방어구는 클릭해서 장착 · 아이템은 아래 단축키 칸으로 끌어다 놓거나 마우스를 올리고 1~0 키"
	elif slot.item == "":
		info_label.text = PART_NAMES[slot.equip_part] + " 칸 (비어 있음)" if slot.kind == ItemSlot.Kind.EQUIP else ""
	else:
		info_label.text = describe(slot.item)


# 오른쪽 클릭: 마법 부여 두 개 중 적용할 것 바꾸기
func _switch_enchant(slot: ItemSlot) -> void:
	var e := Game.get_equipment(slot.item)
	if e.is_empty():
		return
	if Game.switch_enchant(slot.item):
		var a := Enchant.active(e)
		Sound.play("pet", 1.4)
		Game.hud.show_toast("적용 중인 마법: %s  (%s)" % [Enchant.OPTIONS[a["id"]]["name"], Enchant.value_text(a)], Enchant.color_of(a))
	elif Enchant.has_any(e):
		Game.hud.show_toast("마법이 하나뿐이에요. 마을의 마법사에게 두 번째 마법을 부여받을 수 있어요")
	_on_hovered(slot)


## 아이템 설명 (이름, 내구도, 성능 + 마법 부여)
static func describe(ref: String) -> String:
	var e := Game.get_equipment(ref)
	if e.is_empty():
		return "%s  x %d" % [ref, Game.ref_count(ref)]
	var stat := "채굴력 %d" % Items.mine_power(e) if e["type"] == "pickaxe" else ("공격력 %d" % Items.damage(e) if e["type"] == "sword" else "방어력 %d" % Items.defense(e))
	var text := "%s   ·   내구도 %d / %d   ·   %s" % [Items.equipment_name(e), e["durability"], e["max_durability"], stat]
	var slots := Enchant.slots(e)
	if not slots[0].is_empty() or not slots[1].is_empty():
		var parts: Array[String] = []
		var act := int(e.get("active", 0))
		if slots[act].is_empty():
			act = 1 - act
		for i in 2:
			if not slots[i].is_empty():
				parts.append("%s%s %s" % ["▶ " if i == act else "", Enchant.OPTIONS[slots[i]["id"]]["name"], Enchant.value_text(slots[i])])
		text += "\n마법: " +"   /   ".join(parts) + ("   (오른쪽 클릭: 바꾸기)" if parts.size() == 2 else "")
	return text
