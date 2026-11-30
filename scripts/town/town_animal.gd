# 마을 동물: 정해진 구역 안을 돌아다니다 멈췄다를 반복. 가까이 가서 E를 누르면 쓰다듬기 (하트 + 울음소리)
#   chicken 닭 (모이 쪼기) / sheep 양 / cow 소 (꼬리 흔들기) / pig 돼지 / cat 고양이 (가끔 웅크려 잠) / dog 개 (꼬리 흔들기) / duck 오리 (연못에서 헤엄)
class_name TownAnimal
extends Interactable

const INFO := {
	"chicken": {"name": "닭", "speed": 18.0, "sound": "꼬꼬!"},
	"sheep": {"name": "양", "speed": 10.0, "sound": "메에~"},
	"cow": {"name": "소", "speed": 8.0, "sound": "음매~"},
	"pig": {"name": "돼지", "speed": 12.0, "sound": "꿀꿀!"},
	"cat": {"name": "고양이", "speed": 16.0, "sound": "야옹~"},
	"dog": {"name": "강아지", "speed": 26.0, "sound": "멍멍!"},
	"duck": {"name": "오리", "speed": 9.0, "sound": "꽥꽥!"},
}

var kind := "chicken"
var region := Rect2()                 # 돌아다니는 구역 (전역 좌표)
var facing := 1.0
var _target := Vector2.ZERO
var _wait := 0.0
var _time := 0.0
var _moving := false
var _peck := 0.0
var _sleep := 0.0
var _happy := 0.0
var _hearts: Array = []
var _bubble := 0.0


static func make(k: String, pos: Vector2, area: Rect2) -> TownAnimal:
	var a := TownAnimal.new()
	a.kind = k
	a.position = pos
	a.region = area
	return a


func _ready() -> void:
	super()
	prompt = "%s 쓰다듬기" % INFO[kind]["name"]
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	shape.position = Vector2(0, -5)
	add_child(shape)
	_target = position
	_wait = randf_range(0.0, 3.0)
	_time = randf() * 10.0


func _process(delta: float) -> void:
	_time += delta
	_happy = maxf(0.0, _happy - delta)
	_bubble = maxf(0.0, _bubble - delta)
	for h in _hearts:
		h[0] += Vector2(sin(h[1] * 6.0) * 6.0, -18.0) * delta
		h[1] += delta
	_hearts = _hearts.filter(func(h): return h[1] < 1.2)
	_moving = false
	if _sleep > 0.0:
		_sleep -= delta
	elif _happy > 0.0:
		pass
	elif _wait > 0.0:
		_wait -= delta
		_peck = maxf(0.0, _peck - delta)
		if kind == "chicken" and _peck <= 0.0 and randf() < delta * 1.5:
			_peck = 0.35
	else:
		var to := _target - position
		if to.length() < 1.0:
			_wait = randf_range(1.0, 4.0)
			if kind == "cat" and randf() < 0.3:
				_sleep = randf_range(5.0, 10.0)
			_target = Vector2(randf_range(region.position.x, region.end.x), randf_range(region.position.y, region.end.y)) - get_parent().global_position
		else:
			var step := to.normalized() * minf(float(INFO[kind]["speed"]) * delta, to.length())
			position += step
			if absf(step.x) > 0.01:
				facing = signf(step.x)
			_moving = true
	queue_redraw()


func interact(player: Node2D) -> void:
	_happy = 1.2
	_sleep = 0.0
	_wait = 1.0
	_bubble = 1.4
	facing = signf(player.global_position.x - global_position.x) if player.global_position.x != global_position.x else facing
	for i in 3:
		_hearts.append([Vector2(randf_range(-5, 5), -16 - i * 3), -i * 0.15])
	Sound.play("pet", randf_range(0.9, 1.2))


func _draw() -> void:
	var hop := -absf(sin(_time * 14.0)) * 2.0 if _happy > 0.0 else 0.0
	var step := sin(_time * 12.0) if _moving else 0.0
	# 그림자
	if kind != "duck":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
		draw_circle(Vector2.ZERO, _size() * 0.6, Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2(0, hop), 0.0, Vector2(facing, 1))
	match kind:
		"chicken":
			_chicken(step)
		"sheep":
			_sheep(step)
		"cow":
			_cow(step)
		"pig":
			_pig(step)
		"cat":
			_cat(step)
		"dog":
			_dog(step)
		"duck":
			_duck()
	draw_set_transform(Vector2.ZERO)
	for h in _hearts:
		if h[1] >= 0.0:
			_heart(h[0], 1.0 - h[1] / 1.2)
	if _bubble > 0.0:
		WorldText.draw(self, Vector2(0, -_size() - 10), INFO[kind]["sound"], Color(1, 1, 1, minf(1.0, _bubble * 2.0)), 18)


