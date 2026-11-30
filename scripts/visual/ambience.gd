# 마을 분위기: 꽃 주변을 날아다니는 나비, 가끔 하늘을 가로지르는 새 떼, 나무에서 떨어지는 나뭇잎
extends Node2D

@export var width := 1900.0
@export var butterfly_count := 5
## 새 떼가 지나가는 간격 (초)
@export var bird_interval := 18.0

const BUTTERFLY_COLORS: Array[Color] = [Color(1, 0.85, 0.3), Color(1, 1, 1), Color(0.6, 0.75, 1), Color(1, 0.6, 0.75)]

var _time := 0.0
var _butterflies: Array[Dictionary] = []
var _bird_x := -100.0
var _bird_y := -140.0
var _bird_dir := 1.0
var _bird_wait := 4.0


func _ready() -> void:
	z_index = 5
	for i in butterfly_count:
		_butterflies.append({
			"home": Vector2(randf_range(150, width - 150), randf_range(-26, -10)),
			"phase": randf() * TAU, "speed": randf_range(0.4, 0.8),
			"color": BUTTERFLY_COLORS[i % BUTTERFLY_COLORS.size()],
		})
	_add_falling_leaves.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	# 새 떼: 기다렸다가 화면을 가로질러 날아감
	if _bird_wait > 0.0:
		_bird_wait -= delta
		if _bird_wait <= 0.0:
			_bird_dir = 1.0 if randf() < 0.5 else -1.0
			_bird_x = -60.0 if _bird_dir > 0 else width + 60.0
			_bird_y = randf_range(-165, -130)
	else:
		_bird_x += _bird_dir * 55.0 * delta
		if _bird_x < -80.0 or _bird_x > width + 80.0:
			_bird_wait = bird_interval * randf_range(0.7, 1.3)
	queue_redraw()


func _draw() -> void:
	for b in _butterflies:
		var t: float = _time * b["speed"] + b["phase"]
		var p: Vector2 = b["home"] + Vector2(sin(t) * 40 + sin(t * 2.3) * 12, sin(t * 1.7) * 7 + cos(t * 3.1) * 3)
		var flap := absf(sin(_time * 14.0 + b["phase"]))
		var c: Color = b["color"]
		draw_rect(Rect2(p + Vector2(-0.5, -1), Vector2(1, 2)), Color(0.2, 0.15, 0.1))
		draw_rect(Rect2(p + Vector2(-2.5 * flap - 0.5, -1.5), Vector2(2.5 * flap, 2)), c)
		draw_rect(Rect2(p + Vector2(0.5, -1.5), Vector2(2.5 * flap, 2)), c)

	if _bird_wait <= 0.0:
		for i in 4:   # V자 대형
			var offset := Vector2(-_bird_dir * absi(i - 1) * 9.0, absi(i - 1) * 4.0 + (i % 2) * 3.0)
			var p := Vector2(_bird_x, _bird_y) + offset
			var wing := 2.0 + 1.5 * sin(_time * 9.0 + i)
			draw_line(p + Vector2(-3, -wing), p, Color(0.2, 0.22, 0.3), 1.0)
			draw_line(p, p + Vector2(3, -wing), Color(0.2, 0.22, 0.3), 1.0)


# 나무마다 나뭇잎이 천천히 떨어지는 효과
func _add_falling_leaves() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for node in scene.find_children("*", "Node2D", true, false):
		var script: Script = node.get_script()
		if script == null or not script.resource_path.ends_with("decor.gd") or int(node.kind) != 0:
			continue
		var leaves := CPUParticles2D.new()
		leaves.position = node.global_position + Vector2(0, -36)
		leaves.amount = 4
		leaves.lifetime = 5.0
		leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		leaves.emission_rect_extents = Vector2(14, 6)
		leaves.direction = Vector2(1, 0.3)
		leaves.spread = 40.0
		leaves.initial_velocity_min = 2.0
		leaves.initial_velocity_max = 6.0
		leaves.gravity = Vector2(0, 6)
		leaves.angular_velocity_min = -90.0
		leaves.angular_velocity_max = 90.0
		leaves.scale_amount_min = 1.5
		leaves.scale_amount_max = 2.0
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.45, 0.65, 0.3, 0.0))
		ramp.add_point(0.15, Color(0.55, 0.7, 0.3, 1.0))
		ramp.add_point(0.8, Color(0.85, 0.6, 0.25, 1.0))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.85, 0.55, 0.2, 0.0))
		leaves.color_ramp = ramp
		add_child(leaves)
		leaves.global_position = node.global_position + Vector2(0, -36)
