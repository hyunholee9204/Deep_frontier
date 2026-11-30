# 던전 몬스터 (보스 포함). 그림은 코드로 그림
# 움직임(ai): hopper 통통 튀기 / flyer 날아서 다가오기 / walker 걸어서 다가오기 /
#             shooter 거리를 두고 쏘기 / charger 노려보다가 돌진 / boss 여러 공격을 번갈아 사용
class_name Monster
extends CharacterBody2D

signal died(monster: Monster)

## 생김새별 몸 크기 (보스는 BOSS_SCALE배)
const SIZES := {"slime": Vector2(12, 9), "bat": Vector2(12, 8), "humanoid": Vector2(9, 14), "spider": Vector2(15, 8), "golem": Vector2(15, 15)}
const BOSS_SCALE := 2.4
const SPAWN_TIME := 0.6

var stats: Dictionary
var dungeon: Node                  # Dungeon
var hp := 1
var max_hp := 1
var damage := 5
var speed := 40.0
var shape := "slime"
var ai := "walker"
var color := Color.WHITE
var boss := false
var elite := false
var display_name := ""
var cooldown := 1.0               # 공격 간격 배율 (난이도)
var projectile_speed := 1.0       # 투사체 속도 배율 (난이도)
var facing := 1.0
## 미리보기용 (던전 입구 창): 싸우지 않고 제자리에서 움직이는 모습만 보여줌
var preview := false

var _k := 1.0                      # 그림 배율
var _size := Vector2(12, 9)
var _spawn := SPAWN_TIME
var _flash := 0.0
var _stun := 0.0
var _timer := 0.0
var _state := ""
var _anim := 0.0
var _dead := false
var _contact_cd := 0.0
var _flying := false
var _enraged := false
var _last_pattern := ""
var _hop := 0.0                    # 뛰어드는 중 (슬라임이 길쭉해짐)
var _dash := Vector2.RIGHT         # 돌진 방향
var _target := Vector2.ZERO        # 보스가 덮칠 자리


func setup(s: Dictionary, d: Node) -> void:
	stats = s
	dungeon = d
	max_hp = int(s["max_hp"])
	hp = max_hp
	damage = int(s["damage"])
	speed = float(s["speed"])
	shape = s["shape"]
	ai = s["ai"]
	color = s["color"]
	display_name = s["name"]
	boss = bool(s.get("boss", false))
	elite = bool(s.get("elite", false))
	cooldown = float(s.get("cooldown", 1.0))
	projectile_speed = float(s.get("projectile", 1.0))
	_k = BOSS_SCALE if boss else (1.35 if elite else 1.0)
	_flying = shape == "bat"
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING     # 위아래 구분 없이 자유롭게 이동


func _ready() -> void:
	_size = SIZES[shape] * _k
	if preview:
		_spawn = 0.0
		_anim = randf() * 10.0
		return
	collision_layer = 8
	collision_mask = 1
	add_to_group("monsters")
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _size
	cs.shape = rect
	add_child(cs)
	_timer = randf_range(0.3, 1.0)
	_anim = randf() * 10.0
	if boss:
		_state = "intro"
		_timer = 1.4
		_spawn = 1.0


func body_rect() -> Rect2:
	return Rect2(global_position - _size / 2.0, _size)


func can_be_hit() -> bool:
	return not _dead and _spawn <= 0.0


func is_dead() -> bool:
	return _dead


# ---------- 맞기 / 쓰러지기 ----------

func hurt(amount: int, push: Vector2, crit: bool) -> void:
	if not can_be_hit():
		return
	hp -= amount
	_flash = 0.12
	DungeonFx.float_text(get_parent(), global_position + Vector2(0, -_size.y / 2.0 - 4), str(amount) + ("!" if crit else ""),
		Color(1, 0.85, 0.25) if crit else Color(1, 1, 1), 26 if crit else 22)
	DungeonFx.sparks(get_parent(), global_position, color.lightened(0.3), 5)
	Sound.play("monster_hit", randf_range(0.9, 1.15))
	if hp <= 0:
		_die()
		return
	if boss:
		velocity += push * 25.0
		if not _enraged and hp < max_hp * (0.6 if cooldown < 0.7 else 0.5):
			_enraged = true
			dungeon.banner("%s이(가) 분노했다!" % display_name, Color(1, 0.4, 0.35))
	else:
		velocity = push * 130.0             # 맞은 방향으로 밀려남
		_stun = 0.22
		if _state == "dash" or _state == "windup" or _state == "aim" or _state == "lunge":
			_state = ""
			_timer = 0.6