func _size() -> float:
	match kind:
		"cow":
			return 14.0
		"sheep", "pig":
			return 11.0
		"dog", "cat":
			return 8.0
	return 6.0


func _heart(p: Vector2, a: float) -> void:
	var c := Color(1, 0.4, 0.5, a)
	draw_circle(p + Vector2(-1.2, 0), 1.6, c)
	draw_circle(p + Vector2(1.2, 0), 1.6, c)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-2.7, 0.5), p + Vector2(2.7, 0.5), p + Vector2(0, 3.5)]), c)


func _legs(xs: Array, top: float, color: Color, step: float) -> void:
	for i in xs.size():
		var lift := maxf(0.0, step if i % 2 == 0 else -step) * 1.2
		draw_rect(Rect2(xs[i], top, 1.5, -top - lift), color)


func _chicken(step: float) -> void:
	var peck := _peck > 0.0
	_legs([-1.5, 1.0], -2.0, Color(0.95, 0.7, 0.2), step)
	draw_circle(Vector2(0, -5), 3.6, Color(0.97, 0.97, 0.95))
	draw_circle(Vector2(-3, -6), 2.0, Color(0.92, 0.92, 0.9))                  # 꼬리
	var head := Vector2(3, -9) if not peck else Vector2(4.5, -3.5)
	draw_circle(head, 2.2, Color(0.97, 0.97, 0.95))
	draw_rect(Rect2(head + Vector2(-1, -3), Vector2(2, 1.6)), Color(0.9, 0.2, 0.2))   # 볏
	draw_colored_polygon(PackedVector2Array([head + Vector2(2, -0.5), head + Vector2(4, 0.3), head + Vector2(2, 1)]), Color(1, 0.75, 0.2))
	draw_rect(Rect2(head + Vector2(0.5, -1), Vector2(0.8, 0.8)), Color(0.1, 0.1, 0.1))


func _sheep(step: float) -> void:
	_legs([-5, -2, 2, 5], -4.0, Color(0.2, 0.18, 0.18), step)
	var wool := Color(0.96, 0.95, 0.92)
	for p in [Vector2(-5, -8), Vector2(0, -10), Vector2(5, -8), Vector2(-3, -5), Vector2(3, -5), Vector2(0, -7)]:
		draw_circle(p, 4.2, wool)
	draw_circle(Vector2(-2, -11), 2.0, Color(1, 1, 1))
	draw_rect(Rect2(6, -11, 5, 5), Color(0.22, 0.2, 0.2))                       # 얼굴
	draw_rect(Rect2(9, -10, 1, 1), Color(1, 1, 1))
	draw_rect(Rect2(5, -12, 2, 2), Color(0.22, 0.2, 0.2))                       # 귀


func _cow(step: float) -> void:
	_legs([-8, -4, 3, 7], -6.0, Color(0.95, 0.93, 0.9), step)
	var body := Rect2(-10, -16, 20, 10)
	draw_rect(body, Color(0.97, 0.96, 0.93))
	draw_rect(Rect2(-7, -15, 6, 5), Color(0.15, 0.14, 0.14))                     # 얼룩
	draw_rect(Rect2(2, -12, 5, 4), Color(0.15, 0.14, 0.14))
	draw_rect(Rect2(-10, -16, 20, 1.5), Color(1, 1, 1))
	draw_rect(Rect2(9, -19, 7, 8), Color(0.97, 0.96, 0.93))                      # 머리
	draw_rect(Rect2(13, -14, 4, 3), Color(1, 0.75, 0.75))                        # 코
	draw_rect(Rect2(12, -17, 1, 1), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(9, -21, 1.5, 2.5), Color(0.9, 0.85, 0.7))                    # 뿔
	draw_rect(Rect2(14, -21, 1.5, 2.5), Color(0.9, 0.85, 0.7))
	var swish := sin(_time * 3.0) * 3.0
	draw_line(Vector2(-10, -15), Vector2(-13, -8 + swish), Color(0.15, 0.14, 0.14), 1.0)   # 꼬리
	draw_rect(Rect2(-6, -6, 3, 2), Color(1, 0.75, 0.8))                          # 젖


