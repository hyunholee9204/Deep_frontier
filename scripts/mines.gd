# 광산 10곳의 정보
#   width, height : 맵 크기 (칸)
#   caves         : 동굴이 생기는 기준 (낮을수록 동굴이 많음)
#   coal / iron / gold : 각 광물이 나올 확률, iron_depth / gold_depth : 그 광물이 나오기 시작하는 깊이
#   requires      : 입장 조건 목록
#                   {"pickaxe": 단계}               - 그 단계 이상 곡괭이 보유 (2 돌, 3 철, 4 금)
#                   {"mined": 블록 이름, "count": n} - 광산에 원래 있던 그 블록을 n개 이상 캐기
#                   {"mine": 광산 번호, "percent": p} - 그 광산을 p% 이상 채굴
#   cost          : 재개발(새 지형으로 바꾸기) 비용
class_name Mines

const LIST: Array[Dictionary] = [
	{"name": "오솔길 갱도", "stage": 0, "width": 96, "height": 60, "caves": 0.42,
		"coal": 0.08, "iron": 0.0, "iron_depth": 99, "gold": 0.0, "gold_depth": 99, "copper": 0.03, "copper_depth": 5, "amethyst": 0.0, "amethyst_depth": 99, "diamond": 0.0, "diamond_depth": 99,
		"cost": 5000,
		"requires": []},
	{"name": "석탄 언덕", "stage": 0, "width": 96, "height": 64, "caves": 0.40,
		"coal": 0.13, "iron": 0.01, "iron_depth": 25, "gold": 0.0, "gold_depth": 99, "copper": 0.04, "copper_depth": 5, "amethyst": 0.0, "amethyst_depth": 99, "diamond": 0.0, "diamond_depth": 99,
		"cost": 5000,
		"requires": [{"mined": "돌", "count": 100}]},
	{"name": "바람 굴", "stage": 0, "width": 104, "height": 64, "caves": 0.28,
		"coal": 0.09, "iron": 0.02, "iron_depth": 20, "gold": 0.0, "gold_depth": 99, "copper": 0.05, "copper_depth": 4, "amethyst": 0.0, "amethyst_depth": 99, "diamond": 0.0, "diamond_depth": 99,
		"cost": 5000,
		"requires": [{"mined": "석탄", "count": 50}, {"mine": 0, "percent": 10}]},
	{"name": "붉은 광맥", "stage": 1, "width": 108, "height": 76, "caves": 0.38,
		"coal": 0.07, "iron": 0.06, "iron_depth": 10, "gold": 0.0, "gold_depth": 99, "copper": 0.04, "copper_depth": 5, "amethyst": 0.006, "amethyst_depth": 30, "diamond": 0.0, "diamond_depth": 99,
		"cost": 15000,
		"requires": [{"pickaxe": 2}, {"mined": "석탄", "count": 100}, {"mined": "철광석", "count": 20}]},
	{"name": "녹슨 갱도", "stage": 1, "width": 116, "height": 76, "caves": 0.34,
		"coal": 0.06, "iron": 0.08, "iron_depth": 15, "gold": 0.0, "gold_depth": 99, "copper": 0.06, "copper_depth": 4, "amethyst": 0.008, "amethyst_depth": 28, "diamond": 0.0, "diamond_depth": 99,
		"cost": 15000,
		"requires": [{"pickaxe": 2}, {"mined": "철광석", "count": 60}, {"mine": 3, "percent": 10}]},
	{"name": "메아리 동굴", "stage": 1, "width": 120, "height": 82, "caves": 0.26,
		"coal": 0.06, "iron": 0.07, "iron_depth": 12, "gold": 0.01, "gold_depth": 45, "copper": 0.02, "copper_depth": 6, "amethyst": 0.025, "amethyst_depth": 18, "diamond": 0.0, "diamond_depth": 99,
		"cost": 15000,
		"requires": [{"pickaxe": 2}, {"mined": "철광석", "count": 120}, {"mined": "돌", "count": 600}]},
	{"name": "황금 계곡", "stage": 2, "width": 120, "height": 88, "caves": 0.36,
		"coal": 0.05, "iron": 0.05, "iron_depth": 10, "gold": 0.03, "gold_depth": 20, "copper": 0.02, "copper_depth": 6, "amethyst": 0.01, "amethyst_depth": 25, "diamond": 0.002, "diamond_depth": 50,
		"cost": 40000,
		"requires": [{"pickaxe": 3}, {"mined": "철광석", "count": 200}, {"mined": "금광석", "count": 5}]},
	{"name": "어둠 광맥", "stage": 2, "width": 130, "height": 92, "caves": 0.30,
		"coal": 0.05, "iron": 0.05, "iron_depth": 10, "gold": 0.045, "gold_depth": 25, "copper": 0.0, "copper_depth": 99, "amethyst": 0.03, "amethyst_depth": 20, "diamond": 0.003, "diamond_depth": 45,
		"cost": 40000,
		"requires": [{"pickaxe": 3}, {"mined": "금광석", "count": 40}, {"mine": 6, "percent": 10}]},
	{"name": "왕의 금광", "stage": 2, "width": 130, "height": 96, "caves": 0.34,
		"coal": 0.04, "iron": 0.04, "iron_depth": 10, "gold": 0.06, "gold_depth": 18, "copper": 0.02, "copper_depth": 6, "amethyst": 0.012, "amethyst_depth": 22, "diamond": 0.004, "diamond_depth": 45,
		"cost": 40000,
		"requires": [{"pickaxe": 3}, {"mined": "금광석", "count": 100}, {"mine": 7, "percent": 15}]},
	{"name": "심연", "stage": 3, "width": 150, "height": 115, "caves": 0.28,
		"coal": 0.06, "iron": 0.07, "iron_depth": 10, "gold": 0.07, "gold_depth": 25, "copper": 0.0, "copper_depth": 99, "amethyst": 0.025, "amethyst_depth": 20, "diamond": 0.008, "diamond_depth": 40,
		"cost": 100000,
		"requires": [{"pickaxe": 4}, {"mined": "금광석", "count": 250}, {"mined": "돌", "count": 3000}]},
]

