# 던전 연출: 떠오르는 숫자, 검 휘두르기 자국, 연기(나타날 때·쓰러질 때), 파편
class_name DungeonFx
extends Node2D

enum Kind { TEXT, SLASH, PUFF, SPARKS }

var kind := Kind.TEXT
var text := ""
var color := Color.WHITE
var font_size := 22
var facing := 1.0
var radius := 10.0
var life := 0.7
var _age := 0.0
var _parts: Array = []        # 파편: [위치, 속도, 크기]


## 떠오르는 글자 (피해 숫자, 골드 등)
static func float_text(parent: Node, pos: Vector2, t: String, c: Color, size: int = 22) -> void:
	var fx := DungeonFx.new()
	fx.kind = Kind.TEXT
	fx.text = t
	fx.color = c
	fx.font_size = size
	fx.position = pos + Vector2(randf_range(-4, 4), 0)
	fx.life = 0.8
	fx.z_index = 50
	parent.add_child(fx)


## 검 휘두른 자국 (반달 모양)
static func slash(parent: Node, pos: Vector2, angle: float, c: Color) -> void:
	var fx := DungeonFx.new()
	fx.kind = Kind.SLASH
	fx.position = pos
	fx.facing = angle
	fx.color = c
	fx.life = 0.18
	fx.z_index = 40
	parent.add_child(fx)


## 둥근 연기 (몬스터가 나타날 때, 쓰러질 때)
static func puff(parent: Node, pos: Vector2, c: Color, r: float = 10.0, count: int = 10) -> void:
	var fx := DungeonFx.new()
	fx.kind = Kind.PUFF
	fx.position = pos
	fx.color = c
	fx.radius = r
	fx.life = 0.5
	fx.z_index = 30
	for i in count:
		var a := randf() * TAU
		fx._parts.append([Vector2.ZERO, Vector2.from_angle(a) * randf_range(20, 60) * r / 10.0, randf_range(2.0, 4.0) * r / 10.0])
	parent.add_child(fx)


## 튀는 파편 (맞았을 때)
static func sparks(parent: Node, pos: Vector2, c: Color, count: int = 6) -> void:
	var fx := DungeonFx.new()
	fx.kind = Kind.SPARKS
	fx.position = pos
	fx.color = c
	fx.life = 0.35
	fx.z_index = 35
	for i in count:
		fx._parts.append([Vector2.ZERO, Vector2(randf_range(-80, 80), randf_range(-110, -20)), randf_range(1.0, 2.0)])
	parent.add_child(fx)


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	match kind:
		Kind.TEXT:
			position.y -= 28.0 * delta * (1.0 - _age / life)
		Kind.PUFF:
			for p in _parts:
				p[0] += p[1] * delta
				p[1] *= 0.9
		Kind.SPARKS:
			for p in _parts:
				p[0] += p[1] * delta
				p[1].y += 400.0 * delta
	queue_redraw()


func _draw() -> void:
	var k := _age / life
	match kind:
		Kind.TEXT:
			var c := color
			c.a = 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
			WorldText.draw(self, Vector2.ZERO, text, c, font_size)
		Kind.SLASH:
			var a := 1.0 - k
			var start := facing - 1.0          # facing = 휘두른 방향 각도
			var end := facing + 1.0
			draw_arc(-Vector2.from_angle(facing) * 6.0, 15.0, start, end, 14, Color(color, 0.85 * a), 3.0)
			draw_arc(-Vector2.from_angle(facing) * 6.0, 12.0, start + 0.2, end - 0.2, 12, Color(1, 1, 1, 0.7 * a), 1.5)
		Kind.PUFF:
			for p in _parts:
				draw_circle(p[0], p[2] * (1.0 - k * 0.5), Color(color, 0.8 * (1.0 - k)))
		Kind.SPARKS:
			for p in _parts:
				draw_rect(Rect2(p[0], Vector2(p[2], p[2])), Color(color, 1.0 - k))