func _pig(step: float) -> void:
	_legs([-5, -2, 2, 5], -3.0, Color(0.9, 0.6, 0.62), step)
	var pink := Color(0.98, 0.72, 0.74)
	draw_rect(Rect2(-7, -11, 14, 8), pink)
	draw_circle(Vector2(-7, -7), 4, pink)
	draw_circle(Vector2(6, -8), 4.5, pink)
	draw_rect(Rect2(9, -9, 3, 3), Color(0.95, 0.55, 0.6))                        # 코
	draw_rect(Rect2(7, -11, 1, 1), Color(0.1, 0.1, 0.1))
	draw_colored_polygon(PackedVector2Array([Vector2(3, -12), Vector2(5, -15), Vector2(6, -11)]), pink.darkened(0.1))
	draw_arc(Vector2(-11, -9), 1.5, 0, TAU * 0.8, 8, pink.darkened(0.15), 1.0)   # 꼬리


func _cat(step: float) -> void:
	var fur := Color(0.95, 0.62, 0.3)
	if _sleep > 0.0:
		draw_circle(Vector2(0, -3.5), 4.5, fur)
		draw_circle(Vector2(3, -4), 2.6, fur.lightened(0.1))
		draw_arc(Vector2(0, -3.5), 4.5, PI * 0.2, PI * 1.1, 8, fur.darkened(0.25), 1.0)
		WorldText.draw(self, Vector2(-facing * 2, -14 - fmod(_time, 1.5) * 4), "z", Color(1, 1, 1, 0.8), 14)
		return
	_legs([-3.5, -1.5, 1.5, 3.5], -3.0, fur.darkened(0.1), step)
	draw_rect(Rect2(-5, -7, 10, 4.5), fur)
	draw_rect(Rect2(-3, -6.5, 1.5, 4), fur.darkened(0.2))
	draw_circle(Vector2(5, -8), 3.0, fur)
	draw_colored_polygon(PackedVector2Array([Vector2(3, -10), Vector2(4, -13), Vector2(5.5, -10.5)]), fur)
	draw_colored_polygon(PackedVector2Array([Vector2(5.5, -10.5), Vector2(7, -13), Vector2(7.5, -9.5)]), fur)
	draw_rect(Rect2(6, -9, 1, 1), Color(0.1, 0.3, 0.1))
	var tail := sin(_time * 2.0) * 2.0
	draw_polyline(PackedVector2Array([Vector2(-5, -6), Vector2(-8, -9 + tail), Vector2(-7, -13 + tail)]), fur, 1.4)


func _dog(step: float) -> void:
	var fur := Color(0.6, 0.42, 0.25)
	_legs([-4, -2, 2, 4], -3.0, fur.darkened(0.15), step)
	draw_rect(Rect2(-6, -9, 12, 6), fur)
	draw_rect(Rect2(-6, -9, 12, 1.5), fur.lightened(0.15))
	draw_circle(Vector2(6, -10), 3.5, fur)
	draw_rect(Rect2(8, -10, 3, 2.5), fur.lightened(0.2))                         # 주둥이
	draw_rect(Rect2(10.5, -10, 1, 1), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(6.5, -11.5, 1, 1), Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(3.5, -13, 2, 4), fur.darkened(0.3))                          # 귀
	var wag := sin(_time * (18.0 if _happy > 0.0 or _moving else 6.0)) * 2.5
	draw_line(Vector2(-6, -8), Vector2(-9, -12 + wag), fur, 1.5)


func _duck() -> void:
	var ripple := fmod(_time * 0.8, 1.0)
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(1, 0.4))
	draw_arc(Vector2.ZERO, 6.0 + ripple * 6.0, 0, TAU, 16, Color(1, 1, 1, 0.4 * (1.0 - ripple)), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -1), Vector2(-5, -5), Vector2(3, -5), Vector2(5, -2), Vector2(4, 0), Vector2(-5, 0)]), Color(0.55, 0.4, 0.28))
	draw_rect(Rect2(-3, -5, 5, 1.5), Color(0.9, 0.88, 0.85))
	draw_circle(Vector2(4, -7), 2.4, Color(0.15, 0.5, 0.3))
	draw_rect(Rect2(6, -7.5, 2.5, 1.2), Color(1, 0.75, 0.2))
	draw_rect(Rect2(4.5, -8, 0.8, 0.8), Color(0, 0, 0))
