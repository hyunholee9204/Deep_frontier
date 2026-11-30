# 광산 마을 (위에서 내려다보는 오픈월드): WASD로 사방을 돌아다님
# 지형·건물·주민·입구·나무·동물·분위기 효과를 모두 코드로 배치함 (TownTerrain 의 지도 기준, 1칸 = 16픽셀)
#   북서쪽 절벽: 광산 입구 / 북동쪽 절벽: 던전 동굴 / 가운데: 분수 광장과 가게 / 아랫거리: 집들
#   서쪽: 숲속 연못 / 동쪽: 목장과 밭, 길 끝에 건축 부지 표지판 / 남쪽: 모래사장, 부두, 등대, 바다
extends Node2D

const TILE := 16
const W := TownTerrain.W
const H := TownTerrain.H

var grid: PackedByteArray
var player: TownPlayer
var objects: Node2D
var _occupied := {}                   # 칸 -> true (나무·소품이 겹치지 않게)
var _flower_spots: Array[Vector2] = []
var _forest_spots: Array[Vector2] = []
var _building_rects: Array[Rect2] = []
var _tree_points: Array[Vector2] = []
var _spawns := {}
var _rng := RandomNumberGenerator.new()
var _static_lights: Array = []        # 가로등·창문·등대·입구 불빛 (밤에 NightOverlay 가 씀)
var _air: TownAmbience.Air


func _ready() -> void:
	Sound.play_music("village")
	_rng.seed = 77
	grid = TownTerrain.build()
	_build_ground()
	objects = Node2D.new()
	objects.name = "Objects"
	objects.y_sort_enabled = true
	add_child(objects)
	_build_buildings()
	_build_portals()
	_build_npcs()
	_build_props()
	_build_trees()
	_build_animals()
	_build_air()
	_build_borders()
	_collect_lights()
	add_child(NightOverlay.create("outdoor"))
	_spawn_player()


static func tp(x: float, y: float) -> Vector2:
	return Vector2(x * TILE, y * TILE)


func _tile(x: int, y: int) -> int:
	return TownTerrain.at(grid, x, y)


# ---------- 땅 ----------

func _build_ground() -> void:
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = TownTerrain.make_tileset()
	add_child(ground)
	for y in H:
		for x in W:
			var v := posmod(x * 7919 + y * 104729 + (x * y) % 13, TownTerrain.VARIANTS)
			ground.set_cell(Vector2i(x, y), 0, Vector2i(v, grid[y * W + x]))
	var edges := TownTerrain.Edges.new()
	edges.name = "Edges"
	edges.grid = grid
	add_child(edges)
	var water := TownAmbience.Water.new()
	water.name = "Water"
	water.grid = grid
	add_child(water)


# 맵 바깥으로 나가지 못하게 보이지 않는 벽
func _build_borders() -> void:
	var body := StaticBody2D.new()
	for r in [Rect2(-64, -64, W * TILE + 128, 64), Rect2(-64, H * TILE, W * TILE + 128, 64),
			Rect2(-64, 0, 64, H * TILE), Rect2(W * TILE, 0, 64, H * TILE)]:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.position + r.size / 2.0
		body.add_child(shape)
	add_child(body)


