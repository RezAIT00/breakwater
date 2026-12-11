extends "res://effects.gd"
const CUES=preload("res://replay_events.gd")
var in_view=false
var shield=100.
var charge=100.
var focus=0.
var drained=false
var current_task="Clear the approach"
var bots=[]
var kills=0
var quota=9
var link_progress=0.
var bearing=0.
var player
var replay_units=[]
var timeline=0
var previous=-1
var target_frame=0
var captures=[]
var raw
var capture_mode=false
var benchmark=false
var cue_time=0.
var cut=-1
const FRAMES=[0,120,210,330,450,540,660,720]
const MARKS=[0,30,76,89,119,120,147,173,209,210,239,283,320,329,330,334,345,351,359,376,386,402,430,445,450,468,493,499,511,533,539,540,548,562,578,594,614,632,635,642,649,659,660,680,719]
func setup_reel():
	for i in 5:
		var unit=scout_model.duplicate()
		add_child(unit)
		unit.visible=false
		replay_units.append(unit)
	projector.visible=false

func point(pos,target,fov,roll=0.):
	cam.position=pos
	cam.look_at(target)
	cam.rotate_object_local(Z,roll)
	cam.fov=fov

func dof(dist,amount=.0):
	if WEB:return
	var a=cam.attributes
	a.dof_blur_far_enabled=amount>.001
	a.dof_blur_near_enabled=amount>.001
	a.dof_blur_far_distance=dist+.55
	a.dof_blur_far_transition=maxf(2.,dist*1.4)
	a.dof_blur_near_distance=maxf(.1,dist-.9)
	a.dof_blur_near_transition=1.54
	a.dof_blur_amount=amount

func place_unit(idx,p,target,bank=.0,scale_factor=1.,charge_up=0.):
	var node=replay_units[idx]
	node.visible=true
	node.position=p
	node.look_at(target,U,true)
	node.rotate_object_local(Z,bank)
	node.scale=Vector3.ONE*scale_factor
	node.get_node("Eye").light_energy=.23+charge_up*1.09
	node.get_node("Scanner").light_energy=6.1+charge_up*12.
	return node

func begin_reel():
	state="reel"
	muted=true
	if capture_mode:
		raw=FileAccess.open("res://buildtools/frames.rgb",FileAccess.WRITE)
		assert(raw!=null)
	RenderingServer.frame_post_draw.connect(after_render)
	get_viewport().use_taa=true
	timeline=-12
	print("REPLAY READY ",get_viewport().size)
func after_render():
	if state!="reel" or previous<0 or previous>=720:return
	if previous in MARKS or capture_mode:
		var buffer=get_viewport().get_texture().get_image()
		if capture_mode:
			buffer.convert(Image.FORMAT_RGB8)
			raw.store_buffer(buffer.get_data())
		if previous in MARKS:
			buffer.save_jpg("res://buildtools/f%03d.jpg"%previous,.975)
			print("WROTE ",previous)
	if previous==719:
		if raw:raw.close()
		print("REPLAY COMPLETE")
		get_tree().quit()
	previous=-1

