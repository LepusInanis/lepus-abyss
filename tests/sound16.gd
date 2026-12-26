extends SceneTree
## Automated audio probes work through the Dummy mixer, not a physical speaker.
const Main := preload("res://main.gd")
var app := Main.new()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.add_child(app)
	app.set_physics_process(false)
	var s := app.sound
	s.set_process(false)
	var original := s.cfg.mix.duplicate()
	var old_volume := s.cfg.volume
	var path := "user://aud-%d.cfg"%randi()
	s.cfg.volume = 4
	s.cfg.mix = {"music":4,"world":4,"fx":4,"ui":4}
	s.cfg.apply_audio()
	assert(s.clips.size()==28)
	assert(s.clips.wood.data!=s.clips.stone.data)
	var pcm := 0
	for id: String in s.Bank.INDEX:
		var clip: AudioStreamWAV = s.clips[id]
		var frames: int = s.Bank.INDEX[id][1]
		var looped := frames>clip.mix_rate*2
		assert(clip.data.size()==2*(frames+int(looped)),id)
		if looped:
			assert(clip.loop_end==frames and clip.loop_end<clip.data.size()/2)
			assert(clip.data.decode_s16(2*frames)==clip.data.decode_s16(0))
		pcm += clip.data.size()
		var bytes := clip.data
		var peak := 0
		for i in range(0,bytes.size(),14):
			peak = maxi(peak,absi(bytes.decode_s16(i)))
		assert(peak>2000 and peak<30000,id)
	for name_id: String in s.THEMES:
		var score: AudioStreamOggVorbis = s.THEMES[name_id]
		assert(score.get_length()>36 and not score.loop)
		var mixer := score.instantiate_playback()
		mixer.start(1.0)
		var sample := mixer.mix_audio(1.0,4096)
		var volume := 0.0
		for pair: Vector2 in sample:
			volume += pair.length_squared()
		assert(volume>1.0,name_id)
		mixer.stop()
		print(name_id," · ",snappedf(score.get_length(),.1)," s · stereo RMS ",snappedf(sqrt(volume/(2*sample.size())),.001))
	await process_frame
	await process_frame
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 3.0
	AudioServer.add_bus_effect(0,capture)
	var idx := AudioServer.get_bus_effect_count(0)-1
	s._process(.1)
	s._process(.1)
	assert(s.theme=="menu" and s.score.playing)
	assert(s.score.bus==s.CHANNELS[0] and s.score.volume_db==0 and s.gains[0]>0)
	assert(s.beds[0].bus==s.CHANNELS[1] and s.beds[1].bus==s.CHANNELS[2])
	assert(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(s.channels[0])),s.gains[0]))
	for key: String in ["wood","stone","metal","block","blade","hurt","step"]:
		assert(s.cue(key))
	assert(not s.cue("bird"))
	for k in 7:
		OS.delay_msec(38)
		await process_frame
	print("Mixer frames ",capture.get_frames_available()," · dropped ",capture.get_discarded_frames()," · bus dB ",AudioServer.get_bus_peak_volume_left_db(0,0))
	var peak := 0.0
	for frame: Vector2 in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	AudioServer.remove_bus_effect(0,idx)
	print("PCM ",pcm," B · mixer peak ",peak)
	assert(peak>.001 and peak<1)
	s._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(s.snooze and not s.cue("error"))
	s._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert(not s.snooze)
	app.game = Main.Journey.new("Ветер",3,true)
	app.screen = "play"
	for i in 14:
		s._process(.16)
	assert(s.theme=="meadow")
	app.game.visit = Main.Journey.District.new()
	app.screen = "visit"
	for i in 14:
		s._process(.16)
	assert(s.theme=="town")
	s.danger()
	for i in 16:
		s._process(.16)
	assert(s.theme=="danger" and s.threat>0)
	for i in 80:
		s._process(.16)
	assert(s.theme=="town" and s.get_child_count()==s.VOICES+3)
	s.cfg.mix.music=0
	s._process(.1)
	assert(not s.score.playing and not s.score.stream and s.metrics().music=="")
	s.cfg.mix.world=0
	s._process(.1)
	assert(not s.beds[0].playing and not s.beds[1].playing)
	s.cfg.volume=0
	s._process(.1)
	assert(not s.game and not s.cue("step") and not s.metrics().playing_fx and not s.metrics().beds_playing)
	s.cfg.volume=4
	s.cfg.mix.music=4
	s.cfg.mix.world=4
	s._process(.1)
	s._process(.1)
	assert(s.score.playing and s.theme=="town" and s.metrics().players==10)
	app.screen = "settings"
	app.command("volume")
	assert(app.screen=="mixer")
	for key: String in ["volume","fx","music","world","ui"]:
		app.command("mix/"+key+"/down")
	assert(s.cfg.write(path)==OK)
	var copy := Main.Settings.new()
	copy.read(path)
	assert(copy.mix=={"fx":3,"music":3,"world":3,"ui":3} and copy.volume==3)
	s.cfg.volume = old_volume
	s.cfg.mix = original
	s.cfg.write()
	DirAccess.remove_absolute(path)
	app.command("back")
	assert(app.screen=="settings")
	app.free()
	print("Sound16 OK · PCM, Ogg, master output, bounded pool, music states, pause and mixer save")
	quit()