func _occupy(x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_occupied[Vector2i(x, y)] = true


# 나무·소품을 놓아도 되는 칸인지 (걸을 수 있는 땅, 길에서 r칸 떨어짐, 다른 것과 안 겹침)
func _free(x: int, y: int, r: int = 1, allow_path: bool = false) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var t := _tile(x + dx, y + dy)
			if _occupied.has(Vector2i(x + dx, y + dy)):
				return false
			if not TownTerrain.walkable(t) or t == TownTerrain.T.DOCK:
				return false
			if not allow_path and (t == TownTerrain.T.PATH or t == TownTerrain.T.PLAZA or t == TownTerrain.T.FARM or t == TownTerrain.T.SAND):
				return false
	return true


# ---------- 건물 ----------

func _building(kind: String, x: int, y: int, w: int, h: int, wall: Color, roof: Color, style: String, text: String) -> TownBuilding:
	var b := TownBuilding.make(tp(x + w / 2.0, y + h), kind, w, h, wall, roof, style, text)
	objects.add_child(b)
	_occupy(x - 1, y - 2, x + w, y + h)
	_building_rects.append(Rect2(x, y, w, h))
	return b


var _my_house: TownBuilding
var _shop: TownBuilding
var _smithy: TownBuilding
var _repair: TownBuilding
var _chief_house: TownBuilding


func _build_buildings() -> void:
	_shop = _building("shop", 42, 24, 9, 6, Color(0.93, 0.87, 0.72), Color(0.3, 0.55, 0.35), "plank", "잡화점")
	_smithy = _building("smithy", 69, 24, 9, 6, Color(0.62, 0.6, 0.58), Color(0.36, 0.34, 0.36), "stone", "대장간")
	_repair = _building("repair", 64, 46, 8, 6, Color(0.86, 0.72, 0.55), Color(0.78, 0.5, 0.25), "plank", "수리점")
	_chief_house = _building("chief", 46, 46, 8, 6, Color(0.76, 0.47, 0.37), Color(0.45, 0.3, 0.55), "brick", "촌장 집")
	_my_house = _building("house", 32, 46, 8, 6, Color(0.95, 0.92, 0.82), Color(0.25, 0.42, 0.72), "plank", "내 집")
	_building("barn", 101, 31, 9, 6, Color(0.72, 0.25, 0.22), Color(0.42, 0.4, 0.4), "plank", "")
	_building("coop", 89, 33, 4, 3, Color(0.85, 0.7, 0.5), Color(0.62, 0.3, 0.25), "plank", "")
	_building("hut", 69, 58, 5, 4, Color(0.6, 0.45, 0.3), Color(0.3, 0.45, 0.6), "log", "어부 오두막")
	_building("tower", 22, 28, 5, 4, Color(0.55, 0.53, 0.6), Color(0.42, 0.25, 0.62), "stone", "마법사의 탑")


# ---------- 입구 ----------

## 절벽 아래쪽 끝 (그 x 칸에서 절벽이 끝나는 바로 아래 줄)
func _cliff_foot(x: int) -> int:
	for y in range(3, H):
		if _tile(x, y) == TownTerrain.T.CLIFF and _tile(x, y + 1) != TownTerrain.T.CLIFF:
			return y + 1
	return 10


func _portal(pos: Vector2, style: int, label: String, prompt_text: String) -> TownPortal:
	var p := TownPortal.new()
	p.position = pos
	p.style = style
	p.label_text = label
	p.prompt = prompt_text
	objects.add_child(p)
	return p


func _build_portals() -> void:
	var mine_y := _cliff_foot(19)
	var mine := _portal(tp(19.5, mine_y), Portal.Style.MINE, "광산 입구", "광산 고르기")
	mine.opens_mine_select = true
	_spawns["mine_entrance"] = mine.position + Vector2(0, 26)
	_occupy(17, mine_y - 1, 21, mine_y)

	var cave_y := _cliff_foot(102)
	var cave := _portal(tp(102.5, cave_y), Portal.Style.CAVE, "던전 동굴", "던전 들어가기")
	cave.opens_dungeon_select = true
	_spawns["dungeon"] = cave.position + Vector2(0, 28)
	_occupy(100, cave_y - 1, 104, cave_y)

	var door := _portal(_my_house.door_position(), Portal.Style.HIDDEN, "", "집에 들어가기")
	door.target_scene = Game.HOUSE_SCENE
	door.target_spawn = "door"
	_spawns["house"] = _my_house.door_position() + Vector2(0, 16)

	var build := TownPortal.new()                # 큰길 끝 탁 트인 곳에 큰 길안내판 (숲에 가리지 않게)
	build.big = true
	build.position = tp(116.4, 34.9)
	build.style = Portal.Style.SIGN
	build.label_text = "건축 부지 →"
	build.prompt = "건축 부지로 가기"
	objects.add_child(build)
	_occupy(113, 28, 119, 42)                    # 길 끝 빈터: 나무를 심지 않음
	build.target_scene = Game.BUILD_SCENE
	build.target_spawn = "entrance"
	_spawns["build"] = tp(115, 36.5)

	# 남쪽 바다 위 다리 -> 햇살 마을
	var bx := TownTerrain.SUNNY_BRIDGE_X
	var to_sunny := _portal(tp(bx + 1.5, H - 0.8), Portal.Style.HIDDEN, "", "햇살 마을로 건너가기")
	to_sunny.target_scene = Game.SUNNY_SCENE
	to_sunny.target_spawn = "bridge"
	_spawns["sunny_bridge"] = tp(bx + 1.5, H - 4.5)
	var sunny_sign := _portal(tp(bx + 4.6, TownTerrain.sand_top(bx + 4) + 1.2), Portal.Style.SIGN, "햇살 마을 ↓", "표지판 읽기")
	sunny_sign.locked_message = PackedStringArray([
		"↓ 다리 건너 햇살 마을",
		"놀이공원과 시장이 있는 평화로운 마을이었지만, 지난달 폭풍과 지진으로 곳곳이 부서졌다고 합니다."])
	_occupy(bx - 1, TownTerrain.sand_top(bx) - 1, bx + 6, H - 1)

	var welcome := _portal(tp(53, 43.6), Portal.Style.SIGN, "광산 마을", "표지판 읽기")
	welcome.locked_message = PackedStringArray([
		"광산 마을에 오신 것을 환영합니다!",
		"↖ 북서쪽 절벽: 광산 입구      ↗ 북동쪽 절벽: 던전 동굴",
		"→ 동쪽: 목장과 밭, 길 끝에 건축 부지      ← 서쪽: 숲속 연못      ↓ 남쪽: 바닷가와 부두, 햇살 마을로 가는 다리"])
	_spawns["start"] = tp(60.5, 46)


# ---------- 주민 ----------

func _npc(name_text: String, pos: Vector2, lines_text: Array, look: Dictionary) -> TownNPC:
	var n := TownNPC.new()
	n.npc_name = name_text
	n.lines = PackedStringArray(lines_text)
	n.prompt = look.get("prompt", "%s와(과) 대화하기" % name_text)
	n.position = pos
	for key in look:
		if key != "prompt":
			n.set(key, look[key])
	objects.add_child(n)
	return n


func _build_npcs() -> void:
	_npc("상인", tp(49.5, 31.4), [
		"어서 오세요! 잡화점입니다.",
		"캐 온 광물이라면 뭐든 사 드려요. 나무랑 약초, 그리고 광산에서 쓸 사다리도 팔고 있답니다!",
		"사다리는 손에 들고 빈칸을 클릭하면 놓여요. W로 오르고 S로 내려가면 되고, 곡괭이로 치면 다시 가져올 수 있어요."],
		{"prompt": "상인과 거래하기", "opens_shop": true, "shirt_color": Color(0.75, 0.55, 0.2), "hair_color": Color(0.45, 0.25, 0.12),
		"headwear": 1, "accessory_color": Color(0.85, 0.3, 0.3)})
	_npc("대장장이", tp(75.5, 31.4), [
		"제작 칸 윗줄에 철광석 세 개, 그 아래 가운데에 석탄 하나를 놓으면 철 주괴가 나오지. 금도 마찬가지고.",
		"곡괭이와 검은 막대기 손잡이가 필요하고, 철·금 갑옷은 주괴를 두 개씩 이어 붙인 판금으로 만든다네. 모양은 제작법 책을 보게.",
		"돌 곡괭이가 있어야 철광석을 캘 수 있고, 금광석은 철 곡괭이는 돼야 캔다는 걸 잊지 말라고!",
		"닳은 장비는 아랫거리 수리점에 맡기면 새것처럼 고쳐 준다네."],
		{"shirt_color": Color(0.35, 0.3, 0.28), "hair_color": Color(0.15, 0.1, 0.08), "skin_color": Color(0.85, 0.65, 0.5),
		"hair_style": 2, "beard": true, "apron": true, "accessory_color": Color(0.4, 0.26, 0.16)})
	_npc("수리공", tp(70.5, 53.6), [
		"어서 오게! 닳은 장비는 나한테 맡기라고.",
		"닳은 만큼만 받으니 걱정 말게. 좋은 재료로 만든 장비일수록 수리비가 조금 더 들지."],
		{"prompt": "수리 맡기기", "opens_repair": true, "shirt_color": Color(0.55, 0.4, 0.25), "hair_color": Color(0.5, 0.3, 0.15),
		"headwear": 1, "accessory_color": Color(0.3, 0.42, 0.65)})
	_npc("촌장", tp(52, 54), [
		"오, 새로 온 광부로군! 광산 마을에 온 걸 환영하네.",
		"북서쪽 절벽에 있는 광산 입구에서 열 곳의 광산 중 하나를 골라 들어갈 수 있지. 캔 자리는 그대로 남는다네.",
		"너무 깊이 파 내려가서 못 올라오겠거든, 잡화점에서 사다리를 사서 놓고 타고 올라오게.",
		"캐 온 광물은 광장 위쪽 잡화점에 팔 수 있다네. C 키를 누르면 제작 칸에 재료를 모양대로 놓아서 곡괭이와 방어구를 만들 수 있지.",
		"광장 아래 거리에 수리점과 자네 집이 있다네. 집에는 창고와 침대가 있으니 마음껏 쓰게.",
		"동쪽 큰길 끝 표지판을 따라가면 넓은 건축 부지가 있고, 가는 길에 목장도 있지. 남쪽으로 내려가면 바다가 보인다네.",
		"그리고 북동쪽 절벽의 던전 동굴에는 몬스터가 득실거린다네. 검과 회복 물약을 챙겨서 들어가게."],
		{"shirt_color": Color(0.45, 0.3, 0.55), "hair_color": Color(0.85, 0.85, 0.85), "hair_style": 2, "beard": true,
		"wander_distance": 18.0, "walk_speed": 12.0})
	_npc("광산 관리인", tp(23, 12.6), [
		"이 마을에는 광산이 열 곳 있다네. 뒤의 갱도에서 들어갈 곳을 고르게.",
		"깊은 광산일수록 좋은 광물이 많지만, 그만한 곡괭이가 없으면 들여보낼 수 없지.",
		"광산은 한 번 캐면 그대로 남아. 다 캐 버린 광산은 나한테 돈을 내면 새로 개발해 주지. 물론... 아주 큰돈이 들 걸세."],
		{"opens_redevelop": true, "shirt_color": Color(0.4, 0.42, 0.3), "hair_color": Color(0.55, 0.55, 0.55), "headwear": 4, "beard": true})
	_npc("경비병", tp(99, 12.8), [
		"이 앞은 던전 동굴이다. 1-1부터 10-10까지, 깊이 들어갈수록 강한 몬스터가 나오지.",
		"방에 들어서면 문이 잠기고 몬스터들이 몰려온다. 전부 쓰러뜨려야 문이 열리지.",
		"마우스로 검을 휘두르고, 위험하면 굴러서 피하게. 구르는 동안은 공격을 받지 않는다네.",
		"체력이 떨어지면 회복 물약을 마시고. 쓰러지면 그 판에서 얻은 전리품은 잃게 되니 조심하도록.",
		"각 세계의 마지막 10번째 스테이지엔 보스가 기다리고 있다."],
		{"shirt_color": Color(0.55, 0.58, 0.62), "hair_color": Color(0.4, 0.42, 0.45), "headwear": 3})
	_npc("꼬마", tp(56, 42), [
		"광부님! 광산 깊이 내려가면 반짝반짝한 금이 있대요!",
		"연못에서는 가끔 물고기가 튀어 올라요. 오리들도 있어요!",
		"나도 크면 광부가 될 거예요!"],
		{"shirt_color": Color(0.85, 0.35, 0.35), "hair_color": Color(0.2, 0.15, 0.1), "wander_distance": 48.0, "walk_speed": 26.0})
	_npc("주민", tp(52, 66.5), [
		"바닷바람이 참 시원하죠?",
		"저기 등대 불빛이 밤바다를 지켜 준대요.",
		"예전엔 이 마을도 광부들로 북적였는데 말이에요."],
		{"shirt_color": Color(0.3, 0.55, 0.7), "hair_color": Color(0.6, 0.4, 0.2), "hair_style": 1, "wander_distance": 50.0, "walk_speed": 16.0})
	_npc("마법사", tp(22.8, 33.7), [
		"어서 오게, 젊은 광부여. 장비에 마법을 불어넣어 주겠네.",
		"장비마다 마법을 두 개까지 새길 수 있지만, 힘을 내는 건 그중 하나뿐이라네. 가방에서 장비를 오른쪽 클릭하면 바꿀 수 있지.",
		"좋은 재료로 만든 장비일수록 더 강한 마법이 깃들지만, 그만큼 값도 비싸다네."],
		{"prompt": "마법 부여 맡기기", "opens_enchant": true, "shirt_color": Color(0.35, 0.2, 0.55), "hair_color": Color(0.9, 0.9, 0.92),
		"hair_style": 1, "beard": true, "headwear": 2, "accessory_color": Color(0.3, 0.18, 0.5)})
	_npc("어부", tp(67.5, 76.6), [
		"오늘은 바다가 잔잔하구먼.",
		"저 배를 타고 먼바다에 나가면 큰 물고기도 잡히지. 언젠가 자네도 태워 주겠네.",
		"갈매기들이 많이 나는 날은 물고기도 많다네."],
		{"shirt_color": Color(0.25, 0.4, 0.55), "hair_color": Color(0.6, 0.6, 0.6), "headwear": 2, "beard": true,
		"accessory_color": Color(0.85, 0.75, 0.35)})
	_npc("농부", tp(84, 44.5), [
		"목장 구경 왔나? 양이랑 소, 돼지, 닭까지 다 있지.",
		"동물들한테 가까이 가서 E를 누르면 쓰다듬어 줄 수 있다네. 다들 좋아하지.",
		"아래쪽 밭에는 양배추랑 당근, 밀을 기르고 있어."],
		{"shirt_color": Color(0.35, 0.55, 0.3), "hair_color": Color(0.45, 0.3, 0.15), "headwear": 2,
		"accessory_color": Color(0.9, 0.8, 0.45), "wander_distance": 10.0, "walk_speed": 12.0})


# ---------- 소품 ----------

func _prop(kind: int, pos: Vector2, s: float = 1.0) -> TownProp:
	var p := TownProp.make(kind, pos, s)
	objects.add_child(p)
	var c := Vector2i(int(pos.x / TILE), int((pos.y - 1) / TILE))
	_occupy(c.x, c.y, c.x, c.y)
	return p


func _build_props() -> void:
	var center := TownTerrain.PLAZA_CENTER
	_prop(TownProp.Kind.FOUNTAIN, tp(center.x + 0.5, center.y + 1.2))
	_occupy(center.x - 2, center.y - 2, center.x + 2, center.y + 1)
	for p in [Vector2(54, 31.5), Vector2(67, 31.5), Vector2(54, 41.8), Vector2(67, 41.8)]:
		_prop(TownProp.Kind.BENCH, tp(p.x, p.y))
	for x in [14, 26, 38, 52, 68, 82, 96, 110]:
		_prop(TownProp.Kind.LAMP, tp(x + 0.5, 34.8))
	for y in [20, 28, 46, 58]:
		_prop(TownProp.Kind.LAMP, tp(62.6, y))
	_prop(TownProp.Kind.LAMP, tp(44, 55.6))
	_prop(TownProp.Kind.LAMP, tp(62.6, 55.6))
	_prop(TownProp.Kind.WELL, tp(43, 51.6))
	_prop(TownProp.Kind.MAILBOX, tp(39.5, 53))
	_prop(TownProp.Kind.BARREL, tp(41.6, 30.8))
	_prop(TownProp.Kind.CRATES, tp(53.4, 30.8))
	_prop(TownProp.Kind.CART, tp(38, 33.6))
	_prop(TownProp.Kind.BARREL, tp(68.4, 30.8))
	_prop(TownProp.Kind.LOGS, tp(80, 30.8))
	_prop(TownProp.Kind.HAY, tp(96, 46))
	_prop(TownProp.Kind.HAY, tp(108, 51))
	_prop(TownProp.Kind.CRATES, tp(111.5, 37))
	_prop(TownProp.Kind.BARREL, tp(75.4, 62.6))
	# 꽃 화분 · 덤불 (건물 옆)
	for b in _building_rects:
		if b.size.x >= 8:
			var bush := _prop(TownProp.Kind.BUSH, tp(b.position.x - 0.6, b.end.y + 0.1), 0.8)
			bush.tint = Color(1, 0.55, 0.65)
			_prop(TownProp.Kind.BUSH, tp(b.end.x + 0.6, b.end.y + 0.1), 0.8)
	# 목장 울타리 (서쪽에 문)
	var fx0 := 86
	var fx1 := 113
	var fy0 := 29
	var fy1 := 55
	var top := TownProp.make(TownProp.Kind.FENCE_H, tp(fx0, fy0), 1.0)
	top.length = fx1 - fx0
	objects.add_child(top)
	var bottom := TownProp.make(TownProp.Kind.FENCE_H, tp(fx0, fy1), 1.0)
	bottom.length = fx1 - fx0
	objects.add_child(bottom)
	var left_a := TownProp.make(TownProp.Kind.FENCE_V, tp(fx0, fy0), 1.0)
	left_a.length = 12
	objects.add_child(left_a)
	var left_b := TownProp.make(TownProp.Kind.FENCE_V, tp(fx0, 43), 1.0)
	left_b.length = fy1 - 43
	objects.add_child(left_b)
	var right := TownProp.make(TownProp.Kind.FENCE_V, tp(fx1, fy0), 1.0)
	right.length = fy1 - fy0
	objects.add_child(right)
	_occupy(fx0 - 1, fy0 - 1, fx1 + 1, fy1 + 1)
	# 밭 작물
	for i in 3:
		var row := TownProp.make(TownProp.Kind.CROPS, tp(76.6, 58.0 + i * 1.6), 1.0)
		row.length = 16
		row.seed_value = i
		objects.add_child(row)
	_occupy(75, 56, 87, 62)
	# 부두 말뚝 · 배 · 등대
	for y in range(66, 78, 3):
		_prop(TownProp.Kind.POST, tp(65.9, y))
		_prop(TownProp.Kind.POST, tp(69.1, y))
	_prop(TownProp.Kind.BOAT, tp(74, 78.4))
	for y in range(TownTerrain.sand_top(41) + 2, H, 3):              # 햇살 마을 다리 난간 기둥
		_prop(TownProp.Kind.POST, tp(TownTerrain.SUNNY_BRIDGE_X - 0.2, y))
		_prop(TownProp.Kind.POST, tp(TownTerrain.SUNNY_BRIDGE_X + 3.2, y))
	var lighthouse_x := 110
	_prop(TownProp.Kind.LIGHTHOUSE, tp(lighthouse_x + 0.5, TownTerrain.sand_top(lighthouse_x) + 2.6))
	_occupy(lighthouse_x - 2, TownTerrain.sand_top(lighthouse_x), lighthouse_x + 2, TownTerrain.sand_top(lighthouse_x) + 3)
	# 바닷가: 야자수, 바위
	for x in [8, 22, 36, 47, 80, 92, 101, 116]:
		var y := TownTerrain.sand_top(x) + 2
		if _tile(x, y) == TownTerrain.T.SAND:
			_prop(TownProp.Kind.PALM, tp(x + 0.5, y + 0.6))
	for x in [14, 30, 56, 88, 106]:
		var y := TownTerrain.sand_top(x) + 3
		if _tile(x, y) == TownTerrain.T.SAND:
			_prop(TownProp.Kind.ROCK, tp(x + 0.5, y + 0.6), 0.8)
	# 연못: 갈대 · 연잎
	var pc := TownTerrain.POND_CENTER
	var pr := TownTerrain.POND_RADIUS
	for i in 14:
		var a := _rng.randf() * TAU
		var p := Vector2(pc.x + cos(a) * (pr.x + 0.6), pc.y + sin(a) * (pr.y + 0.7) + 0.6)
		_prop(TownProp.Kind.REEDS, tp(p.x + 0.5, p.y))
	for i in 9:
		var p := Vector2(pc.x + _rng.randf_range(-0.7, 0.7) * pr.x, pc.y + _rng.randf_range(-0.6, 0.6) * pr.y)
		var lily := TownProp.make(TownProp.Kind.LILY, tp(p.x + 0.5, p.y + 0.5), 1.0)
		lily.seed_value = i
		objects.add_child(lily)
	_occupy(int(pc.x - pr.x - 2), int(pc.y - pr.y - 2), int(pc.x + pr.x + 2), int(pc.y + pr.y + 2))
	# 북쪽 절벽 앞 큰 바위
	for p in [Vector2(9, 12), Vector2(31, 12.5), Vector2(89, 12.5), Vector2(113, 12)]:
		_prop(TownProp.Kind.BIG_ROCK, tp(p.x, p.y))
	# 꽃밭 (나비가 모여듦)
	for y in H:
		for x in W:
			if _tile(x, y) == TownTerrain.T.MEADOW and (x * 13 + y * 7) % 5 == 0 and not _occupied.has(Vector2i(x, y)):
				var f := _prop(TownProp.Kind.FLOWERS, tp(x + 0.5, y + 0.8))
				if (x + y) % 3 == 0:
					_flower_spots.append(f.position)
	# 숲속 그루터기 · 통나무
	for p in [Vector2(8, 30), Vector2(26, 58), Vector2(12, 60), Vector2(28, 32)]:
		if _free(int(p.x), int(p.y), 0):
			_prop(TownProp.Kind.STUMP, tp(p.x + 0.5, p.y + 0.8))


# ---------- 나무 ----------

func _tree(x: int, y: int, kind: int, s: float) -> void:
	var p := TownProp.make(kind, tp(x + 0.5 + _rng.randf_range(-0.3, 0.3), y + 0.8), s)
	objects.add_child(p)
	_occupy(x, y, x, y)
	_tree_points.append(p.position)


func _build_trees() -> void:
	# 북쪽 숲 (빽빽하게) + 양옆 가장자리 숲
	for y in range(0, 10):
		for x in range(0, W, 2):
			var tx := x + _rng.randi_range(0, 1)
			if _tile(tx, y) == TownTerrain.T.FOREST and _free(tx, y, 0) and _rng.randf() < 0.8:
				_tree(tx, y, TownProp.Kind.PINE if _rng.randf() < 0.55 else TownProp.Kind.OAK, _rng.randf_range(0.9, 1.2))
	for y in range(10, 66, 2):
		for x in [0, 1, 2, W - 3, W - 2, W - 1]:
			if _tile(x, y) == TownTerrain.T.FOREST and _free(x, y, 0) and _rng.randf() < 0.75:
				_tree(x, y + _rng.randi_range(0, 1), TownProp.Kind.PINE if _rng.randf() < 0.4 else TownProp.Kind.OAK, _rng.randf_range(0.9, 1.15))
	# 서쪽 숲 (연못 둘레)
	for y in range(26, 64, 2):
		for x in range(3, 31, 2):
			var tx := x + _rng.randi_range(0, 1)
			var ty := y + _rng.randi_range(0, 1)
			if _tile(tx, ty) == TownTerrain.T.FOREST and _free(tx, ty, 1) and _rng.randf() < 0.6:
				_tree(tx, ty, TownProp.Kind.OAK if _rng.randf() < 0.65 else TownProp.Kind.PINE, _rng.randf_range(0.85, 1.15))
				_forest_spots.append(tp(tx, ty))
	# 마을 곳곳 (길에서 떨어진 풀밭)
	for i in 160:
		var x := _rng.randi_range(31, 117)
		var y := _rng.randi_range(13, 62)
		if (_tile(x, y) == TownTerrain.T.GRASS or _tile(x, y) == TownTerrain.T.MEADOW) and _free(x, y, 1):
			var near_house := y > 44 and y < 58 and x < 76
			_tree(x, y, TownProp.Kind.FRUIT if near_house and _rng.randf() < 0.5 else (TownProp.Kind.OAK if _rng.randf() < 0.75 else TownProp.Kind.PINE), _rng.randf_range(0.8, 1.1))
	for i in 50:
		var x := _rng.randi_range(31, 117)
		var y := _rng.randi_range(13, 62)
		if _tile(x, y) == TownTerrain.T.GRASS and _free(x, y, 1):
			var bush := TownProp.make(TownProp.Kind.BUSH, tp(x + 0.5, y + 0.8), _rng.randf_range(0.7, 1.0))
			if _rng.randf() < 0.3:
				bush.tint = [Color(1, 0.55, 0.65), Color(1, 0.9, 0.4), Color(0.95, 0.95, 1)][_rng.randi() % 3]
			objects.add_child(bush)
			_occupy(x, y, x, y)
	for p in _tree_points:
		if p.y < 10 * TILE:
			_forest_spots.append(p)
	# 절벽 위 소나무 · 바위 (절벽 앞면 줄은 비워 둠)
	for y in range(3, 9):
		for x in range(0, W, 3):
			var tx := x + _rng.randi_range(0, 2)
			if _tile(tx, y) == TownTerrain.T.CLIFF and _tile(tx, y + 2) == TownTerrain.T.CLIFF and not _occupied.has(Vector2i(tx, y)):
				var roll := _rng.randf()
				if roll < 0.45:
					_tree(tx, y, TownProp.Kind.PINE, _rng.randf_range(0.8, 1.05))
				elif roll < 0.6:
					var rock := TownProp.make(TownProp.Kind.ROCK, tp(tx + 0.5, y + 0.8), _rng.randf_range(0.7, 1.2))
					objects.add_child(rock)
					_occupy(tx, y, tx, y)


# ---------- 동물 ----------

func _animal(kind: String, area_tiles: Rect2, count: int) -> void:
	var area := Rect2(tp(area_tiles.position.x, area_tiles.position.y), area_tiles.size * TILE)
	for i in count:
		var pos := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		objects.add_child(TownAnimal.make(kind, pos, area))


func _build_animals() -> void:
	_animal("sheep", Rect2(89, 39, 22, 14), 4)
	_animal("cow", Rect2(90, 40, 20, 13), 2)
	_animal("pig", Rect2(95, 44, 12, 9), 2)
	_animal("chicken", Rect2(87.5, 37, 9, 4.5), 5)
	var pc := TownTerrain.POND_CENTER
	var pr := TownTerrain.POND_RADIUS
	_animal("duck", Rect2(pc.x - pr.x * 0.55 + 0.5, pc.y - pr.y * 0.5 + 0.5, pr.x * 1.1, pr.y), 3)
	_animal("cat", Rect2(33, 54.6, 34, 1.6), 1)
	_animal("cat", Rect2(55, 38.5, 10, 4), 1)
	_animal("dog", Rect2(40, 38, 40, 13), 1)


# ---------- 하늘·벌레 ----------

func _build_air() -> void:
	var air := TownAmbience.Air.new()
	air.flower_spots = _flower_spots
	air.pond_center = tp(TownTerrain.POND_CENTER.x + 0.5, TownTerrain.POND_CENTER.y + 0.5)
	air.sea_y = 70.0 * TILE
	air.forest_spots = _forest_spots
	air.map_size = Vector2(W * TILE, H * TILE)
	air.z_index = 20
	add_child(air)
	air.setup()
	_air = air


# ---------- 낮과 밤 ----------

func _collect_lights() -> void:
	for node in objects.get_children():
		if node is TownProp:
			match node.kind:
				TownProp.Kind.LAMP:
					_static_lights.append(Vector4(node.position.x, node.position.y - 28.0, 70.0, 1.0))
				TownProp.Kind.LIGHTHOUSE:
					_static_lights.append(Vector4(node.position.x, node.position.y - 80.0, 100.0, 1.0))
		elif node is TownBuilding and node.kind != "barn" and node.kind != "coop":
			_static_lights.append(Vector4(node.position.x, node.position.y - 16.0, node.w * 16.0 * 0.55, 0.65))
		elif node is TownPortal:
			if node.style == Portal.Style.MINE:
				_static_lights.append(Vector4(node.position.x - 14.0, node.position.y - 20.0, 44.0, 0.9))
			elif node.style == Portal.Style.CAVE:
				_static_lights.append(Vector4(node.position.x, node.position.y - 14.0, 56.0, 0.9))
			elif node.big:                          # 큰 길안내판: 양쪽 랜턴
				_static_lights.append(Vector4(node.position.x, node.position.y - 24.0, 62.0, 0.9))


## 불빛 목록 (NightOverlay 가 밤에 이 주변만 밝힘)
func light_sources() -> Array:
	var result: Array = _static_lights.duplicate()
	if player != null:
		result.append(Vector4(player.position.x, player.position.y - 10.0, 34.0, 0.45))
	if _air != null:
		result.append_array(_air.firefly_lights())
	return result


# ---------- 플레이어 ----------

func _spawn_player() -> void:
	player = TownPlayer.new()
	player.name = "Player"
	var spawn: Vector2 = _spawns.get(Game.spawn_id, _spawns["start"])
	player.position = spawn
	var saved: Variant = Game.take_load_position()          # 불러온 게임이면 저장했던 자리 (걸을 수 있는 곳일 때만)
	if saved is Vector2:
		var c := Vector2i(int(saved.x / TILE), int(saved.y / TILE))
		if c.x > 0 and c.y > 0 and c.x < W and c.y < H and TownTerrain.walkable(_tile(c.x, c.y)):
			player.position = saved
	objects.add_child(player)
	var camera := player.camera
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = W * TILE
	camera.limit_bottom = H * TILE
	await get_tree().process_frame
	camera.reset_smoothing()


# ---------- 미니맵 ----------

func minimap_data() -> Dictionary:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var t := grid[y * W + x]
			var c: Color = TownTerrain.COLORS[t]
			if t == TownTerrain.T.PATH or t == TownTerrain.T.PLAZA:
				c = c.lightened(0.15)
			img.set_pixel(x, y, c)
	for p in _tree_points:
		var c := Vector2i(int(p.x / TILE), int(p.y / TILE) - 1)
		if c.x >= 0 and c.y >= 0 and c.x < W and c.y < H:
			img.set_pixel(c.x, c.y, Color(0.18, 0.38, 0.2))
	for r in _building_rects:
		for y in range(int(r.position.y), int(r.end.y)):
			for x in range(int(r.position.x), int(r.end.x)):
				img.set_pixel(x, y, Color(0.55, 0.32, 0.25))
	return {"image": img, "origin": Vector2.ZERO, "cell": float(TILE), "zoom": 2.0}


func minimap_title() -> String:
	if player == null:
		return "광산 마을"
	var c := Vector2i(int(player.position.x / TILE), int(player.position.y / TILE))
	var area := ""
	if Vector2(c - TownTerrain.PLAZA_CENTER).length() < TownTerrain.PLAZA_R + 2:
		area = "분수 광장"
	elif c.y < 16:
		area = "북쪽 절벽"
	elif c.x < 31 and c.y >= 24 and c.y < 64:
		area = "숲속 연못"
	elif c.x >= 85 and c.y >= 28 and c.y <= 62:
		area = "목장"
	elif c.y >= TownTerrain.sand_top(clampi(c.x, 0, W - 1)) - 1:
		area = "바닷가"
	elif c.y >= 44:
		area = "아랫거리"
	return "광산 마을" + ("  ·  " + area if area != "" else "")
