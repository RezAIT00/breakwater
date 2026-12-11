extends "res://reel.gd"

const HUD=preload("res://interface.gd")
var yard_time=0.
var game_time=0.
var idle_time=0.
var phase=0
var intermission=-1.
var yaw=0.
var pitch=0.
var shake=Vector2.ZERO
var sway=Vector2.ZERO
var footsteps=0.
var stride=0.
var step_clock=0.
var lower=0.
var last_hurt=0.
var next_attack=0.
var recharge_wait=0.
var jump_pending=false
var keyfire=false
var first_press=false
var keyzoom=false
var sensitivity=.00215
var args=[]
var ai_rng=RandomNumberGenerator.new()
var selftest=false
var test_phase=0
var test_clock=0
var review_stills=false
var soundcheck=false
var exiting=false
var victory_time=0.
var drone_voices=[]
var wall_scale=1.
var movement=Vector2.ZERO
var tracking_held=false
var web_pause_callback
var touch_mode=false
var fingers={}
var stick_base=Vector2(267,790)
var touch_targets={
	"PAUSE":Vector2(1790,113),
	"PULSE":Vector2(1684,787),
	"FOCUS":Vector2(1463,844),
	"JUMP":Vector2(1795,565),
	"LINK":Vector2(1458,609)
}

func _ready():
	args=OS.get_cmdline_user_args()
	touch_mode=WEB and "--touch" in args
	soundcheck="--soundcheck" in args
	get_tree().auto_accept_quit=false
	capture_mode="--capture" in args
	benchmark="--review" in args
	selftest="--test" in args
	review_stills="--stills" in args
	muted=capture_mode or benchmark or selftest or review_stills or "--cover" in args
	Input.use_accumulated_input=false
	make_site()
	init_fx()
	view_model()
	scout_model=machine()
	hud=HUD.new()
	hud.game=self
	art.add_child(hud)
	setup_reel()
	if capture_mode or benchmark:
		begin_reel()
		return
	player=CharacterBody3D.new()
	player.collision_layer=2
	player.collision_mask=1
	player.floor_snap_length=.14
	player.floor_stop_on_slope=true
	var hit=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.35
	capsule.height=1.79
	hit.shape=capsule
	hit.position=U*.91
	player.add_child(hit)
	add_child(player)
	player.position=V(0,.05,20.)
	player.safe_margin=.003
	for i in 3:
		var enemy=replay_units[i]
		bots.append({"node":enemy,"active":false,"index":i,"hp":4,"windup":0.,"target":O,"cool":0.,"flash":0.,"time":0.,"speed":3.4,"size":1.,"aim":0.,"home":0.,"swing":0.,"lean":0.,"lock":false})
	for i in [3,4]:replay_units[i].visible=false
	init_hum()
	if "--lite" in args or touch_mode:set_quality(false)
	state="start"
	menu_pose()
	if "--cover" in args:
		hud.hide()
	if WEB:
		web_pause_callback=JavaScriptBridge.create_callback(_browser_pause)
		JavaScriptBridge.get_interface("window").breakwaterPause=web_pause_callback
		_notify_ready()
	if selftest:print("TEST BOOT ",get_viewport().size)
	if "--deploy" in args:deploy()

func _notify_ready():
	await RenderingServer.frame_post_draw
	JavaScriptBridge.eval("window.dispatchEvent(new Event('game-ready'))",true)

func _browser_pause(_args):
	if state=="play":pause_game()

func init_hum():
	if muted:return
	var loop=load("res://assets/hover.wav")
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	for i in 3:
		var speaker=AudioStreamPlayer3D.new()
		speaker.stream=loop
		speaker.volume_db=-18.
		speaker.unit_size=4.8
		speaker.max_distance=35.
		speaker.max_db=-13.
		speaker.attenuation_filter_cutoff_hz=4700.
		replay_units[i].add_child(speaker)
		speaker.play(i*.713)
		drone_voices.append(speaker)

func update_hum():
	for i in drone_voices.size():
		var speaker=drone_voices[i]
		var silent=soundoff or not replay_units[i].visible or state=="pause"
		if speaker.stream_paused!=silent:speaker.stream_paused=silent
		speaker.volume_db=-22. if state=="start" else -15.4
		speaker.pitch_scale=.87+.069*i+.071*sin(yard_time*2.73+i*1.9)

