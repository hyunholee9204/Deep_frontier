# 햇살 마을 (광산 마을 남쪽 바다 건너, 다리 하나로 이어진 옆 동네)
# 광산도 던전도 없는 평화로운 마을이었지만, 큰 폭풍과 지진으로 곳곳이 부서졌음
#   수리할 곳 11곳: 개울 다리 · 시장 거리 · 광장 분수 · 할머니 댁 · 유리 온실 · 언덕 풍차 · 야외 공연장 · 시계탑 · 바닷가 등대 · 회전목마 · 대관람차
#   마을 가운데를 개울이 가로질러서, 개울 다리를 먼저 고쳐야 동쪽(놀이공원 · 풍차 언덕 · 낚시 부두)으로 건너갈 수 있음
#   가까이 가면 필요한 재료가 머리 위에 뜨고, E를 누르면 수리 창이 열림 (재료: C 제작 -> 수리 재료)
#   모두 고치면 촌장이 감사 보상을 주고, 밤마다 놀이공원 위로 불꽃놀이
# 땅·건물·주민·나무를 놓는 공통 기능은 광산 마을(village.gd)의 것을 그대로 씀
extends "res://scripts/village.gd"

var _sites := {}                 # 곳 id -> RepairSite
var _merchant: TownNPC
var _mayor: TownNPC
var _fireworks: SunnyDecor.Fireworks


func _ready() -> void:
	Sound.play_music("village")
	_rng.seed = 2025
	grid = SunnyTerrain.build()
	_build_ground()
	var water := get_node_or_null("Water")
	if water != null:
		water.pond_c = SunnyTerrain.LAKE_CENTER
		water.pond_r = SunnyTerrain.LAKE_RADIUS
	objects = Node2D.new()
	objects.name = "Objects"
	objects.y_sort_enabled = true
	add_child(objects)
	_build_buildings()
	_build_portals()
	_build_sites()
	_build_npcs()
	_build_props()
	_build_trees()
	_build_animals()
	_build_air()
	_build_borders()
	_collect_lights()
	add_child(NightOverlay.create("outdoor"))
	_spawn_player()
	_update_fireworks()
	await get_tree().process_frame
	for site in _sites.values():
		site.player_node = player


# ---------- 건물 ----------

func _build_buildings() -> void:
	_building("chief", 45, 37, 8, 6, Color(0.95, 0.88, 0.72), Color(0.3, 0.55, 0.75), "plank", "마을회관")
	_building("shop", 55, 24, 8, 6, Color(0.98, 0.92, 0.8), Color(0.85, 0.45, 0.3), "brick", "빵집")
	_building("house", 7, 41, 7, 5, Color(0.92, 0.88, 0.8), Color(0.35, 0.55, 0.4), "plank", "")
	_building("house", 16, 41, 7, 5, Color(0.98, 0.9, 0.85), Color(0.6, 0.4, 0.6), "brick", "")
	_building("house", 9, 50, 7, 5, Color(0.9, 0.85, 0.75), Color(0.75, 0.5, 0.3), "plank", "")
	_building("house", 24, 50, 7, 5, Color(0.95, 0.95, 0.9), Color(0.35, 0.45, 0.7), "plank", "")


# ---------- 입구 ----------

func _build_portals() -> void:
	var back := _portal(tp(41.5, 1.6), Portal.Style.HIDDEN, "", "광산 마을로 돌아가기")
	back.target_scene = Game.VILLAGE_SCENE
	back.target_spawn = "sunny_bridge"
	_spawns["bridge"] = tp(41.5, 11)
	_spawns["start"] = tp(41.5, 11)
	var welcome := _portal(tp(45.5, 12.6), Portal.Style.SIGN, "햇살 마을", "표지판 읽기")
	welcome.locked_message = PackedStringArray([
		"햇살 마을에 오신 것을 환영합니다!",
		"↓ 남쪽: 분수 광장 · 마을회관      ← 서쪽: 시장 거리 · 주택가      → 동쪽: 햇살 놀이공원 · 풍차 언덕",
		"(지난달 폭풍과 지진으로 마을 곳곳을 복구하는 중입니다. 도움의 손길을 기다립니다!)"])


# ---------- 수리할 곳 ----------

