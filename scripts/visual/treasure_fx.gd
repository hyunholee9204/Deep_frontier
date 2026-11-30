# 보물상자 발견 연출
# 0.0 ~ 0.45초  상자가 흔들림
# 0.45초        뚜껑이 열리며 반짝이 파티클이 터지고 화면이 살짝 흔들림
# 0.45 ~ 2.6초  뒤에서 금빛 광선이 돌고, 안에 든 골드·광물 그림이 하나씩 솟아오름, "보물 발견!" 글자
# 2.6 ~ 3.2초   천천히 사라짐
class_name TreasureFx
extends Node2D

const OPEN_AT := 0.45
const FADE_AT := 2.6
const END_AT := 3.2

## Mines.roll_treasure 결과
var loot := {}

var _time := 0.0
var _burst_done := false
var _icons: Array = []        # [아이템 이름 또는 "골드", 개수]
var _camera: Camera2D


func _ready() -> void:
	z_index = 30
	_icons.append(["골드", loot.get("coins", 0)])
	var items: Dictionary = loot.get("items", {})
	for item in items:
		_icons.append([item, items[item]])
	_camera = get_viewport().get_camera_2d()


func _process(delta: float) -> void:
	_time += delta
	if not _burst_done and _time >= OPEN_AT:
		_burst_done = true
		_burst()
	# 열리는 순간 짧은 화면 흔들림
	if _camera:
		var shake := clampf(1.0 - (_time - OPEN_AT) / 0.3, 0.0, 1.0) if _time >= OPEN_AT else 0.0
		_camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 2.5 * shake
	if _time >= END_AT:
		if _camera:
			_camera.offset = Vector2.ZERO
		queue_free()
		return
	modulate.a = 1.0 - clampf((_time - FADE_AT) / (END_AT - FADE_AT), 0.0, 1.0)
	queue_redraw()


# 반짝이 파티클 (금색 + 흰색 두 종류)
func _burst() -> void:
	for colors in [[Color(1, 0.85, 0.3), Color(1, 0.6, 0.15)], [Color(1, 1, 0.9), Color(1, 0.95, 0.6)]]:
		var p := CPUParticles2D.new()
		p.one_shot = true
		p.amount = 40 if loot.get("jackpot", false) else 26
		p.lifetime = 1.1
		p.explosiveness = 0.95
		p.direction = Vector2(0, -1)
		p.spread = 75.0
		p.initial_velocity_min = 40.0
		p.initial_velocity_max = 110.0
		p.gravity = Vector2(0, 120)
		p.damping_min = 20.0
		p.damping_max = 40.0
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.2
		var ramp := Gradient.new()
		ramp.set_color(0, colors[0])
		ramp.set_color(1, Color(colors[1], 0.0))
		p.color_ramp = ramp
		p.position = Vector2(0, -4)
		add_child(p)
		p.emitting = true


