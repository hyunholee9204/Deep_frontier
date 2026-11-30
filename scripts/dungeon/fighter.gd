# 던전에서 플레이어의 전투: 체력, 공격(마우스 왼쪽), 구르기(Shift / 마우스 오른쪽), 물약(Q), 맞기
class_name Fighter
extends Node

signal hp_changed(hp: int, max_hp: int)
signal died

const ATTACK_COOLDOWN := 0.34
const DODGE_TIME := 0.2
const DODGE_SPEED := 185.0             # 구르기 거리 = 0.2초 x 185 = 약 37픽셀 (블록 2칸 조금 넘게)
const DODGE_COOLDOWN := 0.55
const INVULN_TIME := 0.8
const POTION_COOLDOWN := 0.8
## 방어력이 피해를 줄이는 정도: 피해 x (1 - 방어력 / (방어력 + 40))
const DEFENSE_HALF := 40.0

var player: CharacterBody2D
var dungeon: Node
var hp := 100
var max_hp := 100
var dead := false

var _attack_cd := 0.0
var _dodge_cd := 0.0
var _invuln := 0.0
var _potion_cd := 0.0
var _attack_held := false
var _steal := 0.0
var _regen := 0.0
var _shake := 0.0
var _camera: Camera2D


func setup(p: CharacterBody2D, d: Node) -> void:
	player = p
	dungeon = d
	_camera = p.get_node("Camera2D")
	player.dash_speed = DODGE_SPEED
	max_hp = DungeonData.player_max_hp()
	hp = max_hp


func body_rect() -> Rect2:
	return Rect2(player.global_position - Vector2(5, 7), Vector2(10, 14))


func hits_player(r: Rect2) -> bool:
	return not dead and r.intersects(body_rect())


func is_invulnerable() -> bool:
	return dead or _invuln > 0.0 or player.dash_time > 0.0


func dodge_ready() -> float:
	return 1.0 - clampf(_dodge_cd / DODGE_COOLDOWN, 0.0, 1.0)


func _can_fight() -> bool:
	return not dead and Game.can_act() and Game.hud != null and not Game.hud.is_busy() and not get_tree().paused


# 공격·구르기·물약 키는 설정에서 바꿀 수 있음 (Game.REBINDABLE)
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		_attack_held = true
		attack()
	elif event.is_action_released("attack"):
		_attack_held = false
	if event.is_action_pressed("dodge"):
		dodge()
	if event.is_action_pressed("potion"):
		drink()


# ---------- 무기 ----------

## 공격에 쓰는 검: 손에 든 검, 없으면 가방에서 가장 좋은 검 ("" = 맨손)
func weapon_ref() -> String:
	var held := Game.held_item()
	if not Game.held_sword().is_empty():
		return held
	return Game.best_sword_ref()


func weapon_damage() -> int:
	var e := Game.get_equipment(weapon_ref())
	if e.is_empty():
		return Items.FIST_DAMAGE
	return int(round(Items.damage(e) + Enchant.weapon(weapon_ref(), "sharp")))      # 마법 부여: 날카로움


# ---------- 행동 ----------

func attack() -> void:
	if _attack_cd > 0.0 or not _can_fight() or player.dash_time > 0.0:
		return
	_attack_cd = ATTACK_COOLDOWN * (1.0 - Enchant.weapon(weapon_ref(), "haste") / 100.0)    # 신속
	# 마우스 쪽으로 (위·아래·대각선 모두)
	var aim: Vector2 = player.get_global_mouse_position() - player.global_position
	if aim.length() < 1.0:
		aim = Vector2(player.visual.scale.x, 0)
	aim = aim.normalized()
	player.face(aim.x)
	player.swing(0.22)
	Sound.play("swing", randf_range(0.9, 1.1))
	var center: Vector2 = player.global_position + aim * 14.0
	var ref := weapon_ref()
	var e := Game.get_equipment(ref)
	var slash_color := Items.tier_color(e["tier"]) if not e.is_empty() else Color(1, 1, 1)
	if Enchant.has_any(e):
		slash_color = Enchant.color_of(Enchant.active(e)).lightened(0.2)     # 마법 검은 그 색으로 베어짐
	DungeonFx.slash(dungeon, center, aim.angle(), slash_color)
	var hit_rect := Rect2(center - Vector2(15, 15), Vector2(30, 30))
	var base := weapon_damage()
	var hit_any := false
	for m in get_tree().get_nodes_in_group("monsters"):
		var monster := m as Monster
		if monster.can_be_hit() and hit_rect.intersects(monster.body_rect()):
			var crit := randf() < 0.1 + Enchant.weapon(ref, "crit") / 100.0
			var amount := maxi(1, int(round(base * randf_range(0.9, 1.1) * (1.6 if crit else 1.0))))
			monster.hurt(amount, aim, crit)
			hit_any = true
			var steal := Enchant.weapon(ref, "lifesteal")
			if steal > 0.0 and hp < max_hp:                   # 흡혈
				_steal += amount * steal / 100.0
				if _steal >= 1.0:
					heal(int(_steal))
					_steal -= int(_steal)
	if hit_any:
		shake(0.05)
		if ref != "":
			Game.wear_equipment(ref)