func _build_sites() -> void:
	var spots := {
		"market": tp(33, 29.8), "fountain": tp(41.5, 33.6), "house": tp(31.5, 46.4), "windmill": tp(92, 54),
		"clock": tp(48.5, 27.6), "carousel": tp(83, 25), "ferris": tp(102.5, 26.2),
		"bridge": tp(68.5, 34.2), "greenhouse": tp(14.5, 60.6), "stage": tp(47.5, 52.5), "lighthouse": tp(56.5, 8.9),
	}
	var sizes := {"carousel": 1.35, "ferris": 1.25}          # 놀이기구는 조금 크게
	for id in spots:
		var site := RepairSite.make(id, spots[id])
		site.scale = Vector2.ONE * float(sizes.get(id, 1.0))
		objects.add_child(site)
		_sites[id] = site
	_occupy(37, 31, 46, 35)
	_occupy(45, 18, 52, 28)
	_occupy(28, 40, 35, 47)
	_occupy(89, 47, 95, 55)
	_occupy(74, 18, 88, 26)
	_occupy(96, 12, 110, 26)
	_occupy(10, 54, 19, 61)
	_occupy(43, 47, 52, 53)
	_occupy(54, 3, 59, 9)


## 수리 창에서 수리를 끝냈을 때 (RestorePanel 이 부름)
func on_repaired(id: String) -> void:
	get_tree().call_group("sunny_decor", "queue_redraw")
	if id == "bridge":
		_open_bridge()
	if id == "market" and _merchant != null:
		_merchant.opens_shop = true
		_merchant.lines = PackedStringArray(["다시 장사할 수 있게 됐어요! 정말 고마워요.", "필요한 게 있으면 언제든 들러 주세요!"])
		_merchant.prompt = "시장 구경하기"
	_static_lights.clear()
	_collect_lights()
	if SunnyData.all_repaired() and not Game.sunny_repaired("_complete"):
		Game.sunny_repairs["_complete"] = true
		await get_tree().create_timer(1.8).timeout
		await Game.hud.show_dialogue("촌장", PackedStringArray([
			"세상에... 마을이 전부 예전 모습을 되찾았구먼!",
			"광산 마을의 젊은 광부 덕분이네. 햇살 마을 모두를 대신해서 고맙다는 말을 전하네.",
			"얼마 안 되지만 마을 사람들이 모은 사례금일세. 그리고 오늘 밤부터는 놀이공원에서 불꽃놀이를 한다네!"]), _mayor_look())
		Game.add_coins(SunnyData.COMPLETE_REWARD)
		Game.hud.show_toast("햇살 마을 복구 완료!  +%s G" % MinePanel._comma(SunnyData.COMPLETE_REWARD), Color(1, 0.85, 0.35))
		Game.save_game()
		_update_fireworks()


## 개울 다리 칸을 물 -> 나무 다리로 (바로 건너갈 수 있게 지형·충돌을 바꿈)
func _open_bridge() -> void:
	var ground := get_node_or_null("Ground") as TileMapLayer
	for c in SunnyTerrain.bridge_cells():
		grid[c.y * W + c.x] = TownTerrain.T.DOCK
		if ground != null:
			var v := posmod(c.x * 7919 + c.y * 104729 + (c.x * c.y) % 13, TownTerrain.VARIANTS)
			ground.set_cell(c, 0, Vector2i(v, TownTerrain.T.DOCK))
	var edges := get_node_or_null("Edges")
	if edges != null:
		edges.grid = grid
		edges.queue_redraw()
	var water := get_node_or_null("Water")
	if water != null:
		water.grid = grid


func _update_fireworks() -> void:
	if SunnyData.all_repaired() and _fireworks == null:
		_fireworks = SunnyDecor.Fireworks.new()
		_fireworks.center = tp(92, 10)
		_fireworks.z_index = 25
		add_child(_fireworks)


# ---------- 주민 ----------

func _mayor_look() -> Dictionary:
	return {"hair": Color(0.85, 0.85, 0.85), "skin": Color(0.95, 0.8, 0.66), "shirt": Color(0.3, 0.45, 0.65),
		"pants": Color(0.2, 0.22, 0.3), "style": 5, "headwear": 0, "beard": true, "apron": false, "accent": Color(0.4, 0.3, 0.2)}


