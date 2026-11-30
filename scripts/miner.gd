# 손에 든 아이템 사용 (곡괭이질, 블록 놓기)
# - 마우스 왼쪽: 손에 든 아이템 사용. 곡괭이(또는 맨손)면 블록을 캐고, 블록이면 빈칸에 놓음
# - 마우스 오른쪽: 블록 쌓기. 손에 든 블록을 놓고, 아니면 단축키 칸의 첫 블록을 놓음
#   점프하며 누르고 있으면 발밑에 쌓여서 위로 올라갈 수 있음
# 모두 캐릭터가 있는 칸을 둘러싼 8칸(상하좌우 + 대각선)에서만 가능 -> 벽 너머로는 못 함
# 곡괭이 단계가 낮으면 단단한 광물은 못 캠 (맨손은 흙만). 블록을 부술 때마다 곡괭이 내구도 -1
# 사다리·횃불: 손에 들고 왼쪽 클릭하면 빈칸(내가 선 칸 포함)에 놓음 (누른 채 끌면 이어서). 곡괭이로 치면 회수
# 밤 몬스터: 가까이 있는 몬스터를 클릭하면 손에 든 것으로 때림 (캐기보다 먼저)
extends Node2D

const SWING_TIME := 0.32               # 한 번 휘두르는 데 걸리는 시간 (초)
const IMPACT_AT := 0.6                 # 휘두르기 중 몇 % 지점에서 블록에 닿는지
const PLACE_COOLDOWN := 0.15           # 블록을 연속으로 쌓는 간격 (초)

@export var world: World
@export var player: Node2D

var _cell := Vector2i.ZERO      # 마우스가 가리키는 칸
var _block := -1                # 그 칸의 블록 종류
var _in_range := false

var _swing_time := -1.0         # 휘두르기 경과 시간 (음수 = 휘두르는 중 아님)
var _swing_cell := Vector2i.ZERO

var _damage_cell := Vector2i(-999, -999)   # 금이 가 있는 블록
var _damage := 0.0
var _warned := {}       # 곡괭이가 빨리 닳는다고 이미 알려 준 블록 (같은 곡괭이 등급 동안)
var _warned_tier := ""

var _place_cooldown := 0.0
## 왼쪽 클릭으로 무언가를 놓은 뒤, 버튼을 뗄 때까지는 캐기·사다리 회수를 하지 않음
## (마지막 하나를 놓으면 손이 맨손이 되는데, 누른 채로 있으면 방금 놓은 것을 바로 다시 캐 버리는 문제 방지)
var _wait_release := false
var _warned_cell := Vector2i(-999, -999)   # "곡괭이가 약하다" 안내를 이미 띄운 칸


func _process(delta: float) -> void:
	_cell = world.local_to_map(world.to_local(get_global_mouse_position()))
	_block = world.get_block(_cell)
	var center := world.to_global(world.map_to_local(_cell))
	_in_range = _is_adjacent(_cell)

	if _wait_release and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_wait_release = false

	if _swing_time >= 0.0:
		# 휘두르는 중: 곡괭이가 닿는 순간 한 번 타격
		var before := _swing_time
		_swing_time += delta
		if before < SWING_TIME * IMPACT_AT and _swing_time >= SWING_TIME * IMPACT_AT:
			_hit(_swing_cell)
		if _swing_time >= SWING_TIME:
			_swing_time = -1.0
	elif _mouse_pressed(MOUSE_BUTTON_LEFT) and not _wait_release and _attack_monster():
		pass
	elif _holding_torch():
		if _mouse_pressed(MOUSE_BUTTON_LEFT) and _place_cooldown <= 0.0 and _can_place_torch(_cell):
			_place_torch(_cell)
	elif _holding_ladder():
		if _mouse_pressed(MOUSE_BUTTON_LEFT) and _place_cooldown <= 0.0 and _can_place_ladder(_cell):
			_place_ladder(_cell)
	elif _uses_mining() and _mouse_pressed(MOUSE_BUTTON_LEFT) and not _wait_release:
		if _can_take_ladder():
			_swing_time = 0.0
			_swing_cell = _cell
			player.face(signf(center.x - player.global_position.x))
			player.swing(SWING_TIME * 0.7)
		elif _can_mine():
			# 새로 휘두르기 시작 (누르고 있으면 계속 반복)
			_swing_time = 0.0
			_swing_cell = _cell
			player.face(signf(center.x - player.global_position.x))
			player.swing(SWING_TIME)
		elif _block >= 0 and _in_range and _too_hard(_block) and _warned_cell != _cell:
			_warned_cell = _cell
			Sound.play("deny")
			_notify(Game.josa(world.get_block_name(_block), "을", "를") + " 캐려면 더 좋은 곡괭이가 필요하다")

	# 블록 쌓기 (오른쪽 버튼, 또는 블록을 들고 왼쪽 버튼)
	_place_cooldown -= delta
	var wants_place := _mouse_pressed(MOUSE_BUTTON_RIGHT) \
		or (_mouse_pressed(MOUSE_BUTTON_LEFT) and ItemIcon.is_block(Game.held_item()))
	if _place_cooldown <= 0.0 and wants_place:
		var target := _place_target()
		if _can_place(target):
			_place(target)
			_place_cooldown = PLACE_COOLDOWN
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_wait_release = true

	queue_redraw()


