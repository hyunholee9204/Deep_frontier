# 플레이어: 이동, 점프, 곡괭이 휘두르기, 주변 NPC·입구와 상호작용
extends CharacterBody2D

@export var speed := 90.0           # 최대 이동 속도 (픽셀/초)
@export var acceleration := 900.0   # 가속도 (클수록 반응이 즉각적)
@export var jump_velocity := -210.0 # 점프 힘 (위쪽이 음수). 최고 높이 약 1.4칸 -> 한 칸 높이까지만 올라감

const PICKAXE_REST := deg_to_rad(25)       # 평소 곡괭이 각도
const PICKAXE_WINDUP := deg_to_rad(-100)   # 뒤로 치켜든 각도
const PICKAXE_STRIKE := deg_to_rad(100)    # 내리찍은 각도

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
## 비행 모드 (건축 부지): 중력 없이 상하좌우로 날고 블록을 통과함
var fly_mode := false
@export var fly_speed := 150.0

@onready var visual: Node2D = $Visual
@onready var look: CharacterLook = $Visual/Look
@onready var pickaxe_pivot: Node2D = $Visual/PickaxePivot
@onready var pickaxe_handle: Polygon2D = $Visual/PickaxePivot/Handle
@onready var pickaxe_head: Polygon2D = $Visual/PickaxePivot/Head
@onready var held_item: Node2D = $Visual/PickaxePivot/HeldItem
@onready var interact_area: Area2D = $InteractArea

var _swing_tween: Tween

## 던전: 구르기 (남은 시간 동안 dash_dir 방향으로 빠르게 이동)
var dash_time := 0.0
var dash_vec := Vector2.RIGHT
var dash_speed := 240.0
## 광산: 사다리가 있는지 알려주는 함수 (위치 -> bool). 비어 있으면 사다리 없음
var ladder_check: Callable
## 사다리를 타는 중
var climbing := false
@export var climb_speed := 70.0
var _climb_phase := 0.0
var _gear_on := false

## 던전: 중력 없이 WASD로 상하좌우 자유롭게 이동 (벽과는 부딪힘)
var free_move := false
@export var free_speed := 105.0
## 맞고 밀려나는 중 (남은 시간 동안 조작 불가)
var stun_time := 0.0
## 던전 함정: 이동 속도 배율 (거미줄·독 등) / 가속 배율 (빙판에서 미끄러움)
var terrain_slow := 1.0
var terrain_slip := 1.0


## 마법이 걸린 방어구를 입으면 몸 둘레에 기운
class _ArmorAura extends Node2D:
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var aura := Enchant.armor_aura()
		if not aura.is_empty():
			Enchant.draw_aura(self, Rect2(-8, -12, 16, 20), aura[0], aura[1], _time, 0.8)


func _ready() -> void:
	var armor_aura := _ArmorAura.new()
	armor_aura.show_behind_parent = true
	$Visual.add_child(armor_aura)
	pickaxe_pivot.rotation = PICKAXE_REST
	look.apply(Game.appearance)
	Game.hotbar_changed.connect(_update_held_item)
	Game.equipment_changed.connect(_update_held_item)
	Game.selected_slot_changed.connect(func(_i): _update_held_item())
	_update_held_item()


func _physics_process(delta: float) -> void:
	var can_act := Game.can_act()
	if fly_mode:
		var dir := Vector2.ZERO
		if can_act:
			dir.x = Input.get_axis("move_left", "move_right")
			dir.y = Input.get_axis("jump", "move_down")
		velocity = dir.normalized() * fly_speed if dir != Vector2.ZERO else Vector2.ZERO
		global_position += velocity * delta
		face(dir.x)
		_update_interaction(can_act)
		return

	if free_move:
		_free_move_process(delta, can_act)
		return

	if _climb_process(delta, can_act):
		return

	# 중력
	if not is_on_floor():
		velocity.y += gravity * delta

	# 구르기 / 밀려나기 중에는 조작을 받지 않음
	if dash_time > 0.0 or stun_time > 0.0:
		if dash_time > 0.0:
			dash_time -= delta
			velocity.x = dash_vec.x * dash_speed
		else:
			stun_time -= delta
			velocity.x = move_toward(velocity.x, 0.0, acceleration * 0.25 * delta)
		move_and_slide()
		return

	# 점프 (버튼을 일찍 떼면 낮게 뜀)
	if can_act and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	if Input.is_action_just_released("jump") and velocity.y < 0:
		velocity.y *= 0.5

	# 좌우 이동 (대화 중에는 멈춤)
	var direction := Input.get_axis("move_left", "move_right") if can_act else 0.0
	velocity.x = move_toward(velocity.x, direction * speed * (1.0 + Enchant.armor("swift") / 100.0), acceleration * delta)
	face(direction)

	move_and_slide()
	_update_interaction(can_act)


