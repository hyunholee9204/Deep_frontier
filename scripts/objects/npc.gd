# 마을 주민: 대화, 주변 배회, (상인이라면) 상점 / (수리공이라면) 수리점 열기
# @tool 이라서 에디터에서도 모습이 그려짐 -> 인스펙터에서 색을 바꾸면 바로 보임
@tool
class_name NPC
extends Interactable

@export var npc_name := "주민":
	set(value):
		npc_name = value
		queue_redraw()
## 대화 내용 (한 줄 = 대화창 한 페이지)
@export_multiline var lines: PackedStringArray = ["안녕하세요!"]
## 대화가 끝나면 상점 열기
@export var opens_shop := false
## 대화가 끝나면 수리점 열기
@export var opens_repair := false
## 대화가 끝나면 광산 재개발 창 열기
@export var opens_redevelop := false
## 대화가 끝나면 건축 자재점 열기
@export var opens_build_shop := false
## 대화가 끝나면 마법 부여 창 열기
@export var opens_enchant := false

@export_group("외형")
@export var shirt_color := Color(0.35, 0.6, 0.35):
	set(value):
		shirt_color = value
		queue_redraw()
@export var hair_color := Color(0.3, 0.2, 0.12):
	set(value):
		hair_color = value
		queue_redraw()
@export var skin_color := Color(0.98, 0.82, 0.68):
	set(value):
		skin_color = value
		queue_redraw()
@export var facing := 1.0:
	set(value):
		facing = value
		queue_redraw()
## 머리 모양 (0 짧은 머리, 1 긴 머리, 2 민머리)
@export_enum("짧은 머리", "긴 머리", "민머리") var hair_style := 0:
	set(value):
		hair_style = value
		queue_redraw()
## 머리에 쓰는 것
@export_enum("없음", "모자", "챙 넓은 모자", "투구", "광부 안전모") var headwear := 0:
	set(value):
		headwear = value
		queue_redraw()
@export var beard := false:
	set(value):
		beard = value
		queue_redraw()
@export var apron := false:
	set(value):
		apron = value
		queue_redraw()
@export var accessory_color := Color(0.55, 0.35, 0.2):
	set(value):
		accessory_color = value
		queue_redraw()

@export_group("배회")
## 처음 위치에서 좌우로 돌아다니는 거리 (0이면 제자리)
@export var wander_distance := 0.0
@export var walk_speed := 22.0

var _home_x := 0.0
var _target_x := 0.0
var _wait := 0.0
var _walk_time := 0.0
var _bob := 0.0
var _talking := false
var _breath := 0.0


## 대화창 얼굴 그림에 쓰는 외형 (TopDownLook 형식)
func portrait_look() -> Dictionary:
	return {
		"hair": hair_color, "skin": skin_color, "shirt": shirt_color, "pants": shirt_color.darkened(0.5),
		"style": [0, 2, 5][clampi(hair_style, 0, 2)], "headwear": headwear, "beard": beard, "apron": apron,
		"accent": accessory_color,
	}