## 게임 화면을 클릭 중인지 (단축키 칸 같은 UI 위를 누를 때는 제외)
func _mouse_pressed(button: MouseButton) -> bool:
	return Game.can_act() and Input.is_mouse_button_pressed(button) \
		and get_viewport().gui_get_hovered_control() == null


## 왼쪽 클릭이 "캐기"인지 (블록이나 사다리를 들고 있으면 놓기)
func _uses_mining() -> bool:
	return not ItemIcon.is_block(Game.held_item()) and not _holding_ladder() and not _holding_torch()


func _holding_torch() -> bool:
	return Game.held_item() == Game.TORCH_ITEM and Game.get_count(Game.TORCH_ITEM) > 0


# 마우스 가까이에 손이 닿는 몬스터가 있으면 때림
func _attack_monster() -> bool:
	var scene := _mine_scene()
	if scene.get("night") == null:
		return false
	var m: Monster = scene.night.monster_at(get_global_mouse_position())
	if m == null:
		return false
	scene.night.attack(m)
	return true


## 횃불을 놓을 수 있는 칸: 빈칸, 사다리·횃불 없음, 내가 선 칸이나 그 주변 8칸
func _can_place_torch(cell: Vector2i) -> bool:
	if world.get_block(cell) >= 0 or _mine_scene().has_ladder(cell) or _mine_scene().has_torch(cell):
		return false
	if cell.x <= 0 or cell.x >= world.width - 1 or cell.y < 0 or cell.y >= world.height - 1:
		return false
	var d := cell - _player_cell()
	return absi(d.x) <= 1 and absi(d.y) <= 1


func _place_torch(cell: Vector2i) -> void:
	if not Game.remove_item(Game.TORCH_ITEM, 1):
		return
	_mine_scene().torches.place(cell)
	_place_cooldown = PLACE_COOLDOWN
	_wait_release = true
	Sound.play("place", 1.2)
	player.face(signf(world.to_global(world.map_to_local(cell)).x - player.global_position.x))
	player.place_motion()


func _holding_ladder() -> bool:
	return Game.held_item() == Game.LADDER_ITEM and Game.get_count(Game.LADDER_ITEM) > 0


func _mine_scene() -> Node:
	return get_tree().current_scene


## 사다리를 놓을 수 있는 칸: 빈칸, 사다리 없음, 내가 선 칸이나 그 주변 8칸
func _can_place_ladder(cell: Vector2i) -> bool:
	if world.get_block(cell) >= 0 or _mine_scene().has_ladder(cell):
		return false
	if cell.x <= 0 or cell.x >= world.width - 1 or cell.y < 0 or cell.y >= world.height - 1:
		return false
	var d := cell - _player_cell()
	return absi(d.x) <= 1 and absi(d.y) <= 1