func stop_audio():
	for voice in drone_voices+audio_pool+[soundtrack]:
		if is_instance_valid(voice):
			voice.stream_paused=false
			voice.stop()
			voice.stream=null
	sounds.clear()

func orderly_exit():
	if exiting:return
	if WEB:
		set_capture(false)
		JavaScriptBridge.eval("window.location.reload()",true)
		return
	exiting=true
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	set_capture(false)
	stop_audio()
	# Let the audio mixer retire playback handles before destroying the tree.
	await get_tree().create_timer(.15,true,false,true).timeout
	get_tree().quit()

func _exit_tree():
	stop_audio()
	if is_instance_valid(scout_model):scout_model.free()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():orderly_exit()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="play" and not muted and not soundcheck:
		pause_game()

func menu_pose():
	var t=idle_time
	var p=V(-14.4+sin(.15*t)*2.71,7.7+.67*cos(.17*t),25.+cos(.15*t)*1.33)
	point(p,V(-6.7+sin(.15*t)*.96,9.42,-15.),41.8,.002*cos(t*.26))
	var pos=cam.global_transform*V(3.21+.13*cos(t*.43),.21+.26*sin(t*.85),-10.1+.48*sin(t*.57))
	place_unit(0,pos,p+X*(-4.+1.73*sin(t*.43)),.11+.16*sin(t*.69),1.36)
	place_unit(1,V(2.11*sin(t*.52),4.32,-5.+2.5*sin(t*.29)),p,-.14)
	dof(11.,.028)
	projector.visible=false

func set_capture(on):
	if touch_mode:
		fingers.clear()
		movement=Vector2.ZERO
		tracking_held=false
		stick_base=Vector2(267,790)
	elif not muted and not soundcheck:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	keyfire=false
	keyzoom=false
	first_press=false
	jump_pending=false

func pause_game():
	if state!="play":return
	state="pause"
	soundtrack.volume_db=-22.
	set_capture(false)
	play_fx("tick",-10.,.71)

func resume():
	state="play"
	set_capture(true)
	soundtrack.volume_db=-14.
	play_fx("tick",-10.)

func activate(option):
	match option:
		"DEPLOY","RESTART","REDEPLOY":deploy()
		"RESUME":resume()
		"EXIT":orderly_exit()

func touch_input(event):
	var p=event.position
	var id=event.index
	if event is InputEventScreenTouch:
		if not event.pressed:
			fingers.erase(id)
			keyfire=fingers.values().has("PULSE")
			keyzoom=fingers.values().has("FOCUS")
			tracking_held=fingers.values().has("LINK")
			if not fingers.values().has("move"):
				movement=Vector2.ZERO
				stick_base=Vector2(267,790)
			return
		if state!="play":
			for button in hud.buttons:
				if button[0].has_point(p):
					activate(button[1])
					break
			return
		for key in touch_targets:
			if key=="LINK" and kills<quota:continue
			if p.distance_to(touch_targets[key])>(123. if key=="PULSE" else 96.):continue
			fingers[id]=key
			match key:
				"PAUSE":pause_game()
				"PULSE":
					keyfire=true
					first_press=true
				"JUMP":jump_pending=true
				"FOCUS":keyzoom=true
				"LINK":tracking_held=true
			return
		if p.x<830 and not fingers.values().has("move"):
			fingers[id]="move"
			stick_base=p
		else:fingers[id]="look"
	elif event is InputEventScreenDrag and state=="play":
		match fingers.get(id,""):
			"move":movement=((p-stick_base)/124.).limit_length(1.)
			"look","PULSE":
				var change=event.relative*.0026*(1.-.44*focus)
				yaw=wrapf(yaw-change.x,-PI,PI)
				pitch=clampf(pitch-change.y,-1.405,1.4)
				sway=(sway+change*.46).limit_length(.23)