## 광산마다 다른 모습 (이름에 맞는 컨셉)
##   dirt / stone / cave / sky : 흙·돌 색, 캐낸 자리 뒤 동굴 벽 색, 하늘 색(없으면 기본)
##   pattern : 돌 무늬 (plain 보통 / rough 거친 / layers 가로 지층 / strata 비스듬한 띠 / marble 대리석 / crystal 수정 박힘)
##   hills : 땅 높낮이 / valley : 가운데가 깊게 파인 계곡
##   caves : 동굴 모양 (normal 보통 / wind 옆으로 길쭉 / caverns 거대한 동굴 / worms 구불구불한 굴)
##   shape : 미리 파여 있는 구조물 (trail 오솔길 / rusty 버려진 갱도 / hall 대리석 회랑 / abyss 낭떠러지)
##   decor : 동굴 장식 (beams 버팀목 / rails 레일 / roots 뿌리 / stalactites 종유석 / crystals 수정 / mushrooms 빛나는 버섯 / fossils 화석 / lamps 금 등불)
##   accent : 수정·버섯·무늬 색
const GEN_VERSION := 2            # 지형 생성 방식이 바뀌면 올림 (예전 기록은 새 지형으로 바꿈)
const LOOKS: Array[Dictionary] = [
	{"desc": "언덕 아래로 오래된 오솔길이 나 있는 평범한 갱도", "dirt": Color(0.52, 0.36, 0.22), "stone": Color(0.5, 0.5, 0.53),
		"cave": Color(0.17, 0.12, 0.09), "pattern": "plain", "hills": 3.0, "caves": "normal", "shape": "trail",
		"decor": ["beams", "roots", "stalactites"], "accent": Color(1, 0.8, 0.4)},
	{"desc": "울퉁불퉁한 언덕 속, 그을린 듯 거무스름한 바위에 석탄이 가득", "dirt": Color(0.4, 0.3, 0.2), "stone": Color(0.35, 0.34, 0.36),
		"cave": Color(0.09, 0.08, 0.08), "pattern": "rough", "hills": 7.0, "caves": "normal", "shape": "",
		"decor": ["stalactites", "beams"], "accent": Color(0.2, 0.2, 0.2)},
	{"desc": "바람이 지나간 듯 옆으로 길게 뚫린 굴", "dirt": Color(0.62, 0.52, 0.38), "stone": Color(0.62, 0.66, 0.72),
		"cave": Color(0.2, 0.23, 0.3), "sky": Color(0.62, 0.82, 0.98), "pattern": "layers", "hills": 3.0, "caves": "wind", "shape": "",
		"decor": ["stalactites", "roots"], "accent": Color(0.85, 0.95, 1.0)},
	{"desc": "붉은 띠가 비스듬히 지나가는 철의 광맥", "dirt": Color(0.62, 0.3, 0.2), "stone": Color(0.58, 0.38, 0.34),
		"cave": Color(0.2, 0.08, 0.06), "sky": Color(0.95, 0.72, 0.55), "pattern": "strata", "hills": 4.0, "caves": "normal", "shape": "",
		"decor": ["crystals", "stalactites"], "accent": Color(1, 0.35, 0.3)},
	{"desc": "옛 광부들이 파다 버린 갱도와 녹슨 레일이 남아 있는 곳", "dirt": Color(0.48, 0.34, 0.22), "stone": Color(0.5, 0.45, 0.4),
		"cave": Color(0.15, 0.1, 0.07), "pattern": "rough", "hills": 3.0, "caves": "normal", "shape": "rusty",
		"decor": ["beams", "rails", "stalactites"], "accent": Color(0.75, 0.45, 0.25)},
	{"desc": "소리가 울릴 만큼 거대한 동굴에 푸른 수정이 자라는 곳", "dirt": Color(0.4, 0.38, 0.42), "stone": Color(0.42, 0.48, 0.6),
		"cave": Color(0.07, 0.09, 0.17), "pattern": "crystal", "hills": 3.0, "caves": "caverns", "shape": "",
		"decor": ["crystals", "stalactites"], "accent": Color(0.45, 0.8, 1.0)},
	{"desc": "깊게 파인 계곡 아래로 금빛 사암층이 겹겹이 쌓인 곳", "dirt": Color(0.86, 0.72, 0.45), "stone": Color(0.74, 0.62, 0.42),
		"cave": Color(0.26, 0.18, 0.08), "sky": Color(0.98, 0.84, 0.6), "pattern": "layers", "hills": 3.0, "valley": 10.0, "caves": "normal", "shape": "",
		"decor": ["fossils", "stalactites"], "accent": Color(1, 0.85, 0.4)},
	{"desc": "구불구불한 굴 속에 빛나는 버섯이 자라는 어두운 광맥", "dirt": Color(0.3, 0.25, 0.3), "stone": Color(0.32, 0.28, 0.4),
		"cave": Color(0.05, 0.03, 0.08), "sky": Color(0.42, 0.36, 0.58), "pattern": "rough", "hills": 4.0, "caves": "worms", "shape": "",
		"decor": ["mushrooms", "stalactites"], "accent": Color(0.8, 0.45, 1.0)},
	{"desc": "옛 왕국이 파 들어간 대리석 회랑과 굵은 금맥", "dirt": Color(0.55, 0.45, 0.32), "stone": Color(0.76, 0.74, 0.7),
		"cave": Color(0.22, 0.17, 0.1), "pattern": "marble", "hills": 3.0, "caves": "normal", "shape": "hall",
		"decor": ["lamps", "stalactites"], "accent": Color(1, 0.82, 0.3)},
	{"desc": "끝이 보이지 않는 낭떠러지와 깊은 어둠, 그리고 청록빛 수정", "dirt": Color(0.25, 0.22, 0.25), "stone": Color(0.22, 0.23, 0.3),
		"cave": Color(0.02, 0.02, 0.05), "sky": Color(0.3, 0.22, 0.36), "pattern": "crystal", "hills": 5.0, "caves": "caverns", "shape": "abyss",
		"decor": ["crystals", "stalactites"], "accent": Color(0.3, 1.0, 0.85)},
]