## 바로 쓰러뜨림 (보스가 쓰러질 때 부하 정리)
func kill() -> void:
	if not _dead:
		_die()


func _die() -> void:
	_dead = true
	remove_from_group("monsters")
	DungeonFx.puff(get_parent(), global_position, color, 14.0 if boss else 8.0, 22 if boss else 10)
	Sound.play("monster_die", 0.7 if boss else randf_range(0.9, 1.1))
	died.emit(self)
	queue_free()


# ---------- 움직임 (중력 없이 상하좌우로 자유롭게) ----------

func _physics_process(delta: float) -> void:
	_anim += delta
	if preview:
		queue_redraw()
		return
	_hop = maxf(0.0, _hop - delta)
	if _spawn > 0.0:
		_spawn -= delta
		modulate.a = clampf(1.0 - _spawn / SPAWN_TIME, 0.0, 1.0)
		queue_redraw()
		return
	modulate.a = 1.0
	_flash = maxf(0.0, _flash - delta)
	_contact_cd -= delta
	var fighter: Fighter = dungeon.fighter
	var to_player: Vector2 = dungeon.player.global_position - global_position
	if fighter.dead:
		to_player = Vector2(-facing * 50.0, sin(_anim) * 20.0)     # 플레이어가 쓰러지면 공격을 멈추고 어슬렁거림

	if _stun > 0.0:
		_stun -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
	else:
		match ai:
			"hopper":
				_ai_hopper(delta, to_player)
			"flyer":
				_ai_flyer(delta, to_player)
			"walker":
				_ai_walker(delta, to_player)
			"shooter":
				_ai_shooter(delta, to_player)
			"charger":
				_ai_charger(delta, to_player)
			"boss":
				_ai_boss(delta, to_player)
		_separate(delta)
	move_and_slide()

	# 몸에 닿으면 피해
	if _contact_cd <= 0.0 and fighter.hits_player(body_rect().grow(-1.0)):
		fighter.take_hit(damage, global_position.x, self)
		_contact_cd = 0.6
		if ai == "flyer" or ai == "walker" or ai == "hopper":
			_state = "retreat"
			_timer = 0.5
	queue_redraw()


func _face_to(x: float) -> void:
	if absf(x) > 2.0:
		facing = signf(x)


# 다른 몬스터와 너무 겹치지 않도록 살짝 밀어냄
func _separate(delta: float) -> void:
	if boss:
		return
	var push := Vector2.ZERO
	for other in get_tree().get_nodes_in_group("monsters"):
		if other == self:
			continue
		var d: Vector2 = global_position - (other as Node2D).global_position
		var reach := 12.0
		if d.length() < reach and d.length() > 0.01:
			push += d.normalized() * (reach - d.length())
	velocity += push * 30.0 * delta


# 잠깐 뒤로 물러났다가 다시 덤빔 (몸으로 부딪힌 뒤)
func _retreat(delta: float, to_player: Vector2) -> bool:
	if _state != "retreat":
		return false
	_timer -= delta
	velocity = velocity.move_toward(-to_player.normalized() * speed * 0.8, 400.0 * delta)
	if _timer <= 0.0:
		_state = ""
		_timer = randf_range(0.2, 0.6)
	return true


# 슬라임: 멈춰 있다가 플레이어 쪽으로 휙 뛰어듦
func _ai_hopper(delta: float, to_player: Vector2) -> void:
	if _retreat(delta, to_player):
		return
	velocity = velocity.move_toward(Vector2.ZERO, 260.0 * delta)
	_timer -= delta
	if _timer <= 0.0:
		_face_to(to_player.x)
		var dir := to_player.normalized().rotated(randf_range(-0.3, 0.3))
		velocity = dir * speed * randf_range(2.4, 3.0)
		_hop = 0.35
		_timer = randf_range(0.6, 1.1) * cooldown


