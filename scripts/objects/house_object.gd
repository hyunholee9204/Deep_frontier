# 사용할 수 있는 가구: 창고(상자), 침대(잠자면 저장), 작업대(제작), 용광로(블록 굽기)
@tool
class_name HouseObject
extends Interactable

enum Kind { STORAGE, BED, WORKBENCH, FURNACE, BLOCK_STORAGE }

@export var kind: Kind = Kind.STORAGE:
	set(value):
		kind = value
		queue_redraw()
## 용광로 이름 (집 = "house", 건축 부지에 설치한 것 = "b:x,y") - 용광로마다 따로 구움
@export var furnace_id := "house"


func interact(_player: Node2D) -> void:
	match kind:
		Kind.STORAGE:
			Game.hud.open_storage()
		Kind.BED:
			Game.hud.open_sleep()           # 일어날 시각을 골라 잠자기 (저장됨)
		Kind.WORKBENCH:
			Game.hud.open_crafting()
		Kind.FURNACE:
			Game.hud.open_furnace(furnace_id)
		Kind.BLOCK_STORAGE:          # 그림은 창고 건물이 그림 (이건 문 앞의 보이지 않는 입구)
			Game.hud.open_block_storage()


var _time := 0.0


func _process(delta: float) -> void:
	# 용광로는 굽는 동안 입구 불빛이 일렁임
	if Engine.is_editor_hint() or kind != Kind.FURNACE:
		return
	_time += delta
	queue_redraw()


# 바닥이 (0, 0)
func _draw() -> void:
	match kind:
		Kind.FURNACE:
			_draw_furnace()
		Kind.STORAGE:
			var wood := Color(0.55, 0.36, 0.18)
			draw_rect(Rect2(-14, -16, 28, 16), wood)
			draw_rect(Rect2(-14, -16, 28, 5), wood.lightened(0.12))          # 뚜껑
			draw_rect(Rect2(-14, -11, 28, 1), wood.darkened(0.4))
			draw_rect(Rect2(-12, -16, 2, 16), Color(0.35, 0.35, 0.38))      # 쇠띠
			draw_rect(Rect2(10, -16, 2, 16), Color(0.35, 0.35, 0.38))
			draw_rect(Rect2(-2, -12, 4, 4), Color(1, 0.82, 0.3))            # 자물쇠
			WorldText.draw(self, Vector2(0, -22), "창고", Color(1, 0.92, 0.7), 18)
		Kind.BED:
			var frame := Color(0.5, 0.32, 0.18)
			draw_rect(Rect2(-24, -18, 4, 18), frame)                        # 머리판
			draw_rect(Rect2(20, -12, 4, 12), frame)                          # 발판
			draw_rect(Rect2(-20, -9, 40, 6), frame.lightened(0.1))           # 침대 틀
			draw_rect(Rect2(-20, -12, 40, 4), Color(0.92, 0.92, 0.95))       # 매트리스
			draw_rect(Rect2(-6, -13, 26, 5), Color(0.35, 0.5, 0.8))          # 이불
			draw_rect(Rect2(-19, -15, 11, 4), Color(1, 1, 1))                # 베개
			WorldText.draw(self, Vector2(0, -26), "침대", Color(1, 0.92, 0.7), 18)
		Kind.WORKBENCH:
			var wood := Color(0.6, 0.42, 0.24)
			draw_rect(Rect2(-18, -14, 36, 4), wood)                          # 상판
			draw_rect(Rect2(-16, -10, 3, 10), wood.darkened(0.3))            # 다리
			draw_rect(Rect2(13, -10, 3, 10), wood.darkened(0.3))
			draw_rect(Rect2(-16, -5, 32, 2), wood.darkened(0.2))
			draw_line(Vector2(-10, -15), Vector2(-3, -20), Color(0.55, 0.36, 0.2), 1.5)   # 망치
			draw_rect(Rect2(-5, -22, 5, 3), Color(0.5, 0.5, 0.55))
			draw_rect(Rect2(4, -17, 8, 3), Color(0.82, 0.84, 0.88))          # 주괴
			WorldText.draw(self, Vector2(0, -28), "작업대", Color(1, 0.92, 0.7), 18)


func _draw_furnace() -> void:
	var stone := Color(0.5, 0.48, 0.47)
	var busy := not Engine.is_editor_hint() and Game.furnace_busy(furnace_id)
	var has_output := not Engine.is_editor_hint() and Game.furnace_has_output(furnace_id)
	var flicker := 0.8 + 0.2 * sin(_time * 9.0) * sin(_time * 4.3)
	# 몸체 (돌을 쌓은 가마) + 굴뚝
	draw_rect(Rect2(4, -34, 7, 12), stone.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-15, -18), Vector2(-10, -24), Vector2(10, -24), Vector2(15, -18), Vector2(16, 0)]), stone)
	for row in 4:
		var y := -4.0 - row * 5.5
		draw_line(Vector2(-15, y), Vector2(15, y), stone.darkened(0.2), 1.0)
	draw_line(Vector2(-10, -24), Vector2(10, -24), stone.lightened(0.15), 1.5)
	# 입구 (굽는 중이면 일렁이는 불)
	draw_rect(Rect2(-8, -13, 16, 13), Color(0.1, 0.07, 0.06))
	draw_circle(Vector2(0, -13), 8.0, Color(0.1, 0.07, 0.06))
	if busy:
		draw_circle(Vector2(0, -6), 14.0 * flicker, Color(1, 0.5, 0.15, 0.18))
		draw_rect(Rect2(-6, -6, 12, 6), Color(1, 0.55, 0.15).lerp(Color(1, 0.85, 0.35), flicker - 0.8))
		draw_rect(Rect2(-3, -9, 6, 4), Color(1, 0.9, 0.5, flicker))
	elif has_output:
		draw_rect(Rect2(-6, -6, 12, 6), Color(0.6, 0.35, 0.2))       # 다 구운 블록이 들어 있음
	WorldText.draw(self, Vector2(0, -42), "용광로" + ("  (완성!)" if has_output and not busy else ""), Color(1, 0.8, 0.5) if has_output and not busy else Color(1, 0.92, 0.7), 18)
