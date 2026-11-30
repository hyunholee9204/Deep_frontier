# 아이템, 장비, 제작법 데이터
# - 재료: 쌓이는 아이템 (흙, 돌, 광석, 나무, 주괴)
# - 장비: 하나하나가 따로 존재하는 아이템 (곡괭이, 투구, 갑옷, 바지, 신발). 내구도가 있음
class_name Items

## 재료 등급: 좋은 재료일수록 내구도가 높음
## power: 등급 단계 (캘 수 있는 광물 단계, 방어력 배율) / mine_power: 곡괭이로 한 번 때릴 때 깎는 블록 체력
## rank: 곡괭이의 단단함. 이보다 단단한 광물을 캐면 내구도가 더 많이 닳음 (World 블록의 "rank"와 비교)
const TIERS := {
	"wood": {"name": "나무", "color": Color(0.66, 0.46, 0.26), "power": 1, "mine_power": 6, "rank": 1},
	"stone": {"name": "돌", "color": Color(0.62, 0.62, 0.65), "power": 2, "mine_power": 8, "rank": 1},
	"copper": {"name": "구리", "color": Color(0.88, 0.52, 0.3), "power": 2, "mine_power": 10, "rank": 2},
	"iron": {"name": "철", "color": Color(0.86, 0.88, 0.92), "power": 3, "mine_power": 12, "rank": 3},
	"gold": {"name": "금", "color": Color(1.0, 0.82, 0.25), "power": 4, "mine_power": 18, "rank": 4},
	"diamond": {"name": "다이아몬드", "color": Color(0.55, 0.95, 1.0), "power": 5, "mine_power": 26, "rank": 5},
}

## 맨손 채굴력 (흙만 캘 수 있음)
const HAND_MINE_POWER := 3

const TYPES := {
	"pickaxe": {"name": "곡괭이"},
	"sword": {"name": "검"},
	"helmet": {"name": "투구"},
	"chest": {"name": "갑옷"},
	"legs": {"name": "바지"},
	"boots": {"name": "신발"},
}
const ARMOR_SLOTS: Array[String] = ["helmet", "chest", "legs", "boots"]

## 기본 내구도 (곡괭이: 부술 수 있는 블록 수 / 방어구: 막을 수 있는 공격 수)
const BASE_DURABILITY := {
	"pickaxe": {"wood": 40, "stone": 90, "copper": 130, "iron": 180, "gold": 300, "diamond": 520},
	"armor": {"wood": 50, "copper": 100, "iron": 150, "gold": 250, "diamond": 420},
	"sword": {"wood": 60, "stone": 120, "copper": 165, "iron": 220, "gold": 350, "diamond": 560},
}
## 검 공격력 (던전)
const SWORD_DAMAGE := {"wood": 8, "stone": 12, "copper": 15, "iron": 18, "gold": 26, "diamond": 36}
## 맨손 공격력
const FIST_DAMAGE := 3
## 회복 물약: 이름 -> 회복량
const POTIONS := {"회복 물약": 40, "큰 회복 물약": 100}
## 수리비: 닳은 내구도 1당 골드 (새로 만드는 것보다 항상 싸게)
const REPAIR_RATE := {"wood": 0.2, "stone": 0.3, "copper": 0.4, "iron": 0.5, "gold": 0.8, "diamond": 1.2}
## 방어구 부위별 방어력 (재료 등급의 power를 곱함)
const ARMOR_DEFENSE := {"helmet": 1, "chest": 3, "legs": 2, "boots": 1}

## 숙련도: 같은 장비를 만들 때마다 다음 장비의 내구도 +5% (최대 10회 = +50%)
const MASTERY_PER_CRAFT := 0.05
const MASTERY_MAX := 10
## 제작 횟수에 따른 등급 이름 (0~2회: 보통, 3회~: 좋은, 6회~: 훌륭한, 10회~: 명품)
const GRADES: Array[String] = ["", "좋은", "훌륭한", "명품"]
const GRADE_COLORS: Array[Color] = [Color(0.95, 0.92, 0.85), Color(0.55, 0.9, 0.5), Color(0.45, 0.7, 1.0), Color(1.0, 0.6, 0.25)]

