# 건축 블록 목록과 그림
# 블록마다 번호(목록 순서)가 타일 번호가 됨 -> 새 블록은 항상 목록 "끝"에 추가해야 저장된 건축물이 안 깨짐
#   name  : 이름 (가방에 들어가는 아이템 이름)
#   cat   : 상점 카테고리
#   price : 1개 가격 (-1 = 팔지 않음, 땅 블록)
#   style : 그림 모양 / color, color2 : 주 색, 보조 색
#   solid : false면 통과 가능 (꽃, 울타리, 깃발, 랜턴)
class_name BuildBlocks

const TILE := 16
## 블록이 아닌 상품 (설비): 이름, 가격, 설명
const SHOP_EXTRAS := {
	"설비": [{"name": "용광로", "price": 800, "kind": "2x2칸 설비 · 블록을 구워 새 블록으로"}],
}
const CATEGORIES: Array[String] = ["기본", "벽돌·석재", "목재", "색 블록", "유리·창", "지붕", "금속", "장식", "자연", "가구"]

const LIST: Array[Dictionary] = [
	{"name": "흙", "cat": "기본", "price": 2, "style": "dirt", "color": Color(0.48, 0.32, 0.19)},
	{"name": "돌", "cat": "기본", "price": 3, "style": "stone", "color": Color(0.45, 0.45, 0.48)},
	{"name": "붉은 벽돌", "cat": "벽돌·석재", "price": 6, "style": "brick", "color": Color(0.66, 0.27, 0.2), "color2": Color(0.8, 0.74, 0.66)},
	{"name": "흰 벽돌", "cat": "벽돌·석재", "price": 6, "style": "brick", "color": Color(0.92, 0.9, 0.85), "color2": Color(0.62, 0.6, 0.57)},
	{"name": "회색 벽돌", "cat": "벽돌·석재", "price": 6, "style": "brick", "color": Color(0.55, 0.55, 0.57), "color2": Color(0.32, 0.32, 0.34)},
	{"name": "노란 벽돌", "cat": "벽돌·석재", "price": 6, "style": "brick", "color": Color(0.88, 0.74, 0.42), "color2": Color(0.6, 0.48, 0.3)},
	{"name": "석재 벽돌", "cat": "벽돌·석재", "price": 7, "style": "stone_brick", "color": Color(0.58, 0.58, 0.6)},
	{"name": "조약돌", "cat": "벽돌·석재", "price": 5, "style": "cobble", "color": Color(0.52, 0.52, 0.54)},
	{"name": "매끈한 돌", "cat": "벽돌·석재", "price": 6, "style": "smooth", "color": Color(0.68, 0.68, 0.7)},
	{"name": "대리석", "cat": "벽돌·석재", "price": 15, "style": "marble", "color": Color(0.95, 0.94, 0.92)},
	{"name": "사암", "cat": "벽돌·석재", "price": 6, "style": "sand", "color": Color(0.9, 0.8, 0.58)},
	{"name": "흑요석", "cat": "벽돌·석재", "price": 20, "style": "smooth", "color": Color(0.16, 0.12, 0.22)},
	{"name": "참나무 판자", "cat": "목재", "price": 4, "style": "plank", "color": Color(0.7, 0.52, 0.32)},
	{"name": "자작나무 판자", "cat": "목재", "price": 4, "style": "plank", "color": Color(0.88, 0.8, 0.6)},
	{"name": "짙은 판자", "cat": "목재", "price": 5, "style": "plank", "color": Color(0.4, 0.26, 0.15)},
	{"name": "붉은 판자", "cat": "목재", "price": 5, "style": "plank", "color": Color(0.6, 0.28, 0.22)},
	{"name": "참나무 통나무", "cat": "목재", "price": 5, "style": "log", "color": Color(0.45, 0.32, 0.18)},
	{"name": "자작나무 통나무", "cat": "목재", "price": 5, "style": "log", "color": Color(0.9, 0.88, 0.82), "color2": Color(0.2, 0.2, 0.2)},
	{"name": "흰색 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.95, 0.95, 0.95)},
	{"name": "밝은 회색 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.7, 0.7, 0.72)},
	{"name": "회색 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.4, 0.41, 0.44)},
	{"name": "검정 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.12, 0.12, 0.14)},
	{"name": "빨강 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.82, 0.2, 0.2)},
	{"name": "주황 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.95, 0.5, 0.15)},
	{"name": "노랑 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.97, 0.82, 0.2)},
	{"name": "연두 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.55, 0.82, 0.25)},
	{"name": "초록 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.22, 0.55, 0.25)},
	{"name": "하늘 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.45, 0.75, 0.95)},
	{"name": "청록 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.15, 0.6, 0.6)},
	{"name": "파랑 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.2, 0.32, 0.8)},
	{"name": "보라 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.52, 0.28, 0.75)},
	{"name": "자주 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.75, 0.25, 0.6)},
	{"name": "분홍 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.95, 0.6, 0.72)},
	{"name": "갈색 블록", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.45, 0.3, 0.18)},
	{"name": "투명 유리", "cat": "유리·창", "price": 8, "style": "glass", "color": Color(0.85, 0.95, 1.0)},
	{"name": "하늘 유리", "cat": "유리·창", "price": 8, "style": "glass", "color": Color(0.5, 0.75, 1.0)},
	{"name": "초록 유리", "cat": "유리·창", "price": 8, "style": "glass", "color": Color(0.5, 0.9, 0.55)},
	{"name": "노란 유리", "cat": "유리·창", "price": 8, "style": "glass", "color": Color(1.0, 0.88, 0.45)},
	{"name": "나무 창문", "cat": "유리·창", "price": 12, "style": "window", "color": Color(0.5, 0.33, 0.18)},
	{"name": "흰 창문", "cat": "유리·창", "price": 12, "style": "window", "color": Color(0.92, 0.92, 0.9)},
	{"name": "붉은 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.7, 0.26, 0.2)},
	{"name": "파란 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.28, 0.38, 0.62)},
	{"name": "초록 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.28, 0.5, 0.3)},
	{"name": "검은 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.2, 0.2, 0.24)},
	{"name": "짚 지붕", "cat": "지붕", "price": 4, "style": "thatch", "color": Color(0.85, 0.7, 0.38)},
	{"name": "철 블록", "cat": "금속", "price": 30, "style": "metal", "color": Color(0.8, 0.82, 0.86)},
	{"name": "금 블록", "cat": "금속", "price": 120, "style": "metal", "color": Color(1.0, 0.8, 0.25)},
	{"name": "구리 블록", "cat": "금속", "price": 20, "style": "metal", "color": Color(0.85, 0.5, 0.3)},
	{"name": "책장", "cat": "장식", "price": 15, "style": "bookshelf", "color": Color(0.5, 0.33, 0.18)},
	{"name": "잎사귀 블록", "cat": "장식", "price": 4, "style": "leaves", "color": Color(0.3, 0.58, 0.28)},
	{"name": "잔디 블록", "cat": "장식", "price": 4, "style": "grass", "color": Color(0.36, 0.63, 0.3), "color2": Color(0.48, 0.32, 0.19)},
	{"name": "조명 블록", "cat": "장식", "price": 20, "style": "light", "color": Color(1.0, 0.9, 0.55)},
	{"name": "꽃", "cat": "장식", "price": 3, "style": "flower", "color": Color(1, 0.45, 0.55), "solid": false},
	{"name": "울타리", "cat": "장식", "price": 4, "style": "fence", "color": Color(0.62, 0.47, 0.3), "solid": false},
	{"name": "깃발", "cat": "장식", "price": 10, "style": "banner", "color": Color(0.82, 0.2, 0.2), "solid": false},
	{"name": "랜턴", "cat": "장식", "price": 15, "style": "lantern", "color": Color(1.0, 0.85, 0.45), "solid": false},
	# 건축 부지의 땅 (팔지 않음, 부술 수 없음)
	{"name": "부지 잔디", "cat": "", "price": -1, "style": "grass", "color": Color(0.36, 0.63, 0.3), "color2": Color(0.48, 0.32, 0.19)},
	{"name": "부지 흙", "cat": "", "price": -1, "style": "dirt", "color": Color(0.45, 0.3, 0.18)},
	{"name": "부지 기반암", "cat": "", "price": -1, "style": "smooth", "color": Color(0.15, 0.15, 0.17)},
	# ---- 추가 블록 (반드시 목록 끝에 추가: 이미 지은 건축물의 블록 번호가 바뀌지 않도록) ----
	{"name": "이끼 낀 돌", "cat": "벽돌·석재", "price": 7, "style": "mossy", "color": Color(0.5, 0.52, 0.5), "color2": Color(0.35, 0.55, 0.3)},
	{"name": "금 간 석재 벽돌", "cat": "벽돌·석재", "price": 7, "style": "cracked", "color": Color(0.58, 0.58, 0.6)},
	{"name": "화강암", "cat": "벽돌·석재", "price": 6, "style": "speckle", "color": Color(0.66, 0.45, 0.4), "color2": Color(0.42, 0.28, 0.25)},
	{"name": "섬록암", "cat": "벽돌·석재", "price": 6, "style": "speckle", "color": Color(0.85, 0.85, 0.85), "color2": Color(0.42, 0.42, 0.44)},
	{"name": "안산암", "cat": "벽돌·석재", "price": 6, "style": "speckle", "color": Color(0.52, 0.52, 0.52), "color2": Color(0.38, 0.38, 0.4)},
	{"name": "현무암", "cat": "벽돌·석재", "price": 8, "style": "pillar", "color": Color(0.28, 0.28, 0.32)},
	{"name": "붉은 사암", "cat": "벽돌·석재", "price": 6, "style": "sand", "color": Color(0.8, 0.45, 0.28)},
	{"name": "검은 벽돌", "cat": "벽돌·석재", "price": 7, "style": "brick", "color": Color(0.22, 0.2, 0.22), "color2": Color(0.42, 0.4, 0.4)},
	{"name": "대리석 기둥", "cat": "벽돌·석재", "price": 18, "style": "pillar", "color": Color(0.95, 0.94, 0.92)},
	{"name": "석재 기둥", "cat": "벽돌·석재", "price": 10, "style": "pillar", "color": Color(0.6, 0.6, 0.62)},
	{"name": "붉은 테라코타", "cat": "벽돌·석재", "price": 7, "style": "terracotta", "color": Color(0.65, 0.35, 0.25)},
	{"name": "노란 테라코타", "cat": "벽돌·석재", "price": 7, "style": "terracotta", "color": Color(0.8, 0.6, 0.3)},
	{"name": "푸른 테라코타", "cat": "벽돌·석재", "price": 7, "style": "terracotta", "color": Color(0.35, 0.45, 0.6)},
	{"name": "흰 테라코타", "cat": "벽돌·석재", "price": 7, "style": "terracotta", "color": Color(0.85, 0.78, 0.7)},
	{"name": "벚나무 판자", "cat": "목재", "price": 5, "style": "plank", "color": Color(0.88, 0.62, 0.62)},
	{"name": "아카시아 판자", "cat": "목재", "price": 5, "style": "plank", "color": Color(0.75, 0.42, 0.22)},
	{"name": "회색 판자", "cat": "목재", "price": 5, "style": "plank", "color": Color(0.5, 0.48, 0.46)},
	{"name": "정글 판자", "cat": "목재", "price": 5, "style": "plank", "color": Color(0.68, 0.48, 0.36)},
	{"name": "대나무", "cat": "목재", "price": 5, "style": "bamboo", "color": Color(0.72, 0.78, 0.38)},
	{"name": "짙은 통나무", "cat": "목재", "price": 5, "style": "log", "color": Color(0.28, 0.2, 0.12)},
	{"name": "벚나무 통나무", "cat": "목재", "price": 5, "style": "log", "color": Color(0.4, 0.25, 0.25)},
	{"name": "파스텔 분홍", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.98, 0.78, 0.84)},
	{"name": "파스텔 하늘", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.72, 0.86, 0.98)},
	{"name": "파스텔 민트", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.7, 0.93, 0.82)},
	{"name": "파스텔 노랑", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.99, 0.93, 0.66)},
	{"name": "파스텔 보라", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.82, 0.74, 0.95)},
	{"name": "파스텔 살구", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.99, 0.8, 0.66)},
	{"name": "파스텔 라임", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.84, 0.95, 0.62)},
	{"name": "파스텔 연회색", "cat": "색 블록", "price": 6, "style": "concrete", "color": Color(0.85, 0.85, 0.87)},
	{"name": "빨간 유리", "cat": "유리·창", "price": 8, "style": "glass", "color": Color(1, 0.5, 0.5)},
	{"name": "보라 유리", "cat": "유리·창", "price": 8, "style": "glass", "color": Color(0.75, 0.55, 1)},
	{"name": "검은 유리", "cat": "유리·창", "price": 8, "style": "glass", "color": Color(0.25, 0.25, 0.3)},
	{"name": "스테인드글라스", "cat": "유리·창", "price": 25, "style": "stained", "color": Color(0.3, 0.25, 0.2)},
	{"name": "짙은 창문", "cat": "유리·창", "price": 12, "style": "window", "color": Color(0.25, 0.18, 0.12)},
	{"name": "철창", "cat": "유리·창", "price": 10, "style": "bars", "color": Color(0.4, 0.42, 0.45), "solid": false},
	{"name": "주황 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.85, 0.48, 0.2)},
	{"name": "보라 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.45, 0.3, 0.55)},
	{"name": "갈색 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.45, 0.3, 0.2)},
	{"name": "흰 기와", "cat": "지붕", "price": 6, "style": "roof", "color": Color(0.9, 0.88, 0.84)},
	{"name": "청동 지붕", "cat": "지붕", "price": 10, "style": "roof", "color": Color(0.35, 0.62, 0.55)},
	{"name": "슬레이트", "cat": "지붕", "price": 7, "style": "roof", "color": Color(0.35, 0.38, 0.42)},
	{"name": "다이아몬드 블록", "cat": "금속", "price": 300, "style": "gem", "color": Color(0.55, 0.9, 0.95)},
	{"name": "에메랄드 블록", "cat": "금속", "price": 250, "style": "gem", "color": Color(0.3, 0.85, 0.45)},
	{"name": "루비 블록", "cat": "금속", "price": 250, "style": "gem", "color": Color(0.9, 0.2, 0.3)},
	{"name": "청동 블록", "cat": "금속", "price": 25, "style": "metal", "color": Color(0.7, 0.55, 0.3)},
	{"name": "녹슨 철 블록", "cat": "금속", "price": 15, "style": "rust", "color": Color(0.6, 0.4, 0.28)},
	{"name": "노란 꽃", "cat": "장식", "price": 3, "style": "flower", "color": Color(1, 0.85, 0.25), "solid": false},
	{"name": "파란 꽃", "cat": "장식", "price": 3, "style": "flower", "color": Color(0.45, 0.6, 1), "solid": false},
	{"name": "화분", "cat": "장식", "price": 8, "style": "pot", "color": Color(0.7, 0.4, 0.25), "solid": false},
	{"name": "덩굴", "cat": "장식", "price": 4, "style": "vines", "color": Color(0.3, 0.55, 0.28), "solid": false},
	{"name": "쇠사슬", "cat": "장식", "price": 6, "style": "chain", "color": Color(0.5, 0.5, 0.55), "solid": false},
	{"name": "횃불", "cat": "장식", "price": 8, "style": "torch", "color": Color(1, 0.6, 0.2), "solid": false},
	{"name": "사다리", "cat": "장식", "price": 6, "style": "ladder", "color": Color(0.6, 0.42, 0.25), "solid": false},
	{"name": "흰 울타리", "cat": "장식", "price": 4, "style": "fence", "color": Color(0.92, 0.92, 0.9), "solid": false},
	{"name": "파란 깃발", "cat": "장식", "price": 10, "style": "banner", "color": Color(0.25, 0.4, 0.85), "solid": false},
	{"name": "초록 깃발", "cat": "장식", "price": 10, "style": "banner", "color": Color(0.25, 0.65, 0.3), "solid": false},
	{"name": "빨간 커튼", "cat": "장식", "price": 10, "style": "curtain", "color": Color(0.75, 0.2, 0.22), "solid": false},
	{"name": "시계", "cat": "장식", "price": 30, "style": "clock", "color": Color(0.5, 0.33, 0.18)},
	{"name": "그림 액자", "cat": "장식", "price": 25, "style": "painting", "color": Color(0.65, 0.5, 0.2)},
	{"name": "모래", "cat": "자연", "price": 3, "style": "sand", "color": Color(0.92, 0.85, 0.6)},
	{"name": "자갈", "cat": "자연", "price": 3, "style": "gravel", "color": Color(0.55, 0.53, 0.5)},
	{"name": "눈", "cat": "자연", "price": 4, "style": "snow", "color": Color(0.97, 0.98, 1)},
	{"name": "얼음", "cat": "자연", "price": 6, "style": "ice", "color": Color(0.7, 0.88, 1)},
	{"name": "물", "cat": "자연", "price": 5, "style": "water", "color": Color(0.25, 0.5, 0.9), "solid": false},
	{"name": "용암", "cat": "자연", "price": 15, "style": "lava", "color": Color(1, 0.45, 0.1)},
	{"name": "선인장", "cat": "자연", "price": 6, "style": "cactus", "color": Color(0.3, 0.6, 0.3)},
	{"name": "호박", "cat": "자연", "price": 8, "style": "pumpkin", "color": Color(0.92, 0.55, 0.15)},
	{"name": "수박", "cat": "자연", "price": 8, "style": "melon", "color": Color(0.35, 0.65, 0.3)},
	{"name": "건초 더미", "cat": "자연", "price": 5, "style": "hay", "color": Color(0.88, 0.75, 0.35)},
	{"name": "벚꽃잎 블록", "cat": "자연", "price": 6, "style": "leaves", "color": Color(0.95, 0.68, 0.78)},
	{"name": "가을 잎 블록", "cat": "자연", "price": 5, "style": "leaves", "color": Color(0.9, 0.5, 0.2)},
	{"name": "이끼 블록", "cat": "자연", "price": 4, "style": "dirt", "color": Color(0.35, 0.52, 0.26)},
	{"name": "버섯", "cat": "자연", "price": 4, "style": "mushroom", "color": Color(0.85, 0.2, 0.2), "solid": false},
	{"name": "나무 문 (위)", "cat": "가구", "price": 10, "style": "door_top", "color": Color(0.55, 0.35, 0.2), "solid": false},
	{"name": "나무 문 (아래)", "cat": "가구", "price": 10, "style": "door_bottom", "color": Color(0.55, 0.35, 0.2), "solid": false},
	{"name": "장식 상자", "cat": "가구", "price": 15, "style": "chest", "color": Color(0.55, 0.33, 0.15)},
	{"name": "나무통", "cat": "가구", "price": 8, "style": "barrel", "color": Color(0.55, 0.35, 0.18)},
	{"name": "벽난로", "cat": "가구", "price": 30, "style": "fireplace", "color": Color(0.55, 0.4, 0.35)},
	{"name": "탁자", "cat": "가구", "price": 12, "style": "table", "color": Color(0.6, 0.42, 0.25), "solid": false},
	{"name": "의자", "cat": "가구", "price": 8, "style": "chair", "color": Color(0.6, 0.42, 0.25), "solid": false},
	{"name": "스탠드 조명", "cat": "가구", "price": 18, "style": "lamp_stand", "color": Color(1, 0.88, 0.55), "solid": false},
	# ---- 용광로에서만 얻는 블록 (cat "용광로", price 0 = 상점에서 팔지 않음) ----
	{"name": "어도비 벽돌", "cat": "용광로", "price": 0, "style": "adobe", "color": Color(0.82, 0.62, 0.42)},
	{"name": "무늬 유리", "cat": "용광로", "price": 0, "style": "pattern_glass", "color": Color(0.75, 0.9, 1.0)},
	{"name": "광택 석판", "cat": "용광로", "price": 0, "style": "polished", "color": Color(0.7, 0.72, 0.76)},
	{"name": "그을린 벽돌", "cat": "용광로", "price": 0, "style": "charred", "color": Color(0.22, 0.17, 0.16), "color2": Color(1.0, 0.45, 0.15)},
	{"name": "유약 타일", "cat": "용광로", "price": 0, "style": "glazed", "color": Color(0.92, 0.92, 0.88)},
	{"name": "노란 유약 테라코타", "cat": "용광로", "price": 0, "style": "glazed_terra", "color": Color(0.95, 0.75, 0.25), "color2": Color(0.98, 0.95, 0.85)},
	{"name": "푸른 유약 테라코타", "cat": "용광로", "price": 0, "style": "glazed_terra", "color": Color(0.25, 0.45, 0.8), "color2": Color(0.9, 0.95, 1.0)},
	{"name": "붉은 유약 테라코타", "cat": "용광로", "price": 0, "style": "glazed_terra", "color": Color(0.75, 0.22, 0.2), "color2": Color(0.98, 0.88, 0.8)},
	{"name": "금박 대리석", "cat": "용광로", "price": 0, "style": "gold_marble", "color": Color(0.96, 0.95, 0.92), "color2": Color(1.0, 0.8, 0.25)},
	{"name": "숯 블록", "cat": "용광로", "price": 0, "style": "charcoal", "color": Color(0.12, 0.1, 0.1), "color2": Color(1.0, 0.42, 0.12)},
	{"name": "조각 사암", "cat": "용광로", "price": 0, "style": "carved_sand", "color": Color(0.9, 0.8, 0.58)},
	{"name": "조각 대리석", "cat": "용광로", "price": 0, "style": "carved_marble", "color": Color(0.95, 0.94, 0.92), "color2": Color(0.75, 0.72, 0.7)},
	{"name": "조각 석재", "cat": "용광로", "price": 0, "style": "carved_stone", "color": Color(0.6, 0.6, 0.62)},
	{"name": "빛나는 흑요석", "cat": "용광로", "price": 0, "style": "glow_obsidian", "color": Color(0.14, 0.1, 0.2), "color2": Color(0.75, 0.4, 1.0)},
	{"name": "마그마 블록", "cat": "용광로", "price": 0, "style": "magma", "color": Color(0.25, 0.12, 0.08), "color2": Color(1.0, 0.5, 0.1)},
	{"name": "황금 유리", "cat": "용광로", "price": 0, "style": "gold_glass", "color": Color(1.0, 0.85, 0.4), "color2": Color(1.0, 0.75, 0.2)},
	{"name": "서리 유리", "cat": "용광로", "price": 0, "style": "frosted", "color": Color(0.88, 0.94, 0.98)},
	{"name": "바다 유리", "cat": "용광로", "price": 0, "style": "glass", "color": Color(0.4, 0.85, 0.8)},
	{"name": "청빙", "cat": "용광로", "price": 0, "style": "blue_ice", "color": Color(0.45, 0.68, 0.98)},
	{"name": "테라조", "cat": "용광로", "price": 0, "style": "terrazzo", "color": Color(0.9, 0.88, 0.84)},
	{"name": "광택 화강암", "cat": "용광로", "price": 0, "style": "polished", "color": Color(0.68, 0.46, 0.4)},
	{"name": "광택 섬록암", "cat": "용광로", "price": 0, "style": "polished", "color": Color(0.88, 0.88, 0.88)},
	{"name": "광택 안산암", "cat": "용광로", "price": 0, "style": "polished", "color": Color(0.55, 0.55, 0.56)},
	{"name": "철판", "cat": "용광로", "price": 0, "style": "tread_plate", "color": Color(0.7, 0.72, 0.76)},
	{"name": "강철 블록", "cat": "용광로", "price": 0, "style": "steel", "color": Color(0.32, 0.34, 0.38)},
	{"name": "녹청 구리", "cat": "용광로", "price": 0, "style": "oxidized", "color": Color(0.35, 0.65, 0.58), "color2": Color(0.75, 0.48, 0.3)},
	{"name": "금 타일", "cat": "용광로", "price": 0, "style": "gold_tile", "color": Color(1.0, 0.8, 0.25)},
	{"name": "점토 벽돌", "cat": "용광로", "price": 0, "style": "clay_brick", "color": Color(0.72, 0.38, 0.28), "color2": Color(0.85, 0.75, 0.65)},
	{"name": "그을린 판자", "cat": "용광로", "price": 0, "style": "charred_wood", "color": Color(0.15, 0.12, 0.11), "color2": Color(0.35, 0.25, 0.2)},
	{"name": "구운 대나무", "cat": "용광로", "price": 0, "style": "bamboo", "color": Color(0.5, 0.4, 0.22)},
	{"name": "초록 유약 테라코타", "cat": "용광로", "price": 0, "style": "glazed_terra", "color": Color(0.25, 0.6, 0.35), "color2": Color(0.92, 0.98, 0.9)},
	{"name": "보라 유약 테라코타", "cat": "용광로", "price": 0, "style": "glazed_terra", "color": Color(0.5, 0.3, 0.7), "color2": Color(0.96, 0.92, 1.0)},
]

static var _texture: ImageTexture
static var _ids := {}          # 이름 -> 번호


static func count() -> int:
	return LIST.size()


static func id_of(block_name: String) -> int:
	if _ids.is_empty():
		for i in LIST.size():
			_ids[LIST[i]["name"]] = i
	return _ids.get(block_name, -1)


## 건축 부지에 놓을 수 있는 블록인지 (땅 블록 제외)
static func has_name(block_name: String) -> bool:
	var id := id_of(block_name)
	return id >= 0 and int(LIST[id]["price"]) >= 0


static func get_info(id: int) -> Dictionary:
	return LIST[id]


static func is_solid(id: int) -> bool:
	return LIST[id].get("solid", true)


## 미니맵에 칠할 대표 색
static func map_color(id: int) -> Color:
	var info := LIST[id]
	var c: Color = info["color"]
	return Color(c, 1.0)


## 상점에서 파는 블록 번호 목록 (카테고리별)
static func ids_in(category: String) -> Array[int]:
	var result: Array[int] = []
	for i in LIST.size():
		if LIST[i]["cat"] == category:
			result.append(i)
	return result


# ---------- 용광로 ----------

## 용광로 레시피: 재료 + 연료(석탄) -> 결과 블록, time = 한 묶음 굽는 시간(초)
const FURNACE_RECIPES: Array[Dictionary] = [
	{"input": {"흙": 4}, "fuel": 1, "output": "어도비 벽돌", "count": 4, "time": 8.0},
	{"input": {"모래": 4}, "fuel": 1, "output": "무늬 유리", "count": 4, "time": 10.0},
	{"input": {"돌": 4}, "fuel": 1, "output": "광택 석판", "count": 4, "time": 10.0},
	{"input": {"붉은 벽돌": 4}, "fuel": 1, "output": "그을린 벽돌", "count": 4, "time": 12.0},
	{"input": {"흰 테라코타": 4}, "fuel": 2, "output": "유약 타일", "count": 4, "time": 15.0},
	{"input": {"노란 테라코타": 4}, "fuel": 1, "output": "노란 유약 테라코타", "count": 4, "time": 12.0},
	{"input": {"푸른 테라코타": 4}, "fuel": 1, "output": "푸른 유약 테라코타", "count": 4, "time": 12.0},
	{"input": {"붉은 테라코타": 4}, "fuel": 1, "output": "붉은 유약 테라코타", "count": 4, "time": 12.0},
	{"input": {"대리석": 2, "금 주괴": 1}, "fuel": 1, "output": "금박 대리석", "count": 2, "time": 20.0},
	{"input": {"참나무 통나무": 2}, "fuel": 0, "output": "숯 블록", "count": 2, "time": 8.0},
	{"input": {"사암": 4}, "fuel": 1, "output": "조각 사암", "count": 4, "time": 10.0},
	{"input": {"대리석": 4}, "fuel": 1, "output": "조각 대리석", "count": 4, "time": 14.0},
	{"input": {"석재 벽돌": 4}, "fuel": 1, "output": "조각 석재", "count": 4, "time": 10.0},
	{"input": {"흑요석": 2}, "fuel": 2, "output": "빛나는 흑요석", "count": 2, "time": 18.0},
	{"input": {"흑요석": 1, "용암": 1}, "fuel": 1, "output": "마그마 블록", "count": 2, "time": 15.0},
	{"input": {"모래": 4, "금 주괴": 1}, "fuel": 2, "output": "황금 유리", "count": 4, "time": 20.0},
	{"input": {"투명 유리": 4}, "fuel": 1, "output": "서리 유리", "count": 4, "time": 10.0},
	{"input": {"모래": 4, "하늘 블록": 1}, "fuel": 1, "output": "바다 유리", "count": 4, "time": 12.0},
	{"input": {"얼음": 4}, "fuel": 1, "output": "청빙", "count": 4, "time": 12.0},
	{"input": {"자갈": 4, "흰색 블록": 2}, "fuel": 1, "output": "테라조", "count": 4, "time": 12.0},
	{"input": {"화강암": 4}, "fuel": 1, "output": "광택 화강암", "count": 4, "time": 10.0},
	{"input": {"섬록암": 4}, "fuel": 1, "output": "광택 섬록암", "count": 4, "time": 10.0},
	{"input": {"안산암": 4}, "fuel": 1, "output": "광택 안산암", "count": 4, "time": 10.0},
	{"input": {"철 주괴": 2}, "fuel": 2, "output": "철판", "count": 4, "time": 16.0},
	{"input": {"철 주괴": 2, "숯 블록": 1}, "fuel": 2, "output": "강철 블록", "count": 2, "time": 22.0},
	{"input": {"구리 블록": 2}, "fuel": 1, "output": "녹청 구리", "count": 2, "time": 14.0},
	{"input": {"금 주괴": 2}, "fuel": 2, "output": "금 타일", "count": 4, "time": 20.0},
	{"input": {"흙": 4, "모래": 2}, "fuel": 1, "output": "점토 벽돌", "count": 4, "time": 12.0},
	{"input": {"참나무 판자": 4}, "fuel": 1, "output": "그을린 판자", "count": 4, "time": 10.0},
	{"input": {"대나무": 4}, "fuel": 1, "output": "구운 대나무", "count": 4, "time": 10.0},
	{"input": {"흰 테라코타": 2, "초록 블록": 2}, "fuel": 1, "output": "초록 유약 테라코타", "count": 4, "time": 14.0},
	{"input": {"흰 테라코타": 2, "보라 블록": 2}, "fuel": 1, "output": "보라 유약 테라코타", "count": 4, "time": 14.0},
	{"input": {"구리 주괴": 1}, "fuel": 1, "output": "구리 블록", "count": 2, "time": 10.0},
]
const FUEL := "석탄"


## 레시피 한 묶음에 필요한 것 전부 (재료 + 석탄)
static func furnace_cost(recipe: Dictionary, batches: int = 1) -> Dictionary:
	var cost := {}
	var input: Dictionary = recipe["input"]
	for item in input:
		cost[item] = int(input[item]) * batches
	if int(recipe["fuel"]) > 0:
		cost[FUEL] = int(cost.get(FUEL, 0)) + int(recipe["fuel"]) * batches
	return cost


# ---------- 그림 (모든 블록을 한 줄짜리 이미지 한 장에 그림) ----------

static func texture() -> ImageTexture:
	if _texture == null:
		var img := Image.create_empty(TILE * LIST.size(), TILE, false, Image.FORMAT_RGBA8)
		for i in LIST.size():
			_paint(img, i)
		_texture = ImageTexture.create_from_image(img)
	return _texture


## 그림 이미지에서 이 블록이 있는 영역
static func region(id: int) -> Rect2:
	return Rect2(id * TILE, 0, TILE, TILE)


## 타일맵용 타일셋 (with_collision: 부딪히는 블록에 충돌 영역)
static func make_tileset(with_collision: bool) -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	if with_collision:
		tile_set.add_physics_layer()
	var source := TileSetAtlasSource.new()
	source.texture = texture()
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)
	var h := TILE / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for i in LIST.size():
		source.create_tile(Vector2i(i, 0))
		if with_collision and is_solid(i):
			var data := source.get_tile_data(Vector2i(i, 0), 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, square)
	return tile_set


static func _paint(img: Image, id: int) -> void:
	var info := LIST[id]
	var c: Color = info["color"]
	var c2: Color = info.get("color2", c.darkened(0.35))
	var ox := id * TILE
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 131 + 7
	var put := func(x: int, y: int, color: Color) -> void:
		if x >= 0 and y >= 0 and x < TILE and y < TILE:
			img.set_pixel(ox + x, y, color)
	var fill := func(color_fn: Callable) -> void:
		for y in TILE:
			for x in TILE:
				put.call(x, y, color_fn.call(x, y))
	var bevel := func(base: Color) -> void:        # 위·왼쪽 밝게, 아래·오른쪽 어둡게
		for i in TILE:
			put.call(i, 0, base.lightened(0.18))
			put.call(0, i, base.lightened(0.12))
			put.call(i, TILE - 1, base.darkened(0.28))
			put.call(TILE - 1, i, base.darkened(0.22))

	match info["style"]:
		"concrete", "smooth":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.05))
			bevel.call(c)
		"dirt":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.18))
			for i in 6:
				put.call(rng.randi_range(1, 14), rng.randi_range(1, 14), c.lightened(0.15))
		"stone":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.15))
			bevel.call(c)
		"brick":
			fill.call(func(x: int, y: int) -> Color:
				var row := y / 4
				var off := 4 if row % 2 else 0
				if y % 4 == 3 or (x + off) % 8 == 7:
					return c2
				return c.darkened(rng.randf() * 0.1))
		"stone_brick":
			fill.call(func(x: int, y: int) -> Color:
				var off := 4 if y >= 8 else 0
				if y % 8 == 7 or (x + off) % 8 == 7:
					return c.darkened(0.35)
				if y % 8 == 0 or (x + off) % 8 == 0:
					return c.lightened(0.12)
				return c.darkened(rng.randf() * 0.08))
		"cobble":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(0.4))
			for i in 9:
				var cx := rng.randi_range(1, 14)
				var cy := rng.randi_range(1, 14)
				var r := rng.randi_range(2, 3)
				var stone := c.darkened(rng.randf() * 0.15)
				for y in range(cy - r, cy + r + 1):
					for x in range(cx - r, cx + r + 1):
						if Vector2(x - cx, y - cy).length() <= r:
							put.call(x, y, stone.lightened(0.12) if y < cy else stone)
		"marble":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.04))
			var y := rng.randi_range(2, 6)
			for x in TILE:
				y = clampi(y + rng.randi_range(-1, 1), 0, 15)
				put.call(x, y, Color(0.72, 0.72, 0.76))
				put.call(x, (y + 8) % TILE, Color(0.8, 0.8, 0.84))
			bevel.call(c)
		"sand":
			fill.call(func(_x: int, y: int) -> Color: return c.darkened(0.12) if y % 5 == 4 else c.darkened(rng.randf() * 0.06))
		"plank":
			fill.call(func(x: int, y: int) -> Color:
				if y % 4 == 3:
					return c.darkened(0.35)
				var seam := 5 if (y / 4) % 2 else 11
				if x == seam:
					return c.darkened(0.25)
				return c.darkened(rng.randf() * 0.08 + (0.06 if (x + y * 3) % 7 == 0 else 0.0)))
		"log":
			fill.call(func(x: int, _y: int) -> Color:
				if info.has("color2") and rng.randf() < 0.12:
					return c2
				return c.darkened(0.2) if x % 4 == 0 else c.darkened(rng.randf() * 0.1))
		"glass":
			fill.call(func(_x: int, _y: int) -> Color: return Color(c, 0.35))
			for i in TILE:
				put.call(i, 0, Color(c.darkened(0.3), 0.9))
				put.call(0, i, Color(c.darkened(0.3), 0.9))
				put.call(i, TILE - 1, Color(c.darkened(0.4), 0.9))
				put.call(TILE - 1, i, Color(c.darkened(0.4), 0.9))
			for i in 5:
				put.call(3 + i, 7 - i, Color(1, 1, 1, 0.7))
				put.call(8 + i, 12 - i, Color(1, 1, 1, 0.45))
		"window":
			fill.call(func(x: int, y: int) -> Color:
				if x <= 1 or y <= 1 or x >= 14 or y >= 14 or x == 7 or x == 8 or y == 7 or y == 8:
					return c
				return Color(0.6, 0.82, 0.97).lerp(Color(0.85, 0.94, 1), float(y % 7) / 7.0))
			bevel.call(c)
		"roof":
			fill.call(func(x: int, y: int) -> Color:
				var row := y / 4
				var off := 2 if row % 2 else 0
				if y % 4 == 3:
					return c.darkened(0.35)
				if (x + off) % 4 == 0:
					return c.darkened(0.18)
				return c.lightened(0.06) if y % 4 == 0 else c)
		"thatch":
			fill.call(func(x: int, y: int) -> Color: return c.darkened(0.25) if (x + y / 2) % 3 == 0 else c.darkened(rng.randf() * 0.12))
		"metal":
			fill.call(func(x: int, y: int) -> Color: return c.lightened(0.15) if x + y < 10 else c.darkened(rng.randf() * 0.05))
			bevel.call(c)
			for p in [Vector2i(2, 2), Vector2i(13, 2), Vector2i(2, 13), Vector2i(13, 13)]:
				put.call(p.x, p.y, c.darkened(0.4))
		"bookshelf":
			fill.call(func(_x: int, y: int) -> Color: return c.darkened(0.3) if y == 7 or y == 15 or y == 0 or y == 8 else c)
			var books := [Color(0.75, 0.25, 0.2), Color(0.25, 0.4, 0.7), Color(0.3, 0.6, 0.3), Color(0.85, 0.7, 0.3), Color(0.55, 0.3, 0.6)]
			for shelf in [1, 9]:
				var x := 1
				while x < 15:
					var bw := rng.randi_range(1, 2)
					var bh := rng.randi_range(4, 6)
					var bc: Color = books[rng.randi() % books.size()]
					for bx in bw:
						for by in bh:
							put.call(x + bx, shelf + 6 - by, bc)
					x += bw + 1
		"leaves":
			fill.call(func(_x: int, _y: int) -> Color:
				var r := rng.randf()
				if r < 0.08:
					return Color(0, 0, 0, 0)
				return c.lightened(0.15) if r > 0.8 else c.darkened(r * 0.25))
		"grass":
			fill.call(func(x: int, y: int) -> Color:
				if y < 3 or (y == 3 and x % 3 != 0) or (y == 4 and x % 5 == 1):
					return c.darkened(rng.randf() * 0.1)
				return c2.darkened(rng.randf() * 0.15))
		"light":
			fill.call(func(x: int, y: int) -> Color:
				var d := Vector2(x - 7.5, y - 7.5).length() / 10.0
				return c.lightened(0.5 - d * 0.5))
			bevel.call(c.darkened(0.2))
		"flower":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in range(8, 16):
				put.call(7, y, Color(0.3, 0.55, 0.28))
			put.call(6, 12, Color(0.35, 0.62, 0.3))
			put.call(8, 11, Color(0.35, 0.62, 0.3))
			for p in [Vector2i(6, 5), Vector2i(8, 5), Vector2i(7, 4), Vector2i(7, 6), Vector2i(6, 7), Vector2i(8, 7)]:
				put.call(p.x, p.y, c)
			put.call(7, 6, Color(1, 0.9, 0.4))
		"fence":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in range(2, 16):
				for x in [2, 3, 12, 13]:
					put.call(x, y, c if x % 2 == 0 else c.darkened(0.2))
			for x in TILE:
				for y in [5, 6, 11, 12]:
					put.call(x, y, c.darkened(0.1))
		"banner":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for x in range(2, 14):
				put.call(x, 0, Color(0.4, 0.3, 0.2))
			for y in range(1, 14):
				for x in range(3, 13):
					if y > 10 and absi(x - 7) < y - 10:
						continue                                    # 아래쪽 V자
					put.call(x, y, c if x > 3 else c.darkened(0.2))
			for x in range(5, 11):
				put.call(x, 5, Color(1, 0.85, 0.3))
		"lantern":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in range(0, 3):
				put.call(7, y, Color(0.25, 0.25, 0.27))
				put.call(8, y, Color(0.25, 0.25, 0.27))
			for y in range(3, 13):
				for x in range(4, 12):
					var edge := x == 4 or x == 11 or y == 3 or y == 12
					put.call(x, y, Color(0.2, 0.2, 0.22) if edge else c.lightened(0.3 - absf(x - 7.5) * 0.06))
		"mossy":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.15))
			bevel.call(c)
			for i in 7:
				var mx := rng.randi_range(0, 13)
				var my := rng.randi_range(0, 13)
				for k in 5:
					put.call(mx + rng.randi_range(0, 2), my + rng.randi_range(0, 2), c2.darkened(rng.randf() * 0.2))
		"cracked":
			fill.call(func(x: int, y: int) -> Color:
				var off := 4 if y >= 8 else 0
				if y % 8 == 7 or (x + off) % 8 == 7:
					return c.darkened(0.35)
				return c.darkened(rng.randf() * 0.08))
			var cx := 3
			for y in range(1, 15):
				cx = clampi(cx + rng.randi_range(-1, 1), 1, 14)
				put.call(cx, y, c.darkened(0.45))
		"speckle":
			fill.call(func(_x: int, _y: int) -> Color:
				var r := rng.randf()
				if r < 0.18:
					return c2
				return c.lightened(0.1) if r > 0.85 else c.darkened(r * 0.1))
		"pillar":
			fill.call(func(x: int, y: int) -> Color:
				if y <= 1 or y >= 14:
					return c.darkened(0.12) if y == 1 or y == 14 else c.lightened(0.1)
				if x % 4 == 0:
					return c.darkened(0.22)
				return c.lightened(0.08) if x % 4 == 1 else c)
		"terracotta":
			fill.call(func(_x: int, y: int) -> Color:
				if y == 0:
					return c.lightened(0.12)
				return c.darkened(0.08) if y >= 14 else c.darkened(rng.randf() * 0.04))
		"bamboo":
			fill.call(func(x: int, y: int) -> Color:
				if x % 5 == 4:
					return c.darkened(0.45)
				if y == 6 or y == 13:
					return c.darkened(0.25)
				return c.lightened(0.1) if x % 5 == 0 else c)
		"stained":
			var panes := [Color(0.9, 0.25, 0.25, 0.7), Color(0.25, 0.45, 0.95, 0.7), Color(0.98, 0.85, 0.3, 0.7), Color(0.3, 0.8, 0.4, 0.7)]
			fill.call(func(x: int, y: int) -> Color:
				if x == 0 or y == 0 or x == 15 or y == 15 or x == 7 or y == 7 or x == y:
					return c
				return panes[(int(x > 7) + int(y > 7) * 2)])
		"bars":
			fill.call(func(x: int, y: int) -> Color:
				if x % 5 == 2 or y == 0 or y == 15:
					return c.lightened(0.1) if x % 5 == 2 else c
				return Color(0, 0, 0, 0))
		"gem":
			fill.call(func(x: int, y: int) -> Color:
				var d := absi(x - 7) + absi(y - 7)
				if d > 9:
					return c.darkened(0.3)
				return c.lightened(0.35) if (x + y) % 6 == 0 else c.lightened(0.1 * (9 - d) / 9.0))
			bevel.call(c)
			put.call(4, 4, Color(1, 1, 1))
			put.call(5, 3, Color(1, 1, 1, 0.7))
		"rust":
			fill.call(func(_x: int, _y: int) -> Color:
				var r := rng.randf()
				return Color(0.55, 0.56, 0.6) if r < 0.25 else c.darkened(r * 0.25))
			bevel.call(c)
		"vines":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for vx in [2, 7, 12]:
				var x: int = vx
				for y in TILE:
					x = clampi(x + rng.randi_range(-1, 1), 0, 15)
					put.call(x, y, c)
					if rng.randf() < 0.35:
						put.call(x + 1, y, c.lightened(0.15))
		"chain":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in TILE:
				if y % 4 == 0 or y % 4 == 3:
					put.call(7, y, c)
					put.call(8, y, c)
				else:
					put.call(6 if (y / 4) % 2 == 0 else 7, y, c.lightened(0.15))
					put.call(9 if (y / 4) % 2 == 0 else 8, y, c.darkened(0.2))
		"torch":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in range(7, 16):
				put.call(7, y, Color(0.45, 0.3, 0.15))
				put.call(8, y, Color(0.38, 0.25, 0.12))
			for p in [Vector2i(7, 3), Vector2i(8, 3), Vector2i(6, 4), Vector2i(7, 4), Vector2i(8, 4), Vector2i(9, 4), Vector2i(7, 5), Vector2i(8, 5), Vector2i(7, 6), Vector2i(8, 6)]:
				put.call(p.x, p.y, c)
			put.call(7, 5, Color(1, 0.95, 0.6))
			put.call(8, 2, Color(1, 0.8, 0.3))
		"ladder":
			fill.call(func(x: int, y: int) -> Color:
				if x == 2 or x == 3 or x == 12 or x == 13:
					return c if x % 2 == 0 else c.darkened(0.2)
				if y % 5 == 2:
					return c.lightened(0.08)
				return Color(0, 0, 0, 0))
		"curtain":
			fill.call(func(x: int, y: int) -> Color:
				if y <= 1:
					return Color(0.75, 0.62, 0.3)
				if x % 4 == 0:
					return c.darkened(0.3)
				return c.lightened(0.1) if x % 4 == 2 else c)
		"clock":
			fill.call(func(_x: int, _y: int) -> Color: return c)
			bevel.call(c)
			for y in range(3, 13):
				for x in range(3, 13):
					if Vector2(x - 7.5, y - 7.5).length() < 5.2:
						put.call(x, y, Color(0.96, 0.93, 0.85))
			for y in range(4, 8):
				put.call(7, y, Color(0.15, 0.15, 0.15))
			for x in range(8, 11):
				put.call(x, 8, Color(0.15, 0.15, 0.15))
			put.call(7, 8, Color(0.8, 0.2, 0.2))
		"painting":
			fill.call(func(x: int, y: int) -> Color:
				if x <= 1 or y <= 1 or x >= 14 or y >= 14:
					return c if (x + y) % 3 else c.lightened(0.25)
				if y > 10 - absi(x - 9) / 2:
					return Color(0.35, 0.55, 0.3)
				return Color(0.55, 0.75, 0.92))
			put.call(5, 5, Color(1, 0.9, 0.5))
			put.call(4, 5, Color(1, 0.9, 0.5))
		"pot":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in range(9, 16):
				for x in range(4, 12):
					put.call(x, y, c.lightened(0.1) if x < 6 else c)
			for x in range(3, 13):
				put.call(x, 9, c.darkened(0.2))
			for p in [Vector2i(7, 3), Vector2i(6, 4), Vector2i(8, 4), Vector2i(5, 5), Vector2i(7, 5), Vector2i(9, 5), Vector2i(6, 6), Vector2i(8, 6), Vector2i(7, 7), Vector2i(7, 8)]:
				put.call(p.x, p.y, Color(0.3, 0.6, 0.3))
		"gravel":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(0.25))
			for i in 22:
				var gx := rng.randi_range(0, 14)
				var gy := rng.randi_range(0, 14)
				var gc := c.lightened(rng.randf_range(-0.15, 0.2))
				put.call(gx, gy, gc)
				put.call(gx + 1, gy, gc)
				put.call(gx, gy + 1, gc.darkened(0.15))
		"snow":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.05))
			bevel.call(c)
			for i in 6:
				put.call(rng.randi_range(1, 14), rng.randi_range(1, 14), Color(0.85, 0.9, 1))
		"ice":
			fill.call(func(_x: int, _y: int) -> Color: return Color(c, 0.75))
			bevel.call(c)
			for i in 6:
				put.call(3 + i, 10 - i, Color(1, 1, 1, 0.8))
			put.call(11, 4, Color(1, 1, 1, 0.8))
			put.call(12, 5, Color(1, 1, 1, 0.6))
		"water":
			fill.call(func(_x: int, y: int) -> Color:
				if y == 0:
					return Color(0.6, 0.8, 1.0, 0.8)
				return Color(c.lightened(0.1) if (y % 5 == 2) else c, 0.55))
		"lava":
			fill.call(func(x: int, y: int) -> Color:
				var v := sin(x * 0.9 + y * 0.4) + sin(y * 1.1 - x * 0.3)
				return Color(1, 0.85, 0.35) if v > 1.2 else (c if v > -0.5 else c.darkened(0.3)))
		"cactus":
			fill.call(func(x: int, y: int) -> Color:
				if x <= 1 or x >= 14:
					return c.darkened(0.25)
				if x % 4 == 1 and y % 3 == 0:
					return Color(0.95, 0.95, 0.8)
				return c.lightened(0.08) if x % 4 == 2 else c)
		"pumpkin":
			fill.call(func(x: int, y: int) -> Color:
				if y <= 1:
					return Color(0.45, 0.55, 0.2) if absi(x - 7) <= 1 else Color(0, 0, 0, 0)
				if x % 4 == 0:
					return c.darkened(0.25)
				return c.lightened(0.1) if x % 4 == 1 else c)
		"melon":
			fill.call(func(x: int, _y: int) -> Color:
				return c.darkened(0.35) if x % 4 == 0 else (c.lightened(0.2) if x % 4 == 2 else c))
			bevel.call(c)
		"hay":
			fill.call(func(x: int, y: int) -> Color:
				if y == 4 or y == 11:
					return Color(0.6, 0.35, 0.15)
				return c.darkened(0.2) if (x + y * 2) % 5 == 0 else c.darkened(rng.randf() * 0.1))
		"mushroom":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in range(9, 16):
				put.call(7, y, Color(0.95, 0.92, 0.85))
				put.call(8, y, Color(0.88, 0.85, 0.78))
			for y in range(4, 9):
				for x in range(3, 13):
					if absf(x - 7.5) <= 5 - (8 - y) * 0.6:
						put.call(x, y, c)
			for p in [Vector2i(5, 6), Vector2i(9, 5), Vector2i(10, 7)]:
				put.call(p.x, p.y, Color(1, 1, 1))
		"door_top", "door_bottom":
			var top: bool = info["style"] == "door_top"
			fill.call(func(x: int, y: int) -> Color:
				if x <= 1 or x >= 14 or (top and y <= 1):
					return c.darkened(0.35)
				if x == 7 or x == 8:
					return c.darkened(0.2)
				if top and y >= 4 and y <= 10 and (x >= 3 and x <= 5 or x >= 10 and x <= 12):
					return Color(0.7, 0.85, 0.95)
				return c.darkened(rng.randf() * 0.06))
			if not top:
				put.call(11, 3, Color(1, 0.85, 0.35))
				put.call(11, 4, Color(0.85, 0.7, 0.25))
		"chest":
			fill.call(func(x: int, y: int) -> Color:
				if x == 0 or x == 15 or y == 0 or y == 15 or y == 6:
					return Color(0.25, 0.14, 0.06)
				if x == 3 or x == 12:
					return Color(0.9, 0.72, 0.28)
				return c.darkened(0.15) if y < 6 else c)
			for p in [Vector2i(7, 6), Vector2i(8, 6), Vector2i(7, 7), Vector2i(8, 7)]:
				put.call(p.x, p.y, Color(1, 0.82, 0.3))
		"barrel":
			fill.call(func(x: int, y: int) -> Color:
				if y == 2 or y == 13:
					return Color(0.35, 0.35, 0.38)
				if x == 0 or x == 15:
					return c.darkened(0.3)
				return c.lightened(0.08) if x % 4 == 1 else (c.darkened(0.15) if x % 4 == 3 else c))
		"fireplace":
			fill.call(func(x: int, y: int) -> Color:
				if y <= 2:
					return c.darkened(0.2)
				if x >= 3 and x <= 12 and y >= 6:
					if y >= 11 and absi(x - 7) <= 3:
						return Color(1, 0.6, 0.15) if (x + y) % 2 else Color(1, 0.85, 0.35)
					return Color(0.12, 0.08, 0.06)
				return c.darkened(0.1) if (x / 4 + y / 3) % 2 else c)
		"table":
			fill.call(func(x: int, y: int) -> Color:
				if y >= 4 and y <= 6:
					return c.lightened(0.08) if y == 4 else c
				if y > 6 and (x == 2 or x == 3 or x == 12 or x == 13):
					return c.darkened(0.2)
				return Color(0, 0, 0, 0))
		"chair":
			fill.call(func(x: int, y: int) -> Color:
				if x >= 3 and x <= 4 and y <= 15:
					return c.darkened(0.15)
				if y >= 8 and y <= 9 and x >= 3 and x <= 12:
					return c
				if y > 9 and (x == 11 or x == 12):
					return c.darkened(0.2)
				if y <= 7 and y % 3 == 1 and x >= 3 and x <= 6:
					return c.lightened(0.1)
				return Color(0, 0, 0, 0))
		"lamp_stand":
			fill.call(func(_x: int, _y: int) -> Color: return Color(0, 0, 0, 0))
			for y in range(6, 15):
				put.call(7, y, Color(0.3, 0.3, 0.32))
			for x in range(5, 11):
				put.call(x, 15, Color(0.3, 0.3, 0.32))
			for y in range(0, 6):
				for x in range(4 - y / 3, 12 + y / 3):
					put.call(x, y, c.darkened(0.1) if y == 5 else c)
		"adobe":
			fill.call(func(x: int, y: int) -> Color:
				var off := 4 if y >= 8 else 0
				if y % 8 == 7 or (x + off) % 8 == 7:
					return c.darkened(0.3)
				if y % 8 == 0 or (x + off) % 8 == 0:
					return c.lightened(0.1)
				return c.darkened(rng.randf() * 0.1))
		"pattern_glass":
			fill.call(func(x: int, y: int) -> Color:
				if (x + y) % 6 == 0 or (x - y + 16) % 6 == 0:
					return Color(c.darkened(0.25), 0.85)
				return Color(c, 0.4))
			bevel.call(Color(c.darkened(0.3), 0.9))
		"polished":
			fill.call(func(x: int, y: int) -> Color:
				if x == 7 or y == 7:
					return c.darkened(0.3)
				var lx := x % 8
				var ly := y % 8
				if lx + ly < 4:
					return c.lightened(0.3)
				return c.lightened(0.08) if lx < ly else c)
		"charred":
			fill.call(func(x: int, y: int) -> Color:
				var off := 4 if (y / 4) % 2 else 0
				if y % 4 == 3 or (x + off) % 8 == 7:
					return Color(0.08, 0.06, 0.06)
				return c.lightened(rng.randf() * 0.08))
			for i in 4:
				put.call(rng.randi_range(1, 14), rng.randi_range(0, 2) * 4 + rng.randi_range(0, 2), c2)
		"glazed":
			var tiles := [Color(0.25, 0.5, 0.85), Color(0.95, 0.75, 0.25), Color(0.3, 0.7, 0.55), Color(0.85, 0.35, 0.35)]
			fill.call(func(x: int, y: int) -> Color:
				if x % 4 == 3 or y % 4 == 3:
					return c
				return tiles[(x / 4 + y / 4 * 3) % tiles.size()].lightened(0.1 if (x % 4 + y % 4) < 2 else 0.0))
		"glazed_terra":
			fill.call(func(x: int, y: int) -> Color:
				var d := Vector2(x - 7.5, y - 7.5)
				var swirl := sin(d.length() * 1.4 + atan2(d.y, d.x) * 2.0)
				if x == 0 or y == 0 or x == 15 or y == 15:
					return c.darkened(0.3)
				return c2 if swirl > 0.55 else (c.lightened(0.12) if swirl > 0.0 else c))
		"gold_marble":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.04))
			var vy := rng.randi_range(3, 6)
			for x in TILE:
				vy = clampi(vy + rng.randi_range(-1, 1), 1, 14)
				put.call(x, vy, c2)
				put.call(x, (vy + 7) % TILE, c2.darkened(0.15))
			bevel.call(c)
		"charcoal":
			fill.call(func(_x: int, _y: int) -> Color: return c.lightened(rng.randf() * 0.08))
			var cx := rng.randi_range(3, 12)
			for y in TILE:
				cx = clampi(cx + rng.randi_range(-1, 1), 1, 14)
				if y % 5 != 4:
					put.call(cx, y, c2 if y % 3 else c2.lightened(0.3))
			bevel.call(c.lightened(0.05))
		"carved_sand", "carved_marble", "carved_stone":
			var line := c2 if info.has("color2") else c.darkened(0.3)
			fill.call(func(x: int, y: int) -> Color:
				if y <= 1 or y >= 14:
					return c.darkened(0.12) if y == 1 or y == 14 else c.lightened(0.08)
				if x == 2 or x == 13 or y == 3 or y == 12:
					return line
				return c.darkened(rng.randf() * 0.05))
			for y in range(5, 11):                                     # 가운데 문양
				for x in range(5, 11):
					if absi(x - 7) + absi(y - 7) == 2 or (x == 7 and y == 7) or (x == 8 and y == 8):
						put.call(x, y, line)
		"glow_obsidian":
			fill.call(func(_x: int, _y: int) -> Color: return c.lightened(rng.randf() * 0.06))
			for i in 3:
				var gx := rng.randi_range(2, 13)
				for y in TILE:
					gx = clampi(gx + rng.randi_range(-1, 1), 1, 14)
					if rng.randf() < 0.7:
						put.call(gx, y, c2.darkened(rng.randf() * 0.3))
			bevel.call(c)
		"magma":
			fill.call(func(x: int, y: int) -> Color:
				var v := sin(x * 1.3 + y * 0.7) * cos(y * 1.1 - x * 0.4)
				if v > 0.55:
					return c2.lightened(0.2)
				return c2.darkened(0.2) if v > 0.35 else c.lightened(rng.randf() * 0.08))
		"gold_glass":
			fill.call(func(x: int, y: int) -> Color:
				if x == 0 or y == 0 or x == 15 or y == 15:
					return c2.darkened(0.2)
				if (x == 4 or x == 11) and (y == 4 or y == 11) or ((x + y) % 7 == 0 and absi(x - y) < 3):
					return c2
				return Color(c, 0.45))
			put.call(3, 3, Color(1, 1, 1, 0.8))
		"frosted":
			fill.call(func(_x: int, _y: int) -> Color: return Color(c.darkened(rng.randf() * 0.08), 0.82))
			for i in TILE:
				put.call(i, 0, Color(1, 1, 1, 0.9))
				put.call(0, i, Color(1, 1, 1, 0.9))
				put.call(i, 15, Color(c.darkened(0.25), 0.9))
				put.call(15, i, Color(c.darkened(0.25), 0.9))
		"blue_ice":
			fill.call(func(x: int, y: int) -> Color:
				if (x + y * 2) % 9 == 0:
					return c.lightened(0.35)
				return c.darkened(rng.randf() * 0.08))
			bevel.call(c)
		"terrazzo":
			fill.call(func(_x: int, _y: int) -> Color: return c.darkened(rng.randf() * 0.03))
			var chips := [Color(0.85, 0.45, 0.35), Color(0.35, 0.5, 0.7), Color(0.4, 0.4, 0.42), Color(0.95, 0.8, 0.4)]
			for i in 14:
				var tx := rng.randi_range(0, 14)
				var ty := rng.randi_range(0, 14)
				var tc: Color = chips[rng.randi() % chips.size()]
				put.call(tx, ty, tc)
				if rng.randf() < 0.5:
					put.call(tx + 1, ty, tc.darkened(0.1))
			bevel.call(c)
		"tread_plate":
			fill.call(func(x: int, y: int) -> Color:
				var on := ((x / 4 + y / 4) % 2 == 0 and (x % 4 == y % 4)) or ((x / 4 + y / 4) % 2 == 1 and (x % 4 == 3 - y % 4))
				return c.lightened(0.25) if on else c.darkened(rng.randf() * 0.06))
			bevel.call(c)
		"steel":
			fill.call(func(x: int, y: int) -> Color:
				if x == 7 or x == 8:
					return c.darkened(0.25)
				return c.lightened(0.1) if y < 3 else c.darkened(rng.randf() * 0.05))
			bevel.call(c)
			for p in [Vector2i(3, 3), Vector2i(12, 3), Vector2i(3, 12), Vector2i(12, 12)]:
				put.call(p.x, p.y, c.lightened(0.35))
				put.call(p.x + 1, p.y + 1, c.darkened(0.4))
		"oxidized":
			fill.call(func(_x: int, _y: int) -> Color:
				var r := rng.randf()
				return c2 if r < 0.12 else (c.lightened(0.15) if r > 0.85 else c.darkened(r * 0.1)))
			bevel.call(c)
		"gold_tile":
			fill.call(func(x: int, y: int) -> Color:
				if x % 8 == 7 or y % 8 == 7:
					return c.darkened(0.35)
				var lx := x % 8
				var ly := y % 8
				return c.lightened(0.3) if lx + ly < 3 else (c.darkened(0.12) if lx + ly > 10 else c))
		"clay_brick":
			fill.call(func(x: int, y: int) -> Color:
				var row := y / 3
				var off := 3 if row % 2 else 0
				if y % 3 == 2 or (x + off) % 6 == 5:
					return c2
				return c.darkened(rng.randf() * 0.12))
		"charred_wood":
			fill.call(func(x: int, y: int) -> Color:
				if y % 4 == 3:
					return Color(0.06, 0.05, 0.05)
				var crack := (x * 3 + y * 7) % 11 == 0
				return c2 if crack else c.lightened(rng.randf() * 0.07))