func _draw() -> void:
	var opened := _time >= OPEN_AT
	var t := maxf(0.0, _time - OPEN_AT)
	var gold := Color(1, 0.82, 0.3)

	# 금빛 광선과 빛무리 (열린 뒤)
	if opened:
		var power := minf(1.0, t / 0.3)
		var jackpot: bool = loot.get("jackpot", false)
		draw_circle(Vector2(0, -6), (18.0 + 6.0 * sin(t * 4.0)) * power, Color(1, 0.85, 0.4, 0.22))
		draw_circle(Vector2(0, -6), 9.0 * power, Color(1, 0.95, 0.7, 0.45))
		var rays := 12 if jackpot else 9
		for i in rays:
			var angle := t * 0.8 + TAU * i / rays
			var dir := Vector2.RIGHT.rotated(angle)
			var side := dir.orthogonal() * 3.5
			var length := (34.0 if jackpot else 26.0) * power
			draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(0, -6) + dir * length + side, Vector2(0, -6) + dir * length - side]),
				Color(1, 0.88, 0.45, 0.28))
		# 반짝이는 별 몇 개
		for i in 5:
			var a := TAU * i / 5 + t * 1.5
			var sp := Vector2(0, -6) + Vector2.RIGHT.rotated(a) * (14 + 6 * sin(t * 3 + i))
			var s := 2.0 + 1.5 * absf(sin(t * 6 + i))
			draw_line(sp + Vector2(-s, 0), sp + Vector2(s, 0), Color(1, 1, 0.9, 0.9), 1.0)
			draw_line(sp + Vector2(0, -s), sp + Vector2(0, s), Color(1, 1, 0.9, 0.9), 1.0)

	# 상자 (열리기 전에는 흔들림)
	var shake := sin(_time * 60.0) * 1.2 if not opened else 0.0
	draw_set_transform(Vector2(shake, 0))
	var wood := Color(0.55, 0.33, 0.15)
	draw_rect(Rect2(-7, -5, 14, 10), Color(0.25, 0.14, 0.06))
	draw_rect(Rect2(-6, -4, 12, 8), wood)
	draw_rect(Rect2(-4.5, -4, 1.5, 8), gold.darkened(0.15))
	draw_rect(Rect2(3, -4, 1.5, 8), gold.darkened(0.15))
	if opened:
		draw_rect(Rect2(-6, -5, 12, 2), Color(1, 0.9, 0.5))               # 안에서 새어 나오는 빛
	# 뚜껑: 뒤쪽 경첩을 축으로 열림
	var lid_angle := -lerpf(0.0, 1.9, minf(1.0, t / 0.2)) if opened else 0.0
	draw_set_transform(Vector2(shake - 7, -5), lid_angle)
	draw_rect(Rect2(0, -4, 14, 4), Color(0.25, 0.14, 0.06))
	draw_rect(Rect2(1, -3, 12, 3), wood.darkened(0.15))
	draw_rect(Rect2(2.5, -3, 1.5, 3), gold.darkened(0.15))
	draw_rect(Rect2(10, -3, 1.5, 3), gold.darkened(0.15))
	draw_rect(Rect2(6, -1.5, 2, 2), gold)                                 # 자물쇠
	draw_set_transform(Vector2.ZERO)

	if not opened:
		return

	# 내용물이 차례로 솟아오름: 골드는 위쪽 가운데, 광물은 그 아래 한 줄로 넓게
	var item_count := _icons.size() - 1
	for i in _icons.size():
		var start := 0.15 + i * 0.12
		var k := clampf((t - start) / 0.55, 0.0, 1.0)
		if k <= 0.0:
			continue
		var rise := 1.0 - pow(1.0 - k, 3.0)
		var item: String = _icons[i][0]
		var target: Vector2
		if item == "골드":
			target = Vector2(0, -52)
		else:
			target = Vector2((i - 1 - (item_count - 1) / 2.0) * 20.0, -30)
		var pos := Vector2(0, -6).lerp(target, rise)
		if item == "골드":
			draw_circle(pos, 6.5, Color(0.65, 0.45, 0.1))
			draw_circle(pos, 5.5, gold)
			draw_rect(Rect2(pos - Vector2(0.75, 3), Vector2(1.5, 6)), Color(0.75, 0.55, 0.15))
			var label := _count_text(item, _icons[i][1])
			WorldText.draw(self, pos + Vector2(10 + label.length() * 2.2, 0.5), label, Color(1, 0.9, 0.45), 18)
		else:
			ItemIcon.draw_material(self, Rect2(pos - Vector2(5, 5), Vector2(10, 10)), item)
			WorldText.draw(self, pos + Vector2(0, 10), _count_text(item, _icons[i][1]), Color(1, 1, 0.9), 13)

	var title := "대박 보물!" if loot.get("jackpot", false) else "보물 발견!"
	var title_k := clampf(t / 0.25, 0.0, 1.0)
	WorldText.draw(self, Vector2(0, -72 - 4 * title_k), title, Color(1, 0.86, 0.35, title_k), 30)


static func _count_text(item: String, count: int) -> String:
	return "+%s G" % MinePanel._comma(count) if item == "골드" else "x%d" % count
