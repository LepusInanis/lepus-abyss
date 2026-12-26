extends Node
## Music streams from compressed context cues. Seven transient voices share
## immutable mono slices. Two ambience loops crossfade through zero on change.
const Bank := preload("res://modules/audio/bank.gd")
const Settings := preload("res://modules/core/settings.gd")
const Journey := preload("res://modules/game/journey.gd")
const Land := preload("res://modules/world/frontier.gd")
const THEMES := {"menu":preload("res://modules/audio/menu.ogg"),
	"meadow":preload("res://modules/audio/meadow.ogg"),
	"town":preload("res://modules/audio/town.ogg"),
	"danger":preload("res://modules/audio/danger.ogg")}
const VOICES := 7
var cfg: Settings
var score := AudioStreamPlayer.new()
var theme := ""
var score_gain := 0.0
var phrase_pause := 0.0
var threat := 0.0
var beds: Array[AudioStreamPlayer] = []
var weather := ""
var ground := ""
var clips := {}
var voices: Array[AudioStreamPlayer] = []
var timers := {}
var step_dist := 0.0
var surface := ""
var previous := Vector2.INF
var room := ""
var outdoors := true
# One short cue chosen from the existing voice pool. Never hand a looping
# ambience clip to cue(). Ratio is per species and stays fixed between frames.
const CALLS:={"marmot":1.38,"ibex":.83,"crane":1.15,"marten":1.29,"tortoise":.72,"lynx":1.17,
	"heron":.78,"stagbug":1.25,"ray":1.08,"hyena":1.26,"moth":.77,"armadillo":.85,
	"scribe":1.3,"drone":1.36,"root":.68,"brood":.74,"gale":1.34,"ram":.68,
	"harrier":.83,"polyp":1.32,"crab":1.14,"nautilus":.69}
var animal_time := 2.5
var sample_time := 0.0
var game: Journey
var old_health := 0.0
var held := false
var noise := RandomNumberGenerator.new()
var snooze := false
var last_clip := ""
var played := 0
var restarts := 0
var previous_mix := -1
var log_event := Callable()
# Session-only A/B switches. Never persist or override a user's mixer values.
var probe := "normal"
var delay_until := 0
var bed_since := [0,0]
var record := Callable()

# Keep routing immutable during playback. In Godot 4.7 updating the player's
# volume queues a replacement set of per-playback bus details every frame.
# Dedicated buses let us fade without swapping the mixer's live routes.
const CHANNELS := [&"LepusScore", &"LepusGround", &"LepusWeather"]
var channels: Array[int] = []
var gains: Array[float] = [-1.0, -1.0, -1.0]

func open_channels() -> void:
	for name_id: StringName in CHANNELS:
		var index := AudioServer.get_bus_index(name_id)
		if index<0:
			index = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(index,name_id)
			AudioServer.set_bus_send(index,&"Master")
		channels.append(index)
		fade(channels.size()-1,0.0)

func fade(i: int, gain: float) -> void:
	if gains[i]!=gain:
		gains[i]=gain
		AudioServer.set_bus_volume_db(channels[i],linear_to_db(gain) if gain>0 else -100.0)


func set_probe(mode: String) -> void:
	probe=mode
	delay_until=Time.get_ticks_msec()+6000 if mode=="delay" and game else 0
	if mode in ["silent","no_beds","delay"]:
		for player in beds:
			player.stop()
			player.stream=null
			fade(beds.find(player)+1,0.0)
		bed_since=[0,0]
	if mode in ["silent","no_music"]:
		score.stop()
		score.stream=null
		score_gain=0
		if channels: fade(0,0.0)
		theme=""
	if mode=="silent":
		for player in voices:
			player.stop()
			player.stream=null
		timers.clear()
	previous_mix=-1

func _ready() -> void:
	name = "Soundscape"
	add_to_group("local_soundscape")
	cfg = get_parent().settings
	var source := preload("res://modules/audio/bank.wav")
	var bytes := source.data
	for id: String in Bank.INDEX:
		if source.stereo or source.format!=AudioStreamWAV.FORMAT_16_BITS:
			push_error("Lepus audio bank requires PCM16. Reimport with compress/mode=0.")
			break
		var part: Array = Bank.INDEX[id]
		var cue := AudioStreamWAV.new()
		cue.format = AudioStreamWAV.FORMAT_16_BITS
		cue.mix_rate = source.mix_rate
		var pcm := bytes.slice(2*part[0],2*(part[0]+part[1]))
		if pcm.size()!=2*part[1] or not pcm:
			push_error("Invalid PCM16 slice: "+id)
			continue
		if part[1]>2*source.mix_rate:
			# 4.7.2 mixes through loop_end inclusively when the boundary
			# falls inside a resampler block. Keep the period, but make
			# frame N valid and identical to frame 0 for wrap interpolation.
			pcm.append_array(pcm.slice(0,2))
			cue.loop_mode = AudioStreamWAV.LOOP_FORWARD
			cue.loop_end = part[1]
		cue.data = pcm
		clips[id] = cue
	open_channels()
	score.bus=CHANNELS[0]
	add_child(score)
	score.finished.connect(func() -> void: phrase_pause = noise.randf_range(6,14))
	for i in VOICES+2:
		var player := AudioStreamPlayer.new()
		if i<2: player.bus=CHANNELS[i+1]
		add_child(player)
		if i<2:
			beds.append(player)
		else:
			voices.append(player)