# 던전 이동: 위(W)·아래(S)·왼쪽(A)·오른쪽(D)으로 자유롭게. 구르기·밀려나기 중에는 조작을 받지 않음
func _free_move_process(delta: float, can_act: bool) -> void:
	if dash_time > 0.0:
		dash_time -= delta
		velocity = dash_vec * dash_speed
		if dash_time <= 0.0:
			velocity *= 0.25          # 구르기가 끝나면 바로 멈춤 (미끄러지지 않게)
	elif stun_time > 0.0:
		stun_time -= delta
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * 0.25 * delta)
	else:
		var dir := Vector2.ZERO
		if can_act:
			dir = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("jump", "move_down"))
		if dir.length() > 1.0:
			dir = dir.normalized()
		velocity = velocity.move_toward(dir * free_speed * terrain_slow * (1.0 + Enchant.armor("swift") / 100.0), acceleration * 1.2 * terrain_slip * delta)
		face(dir.x)
	move_and_slide()
	_update_interaction(can_act)


# ---------- 사다리 ----------

## 몸이 사다리에 닿아 있는지 (몸 가운데 또는 발밑)
func on_ladder() -> bool:
	if not ladder_check.is_valid():
		return false
	return ladder_check.call(global_position) or ladder_check.call(global_position + Vector2(0, LADDER_FOOT))


## 사다리 판정에 쓰는 발밑 지점 (몸 아래 끝 y+7 보다 1픽셀 아래)
const LADDER_FOOT := 8.0


# 사다리 맨 윗칸 꼭대기 근처면, 발을 그 칸 윗면 바로 위(땅 표면과 같은 높이)에 정확히 맞춤
# -> 몸이 양옆 땅 블록에 걸리지 않아서 옆으로 걸어 나갈 수 있음
func _snap_to_ladder_top() -> void:
	var foot := global_position.y + LADDER_FOOT
	var top := floorf(foot / World.TILE) * World.TILE
	if foot - top < 3.0 and not ladder_check.call(Vector2(global_position.x, top - 1.0)):
		global_position.y = top - 7.5


# 사다리 타기: 사다리에서 W(위)·S(아래)를 누르면 붙잡고 오르내림. 옆으로 걸어 나가면 내려옴
# 맨 위 가로대 위에서는 멈춰 서서 옆 땅으로 걸어 나갈 수 있음. 타는 중이면 true
func _climb_process(delta: float, can_act: bool) -> bool:
	if not ladder_check.is_valid():
		return false
	var vertical := Input.get_axis("jump", "move_down") if can_act else 0.0
	if not on_ladder():
		_stop_climbing()
		return false
	if not climbing:
		if vertical == 0.0 or (vertical > 0.0 and is_on_floor() and not ladder_check.call(global_position + Vector2(0, 9))):
			return false
		climbing = true
	var horizontal := Input.get_axis("move_left", "move_right") if can_act else 0.0
	velocity.x = move_toward(velocity.x, horizontal * speed * 0.6, acceleration * delta)
	velocity.y = vertical * climb_speed
	# 맨 위: 발이 사다리 위로 벗어나지 않게 멈춤 (사다리 꼭대기에 서 있음)
	# (몸 가운데에 아직 사다리가 있으면 꼭대기가 아님 -> 발밑에 사다리가 없는 채로 매달려도 올라갈 수 있음)
	var dy := velocity.y * delta
	if velocity.y < 0.0 and not ladder_check.call(global_position + Vector2(0, LADDER_FOOT + dy)) \
			and not ladder_check.call(global_position + Vector2(0, dy)):
		velocity.y = 0.0
		_snap_to_ladder_top()
	elif velocity.y == 0.0 and horizontal != 0.0:
		_snap_to_ladder_top()          # 꼭대기에서 옆으로 나갈 때도 한 번 더 맞춤
	move_and_slide()
	# 오르는 모습 (곡괭이를 휘두르는 중이면 평소 모습)
	if _swing_tween and _swing_tween.is_running():
		look.climb = -1.0
		pickaxe_pivot.visible = _gear_on
	else:
		if velocity.length() > 1.0:
			_climb_phase += delta * 9.0
		look.climb = _climb_phase
		pickaxe_pivot.visible = false
	_update_interaction(can_act)
	return true


