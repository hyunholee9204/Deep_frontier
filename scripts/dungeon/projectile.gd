# 몬스터·보스가 쏘는 투사체 (화살, 마법 구슬, 바닥을 따라가는 충격파)
class_name Projectile
extends Node2D

var velocity := Vector2.ZERO
var damage := 5
var color := Color(1, 0.6, 0.3)
var radius := 3.0
var shockwave := false       # 바닥을 따라 미끄러지는 충격파 (벽에 닿으면 사라짐)
var dungeon: Node            # Dungeon
var _life := 4.0
var _time := 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	_life -= delta
	position += velocity * delta
	if _life <= 0.0:
		queue_free()
		return
	if dungeon.is_solid_at(position + Vector2(signf(velocity.x) * radius, -4) if shockwave else position):
		DungeonFx.puff(get_parent(), position, color, 4.0, 5)
		queue_free()
		return
	var fighter: Fighter = dungeon.fighter
	if fighter.hits_player(Rect2(position - Vector2(radius, radius), Vector2(radius, radius) * 2.0)):
		fighter.take_hit(damage, position.x)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if shockwave:
		var h := 7.0 + sin(_time * 30.0) * 1.5
		draw_colored_polygon(PackedVector2Array([Vector2(-radius, 0), Vector2(0, -h), Vector2(radius, 0)]), color)
		draw_colored_polygon(PackedVector2Array([Vector2(-radius * 0.5, 0), Vector2(0, -h * 0.6), Vector2(radius * 0.5, 0)]), color.lightened(0.5))
		return
	draw_circle(Vector2.ZERO, radius + 1.5, Color(color, 0.35))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2(-0.8, -0.8), radius * 0.45, color.lightened(0.6))
	# 꼬리
	var tail := -velocity.normalized() * radius * 2.5
	draw_line(Vector2.ZERO, tail, Color(color, 0.5), radius)