## 재료 표시 순서
const MATERIAL_ORDER: Array[String] = ["흙", "돌", "석탄", "구리광석", "철광석", "금광석", "자수정", "다이아몬드", "나무",
	"구리 주괴", "철 주괴", "금 주괴", "막대기", "나무 판재", "단단한 돌", "구리 판금", "철 판금", "금 판금", "다이아 판금", "사다리", "횃불", "약초", "회복 물약", "큰 회복 물약",
	"괴물 뼈", "마력 결정", "고대 부품", "튼튼한 목재", "보강 석재", "청동 톱니", "수정 유리", "마력 전지", "강철 뼈대", "빛나는 전구",
	"망치", "톱", "렌치", "흙손", "유리칼", "납땜 인두", "도르래"]
## 수리 도구 (수리할 때 가지고만 있으면 됨. 쓰면 없어지지 않음)
const REPAIR_TOOLS: Array[String] = ["망치", "톱", "렌치", "흙손", "유리칼", "납땜 인두", "도르래"]
## 햇살 마을 수리 재료 (제작법 책 "수리 재료")
const REPAIR_MATERIALS: Array[String] = ["튼튼한 목재", "보강 석재", "청동 톱니", "수정 유리", "마력 전지", "강철 뼈대", "빛나는 전구"]
## 특수 재료를 얻는 곳 (안내용)
const MATERIAL_SOURCES := {
	"괴물 뼈": "던전 클리어 보상 · 몬스터",
	"마력 결정": "던전 3번째 세계(해골 묘지)부터 클리어 보상",
	"고대 부품": "광산 보물상자 · 광석을 캐다 가끔",
}

static var _recipes: Array[Dictionary] = []


# ---------- 제작법 ----------

static func recipes() -> Array[Dictionary]:
	if _recipes.is_empty():
		_build_recipes()
	return _recipes


static func find_recipe(id: String) -> Dictionary:
	for recipe in recipes():
		if recipe["id"] == id:
			return recipe
	return {}