func _stop_climbing() -> void:
	if climbing:
		climbing = false
		look.climb = -1.0
		pickaxe_pivot.visible = _gear_on


## 바라보는 방향 바꾸기 (-1: 왼쪽, 1: 오른쪽, 0: 그대로)
func face(direction: float) -> void:
	if direction != 0:
		visual.scale.x = signf(direction)


## 블록 놓기 동작: 손을 짧게 앞으로 내밀었다가 돌아옴
func place_motion() -> void:
	if _swing_tween and _swing_tween.is_running():
		return
	_swing_tween = create_tween()
	_swing_tween.tween_property(pickaxe_pivot, "rotation", deg_to_rad(80), 0.07)
	_swing_tween.tween_property(pickaxe_pivot, "rotation", PICKAXE_REST, 0.1)


## 곡괭이 휘두르기 애니메이션: 뒤로 치켜들었다가 → 내리찍고 → 원래 자세로
func swing(duration: float) -> void:
	if _swing_tween and _swing_tween.is_running():
		return
	_swing_tween = create_tween()
	_swing_tween.tween_property(pickaxe_pivot, "rotation", PICKAXE_WINDUP, duration * 0.35) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(pickaxe_pivot, "rotation", PICKAXE_STRIKE, duration * 0.25) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swing_tween.tween_property(pickaxe_pivot, "rotation", PICKAXE_REST, duration * 0.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## 광산 장비 착용 (곡괭이 + 안전모). 마을에서는 벗음
func set_mine_gear(on: bool) -> void:
	_gear_on = on
	pickaxe_pivot.visible = on
	look.helmet = on


## 단축키 칸에서 고른 아이템을 손에 듦 (곡괭이 / 블록·재료 / 맨손) + 장착한 방어구 표시
func _update_held_item() -> void:
	var ref := Game.held_item()
	var pickaxe := Game.held_pickaxe()
	var is_pickaxe := not pickaxe.is_empty()
	pickaxe_handle.visible = is_pickaxe
	pickaxe_head.visible = is_pickaxe
	if is_pickaxe:
		pickaxe_head.color = Items.tier_color(pickaxe["tier"])
	held_item.item = "" if is_pickaxe else ref
	held_item.aura_ref = ref
	look.apply_armor(Game.equipped_tiers())


# 가장 가까운 상호작용 대상을 찾아 안내 문구를 띄우고, E를 누르면 상호작용
func _update_interaction(can_act: bool) -> void:
	var nearest: Interactable = null
	var nearest_dist := INF
	for area in interact_area.get_overlapping_areas():
		if area is Interactable:
			var dist := global_position.distance_to(area.global_position)
			if dist < nearest_dist:
				nearest = area
				nearest_dist = dist

	if Game.hud == null:
		return
	var available: bool = nearest != null and can_act and not Game.hud.is_busy()
	Game.hud.set_prompt("[E] " + nearest.prompt if available else "")
	if available and Input.is_action_just_pressed("interact"):
		nearest.interact(self)