func cue(id: String, gain: float=1.0, speed: float=1.0, channel: String="fx") -> bool:
	if probe=="silent" or snooze or cfg.volume==0 or gain<=0 or timers.get(id,0)>0 or id not in clips or clips[id].loop_end>0:
		return false
	if not cfg.mix[channel]:
		return false
	for voice in voices:
		if voice.playing:
			continue
		voice.stream = clips[id]
		voice.pitch_scale = speed*noise.randf_range(.944,1.057)
		voice.volume_linear = clampf(gain,0,1)*.104*cfg.mix[channel]/4.0
		voice.play()
		last_clip = id
		played += 1
		timers[id] = .14 if channel=="ui" else .075
		return true
	return false

func danger() -> void:
	threat = 9.0
	phrase_pause = 0.0

func impact(wood: bool, final: bool) -> void:
	cue("wood" if wood else "stone",1,.87 if final else 1.0)
	if final:
		cue("crack")

func craft(id: String) -> void:
	match id:
		"load","strike","mold","move","flip": cue("metal")
		"cool","pour","quench","serve","wash","pot": cue("splash")
		"heat","reheat","fuel","simmer": cue("cast",.9,.64)
		"slice","saw","grind","carve","fit","haft","staff": cue("blade",.77,.76)
		"knap": cue("stone")
		"claim": cue("pickup")
		"clamp","split","join","bind","seat": cue("wood")
		_: cue("cloth",.8)

func monitor(dt: float, state: Journey, screen: String) -> void:
	if game!=state:
		game = state
		delay_until = Time.get_ticks_msec()+6000 if state and probe=="delay" else 0
		previous = Vector2.INF
		old_health = game.vitals.health if game else 0.0
		threat = 0
		sample_time = 0.0
		room = ""
		outdoors = true
	if not game:
		ground = ""
		weather = ""
		return
	if game.vitals.health<old_health-.1:
		cue("hurt")
	old_health = game.vitals.health
	if game.encounter.warning>=0 or game.encounter.target>=0:
		danger()
	if screen=="fish":
		if not held and game.line.phase=="wait":
			cue("cast")
		if game.line.phase=="fight" and (get_parent().ui.reeling or Input.is_action_pressed("reel")) and cue("reel",.6):
			timers["reel"] = .30
	held = screen=="fish"
	var here := game.visit.point() if game.visit else game.position
	var inside := game.visit.walk.room if game.visit else ""
	if here.is_finite() and (screen=="play" or screen=="visit"):
		if outdoors!=(game.visit==null) or room!=inside:
			room = inside
			outdoors = not game.visit
			cue("door")
			previous = Vector2.INF
		if previous.is_finite() and here.distance_to(previous)<1.6:
			step_dist += here.distance_to(previous)
		if step_dist>=.94:
			step_dist = 0.0
			match surface:
				"stone": cue("stone",.47,.62)
				"planks": cue("wood",.58,.85)
				"sand": cue("cloth",.54,.85)
				_: cue("step",.62)
			if game.cargo.worn.size()>1:
				cue("cloth",.27)
		previous = here
	else:
		previous = Vector2.INF
	sample_time -= dt
	animal_time -= dt
	if sample_time>0:
		return
	sample_time = .42
	if game.visit:
		surface = "planks" if inside else "stone"
		ground = "town"
		weather = "fire" if game.visit.station("fire") else ""
		return
	var site := game.island.biome(here)
	var ruin:bool = game.island.land.region(here)==7 or game.depths.active!=""
	var town:bool = game.island.land.protected(here) and not game.depths.active
	surface = "stone" if site=="Горы" or ruin or town else ("sand" if site=="Побережье" else "grass")
	ground = "town" if town else ("cave" if ruin else {"Лес":"forest","Побережье":"water"}.get(site,"wind"))
	weather = "fire" if game.by_fire() else ("rain" if game.island.forecast(here,game.clock,cfg.weather)==2 else "")
	if animal_time<=0:
		animal_time = noise.randf_range(3.4,7.8)
		var nearest := 17.0
		var rate:=1.
		var sound := ""
		for a in game.ecology.animals:
			if a.absent>0 or a.state=="sleep" or a.fish:
				continue
			var d := here.distance_to(a.pos)
			if d>=nearest:
				continue
			sound = "bird" if a.bird else {"rabbit":"cloth","wolf":"howl","fox":"bark","deer":"bark"}.get(a.kind,game.ecology.Frontier.ROLES.get(a.kind,{}).get("sound","growl"))
			rate=CALLS.get(a.kind,1.)
			nearest = d
		if sound:
			cue(sound,.76*(1-nearest/17),rate,"world")