func _build_npcs() -> void:
	var done := SunnyData.repaired_count()
	var total := SunnyData.ORDER.size()
	var mayor_lines: Array
	if done >= total:
		mayor_lines = ["자네 덕분에 마을이 예전보다 더 활기차졌다네!", "밤에 놀이공원에 가 보게. 불꽃놀이가 정말 볼 만하다네."]
	else:
		mayor_lines = ["광산 마을에서 왔다고? 마침 잘 왔네!",
			"지난달 큰 폭풍과 지진이 한꺼번에 덮쳐서, 마을 곳곳이 이 모양이 되었다네...",
			"우리 마을엔 광산도 던전도 없어서 튼튼한 재료를 구할 길이 없지. 자네가 좀 도와주겠나?",
			"부서진 곳에 가까이 가면 필요한 재료가 보일 걸세. 지금까지 %d곳을 고쳤고, %d곳이 남았네." % [done, total - done]]
		if not Game.sunny_repaired("bridge"):
			mayor_lines.append("우선 동쪽 개울 다리부터 부탁하네. 다리가 없으니 놀이공원도 풍차 언덕도 갈 수가 없어.")
	_mayor = _npc("촌장", tp(49, 44.6), mayor_lines, {"shirt_color": Color(0.3, 0.45, 0.65), "hair_color": Color(0.85, 0.85, 0.85),
		"hair_style": 2, "beard": true})
	_npc("목수", tp(45, 15.5), [
		"다리를 건너왔구먼! 나는 이 마을 목수라네.",
		"수리에는 평범한 재료로는 안 되고, 특별한 수리 재료가 필요하지. C 제작 창의 '수리 재료'를 보게.",
		"괴물 뼈와 마력 결정은 던전을 깨면 얻을 수 있고, 고대 부품은 광산 보물상자나 광석 속에서 가끔 나온다네.",
		"그리고 맨손으로는 못 고치지! 망치, 톱, 렌치 같은 수리 도구도 C 제작의 '수리 도구'에서 만들어 두게. 곳마다 필요한 도구가 다르다네."],
		{"shirt_color": Color(0.55, 0.4, 0.25), "hair_color": Color(0.35, 0.22, 0.12), "headwear": 1, "apron": true,
		"accessory_color": Color(0.6, 0.45, 0.3)})
	var fixed_market := Game.sunny_repaired("market")
	_merchant = _npc("시장 상인", tp(24.5, 30.6),
		["다시 장사할 수 있게 됐어요! 정말 고마워요.", "필요한 게 있으면 언제든 들러 주세요!"] if fixed_market else
		["폭풍에 천막이 다 찢어지고 진열대가 무너져서 장사를 못 하고 있어요...", "시장 입구 게시판에 필요한 재료를 붙여 놨어요."],
		{"prompt": "시장 구경하기" if fixed_market else "시장 상인과 대화하기", "opens_shop": fixed_market,
		"shirt_color": Color(0.9, 0.55, 0.3), "hair_color": Color(0.3, 0.2, 0.15), "apron": true, "accessory_color": Color(0.95, 0.9, 0.8)})
	var rides := Game.sunny_repaired("carousel") and Game.sunny_repaired("ferris")
	_npc("놀이공원 직원", tp(89.5, 31.2), ["어서 오세요, 햇살 놀이공원입니다! 오늘도 신나게 놀다 가세요!"] if rides else
		["햇살 놀이공원은 지금 복구 중이에요...", "회전목마랑 대관람차를 고치려면 마력 전지 같은 특별한 부품이 필요하대요."],
		{"shirt_color": Color(0.9, 0.35, 0.4), "hair_color": Color(0.95, 0.8, 0.4), "headwear": 1, "accessory_color": Color(0.3, 0.55, 0.85)})
	var grandma_home := Game.sunny_repaired("house")
	_npc("할머니", tp(35.5, 49.6), ["덕분에 다시 내 집에서 따뜻하게 지낸다우. 고마워요, 젊은이."] if grandma_home else
		["아이고, 쓰러진 나무에 지붕이 내려앉아서 이웃집에 신세 지고 있다우...", "튼튼한 목재랑 보강 석재만 있으면 고칠 수 있다던데."],
		{"shirt_color": Color(0.7, 0.45, 0.6), "hair_color": Color(0.92, 0.92, 0.92), "hair_style": 1})
	_npc("농부", tp(95.5, 55.8), ["풍차가 다시 도니까 밀가루를 빻을 수 있어요. 빵집 아저씨가 제일 좋아하죠!"] if Game.sunny_repaired("windmill") else
		["풍차 날개가 부러져서 밀을 빻을 수가 없어요...", "청동 톱니가 있으면 축을 다시 맞출 수 있을 텐데요."],
		{"shirt_color": Color(0.45, 0.6, 0.3), "hair_color": Color(0.55, 0.35, 0.2), "headwear": 2, "accessory_color": Color(0.85, 0.75, 0.45)})
	_npc("시계공", tp(52.5, 29.4), ["시계탑 종소리가 다시 울리니 마을이 살아난 것 같네요."] if Game.sunny_repaired("clock") else
		["시계탑이 멈춘 뒤로 마을 사람들이 시간을 몰라 허둥대요.", "시계 유리는 수정 유리로, 톱니는 청동 톱니로 바꿔야 해요."],
		{"shirt_color": Color(0.3, 0.3, 0.38), "hair_color": Color(0.4, 0.3, 0.25), "beard": true})
	var bridge_ok := Game.sunny_repaired("bridge")
	_npc("다리 일꾼", tp(64.5, 30.2), ["다리가 다시 놓여서 이제 동쪽으로 마음껏 건너갈 수 있어요!"] if bridge_ok else
		["불어난 개울물에 다리가 통째로 떠내려갔어요...", "튼튼한 목재랑 보강 석재, 그리고 망치랑 톱만 있으면 다시 놓을 수 있는데 말이죠."],
		{"shirt_color": Color(0.85, 0.6, 0.2), "hair_color": Color(0.25, 0.18, 0.12), "headwear": 4})
	_npc("정원사", tp(19.5, 61.2), ["온실이 다시 따뜻해져서 꽃이 활짝 피었어요. 구경하고 가세요!"] if Game.sunny_repaired("greenhouse") else
		["우박에 온실 유리가 다 깨졌어요... 꽃이랑 묘목이 다 얼어 버리겠어요.", "수정 유리가 아주 많이 필요해요. 자수정과 마력 결정으로 만든대요."],
		{"shirt_color": Color(0.4, 0.65, 0.35), "hair_color": Color(0.7, 0.45, 0.25), "headwear": 2, "accessory_color": Color(0.9, 0.8, 0.5)})
	_npc("음악가", tp(51.5, 53.6), ["오늘 밤도 무대에서 연주할 거예요. 꼭 들으러 오세요!"] if Game.sunny_repaired("stage") else
		["무대가 무너져서 공연을 못 하고 있어요...", "조명을 다시 달려면 빛나는 전구가 필요해요. 마력 전지와 수정 유리로 만든대요."],
		{"shirt_color": Color(0.55, 0.3, 0.6), "hair_color": Color(0.15, 0.1, 0.1), "hair_style": 1})
	_npc("등대지기", tp(62, 12.5), ["등대 불빛이 돌아오니 밤바다의 배들도 안심이에요."] if Game.sunny_repaired("lighthouse") else
		["등불 방 유리가 다 깨지고 탑이 기울었어요. 밤에 배들이 길을 잃을까 걱정이에요.", "강철 뼈대로 탑을 받치고, 빛나는 전구로 등불을 새로 달아야 해요."],
		{"shirt_color": Color(0.2, 0.3, 0.5), "hair_color": Color(0.8, 0.8, 0.8), "beard": true, "headwear": 1, "accessory_color": Color(0.2, 0.25, 0.4)})
	_npc("어부", tp(100.5, 6.5), ["다리가 고쳐진 덕분에 마을 사람들이 다시 생선을 사러 와요!"],
		{"shirt_color": Color(0.3, 0.5, 0.6), "hair_color": Color(0.4, 0.3, 0.2), "headwear": 2, "accessory_color": Color(0.85, 0.75, 0.45)})
	_npc("아이", tp(37, 37), ["광산 마을에서 왔어요? 거기 진짜 던전이 있어요?!", "놀이공원 다시 열면 같이 관람차 타요!"],
		{"shirt_color": Color(0.95, 0.75, 0.3), "hair_color": Color(0.2, 0.15, 0.1), "wander_distance": 45.0, "walk_speed": 22.0})
	_npc("아이", tp(46, 35), ["분수에서 물이 나오면 발 담그고 놀 거예요!"],
		{"shirt_color": Color(0.5, 0.75, 0.95), "hair_color": Color(0.6, 0.35, 0.2), "hair_style": 1, "wander_distance": 40.0, "walk_speed": 20.0})


