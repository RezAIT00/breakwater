extends Control
const B=preload("res://assets/BarlowCondensed-Bold.ttf")
const M=preload("res://assets/IBMPlexMono-Medium.ttf")
const LOGO=preload("res://assets/title.png")
const W=Color("edf5f7")
const CY=Color("86deed")
const AM=Color("ffab5e")
const INK=Color("061018")
const G=Color("b5c7ce")
const Y=Vector2.DOWN
const X=Vector2.RIGHT
var game
var hover=-1
var buttons=[]
var width
var height
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func txt(p,msg,s=20,c=W,font=M,align=0,drop=true):
	var w=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x
	var a=p-X*w*align
	if drop:draw_string_outline(font,a,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,s,4,Color(0,.018,.03,.49*c.a))
	draw_string(font,a,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,s,c)
func sl(p,q,col,thick=2.):
	draw_line(p,q,col,thick,true)
func rect(p,s,col):draw_rect(Rect2(p,s),col)
func diamond(p,sz,col,stroke=2.):
	for i in 4:sl(p+X.rotated(i*PI*.5)*sz,p+X.rotated((i+1)*PI*.5)*sz,col,stroke)
func bracket(p,sz,col):
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			var q=p+Vector2(i,j)*sz
			sl(q,q-X*9*i,col)
			sl(q,q-Y*9*j,col)
func _draw():
	if game==null:return
	width=size.x
	height=size.y
	buttons.clear()
	if game.state=="reel" and not game.in_view:return
	if game.state in ["start","pause","won","lost"]:
		menu()
		return
	if game.soundoff:txt(Vector2(width-68.,72.),"MUTED   [M]",17,G,M,1.)
	var c=size*.5
	var m=Vector2(66.,61.)
	var anchor=m+Y*13.
	var hp=clampf(game.shield,0.,100.)
	var energy=clampf(game.charge,0.,100.)
	var focus=game.focus
	var sh=CY if hp>32 else AM
	var en=CY if energy>19 else AM
	diamond(anchor+X*9-Y*6,12,AM,2.8)
	rect(anchor+X*7-Y*8,Vector2(4,4),AM)
	txt(anchor+X*34,"ARRAY   /   07",19,W)
	txt(anchor+X*34+Y*31,game.current_task,21,G)
	var k=Vector2(74.,height-66.)
	rect(k-Y*25,Vector2(9,24),sh)
	rect(k-X*7-Y*18,Vector2(23,9),sh)
	txt(k+X*31,"%03d"%ceili(hp),48,W,B)
	for i in 10:
		var q=k+X*(116+i*18)-Y*14
		rect(q-Vector2(1,1),Vector2(16.,11.),Color(0,.026,.05,.68))
		rect(q,Vector2(14.,9.),sh if hp>i*10 else Color(.47,.57,.64,.54))
	var r=Vector2(width-68,height-66)
	txt(r-X*88-Y*4,"AE–71   /   PULSE",20,W,M,1.)
	txt(r,"%03d"%ceili(energy),51,en,B,1.)
	rect(r+Vector2(-261.,10.),Vector2(261.,5.),Color(.019,.051,.07,.73))
	rect(r+Vector2(-261.,10.),Vector2(2.61*energy,5.),en)
	if game.drained:txt(r+Vector2(0,-62),"RECHARGING",18,AM,M,1.)
	var radius=8.8+game.kick*9.-focus*6.4
	var hit=game.hitmark
	var kill=game.killmark
	for i in 4:
		var n=X.rotated(i*PI*.5)
		if focus<.93:
			sl(c+n*radius,c+n*(radius+8.),Color(0,0,0,.58),3.8)
			sl(c+n*radius,c+n*(radius+8.),Color(1.,1.,1.,1.-focus),1.85)
		if hit>.0 or kill>.0:
			n=n.rotated(PI*.25)
			var color=AM if kill>.0 else W
			color.a=maxf(hit,kill)
			sl(c+n*(12.+hit*7.),c+n*(24.+hit*7.),color,2.55)
	draw_circle(c,3.3,Color(0,0,0,.64))
	draw_circle(c,2.05,CY if focus>.65 else W)
	if focus>.65:draw_arc(c,14.,.54,PI*1.84,34,Color(.34,1.,.95,.51),1.2,true)
	if game.state=="play":
		for d in game.bots:
			if not d.node.visible or not d.active:continue
			var p=d.node.global_position
			var rel=game.cam.to_local(p)
			var pos=game.cam.unproject_position(p)
			if rel.z>0. or not Rect2(Vector2(48,48),size-Vector2(96,96)).has_point(pos):
				var v=Vector2(rel.x,-rel.y if rel.z<0 else absf(rel.y)+.01).normalized()
				var a=c+v*minf(width*.38,height*.38)
				draw_colored_polygon(PackedVector2Array([a+v*11.,a-v*6.+v.orthogonal()*7.,a-v*6.-v.orthogonal()*7.]),AM)
			elif d.windup>.0 and d.windup<.61:
				draw_arc(pos,36.,-.5*PI,-.5*PI+TAU*(1.-d.windup/.61),48,AM,2.5,true)
		if game.kills>=game.quota:
			var p=game.relay+Vector3.UP*2.4
			var dist=game.player.position.distance_to(game.relay)
			if not game.cam.is_position_behind(p):
				var loc=game.cam.unproject_position(p).clamp(Vector2(48,112),size-Vector2(48,145))
				diamond(loc,18.,CY,3.)
				txt(loc-Y*30,"%02d M"%roundi(dist),20,W,M,.5)
			if dist<2.95:
				txt(c+Y*115.,"HOLD LINK" if game.touch_mode else "HOLD  E    /    RESTORE LINK",22,W,M,.5)
				rect(c+Vector2(-131.,132.),Vector2(262.,4.),Color(.18,.25,.31,.71))
				rect(c+Vector2(-131.,132.),Vector2(262.*game.link_progress,4.),CY)
		if game.damage>.04:
			draw_arc(c,172.,game.bearing-.36,game.bearing+.36,25,Color(1.,.27,.08,game.damage),4.,true)
		if game.touch_mode:touch_controls()

