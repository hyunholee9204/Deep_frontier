# 배경음악과 효과음 (자동 로드: 어디서든 Sound.xxx 로 접근)
#
# 배경음악: res://audio/music/ 폴더에 아래 이름으로 음원 파일을 넣으면 자동으로 재생 (.ogg / .mp3 / .wav)
#   title   - 타이틀 화면, 설정, 이어하기·새 게임 슬롯 선택, 캐릭터 만들기
#   village - 마을, 내 집
#   mine    - 광산
# 같은 곡이 이어지는 장면(마을 -> 집)에서는 끊기지 않고 계속 재생되고, 곡이 바뀔 때는 부드럽게 교차 재생
# 모든 곡은 끝나면 처음부터 무한 반복
#
# 효과음: 외부 파일 없이 코드로 직접 합성 (곡괭이로 흙·돌·광석을 때리는 소리, 부서지는 소리, 블록 놓는 소리 등)
extends Node

const MUSIC_DIR := "res://audio/music/"
const EXTENSIONS: Array[String] = ["ogg", "mp3", "wav"]
const FADE_TIME := 1.2
const SILENT_DB := -40.0
const RATE := 22050          # 효과음 합성 샘플레이트
const SFX_VOICES := 8        # 동시에 낼 수 있는 효과음 수

var _music_players: Array[AudioStreamPlayer] = []
var _active := 0              # 지금 재생 중인 음악 플레이어 (0 또는 1)
var _current_track := ""
var _missing_warned := {}

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _sounds := {}             # 효과음 이름 -> AudioStreamWAV


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # 일시정지 메뉴에서도 음악 유지
	_setup_buses()
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_db = SILENT_DB
		player.finished.connect(_on_music_finished.bind(player))
		add_child(player)
		_music_players.append(player)
	for i in SFX_VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_sfx_players.append(player)
	_build_sounds()
	Game.apply_settings()
	get_tree().node_added.connect(_on_node_added)     # 새로 생기는 모든 버튼에 소리 연결       # 새로 만든 음악·효과음 버스에 음량 설정 적용


# 음악(Music)과 효과음(SFX) 버스를 만들어 따로 음량 조절 (둘 다 전체 음량 Master를 거침)
func _setup_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")


# ---------- 배경음악 ----------

## 곡 재생 ("title" / "village" / "mine"). 이미 그 곡이면 그대로 둠
func play_music(track: String) -> void:
	if track == _current_track:
		return
	_current_track = track
	var stream := _load_track(track)
	var old := _music_players[_active]
	_active = 1 - _active
	var new := _music_players[_active]

	# 이전 곡은 작아지면서 멈추고, 동시에 새 곡은 커지면서 시작 (교차 재생)
	if old.playing:
		var fade_out := create_tween()
		fade_out.tween_property(old, "volume_db", SILENT_DB, FADE_TIME)
		fade_out.tween_callback(old.stop)
	if stream != null:
		new.stream = stream
		new.volume_db = SILENT_DB
		new.play()
		create_tween().tween_property(new, "volume_db", 0.0, FADE_TIME)


func stop_music() -> void:
	play_music("")


func _load_track(track: String) -> AudioStream:
	if track == "":
		return null
	for ext in EXTENSIONS:
		var path := MUSIC_DIR + track + "." + ext
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
				stream.loop = true          # 끝나면 이어서 처음부터
			return stream
	if not _missing_warned.has(track):
		_missing_warned[track] = true
		print("배경음악 파일 없음: %s%s.ogg (또는 .mp3 / .wav)" % [MUSIC_DIR, track])
	return null


# 반복 설정이 없는 형식(.wav 등)은 끝나면 다시 재생
func _on_music_finished(player: AudioStreamPlayer) -> void:
	if player == _music_players[_active] and _current_track != "":
		player.play()


# ---------- 효과음 ----------

## 효과음 재생. pitch: 음 높이 배율 (자연스럽게 매번 조금씩 달라짐)
func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not _sounds.has(sound):
		return
	var player := _sfx_players[_next_voice]
	_next_voice = (_next_voice + 1) % _sfx_players.size()
	player.stream = _sounds[sound]
	player.pitch_scale = pitch * randf_range(0.93, 1.07)
	player.volume_db = volume_db
	player.play()


