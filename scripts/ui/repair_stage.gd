# 수리점 작업장 장면: 수리공이 장비를 받아 모루 위에서 망치로 두들기고,
# 무기·곡괭이는 숫돌에 갈고, 방어구는 천으로 문질러 광을 낸 뒤, 번쩍 들어 보이고 돌려줌
# 모든 그림은 코드로 그림 (작은 단위로 그린 뒤 S배 확대). 장면을 클릭하면 빨리 넘어감
class_name RepairStage
extends Control

signal finished

const S := 3.0                          # 확대 배율 (1단위 = 3픽셀)
const FLOOR := 70.0
const ANVIL_X := 100.0
const ANVIL_TOP := 54.0
const AT_ANVIL := 84.0                  # 수리공이 모루 앞에 서는 자리
const AT_WHEEL := 158.0                 # 숫돌 앞에 서는 자리
const WHEEL := Vector2(178, 50)
const WHEEL_R := 10.0
const HIT_TIME := 0.28                  # 망치질 한 번 걸리는 시간

## 수리공 모습 (마을의 수리공과 같은 색)
const SHIRT := Color(0.55, 0.4, 0.25)
const PANTS := Color(0.28, 0.24, 0.22)
const SKIN := Color(0.96, 0.78, 0.62)
const HAIR := Color(0.5, 0.3, 0.15)
const CAP := Color(0.3, 0.42, 0.65)
const APRON := Color(0.42, 0.27, 0.15)

var _ref := ""
var _item_name := ""
var _is_armor := false
var _metal := false
var _from := 0
var _to := 0
var _quick := false
var _playing := false
var _t := 0.0
var _phases: Array = []                 # [이름, 길이]
var _total := 0.0

var _rx := AT_ANVIL                     # 수리공 위치
var _arm := 20.0                        # 앞팔 각도 (도, 0 = 앞, -90 = 위)
var _tool := "hammer"                   # 손에 든 것: hammer / item / cloth / none
var _item_pos := Vector2(-100, -100)
var _item_alpha := 0.0
var _item_jump := 0.0
var _wheel_angle := 0.0
var _wheel_speed := 0.4
var _shake := 0.0
var _sparks: Array = []                 # [위치, 속도, 남은 시간, 색]
var _puffs: Array = []                  # [위치, 반지름, 남은 시간]
var _pops: Array = []                   # [글자, 위치, 남은 시간, 색]
var _speech := ""
var _speech_time := 0.0
var _shine := 0.0
var _time := 0.0
var _last_hit := -1
var _last_grind := -1


func _init() -> void:
	custom_minimum_size = Vector2(240 * S, 82 * S)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func is_playing() -> bool:
	return _playing


## 장비 하나를 고치는 장면 시작. quick = 짧게 (모두 수리)
func play(ref: String, quick: bool) -> void:
	var e := Game.get_equipment(ref)
	if e.is_empty():
		finished.emit.call_deferred()
		return
	_ref = ref
	_item_name = Items.equipment_name(e)
	_is_armor = Items.is_armor(e["type"])
	_metal = e["tier"] == "iron" or e["tier"] == "gold" or e["tier"] == "copper"
	_from = int(e["durability"])
	_to = int(e["max_durability"])
	_quick = quick
	# 많이 닳았을수록 망치질을 더 오래
	var worn := 1.0 - float(_from) / maxf(1.0, float(_to))
	var hits := 3 if quick else 4 + int(round(worn * 3.0))
	_phases = [
		["receive", 0.35 if quick else 0.55],
		["hammer", hits * HIT_TIME],
		["carry" if not _is_armor else "polish", (0.35 if quick else 0.45) if not _is_armor else (0.8 if quick else 1.4)],
		["grind" if not _is_armor else "steam", (0.8 if quick else 1.2) if not _is_armor else (0.3 if _metal else 0.01)],
		["finish", 0.6 if quick else 0.9],
		["return", 0.35 if quick else 0.5],
	]
	_total = 0.0
	for p in _phases:
		_total += float(p[1])
	_t = 0.0
	_last_hit = -1
	_last_grind = -1
	_playing = true
	_say(["어디 보자...", "이 정도면 금방이지!", "꽤 많이 썼구먼!", "맡겨 두라고!"][randi() % 4] if worn < 0.7 else "이야, 거의 부서지기 직전이잖아!")


## 장면을 건너뜀 (바로 끝)
func skip() -> void:
	if _playing:
		_t = _total


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		skip()