func _place_ladder(cell: Vector2i) -> void:
	if not Game.remove_item(Game.LADDER_ITEM, 1):
		return
	_mine_scene().place_ladder(cell)
	_place_cooldown = PLACE_COOLDOWN
	_wait_release = true
	Sound.play("place", 0.85)
	player.face(signf(world.to_global(world.map_to_local(cell)).x - player.global_position.x))
	player.place_motion()


## 곡괭이(맨손)로 가리킨 칸이 회수할 수 있는 사다리인지
func _can_take_ladder() -> bool:
	if _block >= 0 or not (_mine_scene().has_ladder(_cell) or _mine_scene().has_torch(_cell)):
		return false
	var d := _cell - _player_cell()
	return absi(d.x) <= 1 and absi(d.y) <= 1


func _notify(text: String) -> void:
	if Game.hud:
		Game.hud.show_toast(text)


## 블록을 놓을 칸
## 마우스가 캐릭터 자신이나 그 아래(같은 세로줄)를 가리키면 항상 "발밑"에 놓음
## -> 점프하며 오른쪽 버튼을 누르고 있으면 카메라가 움직여도 정확히 발밑에 쌓임
func _place_target() -> Vector2i:
	var pc := _player_cell()
	if _cell.x == pc.x and _cell.y >= pc.y:
		return pc + Vector2i(0, 1)
	return _cell


## 지금 놓을 블록 이름 ("" = 놓을 블록 없음)
## 손에 블록을 들고 있으면 그 블록, 아니면 단축키 칸 앞쪽의 첫 블록
func _place_item() -> String:
	var held := Game.held_item()
	if ItemIcon.is_block(held) and Game.get_count(held) > 0:
		return held
	for item in Game.hotbar:
		if ItemIcon.is_block(item) and Game.get_count(item) > 0:
			return item
	return ""


func _can_place(cell: Vector2i) -> bool:
	if world.get_block(cell) >= 0 or not _is_adjacent(cell) or _place_item() == "":
		return false
	if _mine_scene().has_ladder(cell) or _mine_scene().has_torch(cell):     # 사다리·횃불이 있는 칸에는 블록을 놓지 않음
		return false
	if cell.x <= 0 or cell.x >= world.width - 1 or cell.y < 0 or cell.y >= world.height - 1:
		return false
	return not _overlaps_player(cell)


## 그 칸에 블록을 놓으면 캐릭터 몸과 겹치는지
func _overlaps_player(cell: Vector2i) -> bool:
	var cell_rect := Rect2(world.to_global(world.map_to_local(cell)) - Vector2(World.TILE, World.TILE) / 2.0,
		Vector2(World.TILE, World.TILE))
	var body := Rect2(player.global_position - Vector2(6, 7), Vector2(12, 14))
	return cell_rect.grow(-0.5).intersects(body)


func _place(cell: Vector2i) -> void:
	var item := _place_item()
	var id := world.get_block_id(item)
	if id < 0 or not Game.remove_item(item, 1):
		return
	world.place_block(cell, id)
	_spawn_debris(cell, world.get_color(id), 4)
	Sound.play("place")
	player.face(signf(world.to_global(world.map_to_local(cell)).x - player.global_position.x))
	player.place_motion()


## 캐릭터가 서 있는 칸 (몸 중심 기준)
func _player_cell() -> Vector2i:
	return world.local_to_map(world.to_local(player.global_position))


## 캐릭터 칸을 둘러싼 8칸 중 하나인지
func _is_adjacent(cell: Vector2i) -> bool:
	var d := cell - _player_cell()
	return d != Vector2i.ZERO and absi(d.x) <= 1 and absi(d.y) <= 1


## 지금 든 곡괭이(맨손)로는 못 캐는 블록인지
func _too_hard(id: int) -> bool:
	return world.get_required_tier(id) > Game.mining_tier()


func _can_mine() -> bool:
	return _block >= 0 and _in_range and world.get_hp(_block) > 0 and not _too_hard(_block)