static func _build_recipes() -> void:
	# ----- 부품 (다른 물건의 재료) -----
	_shaped("stick", "부품", {"material": "막대기", "count": 2}, ["W", "W"], {"W": "나무"})
	_shaped("plank", "부품", {"material": "나무 판재"}, ["WWW"], {"W": "나무"})
	_shaped("hard_stone", "부품", {"material": "단단한 돌"}, ["SSS", "SDS"], {"S": "돌", "D": "흙"})
	# 주괴: 광석 4개를 석탄으로 녹임 (단단한 금속일수록 석탄이 더 듦)
	_shaped("copper_ingot", "부품", {"material": "구리 주괴"}, ["OCO", "O O"], {"O": "구리광석", "C": "석탄"})
	_shaped("iron_ingot", "부품", {"material": "철 주괴"}, ["OCO", "OCO"], {"O": "철광석", "C": "석탄"})
	_shaped("gold_ingot", "부품", {"material": "금 주괴"}, ["OCO", "OCO"], {"O": "금광석", "C": "석탄"})
	# 판금: 주괴를 달궈서 두드림 / 금은 무르기 때문에 구리를 섞어 단단하게
	_shaped("copper_plate", "부품", {"material": "구리 판금"}, ["ICI"], {"I": "구리 주괴", "C": "석탄"})
	_shaped("iron_plate", "부품", {"material": "철 판금"}, ["ICI"], {"I": "철 주괴", "C": "석탄"})
	_shaped("gold_plate", "부품", {"material": "금 판금"}, ["GCG"], {"G": "금 주괴", "C": "구리 주괴"})
	_shaped("diamond_plate", "부품", {"material": "다이아 판금"}, ["DAD", " P "], {"D": "다이아몬드", "A": "자수정", "P": "금 판금"})
	# ----- 도구 -----
	_shaped("ladder", "도구", {"material": "사다리", "count": 2}, ["S S", "SSS", "S S"], {"S": "막대기"})
	_shaped("torch", "도구", {"material": "횃불", "count": 2}, ["C", "S"], {"C": "석탄", "S": "막대기"})
	# ----- 곡괭이: 머리 3칸 + 손잡이(막대기) 2칸 (+ 돌 이상은 아래 등급 재료로 보강 2칸) -----
	for tier in TOOL_HEAD:
		var bind: String = TOOL_BIND[tier]
		if bind == "":
			_shaped(tier + "_pickaxe", "곡괭이", {"type": "pickaxe", "tier": tier}, ["HHH", " S ", " S "], {"H": TOOL_HEAD[tier], "S": "막대기"})
		else:
			_shaped(tier + "_pickaxe", "곡괭이", {"type": "pickaxe", "tier": tier}, ["HHH", "BSB", " S "], {"H": TOOL_HEAD[tier], "S": "막대기", "B": bind})
	# ----- 무기 (던전): 칼날 2칸 + 손잡이 1칸 (+ 돌 이상은 아래 등급 재료로 만든 손 보호대 2칸) -----
	for tier in TOOL_HEAD:
		var bind: String = TOOL_BIND[tier]
		if bind == "":
			_shaped(tier + "_sword", "무기", {"type": "sword", "tier": tier}, ["H", "H", "S"], {"H": TOOL_HEAD[tier], "S": "막대기"})
		else:
			_shaped(tier + "_sword", "무기", {"type": "sword", "tier": tier}, [" H ", " H ", "BSB"], {"H": TOOL_HEAD[tier], "S": "막대기", "B": bind})
	# ----- 물약 (약초는 잡화점에서 사거나 던전 몬스터에게서 얻음) -----
	_shaped("potion", "물약", {"material": "회복 물약"}, [" H ", "HHH"], {"H": "약초"})
	_shaped("big_potion", "물약", {"material": "큰 회복 물약"}, ["HGH", " P "], {"H": "약초", "G": "금광석", "P": "회복 물약"})
	# ----- 수리 재료 (햇살 마을 복구용): 광산·던전 보상으로 얻는 특수 재료가 들어감 -----
	_shaped("strong_timber", "수리 재료", {"material": "튼튼한 목재"}, ["PIP", "PSP", "PIP"], {"P": "나무 판재", "I": "철 주괴", "S": "막대기"})
	_shaped("reinforced_stone", "수리 재료", {"material": "보강 석재"}, ["SBS", "CBC", "SBS"], {"S": "단단한 돌", "B": "괴물 뼈", "C": "석탄"})
	_shaped("bronze_gear", "수리 재료", {"material": "청동 톱니"}, ["CAC", "IAI", "CAC"], {"C": "구리 주괴", "I": "철 주괴", "A": "고대 부품"})
	_shaped("crystal_glass", "수리 재료", {"material": "수정 유리"}, ["SAS", "MAM", "CAC"], {"S": "단단한 돌", "A": "자수정", "M": "마력 결정", "C": "석탄"})
	_shaped("mana_battery", "수리 재료", {"material": "마력 전지"}, ["MGM", "PMP", "MGM"], {"M": "마력 결정", "G": "금 주괴", "P": "구리 판금"})
	# 상급 수리 재료 (수리 재료를 다시 섞어 만듦)
	_shaped("steel_frame", "수리 재료", {"material": "강철 뼈대"}, ["PGP", "BPB", "PGP"], {"P": "철 판금", "G": "청동 톱니", "B": "괴물 뼈"})
	_shaped("glow_bulb", "수리 재료", {"material": "빛나는 전구"}, ["MGM", "GBG", "MDM"], {"G": "수정 유리", "M": "금 판금", "B": "마력 전지", "D": "다이아몬드"})
	# ----- 수리 도구 (한 번 만들면 계속 씀) -----
	_shaped("hammer", "수리 도구", {"material": "망치"}, ["III", "III", " S "], {"I": "철 주괴", "S": "막대기"})
	_shaped("saw", "수리 도구", {"material": "톱"}, ["PPP", "PPP", "WSW"], {"P": "철 판금", "W": "튼튼한 목재", "S": "막대기"})
	_shaped("wrench", "수리 도구", {"material": "렌치"}, ["I I", "CGC", " I "], {"I": "철 주괴", "C": "구리 주괴", "G": "청동 톱니"})
	_shaped("trowel", "수리 도구", {"material": "흙손"}, ["PPP", "RRR", " S "], {"P": "철 판금", "R": "보강 석재", "S": "막대기"})
	_shaped("glass_cutter", "수리 도구", {"material": "유리칼"}, [" D ", "GQG", " S "], {"D": "다이아몬드", "G": "금 주괴", "Q": "수정 유리", "S": "막대기"})
	_shaped("soldering_iron", "수리 도구", {"material": "납땜 인두"}, ["MBM", "CGC", " S "], {"M": "마력 결정", "B": "마력 전지", "C": "구리 판금", "G": "금 주괴", "S": "막대기"})
	_shaped("pulley", "수리 도구", {"material": "도르래"}, ["FGF", "TGT", "TTT"], {"F": "강철 뼈대", "G": "청동 톱니", "T": "튼튼한 목재"})
	# ----- 방어구: 재료(M) + 안감(L, 아래 등급 재료) -----
	for tier in ARMOR_MATERIAL:
		for slot in ARMOR_SLOTS:
			_shaped("%s_%s" % [tier, slot], "방어구", {"type": slot, "tier": tier}, ARMOR_PATTERN[slot], {"M": ARMOR_MATERIAL[tier], "L": ARMOR_LINING[tier]})


