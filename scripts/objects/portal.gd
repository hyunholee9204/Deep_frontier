# 다른 장소로 가는 입구 (광산 입구, 던전 동굴, 표지판, 집 안의 문, 건물 문 위의 보이지 않는 입구)
# target_scene이 있으면 이동, locked_message가 있으면 잠겨 있다는 메시지만 보여줌
@tool
class_name Portal
extends Interactable

enum Style { MINE, CAVE, SIGN, DOOR, HIDDEN }

@export var style: Style = Style.MINE:
	set(value):
		style = value
		queue_redraw()
@export var label_text := "":
	set(value):
		label_text = value
		queue_redraw()
@export_file("*.tscn") var target_scene := ""
## 도착한 씬에서 나타날 위치 이름 (그 씬의 Spawns 아래 Marker2D 이름)
@export var target_spawn := ""
## 내용이 있으면 잠긴 입구: 이동하지 않고 이 메시지만 표시 (한 줄 = 한 페이지)
@export_multiline var locked_message: PackedStringArray = []
## 바로 이동하지 않고 광산 선택 창 열기 (마을의 광산 입구)
@export var opens_mine_select := false
## 던전 스테이지 고르기 창 열기 (마을의 던전 동굴)
@export var opens_dungeon_select := false


func interact(_player: Node2D) -> void:
	if opens_mine_select:
		Game.hud.open_mine_select()
	elif opens_dungeon_select:
		if not Game.has_sword():
			await Game.hud.show_dialogue("경비병", PackedStringArray([
				"멈춰! 맨손으로 던전에 들어가겠다고?",
				"대장간에서 검부터 만들어 오게. 나무로 나무 판재 2개와 막대기를 만들어 칸에 놓으면 나무 검이 된다네. (C 제작)",
				"그리고 잡화점에서 약초를 사서 회복 물약도 챙기는 걸 잊지 말게."]),
				{"hair": Color(0.35, 0.22, 0.12), "skin": Color(0.93, 0.74, 0.58), "shirt": Color(0.5, 0.25, 0.22),
				"pants": Color(0.25, 0.2, 0.18), "style": 0, "headwear": 3, "beard": true, "apron": false,
				"accent": Color(0.5, 0.5, 0.55)})
			return
		Game.hud.open_dungeon_select()
	elif not locked_message.is_empty():
		await Game.hud.show_dialogue(label_text, locked_message)
	elif target_scene != "":
		Game.go_to(target_scene, target_spawn)


# 바닥이 (0, 0)
func _draw() -> void:
	match style:
		Style.MINE:
			_draw_mine()
		Style.CAVE:
			_draw_cave()
		Style.SIGN:
			_draw_sign()
		Style.DOOR:
			_draw_door()
		Style.HIDDEN:
			pass   # 건물 그림에 이미 문이 있을 때 사용


var _time := 0.0


func _process(delta: float) -> void:
	# 랜턴·횃불이 있는 입구만 일렁이도록 다시 그림
	if Engine.is_editor_hint() or not (style == Style.MINE or style == Style.CAVE):
		return
	_time += delta
	queue_redraw()


func _draw_mine() -> void:
	var rock := Color(0.44, 0.42, 0.41)
	var flicker := 0.85 + 0.15 * sin(_time * 8.0) * sin(_time * 3.3)
	# 바위 언덕 (어두운 아래층 -> 밝은 윗면)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-48, 0), Vector2(-40, -24), Vector2(-24, -42), Vector2(2, -50),
		Vector2(26, -43), Vector2(42, -24), Vector2(50, 0)]), rock.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-40, -24), Vector2(-24, -42), Vector2(2, -50), Vector2(26, -43), Vector2(18, -36), Vector2(-4, -38), Vector2(-26, -30)]), rock)
	draw_colored_polygon(PackedVector2Array([Vector2(-24, -42), Vector2(2, -50), Vector2(10, -46), Vector2(-14, -40)]), rock.lightened(0.15))
	for p in [Vector2(-36, -12), Vector2(32, -16), Vector2(-20, -34), Vector2(24, -34)]:   # 바위 틈
		draw_line(p, p + Vector2(5, 3), rock.darkened(0.35), 1.0)
	draw_circle(Vector2(-38, -6), 3.0, Color(0.38, 0.55, 0.32))          # 이끼
	draw_circle(Vector2(40, -4), 2.5, Color(0.38, 0.55, 0.32))
	# 갱도 안쪽 (안으로 갈수록 어두움) + 레일
	draw_rect(Rect2(-13, -29, 26, 29), Color(0.1, 0.08, 0.07))
	draw_rect(Rect2(-9, -25, 18, 25), Color(0.04, 0.03, 0.03))
	draw_rect(Rect2(-8, -2, 16, 1), Color(0.45, 0.42, 0.4))
	draw_rect(Rect2(-6, -4.5, 12, 1), Color(0.3, 0.28, 0.27))
	# 나무 지지대
	var wood := Color(0.5, 0.32, 0.17)
	draw_rect(Rect2(-17, -32, 5, 32), wood)
	draw_rect(Rect2(12, -32, 5, 32), wood)
	draw_rect(Rect2(-17, -32, 2, 32), wood.lightened(0.15))
	draw_rect(Rect2(-21, -37, 42, 5), wood.lightened(0.08))
	draw_rect(Rect2(-21, -37, 42, 1), wood.lightened(0.25))
	draw_line(Vector2(-12, -32), Vector2(-6, -26), wood.darkened(0.15), 2.0)    # 모서리 버팀목
	draw_line(Vector2(12, -32), Vector2(6, -26), wood.darkened(0.15), 2.0)
	# 랜턴
	draw_circle(Vector2(-20, -24), 12.0, Color(1, 0.75, 0.35, 0.12 * flicker))
	draw_line(Vector2(-17, -30), Vector2(-20, -28), Color(0.2, 0.2, 0.2), 1.0)
	draw_rect(Rect2(-22.5, -28, 5, 6), Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(-21.5, -27, 3, 4), Color(1, 0.8, 0.4).lerp(Color(1, 0.95, 0.7), flicker - 0.85))
	WorldText.draw(self, Vector2(0, -60), label_text, Color(1, 0.9, 0.55))