# ---------- 소품 ----------

func _decor(kind: String, pos: Vector2) -> SunnyDecor:
	var d := SunnyDecor.make(kind, pos)
	objects.add_child(d)
	return d


func _build_props() -> void:
	# 시장 노점 (북쪽 줄 · 남쪽 줄)
	var colors := [Color(0.9, 0.3, 0.3), Color(0.3, 0.6, 0.9), Color(0.95, 0.7, 0.2), Color(0.4, 0.75, 0.45)]
	var i := 0
	for x in [14.0, 19.0, 24.0, 29.0]:
		var s := _decor("stall", tp(x, 29.4))
		s.color = colors[i % 4]
		s.goods = i
		i += 1
	for x in [15.0, 20.0, 25.0, 30.0]:
		var s := _decor("stall", tp(x, 37.8))
		s.color = colors[(i + 1) % 4]
		s.goods = i
		i += 1
	_occupy(11, 26, 33, 38)
	var market_flags := _decor("bunting", tp(11.5, 34.3))
	market_flags.length = 21.0 * TILE
	# 놀이공원: 울타리 · 정문 · 매표소 · 풍선 · 깃발 줄
	var park := SunnyTerrain.PARK
	var fx0 := park.position.x
	var fx1 := park.end.x
	var fy0 := park.position.y
	var fy1 := park.end.y
	var top := TownProp.make(TownProp.Kind.FENCE_H, tp(fx0, fy0), 1.0)
	top.length = fx1 - fx0
	objects.add_child(top)
	for seg in [[fx0, 90], [95, fx1]]:
		var f := TownProp.make(TownProp.Kind.FENCE_H, tp(seg[0], fy1), 1.0)
		f.length = seg[1] - seg[0]
		objects.add_child(f)
	for x in [fx0, fx1]:
		var v := TownProp.make(TownProp.Kind.FENCE_V, tp(x, fy0), 1.0)
		v.length = fy1 - fy0
		objects.add_child(v)
	_occupy(fx0 - 1, fy0 - 1, fx1 + 1, fy1 + 1)
	_decor("gate", tp(92.5, 29.3))
	_decor("booth", tp(87.5, 27.6))
	_decor("balloons", tp(98.5, 27.8))
	_decor("balloons", tp(77.5, 18))
	var park_flags := _decor("bunting", tp(75.5, 15.5))
	park_flags.length = 34.0 * TILE
	for p in [Vector2(78, 21.5), Vector2(92, 18), Vector2(109.5, 22)]:
		_prop(TownProp.Kind.BENCH, tp(p.x, p.y))
	# 쓰러진 나무 · 돌무더기 (그곳을 고치면 사라짐)
	var rubble := {"market": Vector2(9, 36), "fountain": Vector2(35.5, 39.5), "house": Vector2(34, 52.5), "windmill": Vector2(85, 47.5),
		"clock": Vector2(55.5, 33.8), "carousel": Vector2(77.5, 27.6), "ferris": Vector2(108.5, 27.8),
		"greenhouse": Vector2(25, 57.5), "stage": Vector2(43.5, 58), "lighthouse": Vector2(52, 9.4)}
	for id in rubble:
		var r := _decor("rubble", tp(rubble[id].x, rubble[id].y))
		r.site = id
		_occupy(int(rubble[id].x) - 2, int(rubble[id].y) - 1, int(rubble[id].x) + 2, int(rubble[id].y))
	# 가로등 · 벤치 · 우체통 · 야자수
	for p in [Vector2(38.6, 12), Vector2(44.4, 20), Vector2(38.6, 27), Vector2(44.4, 40), Vector2(38.6, 52), Vector2(44.4, 64),
			Vector2(12, 30.4), Vector2(60, 30.4), Vector2(75, 34.6), Vector2(104, 34.6), Vector2(26, 46.4), Vector2(90, 40)]:
		_prop(TownProp.Kind.LAMP, tp(p.x, p.y))
	for p in [Vector2(36, 29), Vector2(47, 37.5), Vector2(53, 50), Vector2(71, 50), Vector2(62, 65)]:
		_prop(TownProp.Kind.BENCH, tp(p.x, p.y))
	_prop(TownProp.Kind.MAILBOX, tp(53.5, 44))
	for x in [8, 22, 50, 80, 108, 113]:
		_prop(TownProp.Kind.PALM, tp(x + 0.5, SunnyTerrain.sea_bottom(x) + 2.6))
	for p in [Vector2(44.5, 55.5), Vector2(48, 56), Vector2(51.5, 55.5)]:       # 공연장 관객 의자
		_prop(TownProp.Kind.BENCH, tp(p.x, p.y))
	for y in range(1, 7, 2):                          # 낚시 부두 기둥 · 배 · 통
		_prop(TownProp.Kind.POST, tp(SunnyTerrain.PIER_X - 0.2, y))
		_prop(TownProp.Kind.POST, tp(SunnyTerrain.PIER_X + 2.2, y))
	_prop(TownProp.Kind.BOAT, tp(104, 3.6))
	_prop(TownProp.Kind.BARREL, tp(98.5, 8.6))
	_prop(TownProp.Kind.CRATES, tp(97, 8.8))
	for y in range(1, 9, 3):                          # 다리 난간 기둥
		_prop(TownProp.Kind.POST, tp(SunnyTerrain.BRIDGE_X - 0.2, y))
		_prop(TownProp.Kind.POST, tp(SunnyTerrain.BRIDGE_X + 3.2, y))
	# 호숫가 갈대 · 연잎
	var lc := SunnyTerrain.LAKE_CENTER
	for k in 10:
		var a := k * TAU / 10.0
		var p := lc + Vector2(cos(a) * (SunnyTerrain.LAKE_RADIUS.x + 1.0), sin(a) * (SunnyTerrain.LAKE_RADIUS.y + 1.0))
		if _tile(int(p.x), int(p.y)) == TownTerrain.T.GRASS:
			_prop(TownProp.Kind.REEDS, tp(p.x, p.y))
	for k in 5:
		_prop(TownProp.Kind.LILY, tp(lc.x + _rng.randf_range(-6, 6), lc.y + _rng.randf_range(-3, 3)))
	# 꽃 언덕의 꽃 (나비·벌이 날아다님)
	for k in 40:
		var x := _rng.randi_range(68, 114)
		var y := _rng.randi_range(40, 72)
		if _tile(x, y) == TownTerrain.T.MEADOW and _free(x, y, 0):
			var f := _prop(TownProp.Kind.FLOWERS, tp(x + 0.5, y + 0.7), _rng.randf_range(0.8, 1.1))
			f.tint = [Color(1, 0.55, 0.65), Color(1, 0.9, 0.4), Color(1, 1, 1), Color(0.75, 0.6, 1)][k % 4]
			_flower_spots.append(f.position)