func dodge() -> void:
	if _dodge_cd > 0.0 or not _can_fight() or player.dash_time > 0.0:
		return
	var dir := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("jump", "move_down"))
	if dir == Vector2.ZERO:
		dir = Vector2(player.visual.scale.x, 0)
	dir = dir.normalized()
	player.face(dir.x)
	player.dash_vec = dir
	player.dash_time = DODGE_TIME
	player.stun_time = 0.0
	_dodge_cd = DODGE_COOLDOWN
	_invuln = maxf(_invuln, DODGE_TIME + 0.08)        # 구르기가 끝난 직후 아주 잠깐까지 무적
	Sound.play("dodge")


func potion_count() -> int:
	var total := 0
	for p in Items.POTIONS:
		total += Game.get_count(p)
	return total


func drink() -> void:
	if _potion_cd > 0.0 or not _can_fight():
		return
	if hp >= max_hp:
		Game.hud.show_toast("체력이 가득 차 있어요")
		return
	var pick := ""
	var missing := max_hp - hp
	if Game.get_count("큰 회복 물약") > 0 and (missing >= 70 or Game.get_count("회복 물약") == 0):
		pick = "큰 회복 물약"
	elif Game.get_count("회복 물약") > 0:
		pick = "회복 물약"
	if pick == "":
		Game.hud.show_toast("회복 물약이 없어요  (C 제작 · 물약: 약초 4개)", Color(1, 0.6, 0.5))
		Sound.play("deny")
		return
	Game.remove_item(pick, 1)
	var amount: int = Items.POTIONS[pick]
	heal(amount)
	_potion_cd = POTION_COOLDOWN
	Sound.play("potion")
	DungeonFx.float_text(dungeon, player.global_position + Vector2(0, -14), "+%d" % amount, Color(0.5, 1, 0.5), 24)
	DungeonFx.sparks(dungeon, player.global_position, Color(0.5, 1, 0.5), 8)


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)


## 바닥 함정(용암·독)에 데임: 밀려나지 않고, 방어력도 무시, 무적 시간도 없음
func hazard_hurt(amount: int) -> void:
	if dead:
		return
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	DungeonFx.float_text(dungeon, player.global_position + Vector2(0, -14), "-%d" % amount, Color(1, 0.6, 0.3), 20)
	player.visual.modulate = Color(1, 0.6, 0.5)
	create_tween().tween_property(player.visual, "modulate", Color.WHITE, 0.25)
	if hp <= 0:
		_die()


func take_hit(damage: int, from_x: float, attacker: Node = null) -> void:
	if is_invulnerable():
		return
	var thorns := Enchant.armor("thorns")
	if thorns > 0.0 and attacker is Monster and is_instance_valid(attacker):     # 가시
		(attacker as Monster).hurt(maxi(1, int(round(damage * thorns / 100.0))), Vector2(signf(attacker.global_position.x - player.global_position.x), 0), false)
	var defense := float(Game.total_defense())
	var amount := maxi(1, int(round(damage * (1.0 - defense / (defense + DEFENSE_HALF)))))
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	Game.wear_random_armor()
	Sound.play("hurt")
	DungeonFx.float_text(dungeon, player.global_position + Vector2(0, -14), "-%d" % amount, Color(1, 0.35, 0.3), 24)
	_invuln = INVULN_TIME
	var dir := signf(player.global_position.x - from_x)
	if dir == 0.0:
		dir = -player.visual.scale.x
	player.velocity = Vector2(dir * 150.0, 0.0 if player.free_move else -120.0)
	player.stun_time = 0.2
	player.dash_time = 0.0
	shake(0.18)
	if hp <= 0:
		_die()


func _die() -> void:
	dead = true
	_attack_held = false
	player.stun_time = 9999.0
	player.velocity.x = 0.0
	player.visual.modulate = Color(1, 1, 1, 1)
	var tween := create_tween()
	tween.tween_property(player.visual, "rotation", -PI / 2.0 * player.visual.scale.x, 0.35)
	tween.parallel().tween_property(player.visual, "modulate", Color(1, 0.5, 0.5, 0.8), 0.35)
	died.emit()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _process(delta: float) -> void:
	_attack_cd -= delta
	_dodge_cd -= delta
	_potion_cd -= delta
	_invuln -= delta
	var regen := Enchant.armor("regen")                  # 재생
	if regen > 0.0 and not dead and hp < max_hp:
		_regen += regen * delta
		if _regen >= 1.0:
			heal(int(_regen))
			_regen -= int(_regen)
	# 누르고 있으면 계속 공격
	if _attack_held:
		if Input.is_action_pressed("attack"):
			attack()
		else:
			_attack_held = false
	if dead:
		_camera.offset = Vector2.ZERO
		return
	# 구르기: 한 바퀴 굴러감 / 무적 시간: 깜빡임
	if player.dash_time > 0.0:
		var t: float = 1.0 - player.dash_time / DODGE_TIME
		player.visual.rotation = TAU * t * (signf(player.dash_vec.x) if player.dash_vec.x != 0.0 else player.visual.scale.x)
		player.visual.modulate.a = 0.6
	else:
		player.visual.rotation = 0.0
		player.visual.modulate.a = 0.35 if _invuln > 0.0 and int(_invuln * 16.0) % 2 == 0 else 1.0
	# 화면 흔들림
	if _shake > 0.0:
		_shake -= delta
		_camera.offset = Vector2(randf_range(-2.5, 2.5), randf_range(-2.0, 2.0))
	else:
		_camera.offset = Vector2.ZERO
