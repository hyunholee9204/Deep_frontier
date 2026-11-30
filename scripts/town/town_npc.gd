# 마을 주민 (위에서 내려다보기): NPC의 대화·상점 기능은 그대로, 그림과 움직임만 사방으로
# wander_distance > 0 이면 처음 자리 주변(원 안)을 천천히 돌아다님. 말을 걸면 플레이어 쪽을 봄
class_name TownNPC
extends NPC

var dir := TopDownLook.Dir.DOWN
var _home := Vector2.ZERO
var _target := Vector2.ZERO
var _walking := 0.0
var _look := {}


func _ready() -> void:
	super()
	_home = position
	_target = position
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 9.0
	shape.shape = circle
	shape.position = Vector2(0, -8)
	add_child(shape)
	_look = portrait_look()
	if facing < 0.0:
		dir = TopDownLook.Dir.LEFT


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _talking or wander_distance <= 0.0:
		_walking = 0.0
		queue_redraw()
		return
	if _wait > 0.0:
		_wait -= delta
		_walking = 0.0
	else:
		var to := _target - position
		if to.length() < 1.0:
			_wait = randf_range(1.5, 4.5)
			_target = _home + Vector2.from_angle(randf() * TAU) * randf_range(0.0, wander_distance)
		else:
			var step := to.normalized() * minf(walk_speed * delta, to.length())
			position += step
			dir = TopDownLook.dir_from_vector(step, dir)
			_walking += delta
	queue_redraw()


func interact(player: Node2D) -> void:
	_talking = true
	_walking = 0.0
	dir = TopDownLook.dir_from_vector(player.global_position - global_position, dir)
	queue_redraw()
	await Game.hud.show_dialogue(npc_name, lines, _look)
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


func _draw() -> void:
	if _look.is_empty():
		return
	TopDownLook.draw_person(self, _look, dir, _walking)
	WorldText.draw(self, Vector2(0, -34), npc_name, Color(1, 0.95, 0.8), 18)
