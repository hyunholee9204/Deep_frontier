# 광산에 놓은 횃불: 칸마다 하나. 화면에 보이는 것만 그리고 불꽃이 일렁임 (빛은 NightOverlay 가 밝혀 줌)
class_name MineTorches
extends Node2D

const LIGHT_RADIUS := 76.0

var world: World
var cells := {}                       # "x,y" -> 1 (Game 광산 상태와 같은 딕셔너리라서 바로 저장됨)
var _time := 0.0


func has_torch(cell: Vector2i) -> bool:
	return cells.has(_key(cell))


func place(cell: Vector2i) -> void:
	cells[_key(cell)] = 1
	queue_redraw()


func remove(cell: Vector2i) -> void:
	cells.erase(_key(cell))
	queue_redraw()


static func _key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]


static func cell_of(key: String) -> Vector2i:
	var parts := key.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))


## 횃불 빛 목록 (전역 좌표)
func lights() -> Array:
	var result: Array = []
	var flicker := 0.92 + 0.08 * sin(_time * 9.0)
	for key in cells:
		var p := world.to_global(world.map_to_local(cell_of(key))) + Vector2(0, -3)
		result.append(Vector4(p.x, p.y, LIGHT_RADIUS * flicker, 1.0))
	return result


func _process(delta: float) -> void:
	_time += delta
	if not cells.is_empty():
		queue_redraw()


func _draw() -> void:
	var canvas := get_viewport().get_canvas_transform()
	var view := (canvas.affine_inverse() * get_viewport().get_visible_rect()).grow(24)
	for key in cells:
		var cell := cell_of(key)
		var p := world.to_global(world.map_to_local(cell))
		if not view.has_point(p):
			continue
		var seed := float(cell.x * 7 + cell.y * 3)
		var flicker := 0.8 + 0.2 * sin(_time * 10.0 + seed) * sin(_time * 4.3 + seed)
		draw_circle(p + Vector2(0, -4), 12.0 * flicker, Color(1, 0.6, 0.2, 0.1))
		draw_rect(Rect2(p + Vector2(-1, -2), Vector2(2, 9)), Color(0.45, 0.3, 0.17))           # 손잡이
		draw_rect(Rect2(p + Vector2(-2, -3), Vector2(4, 2)), Color(0.25, 0.25, 0.28))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-2.5, -3), p + Vector2(0, -3 - 7 * flicker), p + Vector2(2.5, -3)]), Color(1, 0.55, 0.15))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-1.2, -3), p + Vector2(0, -3 - 4 * flicker), p + Vector2(1.2, -3)]), Color(1, 0.92, 0.6))