# ---------- 나무 ----------

func _build_trees() -> void:
	# 가장자리 숲
	for y in range(9, H):
		for x in range(0, W, 2):
			var tx := x + _rng.randi_range(0, 1)
			if _tile(tx, y) == TownTerrain.T.FOREST and _free(tx, y, 0) and _rng.randf() < 0.7:
				_tree(tx, y, TownProp.Kind.OAK if _rng.randf() < 0.6 else TownProp.Kind.PINE, _rng.randf_range(0.85, 1.15))
				if y > 60:
					_forest_spots.append(tp(tx, y))
	# 과수원 (밭고랑 사이)
	for y in range(63, 76, 2):
		for x in range(8, 34, 3):
			if _free(x, y, 0, true) and _tile(x, y) == TownTerrain.T.GRASS:
				_tree(x, y, TownProp.Kind.FRUIT, _rng.randf_range(0.8, 0.95))
	# 마을 곳곳
	for k in 120:
		var x := _rng.randi_range(4, 115)
		var y := _rng.randi_range(10, 76)
		if _tile(x, y) == TownTerrain.T.GRASS and _free(x, y, 1):
			_tree(x, y, TownProp.Kind.FRUIT if _rng.randf() < 0.3 else TownProp.Kind.OAK, _rng.randf_range(0.8, 1.1))
	for k in 40:
		var x := _rng.randi_range(4, 115)
		var y := _rng.randi_range(10, 76)
		if (_tile(x, y) == TownTerrain.T.GRASS or _tile(x, y) == TownTerrain.T.MEADOW) and _free(x, y, 1):
			_prop(TownProp.Kind.BUSH, tp(x + 0.5, y + 0.8), _rng.randf_range(0.7, 1.0))