## 지금까지 진행한 비율 (내구도 숫자가 따라 오름)
func progress() -> float:
	return clampf(_t / maxf(_total, 0.01), 0.0, 1.0) if _playing else 0.0


func _say(text: String, time: float = 1.4) -> void:
	_speech = text
	_speech_time = time


func _pop(text: String, pos: Vector2, color: Color = Color(1, 0.9, 0.5)) -> void:
	_pops.append([text, pos, 0.6, color])


func _spark_burst(pos: Vector2, count: int, dir := Vector2.UP, spread := PI) -> void:
	for i in count:
		var a := dir.angle() + randf_range(-spread / 2.0, spread / 2.0)
		_sparks.append([pos, Vector2.from_angle(a) * randf_range(25, 70), randf_range(0.25, 0.5), Color(1, randf_range(0.55, 0.9), 0.2)])


# ---------- 장면 진행 ----------

func _process(delta: float) -> void:
	_time += delta
	_wheel_angle += _wheel_speed * delta * TAU
	_shake = maxf(0.0, _shake - delta)
	_shine = maxf(0.0, _shine - delta)
	_speech_time -= delta
	_item_jump = maxf(0.0, _item_jump - delta * 6.0)
	for s in _sparks:
		s[0] += s[1] * delta
		s[1].y += 160.0 * delta
		s[2] -= delta
	_sparks = _sparks.filter(func(s): return s[2] > 0.0)
	for p in _puffs:
		p[0].y -= 12.0 * delta
		p[1] += 6.0 * delta
		p[2] -= delta
	_puffs = _puffs.filter(func(p): return p[2] > 0.0)
	for p in _pops:
		p[1].y -= 14.0 * delta
		p[2] -= delta
	_pops = _pops.filter(func(p): return p[2] > 0.0)

	if _playing:
		_t += delta
		if _t >= _total:
			_end()
		else:
			_animate()
	else:
		_idle()
	queue_redraw()


func _idle() -> void:
	_rx = move_toward(_rx, AT_ANVIL, 60.0 * get_process_delta_time())
	_tool = "hammer"
	_arm = 25.0 + sin(_time * 2.0) * 4.0       # 망치를 든 채 숨쉬기
	_wheel_speed = move_toward(_wheel_speed, 0.15, get_process_delta_time())
	_item_alpha = 0.0


# 지금 단계와 그 단계 안에서의 진행(0~1)
func _phase() -> Array:
	var start := 0.0
	for p in _phases:
		if _t < start + float(p[1]):
			return [p[0], (_t - start) / float(p[1]), _t - start]
		start += float(p[1])
	return ["return", 1.0, 0.0]


