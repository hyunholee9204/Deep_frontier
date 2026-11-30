# 밤의 광산: 몬스터(거미·박쥐) 등장, 플레이어 체력·공격·쓰러짐, 체력 표시
# 등장 규칙 (밤 오후 8시 ~ 오전 5시)
#   - 몇 초마다 한 번, 플레이어 주변(화면 밖 가까운 곳) 땅속에서 자리를 찾음
#   - 넓은 빈 공간(동굴)에서만: 둘레 7x5칸 중 빈칸이 12칸 이상, 박쥐는 3x3칸이 비어 있어야, 거미는 발밑이 단단한 바닥이어야 함
#   - 한 번에 최대 MAX_ALIVE 마리. 날이 밝으면 모두 사라짐
# 공격: 몬스터 가까이에서 몬스터를 클릭하면 손에 든 것으로 때림 (검 > 곡괭이 > 맨손)
# 쓰러지면: 골드 10%를 잃고 다음 날 아침 집 침대에서 깨어남
class_name MineNight
extends Node

const MAX_ALIVE := 6
const ATTACK_COOLDOWN := 0.35
const INVULN := 0.8

var mine: Node                       # 광산 장면
var world: World
var player: CharacterBody2D
var hp := 100
var max_hp := 100
var dead := false
var _spawn_timer := 4.0
var _invuln := 0.0
var _attack_cd := 0.0
var _regen := 0.0
var _since_hit := 99.0
var _rng := RandomNumberGenerator.new()
var _ui: Control
var _bar: Control
var _label: Label


func setup(mine_scene: Node, w: World, p: CharacterBody2D) -> void:
	mine = mine_scene
	world = w
	player = p
	max_hp = DungeonData.player_max_hp()
	hp = max_hp
	_rng.randomize()
	_build_ui()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_invuln -= delta
	_attack_cd -= delta
	_since_hit += delta
	# 맞지 않은 지 4초가 지나면 천천히 회복
	if hp < max_hp and not dead:
		_regen += delta * (Enchant.armor("regen") / 1.5 if _since_hit <= 4.0 else 1.0 + Enchant.armor("regen") / 1.5)
		if _regen >= 1.5:
			_regen = 0.0
			hp = mini(max_hp, hp + 1)
	if _invuln > 0.0 and not dead:
		player.visual.modulate.a = 0.35 if int(_invuln * 16.0) % 2 == 0 else 1.0
	elif not dead:
		player.visual.modulate.a = 1.0
	_update_ui()

	var monsters := get_tree().get_nodes_in_group("monsters")
	if not Game.is_night():
		for m in monsters:
			(m as MineMonster).vanish()
		return
	# 너무 멀어진 몬스터는 정리
	for m in monsters:
		if (m as Node2D).global_position.distance_to(player.global_position) > 700.0:
			(m as MineMonster).vanish()
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = _rng.randf_range(6.0, 12.0)
		if monsters.size() < MAX_ALIVE and not dead:
			_try_spawn()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("potion") and not dead and Game.can_act() and Game.hud != null and not Game.hud.is_busy():
		_drink()


# ---------- 등장 ----------

func _try_spawn() -> void:
	var pc := world.local_to_map(world.to_local(player.global_position))
	for tries in 40:
		var dx := _rng.randi_range(-26, 26)
		var dy := _rng.randi_range(-16, 16)
		if absi(dx) < 11 and absi(dy) < 7:
			continue                                     # 화면 안 (바로 옆)에는 안 나옴
		var c := pc + Vector2i(dx, dy)
		if c.x < 2 or c.x > world.width - 3 or c.y > world.height - 3 or c.y < World.SURFACE + 4:
			continue                                     # 땅속에서만
		if _open_count(c) < 12:
			continue                                     # 넓은 동굴에서만
		var bat := _rng.randf() < 0.45
		if bat and _area_empty(c, 1, 1):
			_spawn("cave_bat", world.to_global(world.map_to_local(c)))
			return
		if not bat and _area_empty(Vector2i(c.x, c.y), 1, 0) and _area_empty(Vector2i(c.x, c.y - 1), 1, 0) \
				and world.get_block(c + Vector2i(0, 1)) >= 0 and world.get_block(c + Vector2i(-1, 1)) >= 0 and world.get_block(c + Vector2i(1, 1)) >= 0:
			_spawn("cave_spider", world.to_global(world.map_to_local(c)) + Vector2(0, 3))
			return


