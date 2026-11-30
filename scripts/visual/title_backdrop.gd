# 타이틀 화면 배경: 해 질 녘의 광산 마을
# 자식 층들이 천천히 좌우로 흔들리듯 움직이는데, 멀리 있는 층일수록 적게 움직여서 깊이감이 생김
# 어두워진 마을의 창문에는 따뜻한 불빛을 덧그림
extends Node2D

## 층 이름 -> 움직이는 정도 (1 = 가장 가까움)
const LAYERS := {"Far": 0.15, "Mid": 0.3, "Hills": 0.55, "Village": 1.0, "Lights": 1.0, "Fireflies": 1.0}
const PAN_DISTANCE := 26.0      # 가장 가까운 층이 좌우로 움직이는 거리
const PAN_SPEED := 0.07

var _time := 0.0
var _base := {}
var _mouse := Vector2.ZERO        # 마우스 위치에 따라 층이 살짝 기울어짐 (-1~1, 부드럽게 따라감)


func _ready() -> void:
	for layer_name in LAYERS:
		var layer := get_node_or_null(layer_name) as Node2D
		if layer:
			_base[layer_name] = layer.position
	var lights := get_node_or_null("Lights") as Node2D
	if lights:
		lights.draw.connect(_draw_window_glow.bind(lights))


func _process(delta: float) -> void:
	_time += delta
	var offset := sin(_time * PAN_SPEED * TAU) * PAN_DISTANCE
	var view := get_viewport().get_visible_rect().size
	var target := (get_viewport().get_mouse_position() / view - Vector2(0.5, 0.5)) * 2.0
	_mouse = _mouse.lerp(target.clamp(Vector2(-1, -1), Vector2(1, 1)), minf(1.0, delta * 2.5))
	for layer_name in _base:
		var layer := get_node(layer_name) as Node2D
		var depth: float = LAYERS[layer_name]
		layer.position = _base[layer_name] + Vector2(offset * depth - _mouse.x * 7.0 * depth, -_mouse.y * 2.5 * depth)
	var lights := get_node_or_null("Lights") as Node2D
	if lights:
		lights.queue_redraw()


# 마을 건물의 창문 위치에 불빛 (건물 그림에서 창문이 그려지는 자리와 같게 계산)
func _draw_window_glow(lights: Node2D) -> void:
	var village := get_node_or_null("Village")
	if village == null:
		return
	var flicker := 0.9 + 0.1 * sin(_time * 3.0)
	for building in village.get_children():
		var script: Script = building.get_script()
		if script == null or not script.resource_path.ends_with("building.gd"):
			continue
		var half: float = building.size.x / 2.0
		var top: float = -building.size.y + 16
		var spots := [-half + 9]
		if int(building.style) != 3:
			spots.append(half - 27)
		for wx in spots:
			var center: Vector2 = building.position + Vector2(wx + 9, top + 8) - lights.position + village.position
			lights.draw_circle(center, 16.0, Color(1, 0.75, 0.35, 0.12 * flicker))
			lights.draw_rect(Rect2(center - Vector2(8, 6.5), Vector2(16, 13)), Color(1, 0.78, 0.38, 0.55 * flicker))
		# 문틈 불빛
		lights.draw_rect(Rect2(building.position + Vector2(-8, -26) - lights.position + village.position, Vector2(16, 1)), Color(1, 0.78, 0.4, 0.4))