func _draw_cave() -> void:
	var rock := Color(0.27, 0.24, 0.3)
	var flicker := 0.8 + 0.2 * sin(_time * 11.0) * sin(_time * 4.1)
	# 큰 바위산
	draw_colored_polygon(PackedVector2Array([
		Vector2(-62, 0), Vector2(-54, -32), Vector2(-34, -60), Vector2(-6, -70),
		Vector2(22, -64), Vector2(48, -42), Vector2(62, 0)]), rock.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-54, -32), Vector2(-34, -60), Vector2(-6, -70), Vector2(22, -64), Vector2(10, -56), Vector2(-18, -54), Vector2(-40, -36)]), rock)
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -60), Vector2(-6, -70), Vector2(4, -66), Vector2(-22, -58)]), rock.lightened(0.12))
	# 동굴 입구와 안쪽의 붉은 눈
	draw_colored_polygon(PackedVector2Array([
		Vector2(-22, 0), Vector2(-22, -24), Vector2(-12, -38), Vector2(4, -40),
		Vector2(17, -32), Vector2(22, -18), Vector2(22, 0)]), Color(0.03, 0.02, 0.04))
	var eye := Color(1, 0.25, 0.15, 0.6 + 0.4 * absf(sin(_time * 0.8)))
	draw_circle(Vector2(-5, -20), 1.8, eye)
	draw_circle(Vector2(5, -20), 1.8, eye)
	# 입구를 막은 바위
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, 0), Vector2(-20, -12), Vector2(-6, -17), Vector2(8, -14), Vector2(24, -6), Vector2(24, 0)]), Color(0.48, 0.45, 0.45))
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -12), Vector2(-6, -17), Vector2(0, -12), Vector2(-14, -9)]), Color(0.58, 0.55, 0.55))
	# 양쪽 횃불
	for x in [-30.0, 30.0]:
		draw_circle(Vector2(x, -30), 14.0, Color(1, 0.5, 0.15, 0.12 * flicker))
		draw_rect(Rect2(x - 1, -28, 2, 10), Color(0.35, 0.22, 0.12))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, -28), Vector2(x, -36 - 3 * flicker), Vector2(x + 3, -28)]), Color(1, 0.55, 0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 1.5, -28), Vector2(x, -33 - 2 * flicker), Vector2(x + 1.5, -28)]), Color(1, 0.9, 0.5))
	WorldText.draw(self, Vector2(0, -78), label_text, Color(1, 0.55, 0.5))


func _draw_sign() -> void:
	var wood := Color(0.55, 0.36, 0.18)
	draw_rect(Rect2(-1.5, -18, 3, 18), wood.darkened(0.2))               # 기둥
	draw_rect(Rect2(-24, -30, 48, 13), wood)                             # 판자
	draw_rect(Rect2(-24, -30, 48, 13), wood.darkened(0.35), false, 1.0)
	WorldText.draw(self, Vector2(0, -23.5), label_text, Color(1, 0.95, 0.8), 18)


func _draw_door() -> void:
	var wood := Color(0.5, 0.32, 0.18)
	draw_rect(Rect2(-11, -30, 22, 30), wood.darkened(0.45))      # 문틀
	draw_rect(Rect2(-9, -28, 18, 28), wood)
	draw_rect(Rect2(-7, -26, 6, 11), wood.darkened(0.15))
	draw_rect(Rect2(1, -26, 6, 11), wood.darkened(0.15))
	draw_rect(Rect2(-7, -13, 6, 11), wood.darkened(0.15))
	draw_rect(Rect2(1, -13, 6, 11), wood.darkened(0.15))
	draw_circle(Vector2(6, -14), 1.3, Color(1, 0.85, 0.3))
	if label_text != "":
		WorldText.draw(self, Vector2(0, -36), label_text, Color(1, 0.92, 0.7), 18)