func _input(event):
	if state=="reel" or selftest or review_stills:return
	if touch_mode:
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			touch_input(event)
			return
		if event is InputEventMouse:return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if state=="play":pause_game()
				elif state=="pause":resume()
				elif state=="start":orderly_exit()
				else:
					state="start"
					idle_time=0.
					clear_effects()
					for d in bots:d.node.visible=false
			KEY_ENTER,KEY_KP_ENTER:
				if state=="pause":resume()
				elif state!="play":deploy()
			KEY_F,KEY_F11:
				var win=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_F3:
				set_quality(not quality)
			KEY_M:
				soundoff=not soundoff
				soundtrack.stream_paused=soundoff
				if soundoff:
					for a in audio_pool:a.stop()
			KEY_R:
				if state in ["pause","won","lost"]:deploy()
			KEY_SPACE:
				if state=="play":jump_pending=true
			KEY_EQUAL,KEY_KP_ADD:sensitivity=minf(.006,sensitivity*1.12)
			KEY_MINUS,KEY_KP_SUBTRACT:sensitivity=maxf(.00044,sensitivity/1.12)
	if event is InputEventMouseButton:
		if state!="play":
			if event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				for button in hud.buttons:
					if button[0].has_point(hud.get_local_mouse_position()):
						activate(button[1])
						break
			return
		if event.button_index==MOUSE_BUTTON_LEFT:
			keyfire=event.pressed
			if event.pressed:first_press=true
		elif event.button_index==MOUSE_BUTTON_RIGHT:keyzoom=event.pressed
	if event is InputEventMouseMotion and state=="play":
		var move=event.screen_relative*sensitivity*(1.-.37*focus)
		yaw=wrapf(yaw-move.x,-PI,PI)
		pitch=clampf(pitch-move.y,-1.405,1.4)
		sway=(sway+move*.46).limit_length(.23)
		if is_instance_valid(cam):player_pose(0.)

func deploy():
	clear_effects()
	dof(1.)
	relay_glow.light_energy=1.95
	ai_rng.seed=942710
	state="play"
	phase=0
	shield=100.
	charge=100.
	drained=false
	intermission=-1.
	kills=0
	link_progress=0.
	last_hurt=0.
	next_attack=0.
	recharge_wait=0.
	game_time=0.
	yaw=.0
	pitch=.075
	footsteps=0.
	stride=0.
	step_clock=0.
	lower=.89
	focus=0.
	sway=Vector2.ZERO
	movement=Vector2.ZERO
	damage=0.
	tracking_held=false
	player.position=V(0.,.046,20.3)
	player.velocity=O
	wall_scale=1.
	projector.visible=true
	soundtrack.volume_db=-14.
	set_capture(true)
	spawn_wave()
	player_pose(0.)
	play_fx("tick",-6.)

func spawn_wave():
	intermission=-1.
	phase+=1
	for d in bots:
		var i=d.index
		var node=d.node
		d.active=true
		d.hp=[4,5,6][phase-1]+(4 if i==2 and phase==3 else 0)
		d.size=1.32 if i==2 and phase==3 else .93
		d.windup=0.
		d.cool=1.28+i*1.07
		d.time=i*2.72
		d.flash=0.
		d.home=[-2.54,2.54,.0][i]
		d.speed=3.9+.54*phase+i*.28
		d.aim=0.
		d.lean=0.
		d.swing=ai_rng.randf_range(.15,.81)
		d.lock=false
		var start_z=[-2.,-12.7,-19.8][phase-1]-i*2.6
		if player.position.z-5.<start_z:start_z=-22.+i*.67
		node.position=V(d.home,4.3+i*.43+phase*.58,start_z)
		node.visible=true
		node.look_at(cam.position+Z*.015,U,true)
		node.scale=Vector3.ONE*d.size
		node.get_node("Eye").light_energy=.38
		node.get_node("Scanner").light_energy=5.1
	update_objective()
	play_fx("alarm",-11.,.64+.13*phase)

func update_objective():
	if kills>=quota:current_task="Restore the uplink"
	elif intermission>0.:current_task="New contacts inbound"
	else:current_task="Clear the drones   %02d / 09"%kills

func finish(win):
	if state!="play":return
	state="won" if win else "lost"
	victory_time=game_time
	set_capture(false)
	keyfire=false
	projector.visible=false
	damage=0.
	play_fx("tone" if win else "hurt",-3.,1. if win else .68)
	if win:
		relay_glow.light_energy=6.2
		point(V(-.86,1.63,-18.98),V(0,6.3,-23.),58.)
	else:cam.rotate_object_local(Z,-.124)

func static_trace(a,b):
	var query=PhysicsRayQueryParameters3D.create(a,b,1)
	query.collide_with_areas=false
	return get_world_3d().direct_space_state.intersect_ray(query)