func _area_empty(c: Vector2i, rx: int, ry: int) -> bool:
	for y in range(c.y - ry, c.y + ry + 1):
		for x in range(c.x - rx, c.x + rx + 1):
			if world.get_block(Vector2i(x, y)) >= 0:
				return false
	return true


func _open_count(c: Vector2i) -> int:
	var n := 0
	for y in range(c.y - 2, c.y + 3):
		for x in range(c.x - 3, c.x + 4):
			if world.get_block(Vector2i(x, y)) < 0:
				n += 1
	return n


## 광산 번호가 클수록 강함
func _spawn(id: String, pos: Vector2) -> void:
	var stats: Dictionary = DungeonData.MONSTERS[id].duplicate()
	var tier := Game.current_mine
	stats["id"] = id
	stats["max_hp"] = int(stats["hp"] * (1.0 + tier * 0.35))
	stats["damage"] = int(round(stats["damage"] * (0.8 + tier * 0.25)))
	stats["speed"] = float(stats["speed"]) * (0.85 if id == "cave_spider" else 1.0)
	stats["name"] = "광산 " + str(stats["name"])
	var m := MineMonster.new()
	m.setup(stats, null)
	m.night = self
	m.position = pos
	mine.add_child(m)
	DungeonFx.puff(mine, pos, Color(0.35, 0.3, 0.4), 6.0, 6)


func on_monster_died(m: Monster) -> void:
	var coins := int(round((2 + Game.current_mine + _rng.randi_range(0, 3)) * (1.0 + Enchant.held("luck") / 100.0)))
	Game.add_coins(coins)
	DungeonFx.float_text(mine, m.global_position + Vector2(0, -10), "+%d G" % coins, Color(1, 0.85, 0.3), 20)


# ---------- 싸움 ----------

func body_rect() -> Rect2:
	return Rect2(player.global_position - Vector2(5, 7), Vector2(10, 14))


func hits_player(r: Rect2) -> bool:
	return not dead and r.intersects(body_rect())


## 마우스 근처에 있는, 손이 닿는 몬스터 (없으면 null)
func monster_at(mouse: Vector2) -> Monster:
	var best: Monster = null
	var best_d := 14.0
	for node in get_tree().get_nodes_in_group("monsters"):
		var m := node as Monster
		if not m.can_be_hit() or m.global_position.distance_to(player.global_position) > 34.0:
			continue
		var d := m.body_rect().grow(4.0).get_center().distance_to(mouse)
		if m.body_rect().grow(6.0).has_point(mouse):
			d = 0.0
		if d < best_d:
			best = m
			best_d = d
	return best


func attack(m: Monster) -> bool:
	if _attack_cd > 0.0 or dead:
		return false
	_attack_cd = ATTACK_COOLDOWN * (1.0 - Enchant.held("haste") / 100.0)
	var dir := signf(m.global_position.x - player.global_position.x)
	player.face(dir)
	player.swing(0.22)
	Sound.play("swing", randf_range(0.9, 1.1))
	var sword := Game.held_sword()
	var pickaxe := Game.held_pickaxe()
	var base := float(Items.FIST_DAMAGE)
	if not sword.is_empty():
		base = Items.damage(sword) + Enchant.held("sharp")
	elif not pickaxe.is_empty():
		base = 2 + Items.power(pickaxe) * 2
	var crit := randf() < 0.1 + Enchant.held("crit") / 100.0
	var amount := maxi(1, int(round(base * randf_range(0.9, 1.1) * (1.6 if crit else 1.0))))
	m.hurt(amount, Vector2(dir, -0.3).normalized(), crit)
	var steal := Enchant.held("lifesteal")
	if steal > 0.0:
		hp = mini(max_hp, hp + maxi(1, int(round(amount * steal / 100.0))))
	if not sword.is_empty() or not pickaxe.is_empty():
		Game.wear_equipment(Game.held_item())
	return true