func _animate() -> void:
	var ph := _phase()
	var phase_name: String = ph[0]
	var k: float = ph[1]
	var local: float = ph[2]
	var anvil_item := Vector2(ANVIL_X, ANVIL_TOP - 6.0)
	match phase_name:
		"receive":        # 장비가 아래에서 올라와 모루 위에 놓임
			_rx = AT_ANVIL
			_tool = "hammer"
			_arm = 25.0
			_item_alpha = minf(1.0, k * 2.0)
			_item_pos = anvil_item.lerp(Vector2(ANVIL_X, ANVIL_TOP + 20.0), 1.0 - _ease_out(k))
		"hammer":         # 망치질 (들어 올렸다가 내리침)
			_item_pos = anvil_item
			_item_alpha = 1.0
			var hit := int(local / HIT_TIME)
			var c := fmod(local, HIT_TIME) / HIT_TIME
			_arm = lerpf(25.0, -115.0, _ease_out(c / 0.6)) if c < 0.6 else lerpf(-115.0, 8.0, (c - 0.6) / 0.4)
			if c > 0.92 and hit != _last_hit:
				_last_hit = hit
				_strike()
		"carry":          # 숫돌로 들고 감
			_tool = "item"
			_rx = lerpf(AT_ANVIL, AT_WHEEL, _ease_in_out(k))
			_arm = -10.0
			_wheel_speed = lerpf(0.15, 3.0, k)
			if k < 0.1:
				_say("이제 날을 세워 볼까", 1.0)
		"grind":          # 숫돌에 갈기 (불꽃이 튐)
			_tool = "item"
			_rx = AT_WHEEL + sin(local * 14.0) * 1.2
			_arm = -5.0 + sin(local * 14.0) * 6.0
			_wheel_speed = 3.0
			var g := int(local / 0.18)
			if g != _last_grind:
				_last_grind = g
				Sound.play("grind", randf_range(0.9, 1.15), -4.0)
				if g % 3 == 0:
					_pop("스윽", Vector2(WHEEL.x + 16.0, WHEEL.y - 6.0), Color(1, 0.8, 0.5))
			_spark_burst(Vector2(WHEEL.x - WHEEL_R + 1.5, WHEEL.y + 3.0), 2, Vector2(0.35, 1.0), 0.7)
		"polish":         # 방어구: 천으로 문질러 광 내기
			_tool = "cloth"
			_item_pos = anvil_item
			_item_alpha = 1.0
			_arm = 10.0 + sin(local * 16.0) * 10.0
			if fmod(local, 0.35) < get_process_delta_time():
				_pop("슥슥", anvil_item + Vector2(randf_range(-6, 6), -12), Color(0.85, 0.9, 1.0))
				_sparks.append([anvil_item + Vector2(randf_range(-5, 5), randf_range(-5, 3)), Vector2(0, -8), 0.5, Color(1, 1, 0.85)])
			if k < 0.05:
				_say("반짝반짝하게 닦아 줄게", 1.0)
		"steam":          # 쇠 방어구: 김이 피어오름
			if _puffs.size() < 6:
				_puffs.append([anvil_item + Vector2(randf_range(-4, 4), -2), 2.0, 0.8])
		"finish":         # 번쩍 들어 보이기
			_tool = "item"
			_arm = lerpf(_arm, -75.0, minf(1.0, k * 3.0))
			_wheel_speed = move_toward(_wheel_speed, 0.15, get_process_delta_time() * 4.0)
			if k > 0.3 and _shine <= 0.0 and _speech != "다 됐다! 새것 같지?":
				_shine = 0.6
				_say("다 됐다! 새것 같지?", 1.2)
				_pop("반짝!", _hand() + Vector2(0, -12), Color(1, 1, 0.6))
				Sound.play("coin", 1.2)
				_spark_burst(_hand() + Vector2(4, -4), 10, Vector2.UP, TAU)
		"return":         # 돌아와서 건네줌
			_tool = "item"
			_rx = lerpf(_rx, AT_ANVIL, minf(1.0, k * 2.0))
			_arm = lerpf(-75.0, 10.0, k)
			_item_alpha = 1.0 - k


func _strike() -> void:
	Sound.play("hit_ore", randf_range(1.15, 1.4))
	_shake = 0.12
	_item_jump = 1.0
	var p := Vector2(ANVIL_X - 2.0, ANVIL_TOP - 4.0)
	_spark_burst(p, 9 if _metal else 5, Vector2.UP, PI * 1.2)
	_pop(["땅!", "깡!", "쾅!"][randi() % 3], p + Vector2(randf_range(-10, 4), -14))
	if _metal and randf() < 0.4:
		_puffs.append([p + Vector2(4, -2), 1.5, 0.6])


func _end() -> void:
	_playing = false
	_t = 0.0
	_item_alpha = 0.0
	finished.emit()


static func _ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


static func _ease_in_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


# 수리공 앞손 위치 (단위 좌표)
func _hand() -> Vector2:
	var shoulder := Vector2(_rx + 1.5, FLOOR - 16.0)
	return shoulder + Vector2.from_angle(deg_to_rad(_arm)) * 7.0


# ---------- 그림 ----------