func hit_distance(d,ray_p,ray_d):
	var n=d.node
	var rel=n.to_local(ray_p)
	var v=n.global_basis.inverse()*ray_d
	var best=999.
	for center in [O,X*1.31,-X*1.31]:
		var dims=V(.86,.611,.82) if center==O else V(.677,.29,.66)
		var local_dir=v/dims
		var local_o=(rel-center)/dims
		var a=local_dir.length_squared()
		var b=local_o.dot(local_dir)
		var disc=b*b-a*(local_o.length_squared()-1.)
		if disc>=0.:
			var distance=(-b-sqrt(disc))/a
			if distance>.01:best=minf(best,distance)
	return best

func fire_pulse():
	var origin=cam.global_position
	var dir=-cam.global_basis.z
	var hit=static_trace(origin,origin+dir*95.)
	var dist=95. if hit.is_empty() else hit.position.distance_to(origin)
	var unit=null
	for d in bots:
		if not d.active:continue
		var at=hit_distance(d,origin,dir)
		if at<dist:
			dist=at
			unit=d
	var p=origin+dir*dist
	var start=emitter.global_position
	if start.distance_to(origin)>dist:start=origin+dir*maxf(.05,dist*.5)-cam.basis.y*.1
	stream(start,p,true,.78)
	play_fx("pulse",-5.6)
	kick=1.
	next_attack=.133
	charge=maxf(0.,charge-5.75)
	recharge_wait=.45
	if charge<5.75:
		drained=true
		charge=0.
		play_fx("alarm",-7.,.58)
	if unit!=null:
		hitmark=1.
		unit.hp-=1
		unit.flash=.11
		play_fx("impact",-11.)
		spark(p,.39,unit.hp%2==1)
		if unit.hp<=0:
			unit.node.visible=false
			unit.active=false
			unit.windup=0.
			kills+=1
			killmark=1.
			explode(unit.node.position,unit.size*1.17)
			if kills%3==0:
				if kills<quota:intermission=1.9
				else:play_fx("tone",-6.)
			update_objective()
	elif not hit.is_empty():spark(p,.28,false)

func enemy_hit(origin,target,amount):
	if state!="play":return
	var hit=static_trace(origin,target)
	var dest=hit.position if not hit.is_empty() else target
	stream(origin,dest,false,1.)
	if not hit.is_empty():
		spark(dest,.31)
		return
	var center=player.position+U*1.34
	if center.distance_to(target)>.97:
		spark(target,.36)
		return
	shield=maxf(0.,shield-amount)
	damage=minf(1.,damage+.87)
	boost=.071
	last_hurt=game_time
	var v=cam.to_local(origin)
	bearing=atan2(v.z,v.x)
	play_fx("hurt",-4.,.94)
	if shield<=0.:finish(false)

func think(d,dt):
	if not d.active:return
	d.time+=dt
	d.cool-=dt
	d.flash=maxf(d.flash-dt,0.)
	var n=d.node
	var t=d.time
	var player_center=player.position+1.34*U
	var away=-1. if player.position.z>n.position.z else 1.
	var desired_distance=8.81+2.32*d.index+1.9*sin(.78*t+d.index)
	var goal=V(clampf(d.home+sin(t*1.19)*1.39+player.position.x*.24,-3.91,3.91),3.16+.52*d.index+.73*sin(t*1.87+d.swing),clampf(player.position.z+away*desired_distance,-22.,22.))
	goal.y+=maxf(0.,absf(goal.x)-2.6)*.64
	if goal.z>14.7:goal.y=minf(goal.y,4.34)
	if absf(n.position.z-player.position.z)<4.:
		goal.y+=.7
		goal.x=-2.94 if player.position.x>0. else 2.94
	for other in bots:
		if other.index==d.index or not other.active:continue
		var diff=n.position-other.node.position
		if diff.length()<3.91:goal+=diff.normalized()*(3.91-diff.length())*.82
	var velocity=(goal-n.position).limit_length(d.speed)
	if d.windup>0.:velocity*=.48
	var next=n.position+velocity*dt
	next.x=clampf(next.x,-3.97,3.97)
	if absf(next.x)>2.46:next.y=maxf(next.y,3.46)
	if absf(next.z-16.6)<2.:next.y=minf(next.y,4.29)
	n.position=next
	n.look_at(player_center,U,true)
	d.lean=lerpf(d.lean,velocity.x*.049+sin(t*2.03)*.117,1.-exp(-dt*6.))
	n.rotate_object_local(Z,d.lean+d.flash*1.16)
	n.scale=Vector3.ONE*d.size
	var origin=n.global_transform*V(0,0,.83)
	if d.cool<=0. and d.windup<=0. and origin.distance_to(player_center)<25.:
		if static_trace(origin,player_center).is_empty():
			d.windup=.82-.062*phase
			d.target=player_center
			d.lock=true
			play_fx("alarm",-11.,1.02+phase*.045)
		else:d.cool=.25
	var power=0.
	if d.windup>0.:
		d.windup-=dt
		power=clampf(1.-d.windup/.73,0.,1.)
		if d.windup>.24:d.target=player_center
		if d.windup<=0.:
			enemy_hit(origin,d.target,12.+phase*2.)
			d.cool=ai_rng.randf_range(2.47,3.52)-phase*.143
			d.windup=0.
			d.lock=false
			power=0.
	n.get_node("Eye").light_energy=.34+power*power*5.4+d.flash*26.
	n.get_node("Scanner").light_energy=5.+power*22.
	n.get_node("Eye").light_color=Color("80ddff" if d.flash>.01 else "ff2509")

