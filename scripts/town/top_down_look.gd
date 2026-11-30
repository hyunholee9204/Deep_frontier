# 위에서 내려다보는 마을에서 사람(플레이어, 주민)을 그리는 도우미
# 발끝이 (0, 0), 위쪽이 음수. 방향: DOWN(앞모습) / UP(뒷모습) / LEFT / RIGHT(옆모습)
# 걸을 때는 walk 값(시간)에 따라 다리와 팔이 번갈아 움직이고 몸이 살짝 들썩임
class_name TopDownLook

enum Dir { DOWN, UP, LEFT, RIGHT }

## 머리 모양 (CharacterLook과 같은 번호): 0 짧은 머리, 1 뾰족, 2 긴 머리, 3 묶은 머리, 4 더벅머리, 5 민머리
## 머리에 쓰는 것: 0 없음, 1 모자, 2 챙 넓은 모자, 3 투구, 4 광부 안전모


## 저장된 외형(Game.appearance) + 장착 방어구로 그림 정보 만들기
static func from_appearance(look: Dictionary, armor_tiers: Dictionary) -> Dictionary:
	var p := {
		"hair": CharacterLook.HAIR_COLORS[posmod(int(look.get("hair_color", 0)), CharacterLook.HAIR_COLORS.size())],
		"skin": CharacterLook.SKIN_COLORS[posmod(int(look.get("skin", 0)), CharacterLook.SKIN_COLORS.size())],
		"shirt": CharacterLook.SHIRT_COLORS[posmod(int(look.get("shirt", 0)), CharacterLook.SHIRT_COLORS.size())],
		"pants": CharacterLook.PANTS_COLORS[posmod(int(look.get("pants", 0)), CharacterLook.PANTS_COLORS.size())],
		"style": posmod(int(look.get("hair_style", 0)), 6),
		"headwear": 0, "beard": false, "apron": false, "accent": Color(0.5, 0.35, 0.2),
	}
	for part in ["helmet", "chest", "legs", "boots"]:
		var tier: String = armor_tiers.get(part, "")
		if tier != "":
			p["armor_" + part] = Items.tier_color(tier)
	return p


static func dir_from_vector(v: Vector2, current: int) -> int:
	if v.length() < 0.01:
		return current
	if absf(v.x) > absf(v.y) * 1.1:
		return Dir.RIGHT if v.x > 0.0 else Dir.LEFT
	return Dir.DOWN if v.y > 0.0 else Dir.UP