func _build_sounds() -> void:
	# 흙 때리는 소리: 묵직하고 부드러운 "퍽"
	_sounds["hit_dirt"] = _synth(0.15, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.08)
		return noise * 1.6 * exp(-t * 35.0) + sin(TAU * 85.0 * t) * 0.7 * exp(-t * 30.0))

	# 돌 때리는 소리: 단단한 "깡"
	_sounds["hit_stone"] = _synth(0.14, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.55)
		return noise * 0.45 * exp(-t * 90.0) \
			+ sin(TAU * 1750.0 * t) * 0.32 * exp(-t * 45.0) \
			+ sin(TAU * 2650.0 * t) * 0.18 * exp(-t * 55.0) \
			+ sin(TAU * 120.0 * t) * 0.4 * exp(-t * 40.0))

	# 광석 때리는 소리: "깡" + 맑게 울리는 "띵"
	_sounds["hit_ore"] = _synth(0.35, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.55)
		return noise * 0.4 * exp(-t * 90.0) \
			+ sin(TAU * 1750.0 * t) * 0.25 * exp(-t * 45.0) \
			+ sin(TAU * 3300.0 * t) * 0.2 * exp(-t * 11.0) \
			+ sin(TAU * 4950.0 * t) * 0.1 * exp(-t * 14.0) \
			+ sin(TAU * 120.0 * t) * 0.35 * exp(-t * 40.0))

	# 블록이 부서지는 소리: 부드럽게 "툭" 빠지고 작은 돌 조각이 "또르륵" 떨어짐
	_sounds["break"] = _synth(0.3, func(t: float, s: Array) -> float:
		s[1] += TAU * (60.0 + 110.0 * exp(-t * 14.0)) / RATE    # 살짝 내려가는 낮은 "툭"
		var thump := sin(s[1]) * 0.5 * exp(-t * 16.0)
		var dust := _lowpass(s, 0, randf_range(-1, 1), 0.05) * 0.9 * exp(-t * 20.0)   # 아주 둔한 흙먼지
		var pebbles := 0.0
		for drop in [[0.05, 820.0], [0.1, 640.0], [0.16, 930.0], [0.21, 720.0]]:   # [떨어지는 시간, 음 높이]
			var dt: float = t - drop[0]
			if dt > 0.0:
				pebbles += sin(TAU * drop[1] * dt) * 0.09 * exp(-dt * 90.0)
		return thump + dust + pebbles)

	# 블록 놓는 소리: 짧은 "툭"
	_sounds["place"] = _synth(0.1, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.15)
		return sin(TAU * 150.0 * t) * 0.7 * exp(-t * 40.0) + noise * 0.8 * exp(-t * 60.0))

	# 곡괭이가 부서지는 소리: "빠직" + 내려가는 울림
	_sounds["tool_break"] = _synth(0.5, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.4)
		s[1] += TAU * (900.0 * exp(-t * 4.0)) / RATE          # 점점 낮아지는 음의 위상
		return noise * 0.9 * exp(-t * 9.0) + sin(s[1]) * 0.35 * exp(-t * 5.0))

	# 보물상자 팡파르: "도-미-솔-도" 종소리 화음이 올라가고 반짝이는 높은 소리
	_sounds["treasure"] = _synth(1.3, func(t: float, _s: Array) -> float:
		var value := 0.0
		var notes := [[0.0, 523.25], [0.09, 659.25], [0.18, 783.99], [0.27, 1046.5]]
		for note in notes:
			var dt: float = t - note[0]
			if dt >= 0.0:
				var f: float = note[1]
				value += (sin(TAU * f * dt) + 0.35 * sin(TAU * f * 2.0 * dt) + 0.15 * sin(TAU * f * 3.01 * dt)) \
					* 0.16 * exp(-dt * 3.2)
		for sparkle in [[0.36, 2093.0], [0.46, 2637.0], [0.56, 3136.0]]:
			var dt: float = t - sparkle[0]
			if dt >= 0.0:
				value += sin(TAU * sparkle[1] * dt) * 0.08 * exp(-dt * 9.0)
		return value)

	# 버튼에 마우스 올리기: 아주 짧고 가벼운 "틱"
	_sounds["ui_hover"] = _synth(0.04, func(t: float, _s: Array) -> float:
		return sin(TAU * 1500.0 * t) * 0.25 * exp(-t * 90.0))

	# 버튼 누르기: 나무를 두드리는 듯한 "톡"
	_sounds["ui_click"] = _synth(0.09, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.3)
		return sin(TAU * 880.0 * t) * 0.35 * exp(-t * 55.0) + sin(TAU * 1320.0 * t) * 0.18 * exp(-t * 70.0) \
			+ noise * 0.25 * exp(-t * 120.0))

	# 너무 단단해서 튕겨 나가는 소리: 둔한 "텅"
	_sounds["deny"] = _synth(0.12, func(t: float, _s: Array) -> float:
		return sin(TAU * 220.0 * t) * 0.5 * exp(-t * 35.0) + sin(TAU * 330.0 * t) * 0.25 * exp(-t * 45.0))

	# 사고팔 때 동전 소리: "짤랑" (높은 금속음 두 번)
	_sounds["coin"] = _synth(0.4, func(t: float, _s: Array) -> float:
		var v := sin(TAU * 1870.0 * t) * 0.3 * exp(-t * 14.0) + sin(TAU * 2810.0 * t) * 0.15 * exp(-t * 20.0)
		if t > 0.07:
			var u := t - 0.07
			v += sin(TAU * 2490.0 * u) * 0.28 * exp(-u * 12.0) + sin(TAU * 3740.0 * u) * 0.12 * exp(-u * 18.0)
		return v)

	# ---------- 던전 ----------
	# 검 휘두르기: 바람 가르는 "휙"
	_sounds["swing"] = _synth(0.16, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.15 + t * 3.0)
		return noise * 1.3 * sin(PI * t / 0.16))

	# 몬스터를 맞힘: 짧고 단단한 "퍽"
	_sounds["monster_hit"] = _synth(0.12, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.25)
		return noise * 1.4 * exp(-t * 45.0) + sin(TAU * (180.0 - t * 600.0) * t) * 0.6 * exp(-t * 30.0))

	# 몬스터가 쓰러짐: 낮아지는 "뿅"
	_sounds["monster_die"] = _synth(0.3, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.1)
		return sin(TAU * (520.0 - t * 1100.0) * t) * 0.4 * exp(-t * 9.0) + noise * 0.6 * exp(-t * 18.0))

	# 내가 맞음: 둔탁한 "쿵"
	_sounds["hurt"] = _synth(0.22, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.06)
		return sin(TAU * 110.0 * t) * 0.8 * exp(-t * 16.0) + noise * 1.5 * exp(-t * 20.0))

	# 물약 마시기: 올라가는 "뽀로롱"
	_sounds["potion"] = _synth(0.45, func(t: float, _s: Array) -> float:
		var f := 500.0 + 900.0 * t
		return sin(TAU * f * t) * 0.3 * exp(-t * 5.0) * (0.6 + 0.4 * sin(TAU * 18.0 * t)))

	# 구르기: 가벼운 "슥"
	_sounds["dodge"] = _synth(0.14, func(t: float, s: Array) -> float:
		return _lowpass(s, 0, randf_range(-1, 1), 0.08) * 1.1 * sin(PI * t / 0.14))

	# 문 닫힘/열림: 무거운 쇠문 "쿵"
	_sounds["door"] = _synth(0.4, func(t: float, s: Array) -> float:
		var noise := _lowpass(s, 0, randf_range(-1, 1), 0.04)
		return sin(TAU * 70.0 * t) * 0.9 * exp(-t * 9.0) + noise * 1.6 * exp(-t * 12.0) + sin(TAU * 340.0 * t) * 0.12 * exp(-t * 14.0))

	# 숫돌에 칼 갈기: 쇠가 긁히는 "치익"
	_sounds["grind"] = _synth(0.2, func(t: float, s: Array) -> float:
		var noise := randf_range(-1, 1) - _lowpass(s, 0, randf_range(-1, 1), 0.2)
		return (noise * 0.5 + sin(TAU * 3100.0 * t) * 0.12 * sin(TAU * 37.0 * t)) * sin(PI * t / 0.2))

	# 동물 쓰다듬기: 높고 귀여운 "삐용"
	_sounds["pet"] = _synth(0.22, func(t: float, _s: Array) -> float:
		return sin(TAU * (700.0 + 900.0 * t) * t) * 0.28 * sin(PI * t / 0.22))

	# 몬스터가 나타남 / 쏘기
	_sounds["spawn"] = _synth(0.35, func(t: float, _s: Array) -> float:
		return sin(TAU * (200.0 + t * 500.0) * t) * 0.25 * sin(PI * t / 0.35))
	_sounds["shoot"] = _synth(0.15, func(t: float, s: Array) -> float:
		return sin(TAU * (900.0 - t * 3000.0) * t) * 0.25 * exp(-t * 18.0) + _lowpass(s, 0, randf_range(-1, 1), 0.3) * 0.3 * exp(-t * 30.0))


# 버튼에 마우스를 올리면 "틱", 누르면 "톡"
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		button.mouse_entered.connect(func():
			if not button.disabled:
				play("ui_hover", 1.0, -8.0))
		button.pressed.connect(func(): play("ui_click", 1.0, -3.0))


## 소리 합성: gen(시간, 상태 배열) -> -1~1 값을 duration초 동안 이어 붙여 16비트 소리로 만듦
func _synth(duration: float, gen: Callable) -> AudioStreamWAV:
	var count := int(RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var state := [0.0, 0.0]      # 필터·위상 등 소리마다 기억할 값
	for i in count:
		var t := float(i) / RATE
		var value: float = gen.call(t, state)
		var fade := minf(1.0, float(count - i) / (RATE * 0.01))   # 끝에서 "틱" 소리 안 나게
		data.encode_s16(i * 2, int(clampf(value * fade, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


## 간단한 저역 통과 필터 (값이 작을수록 둔하고 낮은 소리)
static func _lowpass(state: Array, slot: int, input: float, amount: float) -> float:
	state[slot] += amount * (input - state[slot])
	return state[slot]