func touch_controls():
	var base=game.stick_base
	draw_circle(base,119,Color(.01,.05,.08,.35))
	draw_arc(base,119.,0.,TAU,70,Color(1,1,1,.5),3.,true)
	draw_circle(base+game.movement*82.,46,Color(1.,1.,1.,.62))
	for k in game.touch_targets:
		if k=="LINK" and game.kills<game.quota:continue
		var pos=game.touch_targets[k]
		var r=106. if k=="PULSE" else 77.
		var pressed=game.fingers.values().has(k)
		var col=AM if k=="PULSE" else (CY if k=="LINK" else W)
		draw_circle(pos,r,col if pressed else Color(.01,.05,.08,.52))
		draw_arc(pos,r,0.,TAU,60,col,3.,true)
		txt(pos+Y*12.,k,38 if k=="PULSE" else 32,INK if pressed else col,B,.5,false)

func menu():
	var g=game
	var anchor=Vector2(108,height*.285)
	var title={"start":"BREAKWATER","pause":"PAUSED","won":"LINK RESTORED","lost":"SIGNAL LOST"}[g.state]
	var detail={"start":"NORTH ATLANTIC     /     RELAY STATION  07","pause":"MISSION     /     ON HOLD","won":"MISSION COMPLETE     /     ARRAY ONLINE","lost":"MISSION FAILED     /     ARRAY OFFLINE"}[g.state]
	var sub={"start":"Clear the hostile drones and bring the array back online.","pause":"Clear the deck, then hold E at the uplink console.","won":"Nine drones down. Transmission confirmed.","lost":"Use the cargo stacks for cover while your shield recharges."}[g.state]
	if game.touch_mode and g.state=="pause":sub="Clear the deck, then hold LINK at the uplink console."
	var dark=Color(.008,.029,.043,.83)
	var clear=Color(.008,.029,.043,.037)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(width*.79,0.),Vector2(width*.79,height),Vector2(0.,height)]),PackedColorArray([dark,clear,clear,dark]))
	rect(Vector2(width*.79,0.),Vector2(width*.21,height),clear)
	rect(anchor-Y*16,Vector2(5,19),AM)
	txt(anchor+X*26,detail,22,AM)
	if g.state=="start":
		var logo_box=Rect2(anchor+Vector2(-31.,24.),Vector2(928.,156.73))
		draw_texture_rect(LOGO,Rect2(logo_box.position+Vector2(1.,4.),logo_box.size),false,Color(0.,0.,0.,.6))
		draw_texture_rect(LOGO,logo_box,false)
	else:
		txt(anchor+Y*165,title,171,W,B)
	txt(anchor+Y*230,sub,21,G)
	if g.state in ["won","lost"]:
		var stats="%02d / 09 DRONES     %02d:%02d"%[g.kills,int(g.victory_time)/60,int(g.victory_time)%60]
		txt(anchor+Y*265,stats,18,CY)
	var options=["DEPLOY","EXIT"] if g.state=="start" else (["RESUME","RESTART","EXIT"] if g.state=="pause" else ["REDEPLOY","EXIT"])
	hover=-1
	for i in options.size():
		var p=anchor+Y*(286.+i*(101. if game.touch_mode else 76.))
		var box=Rect2(p,Vector2(400,88) if game.touch_mode else Vector2(319,60))
		buttons.append([box,options[i]])
		var on=box.has_point(get_local_mouse_position())
		if on:hover=i
		var fg=INK if on or i==0 else W
		draw_rect(box,AM if on else (W if i==0 else Color(.025,.058,.081,.76)))
		if game.touch_mode:
			txt(p+Vector2(25,59),options[i],44,fg,B,0,false)
			continue
		txt(p+Vector2(21,41),options[i],31,fg,B,0,false)
		if i==0:txt(p+Vector2(294,37),"ENTER",17,fg,M,1.,false)
		else:txt(p+Vector2(292,37),">",17,fg,M,1.,false)
	var left=Vector2(108.,height-87.)
	if game.touch_mode:
		txt(left,"DRAG LEFT TO MOVE       /       DRAG RIGHT TO LOOK       /       HOLD PULSE TO FIRE",26,G)
		return
	txt(left,"WASD   MOVE      SHIFT   SPRINT      SPACE   JUMP      LMB   PULSE      RMB   FOCUS      E   UPLINK",18,G)
	txt(Vector2(width-83.,height-87.),"F   FULLSCREEN    /    F3   "+("HIGH" if g.quality else "LITE"),18,G,M,1.)