func _draw() -> void:
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 2.0 if _shake > 0.0 else Vector2.ZERO
	draw_set_transform(shake, 0.0, Vector2(S, S))
	_draw_room()
	_draw_forge()
	_draw_anvil()
	_draw_grindstone()
	# 모루 위의 장비 (들고 있지 않을 때)
	if _tool != "item" and _item_alpha > 0.0:
		_draw_item(_item_pos + Vector2(0, -_item_jump * 3.0), _item_alpha)
	_draw_smith()
	if _tool == "item" and _item_alpha > 0.0:
		var hand := _hand()
		_draw_item(hand + Vector2(3, -4), _item_alpha)
		if _shine > 0.0:
			var c := Color(1, 1, 0.8, _shine)
			draw_line(hand + Vector2(-6, -4), hand + Vector2(12, -4), c, 1.0)
			draw_line(hand + Vector2(3, -13), hand + Vector2(3, 5), c, 1.0)
	for p in _puffs:
		draw_circle(p[0], p[1], Color(0.9, 0.9, 0.95, 0.35 * float(p[2])))
	for s in _sparks:
		draw_rect(Rect2(s[0], Vector2(1, 1)), Color(s[3], clampf(s[2] * 3.0, 0.0, 1.0)))
	draw_set_transform(shake)

	var font := get_theme_default_font()
	for p in _pops:
		var pos: Vector2 = p[1] * S
		var a := clampf(float(p[2]) / 0.3, 0.0, 1.0)
		draw_string_outline(font, pos, p[0], HORIZONTAL_ALIGNMENT_CENTER, 80.0, 18, 5, Color(0, 0, 0, 0.7 * a))
		draw_string(font, pos, p[0], HORIZONTAL_ALIGNMENT_CENTER, 80.0, 18, Color(p[3], a))
	# 말풍선
	if _speech_time > 0.0 and _speech != "":
		var head := Vector2(_rx, FLOOR - 30.0) * S
		var w := font.get_string_size(_speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
		var box := Rect2(head + Vector2(-w / 2.0 + 30.0, -34.0), Vector2(w, 26.0))
		box.position.x = clampf(box.position.x, 4.0, size.x - w - 4.0)
		draw_rect(box, Color(1, 0.98, 0.92, 0.95))
		draw_rect(box, Color(0.35, 0.25, 0.15), false, 1.5)
		draw_colored_polygon(PackedVector2Array([head + Vector2(4, -8), head + Vector2(14, -8), head + Vector2(6, 0)]), Color(1, 0.98, 0.92, 0.95))
		draw_string(font, box.position + Vector2(10, 18), _speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.25, 0.18, 0.1))
	# 아래: 고치는 장비 이름 + 내구도 (숫자가 차오름)
	draw_set_transform(Vector2.ZERO)
	var band := Rect2(0, FLOOR * S + 4.0, size.x, size.y - FLOOR * S - 4.0)
	draw_rect(band, Color(0, 0, 0, 0.35))
	if _playing:
		var now := int(lerpf(_from, _to, progress()))
		draw_string(font, Vector2(12, band.position.y + 24), "수리 중:  %s" % _item_name, HORIZONTAL_ALIGNMENT_LEFT, 330, 16, Color(1, 0.9, 0.7))
		draw_string(font, Vector2(size.x - 330, band.position.y + 24), "내구도  %d / %d" % [now, _to], HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, Color(0.8, 1, 0.75))
		var bar := Rect2(size.x - 120, band.position.y + 12, 108, 12)
		draw_rect(bar, Color(0.1, 0.08, 0.06))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(now) / maxf(1.0, _to), bar.size.y)), Color(0.45, 0.85, 0.35))
		draw_rect(bar, Color(0.5, 0.4, 0.25), false, 1.0)
	else:
		draw_string(font, Vector2(12, band.position.y + 24), "고칠 장비의 [수리] 버튼을 누르면 수리공이 작업을 시작해요   (작업 중 클릭: 빨리 넘기기)", HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 14, Color(0.8, 0.76, 0.68))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.35, 0.22), false, 2.0)