func _hit(cell: Vector2i) -> void:
	var id := world.get_block(cell)
	if id < 0 and _mine_scene().has_torch(cell):       # 횃불 회수 (곡괭이는 닳지 않음)
		_mine_scene().torches.remove(cell)
		Game.add_item(Game.TORCH_ITEM, 1)
		_spawn_debris(cell, Color(1, 0.6, 0.2), 5)
		Sound.play("hit_dirt", 1.4)
		return
	if id < 0 and _mine_scene().has_ladder(cell):      # 사다리 회수 (곡괭이는 닳지 않음)
		_mine_scene().remove_ladder(cell)
		Game.add_item(Game.LADDER_ITEM, 1)
		_spawn_debris(cell, Color(0.62, 0.42, 0.22), 6)
		Sound.play("hit_dirt", 1.3)
		return
	# 휘두르는 사이 멀어졌거나 곡괭이를 바꿨으면 헛스윙
	if id < 0 or world.get_hp(id) <= 0 or not _is_adjacent(cell) or _too_hard(id):
		return
	if cell != _damage_cell:       # 다른 블록을 때리면 이전 블록의 금은 사라짐
		_damage_cell = cell
		_damage = 0
	_damage += Game.mining_power()

	if id == World.Block.CHEST:      # 보물상자: 캐지 않고 열림 (곡괭이도 닳지 않음)
		world.remove_block(cell)
		_damage_cell = Vector2i(-999, -999)
		_damage = 0
		get_tree().current_scene.open_treasure(cell)
		return

	if _damage >= world.get_hp(id):
		_spawn_debris(cell, world.get_color(id), 14)
		Sound.play("break", 0.8 if id == World.Block.DIRT else 1.0)
		Game.add_item(world.get_block_name(id), 1)
		world.remove_block(cell)
		_damage_cell = Vector2i(-999, -999)
		_damage = 0
		# 마법 부여: 풍요 (광석이 1개 더)
		if id in [World.Block.COAL, World.Block.COPPER, World.Block.IRON, World.Block.GOLD, World.Block.AMETHYST, World.Block.DIAMOND] \
				and randf() * 100.0 < Enchant.held("abundance"):
			Game.add_item(world.get_block_name(id), 1)
			_notify("풍요! %s 1개 더" % world.get_block_name(id))
		# 광석 속에서 가끔 고대 부품이 나옴 (햇살 마을 수리 재료)
		if id in [World.Block.COAL, World.Block.COPPER, World.Block.IRON, World.Block.GOLD, World.Block.AMETHYST, World.Block.DIAMOND] \
				and randf() < 0.04:
			Game.add_item("고대 부품", 1)
			_notify("고대 부품을 발견했다!")
		var wear := Game.pickaxe_wear(world.get_rank(id))
		var tier := str(Game.held_pickaxe().get("tier", ""))
		if tier != _warned_tier:
			_warned_tier = tier
			_warned.clear()
		if wear >= 2 and not _warned.has(id):         # 곡괭이 등급마다 처음 한 번만 알려 줌
			_warned[id] = true
			_notify("%s 곡괭이보다 단단해서 내구도가 %d씩 닳아요" % [Game.josa(world.get_block_name(id), "은", "는"), wear])
		Game.wear_held_pickaxe(wear)
	else:
		_spawn_debris(cell, world.get_color(id), 5)
		Sound.play(_hit_sound(id))


# 블록 종류에 따라 때리는 소리가 다름
func _hit_sound(id: int) -> String:
	match id:
		World.Block.DIRT:
			return "hit_dirt"
		World.Block.IRON, World.Block.GOLD, World.Block.COPPER, World.Block.AMETHYST, World.Block.DIAMOND:
			return "hit_ore"
		_:
			return "hit_stone"


