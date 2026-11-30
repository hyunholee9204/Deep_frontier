# 플레이어 캐릭터 외형 그리기 (머리 모양, 머리 색, 피부, 상의, 하의, 안전모)
# 게임 속 플레이어, 캐릭터 만들기 미리보기, 저장 슬롯 그림에서 함께 사용
# 오른쪽을 바라보는 모습 기준, 중심 (0, 0), 발끝 y = 7
@tool
class_name CharacterLook
extends Node2D

const HAIR_STYLES: Array[String] = ["짧은 머리", "뾰족 머리", "긴 머리", "묶은 머리", "더벅머리", "민머리"]
const HAIR_COLORS: Array[Color] = [
	Color(0.18, 0.12, 0.08), Color(0.45, 0.28, 0.14), Color(0.85, 0.65, 0.3), Color(0.92, 0.9, 0.86),
	Color(0.72, 0.22, 0.15), Color(0.25, 0.38, 0.75), Color(0.88, 0.48, 0.66), Color(0.08, 0.08, 0.1),
]
const SKIN_COLORS: Array[Color] = [
	Color(1.0, 0.87, 0.76), Color(0.98, 0.8, 0.64), Color(0.86, 0.64, 0.48), Color(0.66, 0.46, 0.32), Color(0.45, 0.3, 0.2),
]
const SHIRT_COLORS: Array[Color] = [
	Color(0.25, 0.45, 0.8), Color(0.8, 0.25, 0.25), Color(0.3, 0.6, 0.3), Color(0.92, 0.76, 0.25),
	Color(0.55, 0.35, 0.72), Color(0.92, 0.92, 0.92), Color(0.25, 0.25, 0.28), Color(0.95, 0.55, 0.25),
]
const PANTS_COLORS: Array[Color] = [
	Color(0.2, 0.22, 0.36), Color(0.38, 0.26, 0.18), Color(0.25, 0.25, 0.26),
	Color(0.4, 0.46, 0.3), Color(0.58, 0.58, 0.62), Color(0.5, 0.2, 0.2),
]

@export var hair_style := 0:
	set(v):
		hair_style = v
		queue_redraw()
@export var hair_color := 0:
	set(v):
		hair_color = v
		queue_redraw()
@export var skin := 0:
	set(v):
		skin = v
		queue_redraw()
@export var shirt := 0:
	set(v):
		shirt = v
		queue_redraw()
@export var pants := 0:
	set(v):
		pants = v
		queue_redraw()
## 광산에서 쓰는 안전모 (방어구 투구를 쓰고 있으면 투구가 보임)
@export var helmet := false:
	set(v):
		helmet = v
		queue_redraw()

## 사다리를 오르는 중이면 0 이상 (팔다리를 번갈아 움직이는 단계), 아니면 -1
var climb := -1.0:
	set(v):
		climb = v
		queue_redraw()

## 장착한 방어구의 재료 등급 ("" = 없음, "wood" / "iron" / "gold")
var armor := {"helmet": "", "chest": "", "legs": "", "boots": ""}


static func default_appearance() -> Dictionary:
	return {"hair_style": 0, "hair_color": 0, "skin": 1, "shirt": 0, "pants": 0}


static func random_appearance() -> Dictionary:
	return {
		"hair_style": randi() % HAIR_STYLES.size(),
		"hair_color": randi() % HAIR_COLORS.size(),
		"skin": randi() % SKIN_COLORS.size(),
		"shirt": randi() % SHIRT_COLORS.size(),
		"pants": randi() % PANTS_COLORS.size(),
	}


## 저장 데이터(딕셔너리)의 외형을 적용
func apply(look: Dictionary) -> void:
	hair_style = int(look.get("hair_style", 0))
	hair_color = int(look.get("hair_color", 0))
	skin = int(look.get("skin", 0))
	shirt = int(look.get("shirt", 0))
	pants = int(look.get("pants", 0))


## 장착 방어구 적용 (Game.equipped_tiers() 결과)
func apply_armor(tiers: Dictionary) -> void:
	for part in armor:
		armor[part] = tiers.get(part, "")
	queue_redraw()