const STAGE_NAMES: Array[String] = ["얕은 광산", "중간 광산", "깊은 광산", "심층 광산"]
const STAGE_COLORS: Array[Color] = [Color(0.6, 0.85, 0.5), Color(0.95, 0.65, 0.45), Color(1.0, 0.82, 0.3), Color(0.75, 0.55, 1.0)]
const PICKAXE_NAMES := {1: "나무 곡괭이", 2: "돌 곡괭이", 3: "철 곡괭이", 4: "금 곡괭이", 5: "다이아몬드 곡괭이"}


## 광산 정보로 그 광산의 모습 찾기
static func look_of(info: Dictionary) -> Dictionary:
	for i in LIST.size():
		if LIST[i]["name"] == info.get("name", ""):
			return LOOKS[i]
	return LOOKS[0]


static func look(index: int) -> Dictionary:
	return LOOKS[clampi(index, 0, LOOKS.size() - 1)]


static func count() -> int:
	return LIST.size()


static func get_info(index: int) -> Dictionary:
	return LIST[clampi(index, 0, LIST.size() - 1)]


## "3번 광산 · 바람 굴"
static func title(index: int) -> String:
	return "%d번 광산 · %s" % [index + 1, get_info(index)["name"]]


## 주로 나오는 광물 설명
static func ores_text(index: int) -> String:
	var info := get_info(index)
	var ores: Array[String] = ["석탄"]
	if info["copper"] > 0.0:
		ores.append("구리광석")
	if info["iron"] >= 0.03:
		ores.append("철광석 많음")
	elif info["iron"] > 0.0:
		ores.append("철광석 조금")
	if info["gold"] >= 0.03:
		ores.append("금광석 많음")
	elif info["gold"] > 0.0:
		ores.append("금광석 조금")
	if info["amethyst"] > 0.0:
		ores.append("자수정")
	if info["diamond"] > 0.0:
		ores.append("다이아몬드")
	return " · ".join(ores)