func _ai_flyer(delta: float, to_player: Vector2) -> void:
	if _retreat(delta, to_player):
		_face_to(velocity.x)
		return
	var desired := (to_player + Vector2(0, -3)).normalized() * speed + to_player.orthogonal().normalized() * sin(_anim * 5.0) * 22.0
	velocity = velocity.move_toward(desired, 300.0 * delta)
	_face_to(velocity.x)


func _ai_walker(delta: float, to_player: Vector2) -> void:
	if _retreat(delta, to_player):
		return
	_face_to(to_player.x)
	var desired := to_player.normalized() * speed if to_player.length() > 4.0 else Vector2.ZERO
	velocity = velocity.move_toward(desired, 400.0 * delta)


# 거리를 두고 빙빙 돌다가 쏨
func _ai_shooter(delta: float, to_player: Vector2) -> void:
	var dist := to_player.length()
	_face_to(to_player.x)
	var dir := to_player.normalized()
	var want := dir.orthogonal() * (0.6 if fmod(_anim, 6.0) < 3.0 else -0.6)        # 옆으로 맴돌기
	if dist < 75.0:
		want = -dir
	elif dist > 150.0:
		want = dir
	if _state == "aim":
		want = Vector2.ZERO
	velocity = velocity.move_toward(want * speed, 300.0 * delta)
	_timer -= delta
	if _state == "aim":
		if _timer <= 0.0:
			_shoot_at(to_player, 110.0 * projectile_speed)
			if elite:                                  # 정예: 두 발 더 (부채꼴)
				_shoot_at(to_player.rotated(0.25), 110.0 * projectile_speed)
				_shoot_at(to_player.rotated(-0.25), 110.0 * projectile_speed)
			_state = ""
			_timer = randf_range(1.6, 2.6) * cooldown
	elif _timer <= 0.0 and dist < 260.0:
		_state = "aim"
		_timer = 0.45 * sqrt(cooldown)


# 다가오다가 노려보고(!) 그 방향으로 돌진
func _ai_charger(delta: float, to_player: Vector2) -> void:
	match _state:
		"windup":
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				_state = "dash"
				_timer = 0.5
		"dash":
			velocity = _dash * speed * 4.2
			_timer -= delta
			if _timer <= 0.0 or get_slide_collision_count() > 0:
				_state = "rest"
				_timer = 0.7
		"rest":
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			_timer -= delta * (1.0 / cooldown)
			if _timer <= 0.0:
				_state = ""
		_:
			_face_to(to_player.x)
			velocity = velocity.move_toward(to_player.normalized() * speed * 0.7, 300.0 * delta)
			if to_player.length() < 130.0:
				_state = "windup"
				_dash = to_player.normalized()
				_timer = 0.5 * sqrt(cooldown)


# 보스: 쫓아가기 -> (뛰어올라 덮치기 / 구슬 난사 / 돌진 / 부하 부르기) 를 번갈아 사용. 체력이 절반 아래면 더 빨라짐
func _ai_boss(delta: float, to_player: Vector2) -> void:
	var quick := (0.6 if _enraged else 1.0) * cooldown
	_timer -= delta
	match _state:
		"intro":
			velocity = Vector2.ZERO
			if _timer <= 0.0:
				_state = "chase"
				_timer = 1.2
		"chase":
			_face_to(to_player.x)
			velocity = velocity.move_toward(to_player.normalized() * speed * (1.3 if _enraged else 1.0), 300.0 * delta)
			if _timer <= 0.0:
				_next_pattern(to_player)
		"leap":           # 플레이어가 있던 자리로 빠르게 덮침
			var left := _target - global_position
			velocity = left.normalized() * speed * 5.0
			_hop = 0.2
			if left.length() < 8.0 or _timer <= 0.0 or get_slide_collision_count() > 0:
				_slam()
				_state = "chase"
				_timer = 1.5 * quick
		"aim":
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _timer <= 0.0:
				_burst()
				_state = "chase"
				_timer = 1.7 * quick
		"summon":
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _timer <= 0.0:
				dungeon.summon_minions(global_position, 2 + int(_enraged))
				_state = "chase"
				_timer = 2.0 * quick
		"windup":
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _timer <= 0.0:
				_state = "dash"
				_timer = 0.75
		"dash":
			velocity = _dash * speed * 4.5
			if _timer <= 0.0 or get_slide_collision_count() > 0:
				if get_slide_collision_count() > 0:
					dungeon.fighter.shake(0.2)
					Sound.play("door", 1.3)
				_state = "chase"
				_timer = 1.3 * quick