func player_pose(dt):
	var bob=sin(stride*2.)*.032*footsteps
	var roll=sin(stride)*.012*footsteps-player.velocity.x*.00137-sway.x*.062
	var wobble=V(sin(game_time*72.),cos(game_time*62.),sin(game_time*89.))*boost
	cam.position=player.position+U*(1.645+bob)+wobble*.061
	cam.rotation=V(pitch+kick*.007+wobble.x*.021,yaw+wobble.y*.012,roll+wobble.z*.024)
	cam.fov=68.-focus*21.+lower*4.72+kick*.71
	pose_projector(game_time,focus,kick,stride,footsteps,lower,sway)
	projector.position*=wall_scale
	projector.scale=Vector3.ONE*wall_scale
	power_meter.text="%03d"%ceili(charge)

func move_player(dt):
	var move=movement if selftest or review_stills or touch_mode else Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var sprint=(not selftest and (Input.is_physical_key_pressed(KEY_SHIFT) or (touch_mode and move.y<-.91)) and not keyzoom and not keyfire and move.y<0.)
	var max_speed=7.85 if sprint else lerpf(4.86,3.19,focus)
	var vel=Basis(U,yaw)*V(move.x,0.,move.y).limit_length(1.)*max_speed
	var body=player
	var horizontal=V(body.velocity.x,0.,body.velocity.z).move_toward(vel,dt*(37. if body.is_on_floor() else 15.))
	body.velocity.x=horizontal.x
	body.velocity.z=horizontal.z
	if not body.is_on_floor():body.velocity.y-=22.5*dt
	elif jump_pending:
		body.velocity.y=6.2
		play_fx("step",-11.,.74)
	jump_pending=false
	body.move_and_slide()
	body.position.x=clampf(body.position.x,-10.18,10.18)
	body.position.z=clampf(body.position.z,-26.9,25.01)
	var pace=horizontal.length()/5.
	if not body.is_on_floor():pace=0.
	stride+=dt*8.55*pace
	footsteps=lerpf(footsteps,clampf(pace,0.,1.17),1.-exp(-dt*11.))
	step_clock-=dt*pace
	if pace>.06 and step_clock<=0.:
		play_fx("step",-9.,.96,.18)
		step_clock=.36
	lower=lerpf(lower,1. if sprint else 0.,1.-exp(-dt*12.))
	focus=lerpf(focus,1. if keyzoom else 0.,1.-exp(-dt*15.))
	sway*=exp(-dt*12.)