func _draw_room() -> void:
	var w := size.x / S
	# 판자 벽
	var wall := Color(0.42, 0.3, 0.2)
	draw_rect(Rect2(0, 0, w, FLOOR), wall)
	var y := 0.0
	while y < FLOOR:
		draw_rect(Rect2(0, y + 7.0, w, 0.6), wall.darkened(0.3))
		y += 8.0
	for x in [30.0, 75.0, 120.0, 165.0, 210.0]:
		draw_rect(Rect2(x, 0, 0.6, FLOOR), wall.darkened(0.2))
	# 창문 (바깥 하늘)
	draw_rect(Rect2(60, 8, 26, 20), Color(0.3, 0.22, 0.14))
	draw_rect(Rect2(62, 10, 22, 16), Color(0.55, 0.75, 0.95))
	draw_rect(Rect2(72.6, 10, 0.8, 16), Color(0.3, 0.22, 0.14))
	draw_rect(Rect2(62, 17.6, 22, 0.8), Color(0.3, 0.22, 0.14))
	# 공구 걸이 (톱, 집게, 렌치, 줄)
	draw_rect(Rect2(196, 12, 40, 2), Color(0.3, 0.2, 0.12))
	draw_line(Vector2(201, 14), Vector2(201, 30), Color(0.6, 0.6, 0.65), 1.4)                  # 줄
	draw_rect(Rect2(199.8, 14, 2.4, 4), Color(0.45, 0.3, 0.18))
	draw_colored_polygon(PackedVector2Array([Vector2(208, 14), Vector2(214, 14), Vector2(214, 30), Vector2(208, 26)]), Color(0.7, 0.72, 0.76))   # 톱
	draw_rect(Rect2(207.5, 13, 3, 3), Color(0.45, 0.3, 0.18))
	draw_line(Vector2(221, 14), Vector2(219, 29), Color(0.5, 0.5, 0.55), 1.0)                 # 집게
	draw_line(Vector2(223, 14), Vector2(225, 29), Color(0.5, 0.5, 0.55), 1.0)
	draw_line(Vector2(231, 14), Vector2(231, 27), Color(0.62, 0.64, 0.7), 1.6)                # 렌치
	draw_arc(Vector2(231, 28.5), 2.0, 0, TAU, 8, Color(0.62, 0.64, 0.7), 1.2)
	# 바닥
	draw_rect(Rect2(0, FLOOR, w, 12), Color(0.3, 0.22, 0.16))
	draw_rect(Rect2(0, FLOOR, w, 1.2), Color(0.45, 0.33, 0.22))
	# 물통 (숫돌 옆)
	draw_rect(Rect2(200, 60, 12, 10), Color(0.45, 0.3, 0.18))
	draw_rect(Rect2(200, 62, 12, 1), Color(0.3, 0.3, 0.32))
	draw_rect(Rect2(200, 67, 12, 1), Color(0.3, 0.3, 0.32))
	draw_rect(Rect2(201, 60, 10, 1.4), Color(0.4, 0.6, 0.85))


func _draw_forge() -> void:
	var brick := Color(0.55, 0.3, 0.22)
	draw_rect(Rect2(10, 30, 36, 40), brick)
	draw_rect(Rect2(22, 0, 12, 30), brick.darkened(0.1))                  # 굴뚝
	for row in 8:
		var y := 30.0 + row * 5.0
		draw_rect(Rect2(10, y + 4.4, 36, 0.6), brick.darkened(0.35))
	draw_rect(Rect2(16, 46, 24, 16), Color(0.12, 0.06, 0.04))              # 아궁이
	var flicker := 0.8 + 0.2 * sin(_time * 11.0) * sin(_time * 4.3)
	draw_rect(Rect2(18, 56, 20, 6), Color(1, 0.45, 0.1, flicker))          # 숯불
	draw_rect(Rect2(21, 53, 14, 3), Color(1, 0.75, 0.3, flicker))
	draw_circle(Vector2(28, 56), 22.0, Color(1, 0.5, 0.15, 0.08 * flicker))


func _draw_anvil() -> void:
	var iron := Color(0.3, 0.31, 0.34)
	draw_colored_polygon(PackedVector2Array([Vector2(ANVIL_X - 8, FLOOR), Vector2(ANVIL_X + 8, FLOOR), Vector2(ANVIL_X + 5, FLOOR - 6), Vector2(ANVIL_X - 5, FLOOR - 6)]), iron.darkened(0.2))
	draw_rect(Rect2(ANVIL_X - 4, ANVIL_TOP + 4, 8, FLOOR - 6 - ANVIL_TOP - 4), iron.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([Vector2(ANVIL_X - 10, ANVIL_TOP), Vector2(ANVIL_X + 9, ANVIL_TOP), Vector2(ANVIL_X + 16, ANVIL_TOP + 1.5),
		Vector2(ANVIL_X + 9, ANVIL_TOP + 4), Vector2(ANVIL_X - 10, ANVIL_TOP + 4)]), iron)
	draw_rect(Rect2(ANVIL_X - 10, ANVIL_TOP, 19, 1), iron.lightened(0.3))