func replay_step():
	if timeline>=720:return
	var n=maxi(timeline,0)
	previous=timeline
	timeline+=1
	var idx=0
	for j in 7:
		if n>=FRAMES[j]:idx=j
	var render_time=n/30.
	var part_time=(n-FRAMES[idx])/30.
	var u=(n-FRAMES[idx])/float(FRAMES[idx+1]-FRAMES[idx])
	var dt=1./30.
	if idx==4:dt*=.22
	if cut!=idx:
		clear_effects()
		dof(4.)
		if cut!=-1:
			cam.reset_physics_interpolation()
		cut=idx
		print("CUT ",idx,"  time ",Time.get_ticks_msec())
		charge=100.
		shield=100. if idx<3 else (84. if idx==3 else 68.)
	for node in replay_units:node.visible=false
	in_view=idx in [2,3,5]
	projector.visible=in_view
	var t=render_time if idx<4 else (15.+part_time*.22 if idx==4 else render_time-2.34)
	var flash=0.
	for at in CUES.LIGHTNING:
		var f=float(n-at)
		if f>=0. and f<9.:flash+=exp(-f*.72)+.44*exp(-abs(f-3.2)*1.4)
	decay(dt)
	var shake=V(sin(n*2.8),cos(n*2.13),sin(n*1.26))*boost
	var handheld=V(sin(t*3.4),sin(t*2.72),cos(t*1.23))
	var targets=[]
	var targets_for_cine=[]
	var p=O
	var aim=O
	var lean=0.
	var zoom=60.
	focus=0.
	var gait=t*8.68
	var swing=.58
	var drop=0.
	var offset=0
	var boss=0.
	if idx==0:
		p=V(-28.+20.6*u,2.9+10.*u-1.9*u*u,39.-13.25*u)
		aim=V(-2.+2.6*u,9.2+1.23*u,-13.4-u*3.5)
		point(p,aim,40.-1.82*u,.023-.039*u)
		place_unit(0,V(-6.+3.*u,4.+.4*sin(5.*u),-5.4+u*7.),p,.11)
		place_unit(1,V(6.2-4.*u,7.15+sin(4.*u),-13.+u*7.),p,-.15)
		dof(42.,.0)
	elif idx==1:
		var hero=V(-2.4+2.5*u,3.59+.26*sin(u*4.8),-2.11+u*6.12)
		var view_angle=-.87+1.46*u
		p=hero+V(sin(view_angle),.18-.39*u,cos(view_angle))*(4.34+1.66*u)
		var unit=place_unit(0,hero,hero+V(.26-.47*u,-.08+.29*sin(u*3.3),6.),-.16+.32*u+.11*sin(6.*u),1.,.2*smoothstep(.55,.99,u))
		aim=hero+V(.31-.57*u,.006,-.33)
		point(p,aim,29.9+u*1.85,-.052+.096*u)
		dof(p.distance_to(hero)-.38,.088)
		place_unit(1,V(4.56-.75*u,4.4+.18*sin(t*2.1),-9.+u*4.6),p,-.26)
	elif idx==2:
		p=V(-1.58+2.46*smoothstep(.01,.85,u),1.66+.053*abs(sin(gait)),20.05-15.61*u)
		var pos_a=V(-5.04+3.56*u,6.46-3.26*u+.31*sin(t*2.57),-14.1+8.82*u)
		var pos_b=V(5.5-2.*u,6.45+.52*cos(t*2.1),-19.3+6.65*u)
		var pos_c=V(.8-2.76*u,6.16+.25*sin(t*2.6),-20.+6.*u)
		targets=[pos_a,pos_b,pos_c]
		aim=V(1.08-2.02*u,5.92-2.05*u,-14.35).lerp(pos_a,smoothstep(.64,1.,u))
		swing=1.
		lean=.018*sin(gait)+.023*sin(t*2.85)
		drop=.49*(1.-smoothstep(.56,.95,u))
		zoom=66.1+2.*sin(u*PI)
		current_task="Clear the approach"
	elif idx==3:
		p=V(.85-2.41*u+1.41*sin(5.51*u),1.71+.036*abs(sin(gait)),4.46-9.12*u)
		var a=V(-1.49-1.34*u,3.21+.21*sin(t*3.22),-5.26+2.17*u)
		var b=V(3.71-3.84*u,6.58-4.1*u+.41*sin(t*3.6),-12.61+10.28*u)
		var c=V(-1.93+1.11*u,6.37-3.04*u+.25*sin(t*4.34),-14.2+4.82*u)
		targets=[a,b,c]
		aim=a.lerp(b,smoothstep(346.,364.,n)).lerp(c,smoothstep(384.,403.,n))
		aim+=V(-1.,.34,0.)*smoothstep(430.,449.,n)
		focus=smoothstep(353.,369.,n)*(1.-smoothstep(386.,403.,n))*.98
		lean=.043*sin(t*4.15)+.017*sin(gait)
		zoom=65.-focus*17.
		current_task="Clear the approach"
	elif idx==4:
		offset=3
		var a=V(-.87+1.22*u,2.52-.34*u+.13*sin(4.*u),-2.07+1.87*u)
		var b=V(-3.36+.72*u,3.13+.24*u,-7.18+1.2*u)
		targets=[a,b]
		p=V(2.29-3.12*u,.49+.43*u,5.24-.31*u)
		point(p,a+V(-.32,.09,.14)+shake*.42,41.5+u*4.6,-.151+.179*u)
		dof(p.distance_to(a),.045)
	elif idx==5:
		offset=4
		p=V(-.31+1.12*sin(u*4.65),1.72+.012*sin(gait),-3.11-7.5*u)
		var a=V(-3.62+2.68*u,3.72-.61*u+.24*sin(t*3.),-12.7+7.*u)
		var b=V(3.28-.49*u,5.24-4.1*u+.29*sin(t*3.62),-14.7+7.34*u)
		var c=V(-.29+1.18*sin(t*3.13),6.58-3.7*u+.27*sin(t*3.),-23.+9.2*u)
		targets=[a,b,c]
		aim=a.lerp(b,smoothstep(560.,572.,n)).lerp(c,smoothstep(588.,604.,n))
		aim+=V(-1.,2.71,-3.)*smoothstep(634.,659.,n)
		lean=.053*cos(u*13.8)-.011*sin(gait)
		swing=.84
		zoom=65.-smoothstep(592.,618.,n)*8.+smoothstep(630.,650.,n)*11.
		current_task="Defend the uplink"
		drop=smoothstep(634.,660.,n)*.92
	elif idx==6:
		p=V(2.36+u*3.76,10.74+u*1.61,23.68+u*3.31)
		point(p,V(0.,8.31,-18.7),43.+u*1.3,-.027+.018*u)
		if n==660:
			explode(V(.76,2.28,-11.24),1.55,.87)
			explode(V(3.26,1.33,-7.94),.95,1.44)
	if in_view:
		point(p,aim+handheld*.048+U*kick*.086+shake,zoom+kick*1.36+boost*4.,lean+shake.x*.047)
		pose_projector(t,focus,kick,gait,swing,drop,Vector2(handheld.x*.019,handheld.y*.019))
	if not targets.is_empty():
		for j in targets.size():
			var unit_idx=offset+j
			var burst=CUES.BURSTS[unit_idx] if unit_idx<CUES.BURSTS.size() else []
			var death=burst[-1] if not burst.is_empty() else 999
			if idx==2 or (idx==4 and j==1):death=999
			var scale_factor=1.46 if unit_idx==6 else (1.13 if idx==4 and j==0 else 1.)
			var q=targets[j]
			if n<death:
				var target=V(-1.76,1.72,9.) if idx==4 else p
				var bank=sin(t*2.82+j*1.7)*.24
				if idx==4 and j==0:bank=-.48+.54*u
				var hover=place_unit(j,q,target,bank,scale_factor,.14+.14*cos(t*9.+j))
			if n in burst and not (idx==4 and j==1):
				hitmark=1.
				charge-=4.7
				kick=1.
				var origin=emitter.global_position if in_view else V(-4.5,1.33,8.5)
				var point_of_contact=q+q.direction_to(origin)*.56
				stream(origin,point_of_contact,true,.79 if in_view else 1.57)
				spark(point_of_contact,.93 if n==death else .46,n%3==0)
				if n==death:
					killmark=1.
					explode(q,1.44 if j==2 and idx==5 else (.84 if idx==4 else 1.05))
				if in_view:
					pose_projector(t,focus,kick,gait,swing,drop,Vector2.ZERO)
			if death>n:targets_for_cine.append(q)
		if n in CUES.HOSTILE and not targets_for_cine.is_empty():
			var enemy=targets_for_cine[-1]
			var dest=p+cam.basis.x*(.96 if n%2 else -.92)-U*.32-cam.basis.z*.83
			if idx==4:dest=V(-3.22,.2,6.68)
			stream(enemy,dest,false,1.61 if idx==4 else 1.)
			spark(dest,.39,false)
		if n in CUES.SHIELD:
			damage=.88
			shield-=16.5
			boost=.153
	finish_frame(t,dt,flash)