func update_action(dt):
	game_time+=dt
	decay(dt)
	move_player(dt)
	var eye=player.position+U*1.65
	var fwd=Basis.from_euler(V(pitch,yaw,0.))
	var obstruction=static_trace(eye,eye+fwd*V(.18,-.18,-1.73))
	var desired_scale=1. if obstruction.is_empty() else clampf(eye.distance_to(obstruction.position)*.64,.232,1.)
	wall_scale=minf(wall_scale+dt*2.5,desired_scale)
	player_pose(dt)
	if intermission>0.:
		intermission-=dt
		if intermission<=0.:spawn_wave()
	for d in bots:
		if state=="play":think(d,dt)
	if state!="play":return
	next_attack-=dt
	recharge_wait-=dt
	if recharge_wait<=0.:
		charge=minf(100.,charge+dt*(41. if drained else 31.))
		if drained and charge>=65.:
			drained=false
			play_fx("tick",-7.,1.24)
	if game_time-last_hurt>3.6 and shield<100.:
		shield=minf(100.,shield+dt*14.)
	if (keyfire or first_press) and next_attack<=0. and not drained:
		fire_pulse()
		first_press=false
		player_pose(0.)
	if kills>=quota:
		var using_console=tracking_held if selftest or touch_mode else Input.is_physical_key_pressed(KEY_E)
		if player.position.distance_to(relay)<2.95 and using_console:
			link_progress=minf(1.,link_progress+dt*.735)
			if link_progress>=1.:finish(true)
		else:link_progress=maxf(0.,link_progress-dt*1.9)

func _physics_process(dt):
	if state=="reel":return
	if selftest:run_checks()
	if state=="play":update_action(dt)

func _process(dt):
	if "--cover" in args:
		test_clock+=1
		if test_clock==38:
			get_viewport().get_texture().get_image().save_jpg("res://../docs/relay.jpg",.96)
			get_tree().quit()
			return
	if state=="reel":
		replay_step()
		return
	update_hum()
	if state=="pause":
		if review_stills:review_frames()
		hud.queue_redraw()
		return
	yard_time+=dt
	if state=="start":
		idle_time+=dt
		menu_pose()
	if state=="play":player_pose(dt)
	var lightning=0.
	var period=fmod(yard_time,21.4)
	if period>11.6 and period<12.:
		lightning=.34*exp(-absf(period-11.72)*27.)+.27*exp(-absf(period-11.86)*44.)
	finish_frame(yard_time,dt,lightning)
	if review_stills:review_frames()
	if soundcheck:
		test_clock+=1
		if test_clock==31:
			deploy()
			keyfire=true
		if test_clock==130:
			print("AUDIO SMOKE COMPLETE")
			orderly_exit()

func review_frames():
	test_clock+=1
	if test_clock in [25,59,104,149,188,221]:
		get_viewport().get_texture().get_image().save_jpg("res://buildtools/play%d.jpg"%test_clock,.97)
	if test_clock==26:deploy()
	if test_clock==60:movement=Vector2(0.,-1.)
	if test_clock==106:keyzoom=true
	if test_clock==152:pause_game()
	if test_clock==190:resume()
	if test_clock==230:get_tree().quit()

func run_checks():
	test_clock+=1
	if test_clock>6000:
		push_error("TEST TIMEOUT "+str(test_phase))
		get_tree().quit(1)
		return
	match test_phase:
		0:
			deploy()
			movement=Vector2(0.,-1.)
			test_phase=1
		1:
			if test_clock==34:jump_pending=true
			if test_clock==48:
				assert(player.position.z<18. and player.position.y>.25)
				print("TEST MOVE AND JUMP OK")
				movement=Vector2.ZERO
			if test_clock==76:
				pause_game()
				assert(state=="pause")
				print("TEST PAUSE OK")
				test_phase=2
		2:
			resume()
			assert(state=="play")
			test_phase=3
		3:
			if state=="lost":
				print("TEST LOSS AT ",game_time)
				deploy()
				assert(shield==100. and kills==0 and state=="play")
				test_phase=4
		4:
			if kills>=quota:
				keyfire=false
				test_phase=5
				print("TEST CLEARED ALL WAVES ",game_time)
				return
			keyfire=false
			for d in bots:
				if d.active:
					var to=(d.node.position-cam.position).normalized()
					pitch=asin(to.y)
					yaw=atan2(-to.x,-to.z)
					keyfire=true
					break
		5:
			yaw=0.
			pitch=0.
			movement=Vector2(0.,-1.)
			if player.position.distance_to(relay)<2.54:
				movement=Vector2.ZERO
				tracking_held=true
				test_phase=6
		6:
			if state=="won":
				print("TEST WIN ",game_time," total ticks ",test_clock)
				deploy()
				assert(link_progress==0. and state=="play" and phase==1)
				print("TEST COMPLETE")
				test_phase=7
				get_tree().quit()
