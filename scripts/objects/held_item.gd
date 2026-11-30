# 캐릭터가 손에 든 아이템 그림 (곡괭이는 player.tscn의 Handle/Head로 따로 그림)
extends Node2D

## 아이템 참조 (재료 이름 또는 장비 참조 "#3")
var item := "":
	set(v):
		item = v
		queue_redraw()
## 손에 든 장비 (곡괭이는 item 이 비어 있어도 여기에 있음) - 마법 기운 표시용
var aura_ref := ""
var _time := 0.0


func _process(delta: float) -> void:
	if Enchant.has_any(Game.get_equipment(aura_ref)):
		_time += delta
		queue_redraw()


func _draw() -> void:
	var ench := Enchant.active(Game.get_equipment(aura_ref))
	if not ench.is_empty():                   # 도구 머리 쪽에 마법 기운
		Enchant.draw_aura(self, Rect2(-7, -17, 14, 14), Enchant.color_of(ench), Enchant.is_dark(ench), _time, 0.9)
	if item == "":
		return
	var e := Game.get_equipment(item)
	if not e.is_empty() and e["type"] == "sword":
		_draw_sword(Items.tier_color(e["tier"]))
		return
	ItemIcon.draw(self, Rect2(-3.5, -9, 7, 7), item)


# 검: 곡괭이 손잡이와 같은 자리(손)에서 위로 뻗은 칼날
func _draw_sword(blade: Color) -> void:
	draw_rect(Rect2(-1, -1, 2, 4), Color(0.5, 0.32, 0.18))                 # 손잡이
	draw_rect(Rect2(-1, 2.5, 2, 1.2), blade.darkened(0.3))                 # 손잡이 끝
	draw_rect(Rect2(-3.5, -2.5, 7, 1.6), blade.darkened(0.35))             # 막이
	draw_colored_polygon(PackedVector2Array([Vector2(-1.3, -2.5), Vector2(1.3, -2.5), Vector2(1.3, -12.5), Vector2(0, -15), Vector2(-1.3, -12.5)]), blade)
	draw_line(Vector2(-0.4, -3), Vector2(-0.4, -13), blade.lightened(0.4), 0.7)