## 곡괭이·검의 머리(칼날) 재료
const TOOL_HEAD := {"wood": "나무 판재", "stone": "단단한 돌", "copper": "구리 주괴", "iron": "철 주괴", "gold": "금 주괴", "diamond": "다이아몬드"}
## 곡괭이·검 보강 재료 (한 단계 아래 등급의 재료 2개, "" = 보강 없음)
const TOOL_BIND := {"wood": "", "stone": "나무 판재", "copper": "단단한 돌", "iron": "구리 주괴", "gold": "철 주괴", "diamond": "금 주괴"}
## 방어구 재료
const ARMOR_MATERIAL := {"wood": "나무 판재", "copper": "구리 판금", "iron": "철 판금", "gold": "금 판금", "diamond": "다이아 판금"}
## 방어구 안감 (한 단계 아래 등급의 재료)
const ARMOR_LINING := {"wood": "막대기", "copper": "나무 판재", "iron": "구리 판금", "gold": "철 판금", "diamond": "금 판금"}
## 방어구 모양 (M = 재료 칸)
const ARMOR_PATTERN := {
	"helmet": ["MMM", "MLM"],
	"chest": ["MLM", "MMM", "MMM"],
	"legs": ["MMM", "MLM", "M M"],
	"boots": ["MLM", "M M"],
}


## 칸에 놓는 제작법 (마인크래프트처럼): pattern = 줄마다 글자, keys = 글자 -> 재료 (" " = 빈칸)
static func _shaped(id: String, category: String, result: Dictionary, pattern: Array, keys: Dictionary) -> void:
	var cost := {}
	for row in pattern:
		for ch in row:
			if ch != " ":
				cost[keys[ch]] = int(cost.get(keys[ch], 0)) + 1
	_recipes.append({"id": id, "category": category, "result": result, "cost": cost, "pattern": pattern, "keys": keys})


## 제작법 모양을 3x3 칸 목록으로 (왼쪽 위부터, 빈칸 = "")
static func recipe_cells(recipe: Dictionary) -> Array[String]:
	var cells: Array[String] = []
	cells.resize(9)
	cells.fill("")
	var pattern: Array = recipe["pattern"]
	for y in pattern.size():
		var row: String = pattern[y]
		for x in row.length():
			if row[x] != " ":
				cells[y * 3 + x] = recipe["keys"][row[x]]
	return cells


## 3x3 칸에 놓인 재료가 어떤 제작법과 맞는지 (위치는 어디든, 좌우 뒤집어도 됨). 없으면 빈 딕셔너리
static func match_grid(cells: Array) -> Dictionary:
	var grid := _trim(cells)
	if grid.is_empty():
		return {}
	for recipe in recipes():
		var shape := _trim(recipe_cells(recipe))
		if _same(grid, shape) or _same(grid, _mirror(shape)):
			return recipe
	return {}