## 사람 그리기. walk: 걸은 시간 (멈춰 있으면 0 이하)
static func draw_person(c: CanvasItem, p: Dictionary, dir: int, walk: float) -> void:
	var moving := walk > 0.0
	var swing := sin(walk * 11.0) if moving else 0.0
	var bob := absf(swing) * 0.8 if moving else 0.0
	# 그림자
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	c.draw_circle(Vector2.ZERO, 5.5, Color(0, 0, 0, 0.22))
	c.draw_set_transform(Vector2.ZERO)
	if dir == Dir.LEFT:
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	var side := dir == Dir.LEFT or dir == Dir.RIGHT
	var skin: Color = p["skin"]
	var hair: Color = p["hair"]
	var shirt: Color = p.get("armor_chest", p["shirt"])
	var pants: Color = p.get("armor_legs", p["pants"])
	var shoe: Color = (p["armor_boots"] as Color).darkened(0.1) if p.has("armor_boots") else Color(0.22, 0.15, 0.1)
	var y := -bob

	# 다리 + 신발
	if side:
		var a := swing * 2.0
		c.draw_rect(Rect2(-1.5 + a, -6, 2.5, 6), pants.darkened(0.12))
		c.draw_rect(Rect2(-1.0 - a, -6, 2.5, 6), pants)
		c.draw_rect(Rect2(-1.0 - a, -1.5, 3.5, 1.5), shoe)
		c.draw_rect(Rect2(-1.5 + a, -1.5, 3.5, 1.5), shoe.darkened(0.15))
	else:
		var left_lift := maxf(0.0, swing) * 1.5
		var right_lift := maxf(0.0, -swing) * 1.5
		c.draw_rect(Rect2(-3.5, -6 - left_lift, 3, 6), pants)
		c.draw_rect(Rect2(0.5, -6 - right_lift, 3, 6), pants)
		c.draw_rect(Rect2(-3.5, -1.5 - left_lift, 3, 1.5), shoe)
		c.draw_rect(Rect2(0.5, -1.5 - right_lift, 3, 1.5), shoe)

	# 팔 (뒤쪽 팔 먼저)
	var arm := shirt.darkened(0.15)
	if side:
		c.draw_rect(Rect2(-1.5 - swing * 1.5, y - 12.5, 2, 6), arm.darkened(0.1))
	# 몸
	c.draw_rect(Rect2(-4.5, y - 13.5, 9, 8), shirt)
	c.draw_rect(Rect2(-4.5, y - 6.5, 9, 1), pants.darkened(0.2))         # 허리띠
	if p.get("apron", false) and dir != Dir.UP:
		var apron: Color = p["accent"]
		if side:
			c.draw_rect(Rect2(1.5, y - 12, 3, 7), apron)
		else:
			c.draw_rect(Rect2(-3, y - 12.5, 6, 7.5), apron)
	if dir == Dir.DOWN and not p.has("armor_chest"):
		c.draw_rect(Rect2(-1, y - 13.5, 2, 2), skin.darkened(0.05))        # 목 아래
	# 앞쪽 팔
	if side:
		c.draw_rect(Rect2(0.5 + swing * 1.5, y - 12.5, 2, 6), arm)
		c.draw_rect(Rect2(0.5 + swing * 1.5, y - 7, 2, 1.5), skin)
	else:
		c.draw_rect(Rect2(-6, y - 12.5 + swing * 0.8, 1.8, 6), arm)
		c.draw_rect(Rect2(4.2, y - 12.5 - swing * 0.8, 1.8, 6), arm)
		c.draw_rect(Rect2(-6, y - 7 + swing * 0.8, 1.8, 1.5), skin)
		c.draw_rect(Rect2(4.2, y - 7 - swing * 0.8, 1.8, 1.5), skin)

	# 머리
	var hy := y - 23.0
	var style: int = p.get("style", 0)
	var head_hair := hair if style != 5 else skin.darkened(0.05)
	if dir == Dir.UP:
		c.draw_rect(Rect2(-5, hy, 10, 9.5), head_hair)                     # 뒤통수
		if style == 2:
			c.draw_rect(Rect2(-5, hy + 8, 10, 4), hair)                     # 긴 머리
		elif style == 3:
			c.draw_rect(Rect2(-1.5, hy + 8, 3, 4), hair)                    # 묶은 머리
			c.draw_rect(Rect2(-1.5, hy + 7.5, 3, 1), hair.darkened(0.35))
	else:
		c.draw_rect(Rect2(-5, hy + 1, 10, 9), skin)
		if style != 5:
			if side:
				c.draw_rect(Rect2(-5, hy, 10, 3.5), hair)
				c.draw_rect(Rect2(-5, hy, 4.5, 8), hair)                    # 뒷머리
				if style == 2:
					c.draw_rect(Rect2(-5, hy + 6, 3.5, 6), hair)
				elif style == 3:
					c.draw_rect(Rect2(-7.5, hy + 3, 3, 4), hair)
			else:
				c.draw_rect(Rect2(-5, hy, 10, 3.5), hair)
				c.draw_rect(Rect2(-5, hy + 2, 2, 4), hair)
				c.draw_rect(Rect2(3, hy + 2, 2, 4), hair)
				if style == 2:
					c.draw_rect(Rect2(-5.5, hy + 4, 2, 7), hair)
					c.draw_rect(Rect2(3.5, hy + 4, 2, 7), hair)
			if style == 1:
				for i in 3:
					var x := -4.0 + i * 3.5
					c.draw_colored_polygon(PackedVector2Array([Vector2(x - 1.5, hy + 0.5), Vector2(x, hy - 2.5), Vector2(x + 1.5, hy + 0.5)]), hair)
			elif style == 4:
				c.draw_rect(Rect2(-6, hy - 0.5, 12, 3), hair)
		# 눈 · 볼
		var eye := Color(0.1, 0.08, 0.08)
		if side:
			c.draw_rect(Rect2(2.2, hy + 4.5, 1.3, 2), eye)
			c.draw_rect(Rect2(3.6, hy + 6.8, 1, 0.8), skin.darkened(0.15))
		else:
			c.draw_rect(Rect2(-2.8, hy + 4.5, 1.3, 2), eye)
			c.draw_rect(Rect2(1.5, hy + 4.5, 1.3, 2), eye)
			c.draw_rect(Rect2(-3.8, hy + 7, 1.2, 0.8), Color(1, 0.55, 0.5, 0.5))
			c.draw_rect(Rect2(2.6, hy + 7, 1.2, 0.8), Color(1, 0.55, 0.5, 0.5))
		if p.get("beard", false):
			if side:
				c.draw_rect(Rect2(0, hy + 7.5, 5, 2.5), hair.lightened(0.1))
			else:
				c.draw_rect(Rect2(-3.5, hy + 7.5, 7, 2.5), hair.lightened(0.1))

	# 쓰는 것 (방어구 투구가 먼저)
	if p.has("armor_helmet"):
		var hc: Color = p["armor_helmet"]
		c.draw_rect(Rect2(-5.5, hy - 1, 11, 4.5), hc)
		c.draw_rect(Rect2(-5.5, hy - 1, 11, 1), hc.lightened(0.3))
		if dir == Dir.UP:
			c.draw_rect(Rect2(-5.5, hy + 3, 11, 4), hc.darkened(0.1))
		elif side:
			c.draw_rect(Rect2(-5.5, hy + 3, 3, 4), hc.darkened(0.1))
	else:
		var hat: int = p.get("headwear", 0)
		var accent: Color = p["accent"]
		match hat:
			1:
				c.draw_rect(Rect2(-5.5, hy - 1.5, 11, 3.5), accent)
				if dir == Dir.DOWN:
					c.draw_rect(Rect2(-5.5, hy + 1.5, 11, 1.2), accent.darkened(0.25))
				elif side:
					c.draw_rect(Rect2(1, hy + 1.5, 6, 1.2), accent.darkened(0.25))
			2:
				c.draw_rect(Rect2(-8, hy + 1.5, 16, 1.6), accent.darkened(0.15))
				c.draw_rect(Rect2(-4.5, hy - 2, 9, 4), accent)
			3:
				c.draw_rect(Rect2(-5.5, hy - 1, 11, 5), Color(0.6, 0.62, 0.68))
				c.draw_rect(Rect2(-5.5, hy - 1, 11, 1), Color(0.8, 0.82, 0.88))
			4:
				c.draw_rect(Rect2(-5.5, hy - 1.5, 11, 4), Color(0.95, 0.8, 0.2))
				c.draw_rect(Rect2(-6.5, hy + 2, 13, 1), Color(0.8, 0.64, 0.14))
				if dir == Dir.DOWN:
					c.draw_rect(Rect2(-1, hy - 1, 2, 2), Color(1, 1, 0.75))
	c.draw_set_transform(Vector2.ZERO)
