# 아이템 칸 하나 (단축키 칸, 인벤토리 칸, 장비 칸에서 같이 사용)
# 드래그 앤 드롭:
#   인벤토리 -> 단축키 칸: 배치          단축키 칸 -> 단축키 칸: 자리 바꾸기
#   단축키 칸 -> 인벤토리: 칸에서 빼기     방어구 -> 장비 칸: 장착     장비 칸 -> 인벤토리: 장착 해제
class_name ItemSlot
extends Control

signal slot_hovered(slot: ItemSlot)
signal slot_unhovered(slot: ItemSlot)
signal slot_clicked(slot: ItemSlot)
signal slot_right_clicked(slot: ItemSlot)

enum Kind { INVENTORY, HOTBAR, EQUIP }

const SLOT_SIZE := Vector2(56, 56)
const FONT := preload("res://ui/ui_font.tres")

## 아이템 참조 (재료 이름 또는 장비 참조 "#3", "" = 빈칸)
var item := "":
	set(v):
		item = v
		tooltip_text = Game.ref_name(v)
		queue_redraw()
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var kind := Kind.INVENTORY
## 단축키 칸 번호 (0~9)
var hotbar_index := -1
## 장비 칸 부위 ("helmet" 등)
var equip_part := ""
## 왼쪽 위에 작게 표시할 글자 (단축키 번호 등)
var key_text := ""
## 0 이상이면 가방 개수 대신 이 개수를 표시 (창고 칸 등)
var count_override := -1
## 끌어서 옮기기 허용 여부
var draggable := true

var _hover := false
var _glow_time := 0.0
var _glowing := false


func _init() -> void:
	custom_minimum_size = SLOT_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	mouse_entered.connect(func():
		_hover = true
		slot_hovered.emit(self)
		queue_redraw())
	mouse_exited.connect(func():
		_hover = false
		slot_unhovered.emit(self)
		queue_redraw())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			slot_clicked.emit(self)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			slot_right_clicked.emit(self)


func _process(delta: float) -> void:
	if _glowing and is_visible_in_tree():
		_glow_time += delta
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.1, 0.08, 0.07, 0.85))
	var border := Color(0.42, 0.32, 0.2)
	if selected:
		border = Color(1, 0.85, 0.35)
	elif _hover:
		border = Color(0.85, 0.75, 0.55)
	draw_rect(rect, border, false, 3.0 if selected else 2.0)

	var icon_rect := rect.grow(-size.x * 0.23)
	if item == "":
		# 빈 장비 칸: 어떤 부위인지 흐리게 표시
		if kind == Kind.EQUIP:
			ItemIcon.draw_equipment(self, icon_rect, equip_part, "stone")
			draw_rect(icon_rect.grow(2), Color(0.1, 0.08, 0.07, 0.75))
	else:
		var ench := Enchant.active(Game.get_equipment(item))
		_glowing = not ench.is_empty()
		if _glowing:                      # 마법 부여: 반짝임 / 암흑의 기운
			Enchant.draw_aura(self, icon_rect.grow(size.x * 0.12), Enchant.color_of(ench), Enchant.is_dark(ench), _glow_time)
		ItemIcon.draw(self, icon_rect, item)
		var e := Game.get_equipment(item)
		if e.is_empty():
			# 재료: 개수
			var text := str(count_override if count_override >= 0 else Game.ref_count(item))
			var pos := Vector2(0, size.y - 6)
			draw_string_outline(FONT, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 5, 15, 5, Color.BLACK)
			draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 5, 15, Color.WHITE)
		else:
			# 장비: 내구도 막대 (초록 -> 빨강), 등급 표시 점
			var ratio := float(e["durability"]) / float(e["max_durability"])
			var bar := Rect2(Vector2(6, size.y - 8), Vector2(size.x - 12, 3))
			draw_rect(bar, Color(0, 0, 0, 0.7))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(1, 0.25, 0.2).lerp(Color(0.4, 0.95, 0.35), ratio))
			var grade := int(e["grade"])
			if grade > 0:
				draw_circle(Vector2(size.x - 9, 9), 3.5, Items.GRADE_COLORS[grade])
	if key_text != "":
		draw_string(FONT, Vector2(5, 15), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.75, 0.65, 0.8))


# ---------- 드래그 앤 드롭 ----------

func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == "" or not draggable:
		return null
	var preview := ItemSlot.new()
	preview.item = item
	preview.modulate.a = 0.85
	preview.position = -SLOT_SIZE / 2.0
	var holder := Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	return {"item": item, "from_kind": kind, "from_hotbar": hotbar_index, "from_part": equip_part}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not draggable or not (data is Dictionary and data.has("item")):
		return false
	match kind:
		Kind.HOTBAR:
			return true
		Kind.EQUIP:
			var e := Game.get_equipment(data["item"])
			return not e.is_empty() and e["type"] == equip_part
		_:
			return data["from_kind"] != Kind.INVENTORY


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	match kind:
		Kind.HOTBAR:
			Game.set_hotbar_slot(hotbar_index, data["item"])
		Kind.EQUIP:
			Game.equip(data["item"])
		_:
			if data["from_kind"] == Kind.HOTBAR:
				Game.clear_hotbar_slot(data["from_hotbar"])   # 단축키 칸에서 인벤토리로 끌어오면 칸에서 뺌
			elif data["from_kind"] == Kind.EQUIP:
				Game.unequip(data["from_part"])
