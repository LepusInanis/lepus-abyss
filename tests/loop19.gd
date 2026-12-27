extends SceneTree
## A/B, in memory only. Both buffers include a valid final frame. Compare
## a seamless repeat with a different, in-bounds frame from the same clip.
const Main := preload("res://main.gd")
func _initialize() -> void:
	run.call_deferred()

func mixed(stream: AudioStreamWAV, frames: int) -> PackedVector2Array:
	var player := stream.instantiate_playback()
	player.start()
	var result := player.mix_audio(AudioServer.get_mix_rate()/float(stream.mix_rate),frames)
	assert(result.size()==frames)
	if stream.loop_mode:
		assert(player.is_playing())
	player.stop()
	return result

func run() -> void:
	var app := Main.new()
	root.add_child(app)
	app.sound.set_process(false)
	var loops := 0
	var reached := 0
	for key: String in app.sound.clips:
		var bed: AudioStreamWAV = app.sound.clips[key]
		if not bed.loop_mode:
			continue
		loops += 1
		var n := bed.loop_end
		assert(n==app.sound.Bank.INDEX[key][1] and n*2+2==bed.data.size())
		var reference := AudioStreamWAV.new()
		reference.format = bed.format
		reference.mix_rate = bed.mix_rate
		var cycle := bed.data.slice(0,2*n)
		reference.data = cycle+cycle+cycle
		var frames := n*2+240
		var a := mixed(bed,frames)
		var ref := mixed(reference,frames)
		assert(a==ref,"discontinuity "+key)
		var other := bed.duplicate() as AudioStreamWAV
		var pcm := bed.data
		var at := 0
		while absi(pcm.decode_s16(at)-pcm.decode_s16(0))<800:
			at+=2
		pcm.encode_s16(n*2,pcm.decode_s16(at))
		other.data=pcm
		var b := mixed(other,frames)
		var first := -1
		for i in frames:
			if a[i]!=b[i]:
				first=i
				break
		if first>=0:
			reached+=1
			assert(first>=n and first<n+16)
		print(key," | frames=",n," | first changed output=",first)
		if key=="wind":
			assert(first>=n)
	assert(loops==7)
	print("Loop19: ",loops," exact PCM wrap comparisons, terminal frame used by ",reached)
	app.free()
	quit()