func _next_pattern(to_player: Vector2) -> void:
	var options := ["leap", "aim", "dash", "summon"]
	options.erase(_last_pattern)
	if dungeon.monster_count() >= 5:
		options.erase("summon")
	var pattern: String = options.pick_random()
	_last_pattern = pattern
	_face_to(to_player.x)
	match pattern:
		"leap":
			_target = dungeon.player.global_position
			_state = "leap"
			_timer = 0.8
		"aim":
			_state = "aim"
			_timer = 0.7 * (0.75 if _enraged else 1.0)
		"dash":
			_state = "windup"
			_dash = to_player.normalized()
			_timer = 0.65 * (0.75 if _enraged else 1.0)
		"summon":
			_state = "summon"
			_timer = 0.8


# 덮친 자리에서 사방으로 퍼지는 충격파
func _slam() -> void:
	dungeon.fighter.shake(0.25)
	Sound.play("door", 0.8)
	DungeonFx.puff(get_parent(), global_position, Color(0.8, 0.75, 0.65), 14.0, 16)
	var count := 12 + (4 if _enraged else 0)
	for i in count:
		var dir := Vector2.from_angle(TAU * i / count)
		_spawn_projectile(global_position + dir * _size.x * 0.4, dir * (120.0 if not _enraged else 150.0) * projectile_speed, damage, 4.0)


# 사방으로 구슬 난사 (세 번 연속, 조금씩 돌아가며)
func _burst() -> void:
	var count := 10 + (4 if _enraged else 0)
	var offset := randf() * TAU
	Sound.play("shoot", 0.8)
	for i in count:
		var dir := Vector2.from_angle(offset + TAU * i / count)
		_spawn_projectile(global_position + dir * 8.0, dir * 95.0 * projectile_speed, int(damage * 0.7), 3.5)


func _shoot_at(to_player: Vector2, projectile_speed: float) -> void:
	var dir := to_player.normalized()
	Sound.play("shoot", randf_range(0.9, 1.2))
	_spawn_projectile(global_position + dir * 6.0, dir * projectile_speed, damage, 3.0)


func _spawn_projectile(pos: Vector2, vel: Vector2, dmg: int, r: float) -> void:
	var p := Projectile.new()
	p.dungeon = dungeon
	p.velocity = vel
	p.damage = dmg
	p.radius = r
	p.color = color.lightened(0.35) if not boss else Color(1, 0.45, 0.3).lerp(color, 0.3)
	p.position = pos
	get_parent().add_child(p)


# ---------- 그림 ----------

func _draw() -> void:
	if _spawn > 0.0:          # 나타나는 중: 마법진
		var r := (1.0 - _spawn / (1.0 if boss else SPAWN_TIME)) * _size.x * 0.9
		draw_arc(Vector2(0, _size.y / 2.0 - 1.0), r, 0, TAU, 24, Color(0.8, 0.5, 1.0, 0.8), 1.0)
	var c := color
	if _flash > 0.0:
		c = c.lerp(Color.WHITE, 0.85)
	var warn := _state == "windup" or _state == "aim"
	if elite and _spawn <= 0.0:
		var glow := 0.5 + 0.5 * sin(_anim * 5.0)
		draw_circle(Vector2.ZERO, maxf(_size.x, _size.y) * 0.75, Color(1, 0.75, 0.25, 0.10 + 0.08 * glow))
		draw_arc(Vector2.ZERO, maxf(_size.x, _size.y) * 0.75, 0, TAU, 28, Color(1, 0.8, 0.3, 0.5 + 0.3 * glow), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing * _k, _k))
	match shape:
		"slime":
			_draw_slime(c, warn)
		"bat":
			_draw_bat(c, warn)
		"humanoid":
			_draw_humanoid(c, warn)
		"spider":
			_draw_spider(c, warn)
		"golem":
			_draw_golem(c, warn)
	if boss:
		_draw_crown()
	draw_set_transform(Vector2.ZERO)
	# 공격 예고
	if warn:
		WorldText.draw(self, Vector2(0, -_size.y / 2.0 - 7.0), "!", Color(1, 0.35, 0.3), 30)
	# 체력 막대 (맞은 적이 있는 일반 몬스터만)
	if not boss and (hp < max_hp or elite) and _spawn <= 0.0:
		var w := 14.0
		var top := -_size.y / 2.0 - 4.0
		draw_rect(Rect2(-w / 2.0, top, w, 2.0), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-w / 2.0, top, w * float(hp) / max_hp, 2.0), Color(1, 0.75, 0.25) if elite else Color(1, 0.3, 0.3))