# ---------- 동물 · 하늘 ----------

func _build_animals() -> void:
	var lc := SunnyTerrain.LAKE_CENTER
	var lr := SunnyTerrain.LAKE_RADIUS
	_animal("duck", Rect2(lc.x - lr.x * 0.55 + 0.5, lc.y - lr.y * 0.5 + 0.5, lr.x * 1.1, lr.y), 4)
	_animal("sheep", Rect2(80, 58, 24, 10), 4)
	_animal("cat", Rect2(36, 28, 10, 8), 1)
	_animal("cat", Rect2(8, 47, 28, 1.5), 1)
	_animal("dog", Rect2(10, 40, 30, 12), 1)
	_animal("chicken", Rect2(96, 57, 8, 4), 4)


func _build_air() -> void:
	var air := TownAmbience.Air.new()
	air.flower_spots = _flower_spots
	air.pond_center = tp(SunnyTerrain.LAKE_CENTER.x + 0.5, SunnyTerrain.LAKE_CENTER.y + 0.5)
	air.sea_y = -30.0
	air.forest_spots = _forest_spots
	air.map_size = Vector2(W * TILE, H * TILE)
	air.z_index = 20
	add_child(air)
	air.setup()
	_air = air


# ---------- 낮과 밤 ----------

func _collect_lights() -> void:
	super()
	for id in _sites:
		var site: RepairSite = _sites[id]
		if not Game.sunny_repaired(id):
			continue
		match id:
			"ferris":
				_static_lights.append(Vector4(site.position.x, site.position.y - 96.0, 110.0, 1.0))
			"carousel":
				_static_lights.append(Vector4(site.position.x, site.position.y - 40.0, 80.0, 1.0))
			"clock":
				_static_lights.append(Vector4(site.position.x, site.position.y - 78.0, 46.0, 0.8))
			"house", "market", "greenhouse":
				_static_lights.append(Vector4(site.position.x, site.position.y - 20.0, 56.0, 0.7))
			"stage":
				_static_lights.append(Vector4(site.position.x, site.position.y - 30.0, 80.0, 1.0))
			"lighthouse":
				_static_lights.append(Vector4(site.position.x, site.position.y - 100.0, 120.0, 1.0))
	_static_lights.append(Vector4(tp(92.5, 27).x, tp(92.5, 27).y, 60.0, 0.8))          # 놀이공원 정문


# ---------- 미니맵 ----------

func minimap_title() -> String:
	if player == null:
		return "햇살 마을"
	var c := Vector2i(int(player.position.x / TILE), int(player.position.y / TILE))
	var area := ""
	if c.y <= 9 and c.x >= 95:
		area = "낚시 부두"
	elif c.y <= 9:
		area = "바닷가"
	elif SunnyTerrain.PARK.grow(1).has_point(c):
		area = "놀이공원"
	elif SunnyTerrain.MARKET.grow(1).has_point(c):
		area = "시장 거리"
	elif Vector2(c - SunnyTerrain.PLAZA_CENTER).length() < SunnyTerrain.PLAZA_R + 3:
		area = "분수 광장"
	elif absi(c.x - SunnyTerrain.river_x(clampi(c.y, 0, H - 1))) <= 2:
		area = "개울"
	elif c.x >= 66 and c.y >= 38:
		area = "풍차 언덕"
	elif Vector2(c).distance_to(SunnyTerrain.LAKE_CENTER) < 14:
		area = "호숫가"
	elif c.x < 36 and c.y >= 60:
		area = "과수원"
	elif c.x < 38 and c.y >= 39:
		area = "주택가"
	return "햇살 마을" + ("  ·  " + area if area != "" else "")