func take_hit(damage: int, from_x: float, attacker: Node = null) -> void:
	if dead or _invuln > 0.0:
		return
	var thorns := Enchant.armor("thorns")
	if thorns > 0.0 and attacker is Monster and is_instance_valid(attacker):     # 가시
		(attacker as Monster).hurt(maxi(1, int(round(damage * thorns / 100.0))), Vector2(signf(attacker.global_position.x - player.global_position.x), 0), false)
	var defense := float(Game.total_defense())
	var amount := maxi(1, int(round(damage * (1.0 - defense / (defense + 40.0)))))
	hp = maxi(0, hp - amount)
	_invuln = INVULN
	_since_hit = 0.0
	Game.wear_random_armor()
	Sound.play("hurt")
	DungeonFx.float_text(mine, player.global_position + Vector2(0, -14), "-%d" % amount, Color(1, 0.35, 0.3), 22)
	var dir := signf(player.global_position.x - from_x)
	if dir == 0.0:
		dir = 1.0
	player.velocity = Vector2(dir * 140.0, -120.0)
	player.stun_time = 0.2
	if hp <= 0:
		_die()


func _drink() -> void:
	if hp >= max_hp:
		return
	var pick := "큰 회복 물약" if Game.get_count("큰 회복 물약") > 0 and (max_hp - hp >= 70 or Game.get_count("회복 물약") == 0) else "회복 물약"
	if Game.get_count(pick) <= 0:
		Game.hud.show_toast("회복 물약이 없어요", Color(1, 0.6, 0.5))
		return
	Game.remove_item(pick, 1)
	var amount: int = Items.POTIONS[pick]
	hp = mini(max_hp, hp + amount)
	Sound.play("potion")
	DungeonFx.float_text(mine, player.global_position + Vector2(0, -14), "+%d" % amount, Color(0.5, 1, 0.5), 22)


# 쓰러짐: 골드 10%를 잃고 다음 날 아침 집에서 깨어남
func _die() -> void:
	dead = true
	player.stun_time = 9999.0
	player.velocity = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(player.visual, "rotation", -PI / 2.0 * player.visual.scale.x, 0.35)
	var lost := Game.coins / 10
	Game.add_coins(-lost)
	await get_tree().create_timer(1.2).timeout
	await Game.hud.show_dialogue("", PackedStringArray([
		"몬스터에게 당해 정신을 잃었다...",
		"눈을 떠 보니 집 침대 위였다. (잃은 골드: %d G)" % lost]))
	Game.advance_to(Game.WAKE_TIME)
	Game.go_to(Game.HOUSE_SCENE, "bed")


# ---------- 체력 표시 (상태창 아래) ----------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_ui = PanelContainer.new()
	_ui.position = Vector2(12, 130)
	_ui.custom_minimum_size = Vector2(300, 0)
	_ui.size = Vector2(300, 0)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	_ui.add_child(box)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color(1, 0.9, 0.85))
	box.add_child(_label)
	_bar = _HpBar.new()
	_bar.custom_minimum_size = Vector2(250, 10)
	box.add_child(_bar)


func _update_ui() -> void:
	# 밤이거나 체력이 깎였을 때만 보임
	_ui.visible = Game.is_night() or hp < max_hp
	if not _ui.visible:
		return
	var potions := Game.get_count("회복 물약") + Game.get_count("큰 회복 물약")
	_label.text = "체력  %d / %d      [%s] 물약 %d개%s" % [hp, max_hp, Game.binding_text("potion"), potions,
		"
밤이에요! 동굴에서 몬스터가 나와요" if Game.is_night() else ""]
	_bar.set("value", float(hp) / max_hp)
	_bar.queue_redraw()


class _HpBar extends Control:
	var value := 1.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.08, 0.05, 0.05, 0.9))
		draw_rect(Rect2(Vector2(1, 1), Vector2(maxf(0.0, (size.x - 2) * value), size.y - 2)), Color(0.9, 0.25, 0.25))
		draw_rect(r, Color(0.45, 0.35, 0.25), false, 1.0)