func _ready() -> void:
	super()
	_home_x = position.x
	_target_x = position.x
	_wait = randf_range(0.5, 2.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_breath += delta          # 가만히 있어도 숨 쉬듯 살짝 움직임
	if _talking or wander_distance <= 0.0:
		queue_redraw()
		return
	if _wait > 0.0:
		_wait -= delta
		_bob = 0.0
	else:
		var dx := _target_x - position.x
		if absf(dx) < 1.0:
			_wait = randf_range(1.5, 4.0)
			_target_x = _home_x + randf_range(-wander_distance, wander_distance)
		else:
			facing = signf(dx)
			position.x += signf(dx) * minf(walk_speed * delta, absf(dx))
			_walk_time += delta
			_bob = absf(sin(_walk_time * 10.0))
	queue_redraw()


func interact(player: Node2D) -> void:
	_talking = true
	_bob = 0.0
	facing = signf(player.global_position.x - global_position.x)
	await Game.hud.show_dialogue(npc_name, lines, portrait_look())
	_talking = false
	if opens_shop:
		Game.hud.open_shop()
	elif opens_repair:
		Game.hud.open_repair()
	elif opens_redevelop:
		Game.hud.open_redevelop()
	elif opens_build_shop:
		Game.hud.open_build_shop()
	elif opens_enchant:
		Game.hud.open_enchant()


# 발끝이 (0, 0). 플레이어(CharacterLook)와 같은 비율로 그림
func _draw() -> void:
	var f := facing if facing != 0.0 else 1.0
	var breathe := 0.5 if fmod(_breath, 2.4) > 1.2 and _bob == 0.0 else 0.0
	var y := -7.0 - _bob                       # 몸 중심
	var pants := shirt_color.darkened(0.5)

	# 그림자
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.22))
	draw_set_transform(Vector2(0, y), 0.0, Vector2(f, 1))

	# 긴 머리 뒷부분
	if hair_style == 1 and headwear != 3:
		draw_rect(Rect2(-5, -8, 4, 9), hair_color)
	# 다리, 신발
	draw_rect(Rect2(-4, 3, 3, 3), pants)
	draw_rect(Rect2(1, 3, 3, 3), pants.darkened(0.1))
	draw_rect(Rect2(-5, 6, 4, 1), Color(0.18, 0.12, 0.08))
	draw_rect(Rect2(1, 6, 5, 1), Color(0.18, 0.12, 0.08))
	# 몸통 (숨 쉴 때 살짝 커짐)
	draw_rect(Rect2(-5, -2 - breathe, 10, 5 + breathe), shirt_color)
	draw_rect(Rect2(-5, -2 - breathe, 10, 1), shirt_color.lightened(0.15))
	draw_rect(Rect2(-5, 2, 10, 1), shirt_color.darkened(0.25))                  # 허리띠
	if apron:
		draw_rect(Rect2(-2, -1 - breathe, 7, 7 + breathe), accessory_color)
		draw_rect(Rect2(-2, -1 - breathe, 7, 1), accessory_color.lightened(0.15))
	# 팔과 손
	draw_rect(Rect2(-1, -1 - breathe, 3, 4), shirt_color.darkened(0.15))
	draw_rect(Rect2(-1, 3, 3, 1.5), skin_color)
	# 얼굴
	var head_y := -breathe
	draw_rect(Rect2(-4, -9 + head_y, 9, 7), skin_color)
	draw_rect(Rect2(4, -6 + head_y, 1, 1), skin_color.darkened(0.12))          # 코
	draw_rect(Rect2(2, -6 + head_y, 2, 2), Color(0.08, 0.08, 0.1))             # 눈
	draw_rect(Rect2(2, -6 + head_y, 1, 1), Color(1, 1, 1, 0.8))
	draw_rect(Rect2(1, -4 + head_y, 2, 1), Color(1, 0.6, 0.6, 0.5))            # 볼
	if beard:
		draw_rect(Rect2(-1, -4 + head_y, 6, 3), hair_color)
		draw_rect(Rect2(0, -2 + head_y, 4, 1), hair_color.darkened(0.1))
	# 머리카락
	if headwear != 3 and headwear != 4:
		match hair_style:
			0:
				draw_rect(Rect2(-5, -10 + head_y, 10, 3), hair_color)
				draw_rect(Rect2(-5, -7 + head_y, 3, 3), hair_color)
			1:
				draw_rect(Rect2(-5, -10 + head_y, 10, 3), hair_color)
				draw_rect(Rect2(3, -8 + head_y, 2, 1), hair_color)
			2:
				draw_rect(Rect2(-5, -7 + head_y, 2, 3), hair_color)                 # 옆머리만
				draw_rect(Rect2(-2, -9 + head_y, 4, 1), skin_color.lightened(0.2))
	# 모자
	match headwear:
		1:   # 모자
			draw_rect(Rect2(-5, -12 + head_y, 10, 4), accessory_color)
			draw_rect(Rect2(-5, -9 + head_y, 13, 1), accessory_color.darkened(0.2))
		2:   # 챙 넓은 모자
			draw_rect(Rect2(-4, -13 + head_y, 8, 4), accessory_color)
			draw_rect(Rect2(-7, -9 + head_y, 15, 1.5), accessory_color.darkened(0.15))
			draw_rect(Rect2(-4, -10 + head_y, 8, 1), accessory_color.lightened(0.3))
		3:   # 투구
			draw_rect(Rect2(-5, -12 + head_y, 11, 5), Color(0.62, 0.64, 0.68))
			draw_rect(Rect2(-5, -12 + head_y, 11, 1), Color(0.8, 0.82, 0.86))
			draw_rect(Rect2(-5, -8 + head_y, 3, 4), Color(0.55, 0.57, 0.6))
			draw_rect(Rect2(-1, -15 + head_y, 2, 3), Color(0.8, 0.2, 0.2))         # 깃털 장식
		4:   # 광부 안전모
			draw_rect(Rect2(-5, -11 + head_y, 11, 4), Color(0.95, 0.8, 0.2))
			draw_rect(Rect2(-6, -8 + head_y, 13, 1), Color(0.8, 0.64, 0.14))
			draw_rect(Rect2(3, -11 + head_y, 2, 2), Color(1, 1, 0.75))
	draw_set_transform(Vector2.ZERO)

	WorldText.draw(self, Vector2(0, -25 - _bob), npc_name, Color(1, 0.95, 0.75), 20)