func _armor_color(part: String) -> Variant:
	var tier: String = armor.get(part, "")
	return Items.tier_color(tier) if tier != "" else null


func _pick(colors: Array[Color], index: int) -> Color:
	return colors[posmod(index, colors.size())]


func _draw() -> void:
	var hair := _pick(HAIR_COLORS, hair_color)
	var skin_c := _pick(SKIN_COLORS, skin)
	var shirt_c := _pick(SHIRT_COLORS, shirt)
	var pants_c := _pick(PANTS_COLORS, pants)
	var style := posmod(hair_style, HAIR_STYLES.size())
	if climb >= 0.0:
		_draw_climb(hair, skin_c, shirt_c, pants_c, style)
		return

	# 뒷머리 (몸 뒤로 내려오는 부분은 먼저 그림)
	if style == 2:
		draw_rect(Rect2(-5, -8, 4, 10), hair)                       # 긴 머리
	elif style == 3:
		draw_rect(Rect2(-8, -8, 3, 6), hair)                        # 묶은 꼬리
		draw_rect(Rect2(-6, -8, 2, 2), hair.darkened(0.35))         # 머리끈

	# 하의, 신발
	draw_rect(Rect2(-5, 3, 10, 3), pants_c)
	draw_rect(Rect2(-5, 6, 4, 1), Color(0.15, 0.1, 0.08))
	draw_rect(Rect2(1, 6, 4, 1), Color(0.15, 0.1, 0.08))

	# 상의, 팔
	draw_rect(Rect2(-5, -2, 10, 5), shirt_c)
	draw_rect(Rect2(-1, -1, 3, 3), shirt_c.darkened(0.18))
	draw_rect(Rect2(1, 2, 2, 1), skin_c)

	# 방어구: 바지, 신발, 갑옷
	var legs_c: Variant = _armor_color("legs")
	if legs_c != null:
		draw_rect(Rect2(-5, 3, 10, 3), legs_c)
		draw_rect(Rect2(-5, 3, 10, 1), legs_c.darkened(0.3))
	var boots_c: Variant = _armor_color("boots")
	if boots_c != null:
		draw_rect(Rect2(-5, 5, 4, 2), boots_c.darkened(0.1))
		draw_rect(Rect2(1, 5, 5, 2), boots_c.darkened(0.1))
	var chest_c: Variant = _armor_color("chest")
	if chest_c != null:
		draw_rect(Rect2(-6, -2, 12, 5), chest_c)
		draw_rect(Rect2(-6, -2, 12, 1), chest_c.lightened(0.25))
		draw_rect(Rect2(-1, -1, 3, 3), chest_c.darkened(0.2))

	# 얼굴, 눈
	draw_rect(Rect2(-4, -9, 9, 7), skin_c)
	draw_rect(Rect2(2, -6, 2, 2), Color(0.08, 0.08, 0.1))

	var helmet_c: Variant = _armor_color("helmet")
	if helmet_c != null:
		draw_rect(Rect2(-5, -12, 11, 4), helmet_c)
		draw_rect(Rect2(-5, -8, 3, 4), helmet_c)                    # 뒤통수 보호대
		draw_rect(Rect2(-5, -12, 11, 1), helmet_c.lightened(0.3))
		draw_rect(Rect2(4, -8, 2, 1), helmet_c.darkened(0.3))       # 챙
		return

	if helmet:
		draw_rect(Rect2(-5, -11, 11, 4), Color(0.95, 0.8, 0.2))
		draw_rect(Rect2(-6, -8, 13, 1), Color(0.8, 0.64, 0.14))
		draw_rect(Rect2(3, -11, 2, 2), Color(1, 1, 0.75))
		return

	# 앞머리
	match style:
		0:  # 짧은 머리
			draw_rect(Rect2(-5, -10, 10, 3), hair)
			draw_rect(Rect2(-5, -7, 3, 3), hair)
		1:  # 뾰족 머리
			draw_rect(Rect2(-5, -10, 10, 2), hair)
			draw_rect(Rect2(-5, -8, 3, 3), hair)
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -9), Vector2(-4, -13), Vector2(-2, -10)]), hair)
			draw_colored_polygon(PackedVector2Array([Vector2(-2, -10), Vector2(0, -14), Vector2(2, -10)]), hair)
			draw_colored_polygon(PackedVector2Array([Vector2(2, -10), Vector2(4, -13), Vector2(6, -9)]), hair)
		2:  # 긴 머리
			draw_rect(Rect2(-5, -10, 10, 3), hair)
			draw_rect(Rect2(3, -8, 2, 1), hair)
		3:  # 묶은 머리
			draw_rect(Rect2(-5, -10, 10, 3), hair)
			draw_rect(Rect2(-5, -7, 2, 2), hair)
		4:  # 더벅머리
			draw_rect(Rect2(-6, -11, 12, 4), hair)
			draw_rect(Rect2(-6, -7, 3, 4), hair)
			draw_rect(Rect2(2, -8, 4, 1), hair)
		5:  # 민머리
			draw_rect(Rect2(-3, -9, 4, 1), skin_c.lightened(0.2))


