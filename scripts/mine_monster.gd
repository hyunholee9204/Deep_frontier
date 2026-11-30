# 밤의 광산 몬스터 (거미·박쥐): 던전 몬스터 그림을 그대로 쓰고, 움직임만 옆에서 보는 광산에 맞춤
#   거미: 중력을 받으며 바닥을 기어 다가오고, 벽에 막히면 뛰어오름 / 박쥐: 날아다니며 다가왔다가 물러남
#   지형(블록)과 부딪히므로 벽을 뚫고 지나가지 못함. 날이 밝으면 사라짐
class_name MineMonster
extends Monster

var night: Node                        # MineNight
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var _fade := -1.0                      # 0 이상이면 사라지는 중


func _ready() -> void:
	super()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING if _flying else CharacterBody2D.MOTION_MODE_GROUNDED


## 날이 밝아 사라지기 (연기 없이 서서히)
func vanish() -> void:
	if _fade < 0.0:
		_fade = 0.6


func _physics_process(delta: float) -> void:
	_anim += delta
	if _fade >= 0.0:
		_fade -= delta
		modulate.a = clampf(_fade / 0.6, 0.0, 1.0)
		if _fade <= 0.0 and not _dead:
			_dead = true
			remove_from_group("monsters")
			queue_free()
		queue_redraw()
		return
	if _spawn > 0.0:
		_spawn -= delta
		modulate.a = clampf(1.0 - _spawn / SPAWN_TIME, 0.0, 1.0)
		queue_redraw()
		return
	modulate.a = 1.0
	_flash = maxf(0.0, _flash - delta)
	_contact_cd -= delta
	var player: Node2D = night.player
	var to_player: Vector2 = player.global_position - global_position
	var chasing: bool = to_player.length() < 220.0 and not night.dead
	if _stun > 0.0:
		_stun -= delta
		if _flying:
			velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
		else:
			velocity.y += _gravity * delta
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	elif _flying:
		_bat(delta, to_player, chasing)
	else:
		_spider(delta, to_player, chasing)
	move_and_slide()
	if _contact_cd <= 0.0 and night.hits_player(body_rect().grow(-1.0)):
		night.take_hit(damage, global_position.x, self)
		_contact_cd = 0.8
		if _flying:
			_state = "retreat"
			_timer = 0.8
	queue_redraw()


func _spider(delta: float, to_player: Vector2, chasing: bool) -> void:
	velocity.y += _gravity * delta
	var dir := 0.0
	if chasing:
		dir = signf(to_player.x) if absf(to_player.x) > 3.0 else 0.0
	else:
		_timer -= delta
		if _timer <= 0.0:
			_timer = randf_range(1.0, 3.0)
			facing = [-1.0, 1.0, facing][randi() % 3]
		dir = facing * 0.4
	if dir != 0.0:
		facing = signf(dir)
	velocity.x = move_toward(velocity.x, dir * speed, 400.0 * delta)
	if is_on_floor():
		if is_on_wall() and dir != 0.0:
			velocity.y = -210.0
		elif chasing and to_player.y < -18.0 and absf(to_player.x) < 40.0 and randf() < 0.04:
			velocity.y = -240.0


func _bat(delta: float, to_player: Vector2, chasing: bool) -> void:
	var desired := Vector2.ZERO
	if _state == "retreat":
		_timer -= delta
		desired = -to_player.normalized() * speed * 0.8 + Vector2(0, -20)
		if _timer <= 0.0:
			_state = ""
	elif chasing:
		desired = (to_player + Vector2(0, -4)).normalized() * speed + Vector2(0, sin(_anim * 5.0) * 22.0)
	else:
		desired = Vector2(sin(_anim * 0.7) * speed * 0.4, sin(_anim * 1.9) * 14.0)
	velocity = velocity.move_toward(desired, 260.0 * delta)
	if absf(velocity.x) > 2.0:
		facing = signf(velocity.x)


func _die() -> void:
	night.on_monster_died(self)
	super()