# ---------- 보물상자 ----------

## 단계별 골드 범위
const TREASURE_COINS: Array[Vector2i] = [Vector2i(50, 150), Vector2i(200, 500), Vector2i(600, 1500), Vector2i(2000, 4000)]
## 대박 상자(전부 두 배)가 나올 확률
const JACKPOT_CHANCE := 0.1


## 보물상자 내용물 정하기 (그 광산에서 나오는 광물만, 깊은 광산일수록 많고 좋음)
## 결과: {"coins": 골드, "items": {아이템 이름: 개수}, "jackpot": 대박 여부}
static func roll_treasure(index: int) -> Dictionary:
	var info := get_info(index)
	var stage: int = info["stage"]
	var range_coins: Vector2i = TREASURE_COINS[stage]
	var items := {}
	items["석탄"] = randi_range(3, 6) * (stage + 1)
	if stage == 0:
		items["돌"] = randi_range(5, 12)
	if info["iron"] > 0.0:
		items["철광석"] = maxi(1, int(round(randi_range(2, 5) * (stage + 1) * minf(1.0, info["iron"] / 0.05))))
	if info["gold"] > 0.0:
		items["금광석"] = maxi(1, int(round(randi_range(2, 4) * stage * minf(1.0, info["gold"] / 0.05))))
	if stage >= 1 and info["iron"] > 0.0:
		items["철 주괴"] = randi_range(1, 2) * stage
	if stage >= 2:
		items["금 주괴"] = randi_range(1, 2) * (stage - 1)
	if info["copper"] > 0.0:
		items["구리광석"] = randi_range(3, 6)
	if info["amethyst"] > 0.0:
		items["자수정"] = randi_range(1, 2) * maxi(1, stage)
	if info["diamond"] > 0.0 and randf() < 0.5:
		items["다이아몬드"] = randi_range(1, stage - 1)

	items["고대 부품"] = randi_range(1, 2) + stage          # 햇살 마을 수리용 특수 재료
	var jackpot := randf() < JACKPOT_CHANCE
	var coins := randi_range(range_coins.x, range_coins.y)
	if jackpot:
		coins *= 2
		for item in items:
			items[item] *= 2
	return {"coins": coins, "items": items, "jackpot": jackpot}