# 빈 줄·빈 열을 잘라낸 모양 (줄마다 재료 이름 배열)
static func _trim(cells: Array) -> Array:
	var min_x := 3
	var min_y := 3
	var max_x := -1
	var max_y := -1
	for i in 9:
		if cells[i] != "":
			min_x = mini(min_x, i % 3)
			max_x = maxi(max_x, i % 3)
			min_y = mini(min_y, i / 3)
			max_y = maxi(max_y, i / 3)
	if max_x < 0:
		return []
	var rows := []
	for y in range(min_y, max_y + 1):
		var row := []
		for x in range(min_x, max_x + 1):
			row.append(cells[y * 3 + x])
		rows.append(row)
	return rows


static func _mirror(rows: Array) -> Array:
	var result := []
	for row in rows:
		var r: Array = row.duplicate()
		r.reverse()
		result.append(r)
	return result


static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for y in a.size():
		if a[y] != b[y]:
			return false
	return true


static func recipe_name(recipe: Dictionary) -> String:
	var result: Dictionary = recipe["result"]
	if result.has("material"):
		return result["material"]
	return "%s %s" % [TIERS[result["tier"]]["name"], TYPES[result["type"]]["name"]]


# ---------- 장비 ----------

static func is_armor(type: String) -> bool:
	return ARMOR_SLOTS.has(type)


static func base_durability(type: String, tier: String) -> int:
	if type == "pickaxe" or type == "sword":
		return BASE_DURABILITY[type][tier]
	return BASE_DURABILITY["armor"][tier]


## 이전 제작 횟수로 등급 계산
static func grade_for(mastery: int) -> int:
	if mastery >= 10:
		return 3
	if mastery >= 6:
		return 2
	if mastery >= 3:
		return 1
	return 0


## 내구도 보너스 비율 (0.0 ~ 0.5)
static func mastery_bonus(mastery: int) -> float:
	return MASTERY_PER_CRAFT * mini(mastery, MASTERY_MAX)


## 장비 하나를 새로 만듦. mastery = 이 장비를 지금까지 만든 횟수
static func create_equipment(type: String, tier: String, mastery: int) -> Dictionary:
	var luck := randf_range(0.95, 1.05)   # 같은 숙련도라도 약간씩 다름
	var max_durability := int(round(base_durability(type, tier) * (1.0 + mastery_bonus(mastery)) * luck))
	return {
		"type": type, "tier": tier, "grade": grade_for(mastery),
		"durability": max_durability, "max_durability": max_durability,
	}


static func equipment_name(e: Dictionary) -> String:
	var base := "%s %s" % [TIERS[e["tier"]]["name"], TYPES[e["type"]]["name"]]
	var ench := Enchant.active(e)
	if not ench.is_empty():
		base = "%s %s" % [Enchant.OPTIONS[ench["id"]]["adj"], base]
	var grade: String = GRADES[int(e.get("grade", 0))]
	return base if grade == "" else grade + " " + base


static func power(e: Dictionary) -> int:
	return TIERS[e["tier"]]["power"]


## 곡괭이 채굴력 (한 번 때릴 때 깎는 블록 체력)
static func mine_power(e: Dictionary) -> int:
	return TIERS[e["tier"]]["mine_power"]


## 검 공격력
static func damage(e: Dictionary) -> int:
	return SWORD_DAMAGE.get(e["tier"], FIST_DAMAGE)


static func defense(e: Dictionary) -> int:
	return int(ARMOR_DEFENSE.get(e["type"], 0)) * power(e)


static func tier_color(tier: String) -> Color:
	return TIERS[tier]["color"]


## 닳은 만큼의 수리비 (닳지 않았으면 0)
static func repair_cost(e: Dictionary) -> int:
	var missing := int(e["max_durability"]) - int(e["durability"])
	if missing <= 0:
		return 0
	return maxi(1, ceili(missing * float(REPAIR_RATE[e["tier"]])))
