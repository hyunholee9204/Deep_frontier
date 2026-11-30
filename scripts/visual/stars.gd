# 밤하늘의 반짝이는 별 (화면 위쪽에 흩뿌려짐, 아래로 갈수록 노을에 묻혀 흐려짐)
extends Control

@export var count := 90
## 별이 있는 높이 (화면 위에서부터 비율)
@export var max_height := 0.55

var _stars: Array[Vector4] = []    # (x비율, y비율, 크기, 반짝임 위상)
var _time := 0.0
var _meteor_wait := 2.5
var _meteor := Vector4.ZERO       # (시작 x비율, 시작 y비율, 진행 0~1, 길이 배율). 진행이 0이면 없음
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in count:
		_stars.append(Vector4(rng.randf(), pow(rng.randf(), 1.4) * max_height, rng.randf_range(1.0, 2.4), rng.randf() * TAU))


func _process(delta: float) -> void:
	_time += delta
	# 가끔 별똥별이 오른쪽 위에서 왼쪽 아래로 지나감
	if _meteor.z > 0.0:
		_meteor.z += delta / 0.9
		if _meteor.z >= 1.0:
			_meteor.z = 0.0
	else:
		_meteor_wait -= delta
		if _meteor_wait <= 0.0:
			_meteor_wait = _rng.randf_range(4.0, 9.0)
			_meteor = Vector4(_rng.randf_range(0.35, 0.95), _rng.randf_range(0.02, 0.22), 0.001, _rng.randf_range(0.8, 1.3))
	queue_redraw()


func _draw() -> void:
	for star in _stars:
		var p := Vector2(star.x * size.x, star.y * size.y)
		var fade := 1.0 - star.y / max_height                 # 지평선 가까울수록 흐림
		var twinkle := 0.55 + 0.45 * sin(_time * (1.2 + star.w * 0.3) + star.w)
		var a := fade * twinkle
		draw_rect(Rect2(p - Vector2(star.z, star.z) / 2.0, Vector2(star.z, star.z)), Color(1, 0.97, 0.88, a))
		if star.z > 2.0:     # 큰 별은 십자 빛
			draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), Color(1, 0.97, 0.88, a * 0.5), 1.0)
			draw_line(p + Vector2(0, -4), p + Vector2(0, 4), Color(1, 0.97, 0.88, a * 0.5), 1.0)
	if _meteor.z > 0.0:
		var dir := Vector2(-1.0, 0.45).normalized()
		var start := Vector2(_meteor.x * size.x, _meteor.y * size.y)
		var head := start + dir * _meteor.z * 420.0 * _meteor.w
		var fade := sin(_meteor.z * PI)
		var tail := 130.0 * _meteor.w
		for k in 8:
			var a0 := head - dir * tail * k / 8.0
			var a1 := head - dir * tail * (k + 1) / 8.0
			draw_line(a0, a1, Color(1, 0.95, 0.85, fade * (1.0 - k / 8.0) * 0.8), 2.0 - k * 0.2)
		draw_circle(head, 2.2, Color(1, 1, 0.95, fade))