func _draw_grindstone() -> void:
	var wood := Color(0.5, 0.34, 0.2)
	draw_line(Vector2(WHEEL.x - 7, FLOOR), Vector2(WHEEL.x - 2, WHEEL.y + 2), wood, 2.0)        # 받침 다리
	draw_line(Vector2(WHEEL.x + 7, FLOOR), Vector2(WHEEL.x + 2, WHEEL.y + 2), wood, 2.0)
	draw_rect(Rect2(WHEEL.x - 9, FLOOR - 8, 18, 2), wood.darkened(0.15))
	draw_circle(WHEEL, WHEEL_R, Color(0.6, 0.58, 0.54))
	draw_arc(WHEEL, WHEEL_R, 0, TAU, 24, Color(0.4, 0.38, 0.35), 1.2)
	for i in 4:
		var a := _wheel_angle + i * PI / 2.0
		draw_line(WHEEL, WHEEL + Vector2.from_angle(a) * (WHEEL_R - 1.5), Color(0.45, 0.43, 0.4), 0.8)
	draw_circle(WHEEL, 1.6, Color(0.3, 0.3, 0.32))
	var crank := WHEEL + Vector2.from_angle(_wheel_angle) * 4.0                                   # 손잡이
	draw_line(WHEEL, crank, Color(0.35, 0.35, 0.38), 1.0)
	draw_rect(Rect2(crank + Vector2(-0.8, -0.8), Vector2(1.6, 3)), wood)


func _draw_item(center: Vector2, alpha: float) -> void:
	var rect := Rect2(center - Vector2(6, 6), Vector2(12, 12))
	if _ref == "" or Game.get_equipment(_ref).is_empty():
		return
	ItemIcon.draw(self, rect, _ref)
	if alpha < 1.0:                            # 흐리게: 벽 색으로 덮음
		draw_rect(rect.grow(1), Color(0.42, 0.3, 0.2, 1.0 - alpha))


func _draw_smith() -> void:
	var walking: bool = _playing and (_phase()[0] == "carry" or _phase()[0] == "return") and absf(_rx - AT_ANVIL) > 0.5 and absf(_rx - AT_WHEEL) > 0.5
	var step := sin(_time * 16.0) * 1.2 if walking else 0.0
	var x := _rx
	var f := FLOOR
	# 다리
	draw_rect(Rect2(x - 3, f - 7 + maxf(0, step) * 0.5, 2.5, 7 - maxf(0, step) * 0.5), PANTS)
	draw_rect(Rect2(x + 0.5, f - 7 + maxf(0, -step) * 0.5, 2.5, 7 - maxf(0, -step) * 0.5), PANTS)
	draw_rect(Rect2(x - 3.5, f - 1, 3.5, 1), Color(0.2, 0.14, 0.1))
	draw_rect(Rect2(x + 0.5, f - 1, 3.5, 1), Color(0.2, 0.14, 0.1))
	# 몸 + 가죽 앞치마
	draw_rect(Rect2(x - 4, f - 17, 8, 10.5), SHIRT)
	draw_rect(Rect2(x - 2.5, f - 15, 6, 9), APRON)
	draw_rect(Rect2(x - 2.5, f - 15, 6, 0.8), APRON.lightened(0.2))
	# 뒷팔
	draw_rect(Rect2(x - 4.5, f - 16, 2, 6), SHIRT.darkened(0.15))
	draw_rect(Rect2(x - 4.5, f - 10.5, 2, 1.6), SKIN.darkened(0.1))
	# 머리
	draw_rect(Rect2(x - 3.5, f - 24, 7, 7), SKIN)
	draw_rect(Rect2(x - 3.5, f - 24, 2, 5), HAIR)
	draw_rect(Rect2(x + 1.6, f - 21.6, 1, 1.2), Color(0.1, 0.07, 0.05))      # 눈
	draw_rect(Rect2(x + 0.4, f - 19.2, 3, 0.9), HAIR.darkened(0.2))          # 콧수염
	draw_rect(Rect2(x - 4, f - 25.6, 8, 2.4), CAP)                            # 모자
	draw_rect(Rect2(x + 2, f - 24, 4, 1.1), CAP.darkened(0.2))
	# 앞팔 + 도구
	var shoulder := Vector2(x + 1.5, f - 16.0)
	var hand := _hand()
	draw_line(shoulder, hand, SHIRT.lightened(0.05), 2.2)
	draw_circle(hand, 1.2, SKIN)
	var dir := Vector2.from_angle(deg_to_rad(_arm))
	match _tool:
		"hammer":
			var tip := hand + dir * 6.0
			draw_line(hand, tip, Color(0.45, 0.3, 0.18), 1.0)
			var side := dir.orthogonal()
			draw_line(tip - side * 2.2, tip + side * 2.2, Color(0.35, 0.36, 0.4), 2.4)
		"cloth":
			draw_rect(Rect2(hand + Vector2(-1.5, -1), Vector2(4, 3)), Color(0.92, 0.9, 0.85))