# 사다리를 오르는 뒷모습: 팔을 번갈아 위로 뻗고, 다리를 번갈아 디딤
func _draw_climb(hair: Color, skin_c: Color, shirt_c: Color, pants_c: Color, style: int) -> void:
	var step := 1.0 if sin(climb) > 0.0 else -1.0
	var legs_c: Variant = _armor_color("legs")
	var boots_c: Variant = _armor_color("boots")
	var chest_c: Variant = _armor_color("chest")
	var helmet_c: Variant = _armor_color("helmet")
	var leg: Color = legs_c if legs_c != null else pants_c
	var shoe: Color = boots_c.darkened(0.1) if boots_c != null else Color(0.15, 0.1, 0.08)
	# 다리 (한쪽은 한 칸 위 가로대를 디딤)
	draw_rect(Rect2(-4, 3 - step, 3, 3), leg)
	draw_rect(Rect2(1, 3 + step, 3, 3), leg)
	draw_rect(Rect2(-4, 6 - step, 3, 1), shoe)
	draw_rect(Rect2(1, 6 + step, 3, 1), shoe)
	# 팔 (번갈아 위로 뻗어 가로대를 잡음)
	var body: Color = chest_c if chest_c != null else shirt_c
	draw_rect(Rect2(-7, -9 - step * 2.0, 2, 7), body.darkened(0.1))
	draw_rect(Rect2(5, -9 + step * 2.0, 2, 7), body.darkened(0.1))
	draw_rect(Rect2(-7, -10 - step * 2.0, 2, 2), skin_c)
	draw_rect(Rect2(5, -10 + step * 2.0, 2, 2), skin_c)
	# 등
	draw_rect(Rect2(-5, -2, 10, 5), body)
	draw_rect(Rect2(-5, 2, 10, 1), body.darkened(0.2))
	# 머리 뒤통수
	if helmet_c != null:
		draw_rect(Rect2(-5, -12, 10, 8), helmet_c)
		draw_rect(Rect2(-5, -12, 10, 1), helmet_c.lightened(0.3))
		draw_rect(Rect2(-4, -4, 8, 2), skin_c.darkened(0.1))
	elif helmet:
		draw_rect(Rect2(-4, -9, 8, 7), hair if style != 5 else skin_c)
		draw_rect(Rect2(-5, -11, 10, 4), Color(0.95, 0.8, 0.2))
		draw_rect(Rect2(-6, -8, 12, 1), Color(0.8, 0.64, 0.14))
	else:
		draw_rect(Rect2(-4, -9, 8, 7), hair if style != 5 else skin_c)
		draw_rect(Rect2(-4, -3, 8, 1), skin_c.darkened(0.1))            # 목
		if style == 2:
			draw_rect(Rect2(-4, -3, 8, 3), hair)                          # 긴 머리
		elif style == 3:
			draw_rect(Rect2(-1, -3, 2, 3), hair)                          # 묶은 머리
		elif style == 1:
			draw_colored_polygon(PackedVector2Array([Vector2(-4, -9), Vector2(-2, -12), Vector2(0, -9)]), hair)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(2, -12), Vector2(4, -9)]), hair)