# 블록 파편이 튀는 효과
func _spawn_debris(cell: Vector2i, color: Color, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.position = to_local(world.to_global(world.map_to_local(cell)))
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector2(0, 350)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color = color
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


func _draw() -> void:
	var size := Vector2(World.TILE, World.TILE)

	# 금이 간 블록: 체력이 줄어든 만큼 어둡게 + 체력 막대
	var damaged_id := world.get_block(_damage_cell)
	if damaged_id >= 0 and _damage > 0:
		var ratio := float(_damage) / world.get_hp(damaged_id)
		var top_left := to_local(world.to_global(world.map_to_local(_damage_cell))) - size / 2.0
		draw_rect(Rect2(top_left, size), Color(0, 0, 0, ratio * 0.6))
		draw_line(top_left + Vector2(4, 3), top_left + Vector2(9, 9), Color(0, 0, 0, 0.7), 1.0)
		if ratio > 0.5:
			draw_line(top_left + Vector2(9, 9), top_left + Vector2(12, 14), Color(0, 0, 0, 0.7), 1.0)
		draw_rect(Rect2(top_left + Vector2(0, -4), Vector2(size.x, 2)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top_left + Vector2(0, -4), Vector2(size.x * (1.0 - ratio), 2)), Color(1, 0.9, 0.3))

	# 블록을 들고 있으면, 놓을 수 있는 칸에 반투명 미리보기
	var target := _place_target()
	var show_preview := ItemIcon.is_block(Game.held_item()) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if show_preview and _can_place(target):
		var top_left := to_local(world.to_global(world.map_to_local(target))) - size / 2.0
		var color := world.get_color(world.get_block_id(_place_item()))
		draw_rect(Rect2(top_left, size), Color(color, 0.35))
		draw_rect(Rect2(top_left, size), Color(0.6, 1, 0.6, 0.8), false, 1.0)

	# 사다리를 들고 있으면 놓을 칸 미리보기
	if _holding_ladder() and _can_place_ladder(_cell):
		var top_left := to_local(world.to_global(world.map_to_local(_cell))) - size / 2.0
		draw_rect(Rect2(top_left, size), Color(0.62, 0.42, 0.22, 0.3))
		for x in [2.0, 12.0]:
			draw_rect(Rect2(top_left + Vector2(x, 0), Vector2(2, 16)), Color(0.75, 0.55, 0.3, 0.6))
		draw_rect(Rect2(top_left, size), Color(0.6, 1, 0.6, 0.8), false, 1.0)
	# 횃불을 들고 있으면 놓을 칸 미리보기
	if _holding_torch() and _can_place_torch(_cell):
		var top_left := to_local(world.to_global(world.map_to_local(_cell))) - size / 2.0
		draw_rect(Rect2(top_left + Vector2(7, 6), Vector2(2, 9)), Color(0.6, 0.4, 0.2, 0.6))
		draw_rect(Rect2(top_left + Vector2(6, 2), Vector2(4, 4)), Color(1, 0.6, 0.2, 0.6))
		draw_rect(Rect2(top_left, size), Color(0.6, 1, 0.6, 0.8), false, 1.0)
	# 곡괭이로 사다리·횃불을 가리키면 노란 테두리 (클릭하면 회수)
	if _uses_mining() and _block < 0 and _can_take_ladder():
		var top_left := to_local(world.to_global(world.map_to_local(_cell))) - size / 2.0
		draw_rect(Rect2(top_left, size), Color(1, 0.85, 0.4, 0.9), false, 1.0)

	# 마법 부여: 보물 감지 - 주변 보물상자 칸이 반짝임
	var sense := int(Enchant.held("treasure"))
	if sense > 0:
		var pc := _player_cell()
		var t := Time.get_ticks_msec() / 1000.0
		for y in range(pc.y - sense, pc.y + sense + 1):
			for x in range(pc.x - sense, pc.x + sense + 1):
				if world.get_block(Vector2i(x, y)) == World.Block.CHEST:
					var tl := to_local(world.to_global(world.map_to_local(Vector2i(x, y)))) - size / 2.0
					var glow := 0.4 + 0.4 * sin(t * 4.0 + x)
					draw_rect(Rect2(tl, size), Color(1, 0.8, 0.2, 0.25 * glow))
					draw_rect(Rect2(tl, size), Color(1, 0.85, 0.3, glow), false, 1.0)

	# 캐는 중이면, 가리키는 블록 테두리: 캘 수 있으면 흰색, 아니면 빨간색
	if _block >= 0 and _uses_mining():
		var top_left := to_local(world.to_global(world.map_to_local(_cell))) - size / 2.0
		var color := Color(1, 1, 1, 0.9) if _can_mine() else Color(1, 0.3, 0.3, 0.7)
		draw_rect(Rect2(top_left, size), color, false, 1.0)
