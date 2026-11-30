# 광산 동굴 장식 (광산 모습 look.decor 에 따라): 버팀목, 레일, 나무뿌리, 종유석, 수정, 빛나는 버섯, 화석, 금 등불
# 처음 지형의 빈칸(동굴)에 붙여 둠. 받치던 블록을 캐내거나 그 칸에 블록을 쌓으면 그 장식은 안 보임
# 수정·버섯·등불은 빛을 내서 밤에도 주변이 조금 보임
class_name MineDecor
extends Node2D

var world: World
var _items: Array = []            # [종류, 칸, 받침 칸, 크기]
var _time := 0.0
var _glowing := false


func setup(w: World) -> void:
	world = w
	var look := w.look
	var kinds: Array = look.get("decor", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = w.width * 131 + w.height
	var beam_gap := 0
	for y in range(World.SURFACE + 2, w.height - 1):
		for x in range(1, w.width - 1):
			var cell := Vector2i(x, y)
			if w.original_block(cell) >= 0:
				continue
			var above := w.original_block(cell + Vector2i(0, -1))
			var below := w.original_block(cell + Vector2i(0, 1))
			var r := rng.randf()
			if above >= 0 and above != World.Block.BEDROCK:
				# 천장에 붙는 것
				if "roots" in kinds and above == World.Block.DIRT and r < 0.35:
					_items.append(["root", cell, cell + Vector2i(0, -1), rng.randf_range(0.6, 1.0)])
				elif "stalactites" in kinds and r < 0.16:
					_items.append(["stalactite", cell, cell + Vector2i(0, -1), rng.randf_range(0.5, 1.0)])
			elif below >= 0 and below != World.Block.BEDROCK:
				# 바닥에 놓이는 것
				var floor_ok := w.original_block(cell + Vector2i(0, -1)) < 0
				beam_gap += 1
				if "beams" in kinds and floor_ok and w.original_block(cell + Vector2i(0, -2)) < 0 \
						and w.original_block(cell + Vector2i(0, -3)) >= 0 and beam_gap > 6 and r < 0.5:
					_items.append(["beam", cell, cell + Vector2i(0, 1), 1.0])
					beam_gap = 0
				elif "rails" in kinds and r < 0.5 and w.original_block(cell + Vector2i(-1, 1)) >= 0 and w.original_block(cell + Vector2i(1, 1)) >= 0:
					_items.append(["rail", cell, cell + Vector2i(0, 1), 1.0])
				elif "crystals" in kinds and r < 0.09:
					_items.append(["crystal", cell, cell + Vector2i(0, 1), rng.randf_range(0.6, 1.1)])
					_glowing = true
				elif "mushrooms" in kinds and r < 0.1:
					_items.append(["mushroom", cell, cell + Vector2i(0, 1), rng.randf_range(0.6, 1.1)])
					_glowing = true
				elif "fossils" in kinds and r < 0.05:
					_items.append(["fossil", cell, cell + Vector2i(0, 1), rng.randf_range(0.8, 1.1)])
				elif "lamps" in kinds and r < 0.06 and floor_ok:
					_items.append(["lamp", cell, cell + Vector2i(0, 1), 1.0])
					_glowing = true
	w.block_changed.connect(func(_c, _col): queue_redraw())
	set_process(_glowing)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _alive(item: Array) -> bool:
	return world.get_block(item[1]) < 0 and world.get_block(item[2]) >= 0


## 빛나는 장식의 불빛 (밤에 NightOverlay 가 씀)
func lights() -> Array:
	var result: Array = []
	if not _glowing:
		return result
	for item in _items:
		var kind: String = item[0]
		if (kind == "crystal" or kind == "mushroom" or kind == "lamp") and _alive(item):
			var p := world.to_global(world.map_to_local(item[1]))
			result.append(Vector4(p.x, p.y + 2, 30.0 if kind != "lamp" else 60.0, 0.7 if kind != "lamp" else 0.95))
	return result


func _draw() -> void:
	var accent: Color = world.look.get("accent", Color(1, 0.8, 0.4))
	var stone: Color = world.look.get("stone", Color(0.5, 0.5, 0.52))
	for item in _items:
		var cell: Vector2i = item[1]
		var p := world.to_global(world.map_to_local(cell))
		if not _alive(item):                     # (장식은 수백 개 정도라 모두 그려 둠 -> 카메라가 움직여도 다시 그릴 필요 없음)
			continue
		var s: float = item[3]
		var top := p.y - 8.0
		var bottom := p.y + 8.0
		match String(item[0]):
			"stalactite":
				draw_colored_polygon(PackedVector2Array([Vector2(p.x - 3 * s, top), Vector2(p.x + 3 * s, top), Vector2(p.x + 0.5, top + 12 * s)]), stone.darkened(0.15))
				draw_line(Vector2(p.x - 1, top), Vector2(p.x, top + 8 * s), stone.lightened(0.15), 1.0)
			"root":
				var root := Color(0.45, 0.3, 0.18)
				draw_polyline(PackedVector2Array([Vector2(p.x, top), Vector2(p.x + 2, top + 5 * s), Vector2(p.x - 1, top + 10 * s), Vector2(p.x + 1, top + 14 * s)]), root, 1.0)
				draw_line(Vector2(p.x + 2, top + 5 * s), Vector2(p.x + 5, top + 8 * s), root, 1.0)
			"beam":
				var wood := Color(0.48, 0.32, 0.18)
				draw_rect(Rect2(p.x - 6, bottom - 40, 2.5, 40), wood)
				draw_rect(Rect2(p.x + 4, bottom - 40, 2.5, 40), wood)
				draw_rect(Rect2(p.x - 8, bottom - 42, 16, 3), wood.lightened(0.1))
			"rail":
				draw_rect(Rect2(p.x - 8, bottom - 2, 16, 1), Color(0.55, 0.42, 0.35))
				draw_rect(Rect2(p.x - 6, bottom - 1.2, 3, 1.2), Color(0.4, 0.27, 0.15))
				draw_rect(Rect2(p.x + 2, bottom - 1.2, 3, 1.2), Color(0.4, 0.27, 0.15))
			"crystal":
				var glow := 0.75 + 0.25 * sin(_time * 2.0 + cell.x)
				draw_circle(Vector2(p.x, bottom - 4), 7 * s, Color(accent, 0.12 * glow))
				draw_colored_polygon(PackedVector2Array([Vector2(p.x - 3 * s, bottom), Vector2(p.x - 1.5 * s, bottom - 9 * s), Vector2(p.x, bottom - 11 * s), Vector2(p.x + 1.5 * s, bottom - 8 * s), Vector2(p.x + 3 * s, bottom)]), Color(accent, 0.9))
				draw_colored_polygon(PackedVector2Array([Vector2(p.x + 2 * s, bottom), Vector2(p.x + 4 * s, bottom - 5 * s), Vector2(p.x + 5 * s, bottom)]), accent.darkened(0.2))
				draw_line(Vector2(p.x - 1, bottom - 2), Vector2(p.x - 0.5, bottom - 8 * s), Color(1, 1, 1, 0.7), 0.8)
			"mushroom":
				var glow := 0.7 + 0.3 * sin(_time * 1.6 + cell.x * 0.7)
				draw_circle(Vector2(p.x, bottom - 6), 8 * s, Color(accent, 0.12 * glow))
				draw_rect(Rect2(p.x - 0.8, bottom - 5 * s, 1.6, 5 * s), Color(0.85, 0.82, 0.75))
				draw_colored_polygon(PackedVector2Array([Vector2(p.x - 4 * s, bottom - 5 * s), Vector2(p.x, bottom - 9 * s), Vector2(p.x + 4 * s, bottom - 5 * s)]), Color(accent, 0.95))
				draw_rect(Rect2(p.x - 1.5, bottom - 7.5 * s, 1, 1), Color(1, 1, 1, 0.8))
				draw_rect(Rect2(p.x + 4, bottom - 3 * s, 1.2, 3 * s), Color(0.85, 0.82, 0.75))
				draw_circle(Vector2(p.x + 4.6, bottom - 3 * s), 1.8 * s, Color(accent, 0.9))
			"fossil":
				var bone := Color(0.92, 0.88, 0.78)
				draw_arc(Vector2(p.x, bottom - 3), 4 * s, PI, TAU, 8, bone, 1.0)
				for i in 4:
					var a := PI + (i + 0.5) * PI / 4.0
					draw_line(Vector2(p.x, bottom - 3) + Vector2.from_angle(a) * 4 * s, Vector2(p.x, bottom - 3) + Vector2.from_angle(a) * 6 * s, bone, 1.0)
				draw_circle(Vector2(p.x + 6 * s, bottom - 2), 1.5, bone)
			"lamp":
				var flicker := 0.85 + 0.15 * sin(_time * 7.0 + cell.x)
				draw_circle(Vector2(p.x, bottom - 12), 10, Color(1, 0.8, 0.35, 0.12 * flicker))
				draw_rect(Rect2(p.x - 1, bottom - 10, 2, 10), Color(0.55, 0.45, 0.2))
				draw_rect(Rect2(p.x - 3, bottom - 16, 6, 6), Color(0.75, 0.6, 0.2))
				draw_rect(Rect2(p.x - 2, bottom - 15, 4, 4), Color(1, 0.9, 0.5, flicker))