func play_theme(delta: float, wanted: String) -> void:
	if theme!=wanted:
		score_gain = move_toward(score_gain,0.0,delta*.24)
		if score_gain==0:
			score.stop()
			theme = wanted
			phrase_pause = 0.0
			if log_event.is_valid():
				log_event.call("music",theme)
			score.stream = THEMES[theme]
	else:
		phrase_pause -= delta
		if not score.playing and phrase_pause<=0.0 and cfg.mix.music>0:
			score.play()
			restarts += 1
		score_gain = move_toward(score_gain,.29 if score.playing else 0.0,delta*.16)
	fade(0,score_gain*cfg.mix.music/4.0)

func ambience(i: int, key: String, delta: float) -> void:
	var player := beds[i]
	var asset: AudioStreamWAV = clips.get(key)
	var goal: float = .060*cfg.mix.world/4.0
	if asset!=player.stream:
		fade(i+1,move_toward(gains[i+1],0.0,delta*.053))
		if gains[i+1]<.0001:
			player.stop()
			player.stream = asset
			bed_since[i]=0
	elif asset:
		if not player.playing:
			player.play()
			bed_since[i]=Time.get_ticks_msec()
			if record.is_valid():
				record.call("ambient_start",{"bed":i,"clip":key,"frames":asset.loop_end,
					"rate":asset.mix_rate,"period_ms":roundi(1000.0*asset.loop_end/asset.mix_rate),"probe":probe})
		fade(i+1,move_toward(gains[i+1],goal,delta*.053))

func metrics() -> Dictionary:
	var count := 0
	for voice in voices:
		count += int(voice.playing)
	return {"players":get_child_count(),"playing_fx":count,"cues":played,"last_cue":last_clip,
		"music":theme,"score_playing":score.playing,"starts":restarts,"paused":snooze,
		"probe":probe,"bed_start_ms":bed_since,"ambient":[ground,weather],"beds_playing":int(beds[0].playing)+int(beds[1].playing),
		"master":cfg.volume,"channels":cfg.mix,"mix_rate":AudioServer.get_mix_rate(),
		"cooldowns":timers.size()}

func _process(delta: float) -> void:
	if snooze or probe=="silent":
		return
	# Zero volume must isolate actual playback, not only mute the output bus.
	# The Android system routes the default device. Do not enumerate or reset
	# native drivers during gameplay, especially on focus/headset changes.
	var mix := (int(cfg.mix.music>0) | int(cfg.mix.world>0)<<1 | int(cfg.mix.fx>0)<<2 | int(cfg.mix.ui>0)<<3) if cfg.volume else 0
	if probe=="no_music":
		mix &= ~1
	if mix!=previous_mix:
		if not (mix & 1):
			score.stop()
			score.stream=null
			theme=""
			score_gain=0.0
			fade(0,0.0)
		if not (mix & 2):
			for bed in beds:
				bed.stop()
				bed.stream=null
				fade(beds.find(bed)+1,0.0)
		if not mix:
			for voice in voices:
				voice.stop()
				voice.stream=null
			game=null
			previous=Vector2.INF
			timers.clear()
		previous_mix=mix
	if not mix:
		return
	var dt := minf(.18,delta)
	threat = maxf(0,threat-dt)
	for key: String in timers:
		timers[key] = maxf(0,timers[key]-dt)
	monitor(dt,get_parent().game,get_parent().screen)
	if mix & 1:
		play_theme(dt,"menu" if not game else ("danger" if threat>0 else ("town" if ground=="town" else "meadow")))
	if mix & 2 and probe!="no_beds" and Time.get_ticks_msec()>=delay_until:
		ambience(0,ground,dt)
		ambience(1,weather,dt)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_RESUMED:
		snooze = what==NOTIFICATION_APPLICATION_PAUSED
		for child: Node in get_children():
			if child is AudioStreamPlayer:
				child.stream_paused = snooze

func _exit_tree()->void:
	for voice in get_children():
		if voice is AudioStreamPlayer:
			voice.stream_paused=false
			voice.stop()
			voice.stream=null
	game=null