func _eye_color(warn: bool) -> Color:
	return Color(1, 0.2, 0.15) if warn or _enraged or _state == "dash" else Color(0.08, 0.06, 0.06)


func _draw_slime(c: Color, warn: bool) -> void:
	var squash := 1.15 if _hop > 0.0 else 1.0 + sin(_anim * 6.0) * 0.06
	var h := 9.0 * squash
	var w := 6.5 / sqrt(squash)
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector2(-cos(a) * w, 4.5 - sin(a) * h))
	draw_colored_polygon(pts, Color(c, 0.92))
	draw_rect(Rect2(-w, 3.5, w * 2.0, 1.0), c.darkened(0.25))
	draw_circle(Vector2(-2.5, 4.5 - h * 0.65), 1.3, Color(1, 1, 1, 0.55))
	var eye := _eye_color(warn)
	draw_rect(Rect2(0.5, 4.5 - h * 0.5, 1.2, 2.0), eye)
	draw_rect(Rect2(3.0, 4.5 - h * 0.5, 1.2, 2.0), eye)
	if ai == "shooter":           # 버섯 갓
		draw_colored_polygon(PackedVector2Array([Vector2(-6, 4.5 - h * 0.8), Vector2(0, 4.5 - h - 2.5), Vector2(6, 4.5 - h * 0.8)]), c.lightened(0.25))


func _draw_bat(c: Color, warn: bool) -> void:
	var f := sin(_anim * 18.0)
	var wing := c.darkened(0.2)
	draw_colored_polygon(PackedVector2Array([Vector2(-1.5, -1), Vector2(-7, -3.5 + f * 3.5), Vector2(-5.5, 1.5), Vector2(-2, 1.5)]), wing)
	draw_colored_polygon(PackedVector2Array([Vector2(1.5, -1), Vector2(7, -3.5 + f * 3.5), Vector2(5.5, 1.5), Vector2(2, 1.5)]), wing)
	draw_circle(Vector2(0, 0), 3.0, c)
	draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -2), Vector2(-2, -4.5), Vector2(-0.8, -2.5)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(2.5, -2), Vector2(2, -4.5), Vector2(0.8, -2.5)]), c)
	var eye := Color(1, 0.9, 0.3) if not warn else Color(1, 0.25, 0.2)
	draw_rect(Rect2(0.3, -1, 1, 1), eye)
	draw_rect(Rect2(1.8, -1, 1, 1), eye)


func _draw_humanoid(c: Color, warn: bool) -> void:
	var walk := sin(_anim * 10.0) * 1.5 if absf(velocity.x) > 5.0 else 0.0
	var dark := c.darkened(0.35)
	draw_rect(Rect2(-2.5 + walk * 0.4, 3, 2, 4), dark)          # 다리
	draw_rect(Rect2(0.5 - walk * 0.4, 3, 2, 4), dark)
	draw_rect(Rect2(-3, -2, 6, 5.5), c)                           # 몸
	draw_rect(Rect2(-3, 2, 6, 1), dark)
	draw_rect(Rect2(-3, -7.5, 6, 5.5), c.lightened(0.18))        # 머리
	var eye := _eye_color(warn)
	draw_rect(Rect2(0, -5.5, 1.2, 1.4), eye)
	draw_rect(Rect2(2, -5.5, 1.2, 1.4), eye)
	if ai == "shooter":           # 지팡이·활
		draw_line(Vector2(4, -6), Vector2(4, 4), Color(0.5, 0.35, 0.2), 1.0)
		draw_circle(Vector2(4, -6.5), 1.6, color.lightened(0.5) if not warn else Color(1, 0.4, 0.3))
	else:                         # 몽둥이·칼
		var swing := -0.6 if _state == "dash" else sin(_anim * 4.0) * 0.15
		var tip := Vector2(3.5, 0) + Vector2(6, -3).rotated(swing)
		draw_line(Vector2(3.5, 0), tip, Color(0.75, 0.75, 0.8), 1.2)


