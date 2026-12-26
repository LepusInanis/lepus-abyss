extends "res://tests/long23.gd"
# -- 1801 wall candidate [ultra]. Same game clock, profile stays fixed.
# Excludes time spent outside measured frame loop. Transfers stress the hot paths.
var sampled:=-1
var frames_in_styles:={}
func at_phase(phase:int)->void:
	var use:=extended
	if phase==0:extended=false
	super(phase)
	extended=use
	if phase==9 and not failed:
		var old:=app.game
		app.show_world(old)
		app.resume()
	if phase in [0,4,8]:
		app.game.clock=.035 if (loops+phase/4)%2 else .48

func target(phase:int,elapsed:float)->Vector2:
	var bucket:=(Time.get_ticks_msec()-start)/60000
	var phase_name:=app.scene.active_style()
	frames_in_styles[phase_name]=1+frames_in_styles.get(phase_name,0)
	if bucket!=sampled:
		sampled=bucket
		print("MINUTE ",bucket," ",app.settings.selected_quality()," ",app.scene.detail_tier," ",frames_in_styles)
		sample()
	if phase==0:
		app.scene.views.fill(Vector3(-52.+elapsed*8.,40.,11.))
	return super(phase,elapsed)