func _draw_spider(c: Color, warn: bool) -> void:
	var leg := c.darkened(0.3)
	for i in 4:
		var x := -4.0 + i * 2.6
		var lift := sin(_anim * 14.0 + i * 1.7) * 1.2 if absf(velocity.x) > 5.0 else 0.0
		draw_polyline(PackedVector2Array([Vector2(x, 0), Vector2(x - 2.5, -2.5 + lift), Vector2(x - 3.5, 4)]), leg, 0.8)
		draw_polyline(PackedVector2Array([Vector2(x, 0), Vector2(x + 2.5, -2.5 - lift), Vector2(x + 3.5, 4)]), leg, 0.8)
	var body := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		body.append(Vector2(-1.5 + cos(a) * 5.0, -0.5 + sin(a) * 3.5))
	draw_colored_polygon(body, c)
	draw_circle(Vector2(4.5, 0), 2.5, c.lightened(0.1))
	draw_rect(Rect2(-4, -2.5, 3, 1.2), c.lightened(0.3))              # 등 무늬
	var eye := Color(1, 0.2, 0.15) if warn or _state == "dash" or _enraged else Color(0.9, 0.15, 0.15, 0.7)
	draw_rect(Rect2(5, -1.2, 0.9, 0.9), eye)
	draw_rect(Rect2(6.2, -0.6, 0.9, 0.9), eye)


func _draw_golem(c: Color, warn: bool) -> void:
	var walk := sin(_anim * 8.0) * 1.0 if absf(velocity.x) > 5.0 else 0.0
	var dark := c.darkened(0.3)
	draw_rect(Rect2(-5.5, 3.5, 4, 4), dark)                         # 다리
	draw_rect(Rect2(1.5, 3.5, 4, 4), dark)
	draw_rect(Rect2(-6.5, -4.5, 13, 8.5), c)                         # 몸
	draw_rect(Rect2(-6.5, -4.5, 13, 1.5), c.lightened(0.15))
	draw_rect(Rect2(-8.5, -3.5 + walk, 3, 7), dark)                   # 팔
	draw_rect(Rect2(5.5, -3.5 - walk, 3, 7), dark)
	draw_rect(Rect2(-3, -8, 6, 4), c.lightened(0.08))               # 머리
	var glow: Color = Color(1, 0.3, 0.2) if warn or _state == "dash" or _enraged else (dungeon.accent if dungeon != null else Color(1, 0.6, 0.3))
	draw_rect(Rect2(0, -6.5, 1.5, 1.2), glow)
	draw_rect(Rect2(2, -6.5, 1.5, 1.2), glow)
	draw_line(Vector2(-3, -2), Vector2(0, 1), dark, 0.6)              # 금
	draw_line(Vector2(2, -1), Vector2(4, 2), dark, 0.6)


func _draw_crown() -> void:
	var top := -_size.y / _k / 2.0 - (0.5 if shape != "slime" else 0.0)
	if shape == "slime":
		top = 4.5 - 9.0 * (1.15 if _hop > 0.0 else 1.0) - 0.5
	var gold := Color(1, 0.82, 0.25)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, top), Vector2(-3, top - 2.5), Vector2(-1.5, top - 1.2), Vector2(0, top - 3),
		Vector2(1.5, top - 1.2), Vector2(3, top - 2.5), Vector2(3, top)]), gold)
	draw_rect(Rect2(-0.5, top - 1.2, 1, 1), Color(1, 0.3, 0.35))
