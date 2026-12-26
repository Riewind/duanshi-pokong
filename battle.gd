extends Node2D
const Heavy=preload("res://heavy.gd")
var authored=true
var arc=true
var arc_tail=0.
var arc_branch=0
const motion=preload("res://motion.gd").TRACKS
const atlas=preload("res://assets/arc.png")
const rim=preload("res://assets/arc_mask.png")
const GOLD_GRIPS=[Vector2(40,-120),Vector2(56,-180),Vector2(124,-92),Vector2(76,-72)]
const GOLD_BRACE=0
const GOLD_LIFT=1
const GOLD_STRIKE=2
const GOLD_SETTLE=3

# Exposure is independent from physics. The key is the elapsed source tick,
# the value is the drawing held until the next key. Hit poses never play early.
var crisp=true
const HEAVY_KEYS=[[0,0],[10,16],[22,21],[32,34],[43,48],[57,53],[63,61],[66,66],[70,71],[77,79],[88,88],[96,96],[102,102]]
const CUT_KEYS=[
	[[0,0],[8,12],[18,21],[27,30],[34,35],[40,39],[42,42],[46,48],[54,55],[62,62]],
	[[0,0],[8,10],[17,21],[28,30],[36,36],[40,40],[42,42],[46,48],[54,55],[62,62]],
	[[0,0],[9,12],[20,21],[28,29],[39,38],[42,42],[46,48],[54,55],[62,62]],
	[[0,0],[6,9],[13,21],[21,29],[29,34],[38,37],[41,40],[42,42],[46,48],[54,55],[62,62]],
	[[0,0],[9,12],[18,21],[27,30],[34,34],[40,39],[42,42],
	 [46,45],[50,49],[55,54],[57,57],[61,60],[65,64],[70,69],[72,72],
	 [77,76],[82,84],[90,86],[94,93],[96,96],[100,100],[108,108],[116,116]]
]
func exposure(keys,f):
	for i in range(keys.size()-1,-1,-1):
		if f>=keys[i][0]:return keys[i][1]
	return 0

# The contact sample is fixed even in easy mode. Only the early windup stretches.
func arc_frame():
	if wind<=0:
		var post=clampi(66+roundi((.6-arc_tail)*60.),66,102)
		return exposure(HEAVY_KEYS,post) if crisp else post
	var f=66.-wind*60. if wind<=.3 else 48.*(length_-wind)/maxf(.01,length_-.3)
	var idx=clampi(floori(f+.001),0,65)
	if crisp:return exposure(HEAVY_KEYS,idx)
	return idx if idx>=56 else idx-idx%3

func trace_point(field,idx,pos,dir):
	var p=motion[sprite_row()][idx][field]
	return pos+Vector2(-dir*p[0],-p[1])*4.

func arc_trail(pos,dir):
	var f=arc_frame()
	if f<57 or f>77:return
	var k=(.55 if reduced else 1.)*smoothstep(56,64,f)*(1.-smoothstep(65,71 if arc_branch else 77,f))
	var p=trace_point("tip",f,pos,dir)
	var steps=mini(10,f-55)
	if arc_branch and f>=66:steps=mini(steps,72-f)
	for i in range(1,steps+1):
		var q=trace_point("tip",f-i,pos,dir)
		var w=sin(PI*(i-.5)/steps)*k
		draw_line(p,q,Color(1.,.53,.01,.24*k),4+67*w)
		draw_line(p,q,Color(1.,.81,.03,.95*k),3+32*w)
		draw_line(p,q,Color(1.,1.,.89,k),2+9*w)
		p=q

var clean=false
const FLOOR_Y=552.
# Every special is a finisher. The cue and input share one clock.
const STRINGS=[
	[[.81,0],[1.1,1]],
	[[.78,0],[1.15,2]],
	[[.78,0],[.56,0]],
	[[.73,0],[.49,0],[1.08,2]],
	[[.75,0],[.53,0],[1.04,1]],
	[[.81,0],[.62,0]],
	[[.76,0],[.46,0],[.61,0]],
	[[.77,0],[14./60.,0],[14./60.,0],[23./60.,0]]]
const FAST=7
const BEATS=[42,57,72,96]
var track=-1
var stroke_id=0
var follow=0.
var sets=0
var run_parries=0
var practice=false

func track_frame():
	var end=BEATS[stroke_id] if track==FAST else 42
	if wind<=0:
		var post=mini(119,end+roundi((.38-follow)*60.))
		return exposure(CUT_KEYS[track-3],post) if crisp else post
	if crisp and track==6 and wind<.32:return 34 if wind>.067 else 40
	var start=BEATS[stroke_id-1] if track==FAST and stroke_id else 0
	var frame=clampi(roundi(lerpf(start,end,1.-wind/length_)),start,end-1)
	return exposure(CUT_KEYS[track-3],frame) if crisp else frame

func sprite_row():
	return track if track>=0 else arc_branch

func cue_chain():
	return track==FAST and stroke_id<3 and broken<=0 and (wind>0 or follow>0)
var style=0
var bind_style=0
var bind_duration=.265
var bind_time=0.
var deflected=false
var rebound=0.
var contact=Vector2.ZERO
func precision():
	return .235 if easy else .165

var free_hits=0
var opening=0.
var perfect=false
var opens=0
var finishers=0
var warning_played=false
var relief=0.
var damage_taken=0
var lesson=0
var recap=""
func cue_window():
	return .74 if easy else .60

func special():
	return wind>0 and kind!=0 and state=="fight"

func lit():
	return special() and wind<=cue_window()

var hero={}
var foe={}
var audio=[]
var font=preload("res://assets/font/fusion-pixel-12px-monospaced-zh_hans.ttf")
var time=0.
var x=385.
var y=0.
var vy=0.
var ex=895.
var face=1
var ef=-1
var hp=100
const MAX_LIFE=960
var life=MAX_LIFE
var chip=float(MAX_LIFE)
var wounds=[]
# World-space recoil. Apply displacement after hit-stop, including on KO.
const SLIDE=.1333333333
var remaining=Vector2.ZERO
var slide=0.
var heel=Vector2.ZERO
var step_age=1.
func separate(hero_distance,foe_distance):
	var away=1. if x>=ex else -1.
	remaining=Vector2(away*hero_distance,-away*foe_distance)
	slide=SLIDE
	step_age=0.
	heel=Vector2(x,ex)

func step_back(dt):
	if slide<=0:return
	var ratio=maxf(0.,slide-dt)/slide
	var delta=remaining*(1.-ratio*ratio)
	remaining-=delta
	slide=maxf(0.,slide-dt)
	x=clampf(x+delta.x,73,1207)
	ex=clampf(ex+delta.y,73,1207)

func skid(px,start):
	if clean or reduced or step_age>=.21 or absf(px-start)<5.:return
	var alpha=1.-step_age/.21
	var d=signf(px-start)
	for j in 4:
		var a=Vector2(start+d*(j*7-12),FLOOR_Y-2+j*3)
		draw_line(a,a+Vector2(-d*(13+j*5)*alpha,-step_age*(48+j*21)),Color(.63,.88,1.,alpha*.85),3.)

var echo_ready=false
var echo=0.
var strikes=0
var approach=1
const CUTS=[.46,.29,.12]

func wound(amount,direction):
	var dealt=mini(life,amount)
	life-=dealt
	var distance=54 if amount>=30 else (40 if amount>=24 else 27)
	separate(0 if ultimate>0 or echo>0 else 8, distance)
	# A crossing finisher knocks the target along the cut.
	if ultimate>0 or echo>0:remaining.y=direction*distance
	wounds.append([Vector2(clampf(ex+direction*64,50,1230),377),dealt,0.])
	combo+=1
	last=1.5

func chase(dt):
	var old=echo
	echo=maxf(0,echo-dt)
	x=lerpf(path_end,path_start,smoothstep(.42,.56,echo))
	if strikes>=3 or echo>CUTS[strikes] or old<=CUTS[strikes]:return
	var d=approach*(-1 if strikes==1 else 1)
	wound([14,18,36][strikes],d)
	wounds.back()[0].x=clampf(ex+approach*[-116,116,0][strikes],50,1230)
	var heavy=strikes==2
	snd(6 if heavy else 5,[1.,1.28,.82][strikes])
	if heavy:snd(8,1.22,-9)
	burst(Vector2(ex-d*18,452),Color("62ebff"),1.88 if heavy else .84,"追 影")
	damage_stance([6,8,16][strikes])
	strikes+=1

var posture=100.
var balance=100.
var attack=0.
var duration=.39
var chain=0
var counter=false
var riposte=0.
var buffer=0.
var hit=false
var guard=false
var parry=0.
var cd=0.
var hurt=0.
var dash=0.
var dx=1
var dodged=false
var air=false
var pattern=0
var seq=0
var wait=.25
var wind=0.
var length_=1.
var kind=0
var recovery=0.
var broken=0.
var peace=0.
var safe=0.
var slow=0.
var freeze=0.
var impact=0.
var streak=0
var best=0
var count=0
var combo=0
var last=0.
var elapsed=0.
var note=""
var flash=0.
var charge=0
var ultimate=0.
var path_start=0.
var path_end=0.
var state="ready"
var easy=false
var muted=false
var reduced=false
var todo={}
var clouds=[]
var ghost=[]
var fx=[]
var camera=Camera2D.new()
var bg_scroll=0.
var bg=preload("res://stage.gd").new()
var music=AudioStreamPlayer.new()
var flare=preload("res://assets/flare_01.png")
var spark=preload("res://assets/spark_02.png")
var star=preload("res://assets/star_03.png")
var smoke=preload("res://assets/smoke_01.png")
var slash=preload("res://assets/slash_04.png")
var ticks=0

func _ready():
	add_child(bg)
	bg.z_index=-2
	add_child(camera)
	camera.position=Vector2(640,360)
	camera.zoom=Vector2(.5,.5)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for anim in ["Idle","Run","Attack1","Attack2","Jump","Fall","Hurt","Death"]:
		hero[anim]=load("res://assets/hero/"+anim+".png")
		foe[anim]=load("res://assets/foe/"+anim+".png")
	hero["GoldExchange"]=preload("res://assets/hero/GoldExchange.png")
	prepare_poses()
	Heavy.forge(foe)
	for file in ["wind","bell","drums","parry","rain","cut","crush","block","shatter","finisher","rift"]:
		audio.append(load("res://assets/"+file+".wav"))
	add_child(music)
	music.stream=audio[4]
	music.volume_db=-10
	music.finished.connect(func():music.play())
	if DisplayServer.get_name()!="headless":music.play()
	for i in 350:clouds.append(Vector2(randf_range(-40,1530),randf_range(-40,770)))

func snd(i,pitch=1.,db=-3.):
	if muted or DisplayServer.get_name()=="headless":return
	var a=AudioStreamPlayer.new()
	add_child(a)
	a.stream=audio[i]
	a.pitch_scale=pitch*randf_range(.97,1.03) if i in [0,5,6,7] else pitch
	a.volume_db=db-([6,3,4,2,0,0,0,0,0,0,0][i])
	a.finished.connect(a.queue_free)
	a.play()

var wave_on=false
var wave_x=0.
var wave_dir=1
var spent=false
var gold_ready=false
var gold_cut=false

func begin():
	wave_on=false
	gold_ready=false
	gold_cut=false
	state="fight"
	remaining=Vector2.ZERO
	slide=0.
	step_age=1.
	track=-1
	stroke_id=0
	follow=0
	sets=0
	practice=false
	run_parries=0
	arc_tail=0
	arc_branch=0
	bind_time=0
	deflected=false
	rebound=0
	style=0
	free_hits=0
	opening=0.
	opens=0
	finishers=0
	lesson=0
	recap=""
	damage_taken=0
	relief=0
	warning_played=false
	perfect=false
	dodged=false
	hit=false
	counter=false
	move=0
	charge=0
	ultimate=0
	x=385
	ex=895
	y=0
	vy=0
	face=1
	ef=-1
	hp=100
	life=MAX_LIFE
	chip=MAX_LIFE
	wounds.clear()
	echo_ready=false
	echo=0
	strikes=0
	posture=100
	balance=100
	attack=0
	chain=0
	buffer=0
	riposte=0
	guard=false
	parry=0
	cd=0
	hurt=0
	dash=0
	pattern=FAST
	seq=0
	wait=.65
	wind=0
	recovery=0
	broken=0
	safe=0
	peace=0
	slow=0
	freeze=0
	impact=0
	combo=0
	streak=0
	count=0
	elapsed=0
	flash=0
	fx.clear()
	ghost.clear()
	todo.clear()

func _exit_tree():
	music.stop()
	music.stream=null
	audio.clear()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="fight":
		state="pause"
		todo.clear()

func _input(ev):
	if not ev is InputEventKey or not ev.pressed or ev.echo:return
	var k=ev.keycode
	if k==KEY_U:
		begin()
		practice=true
		ex=735.
		x=545.
		pattern=FAST
		seq=0
		wait=.35
		return
	if k==KEY_I:
		begin()
		x=235.
		ex=960.
		pattern=1
		seq=1
		wait=.35
		return
	if k==KEY_Y:
		begin()
		ex=735.
		x=545.
		pattern=0
		seq=1
		wait=.35
		return
	if k==KEY_V:
		crisp=not crisp
		return
	if k==KEY_P:
		arc=not arc
		return
	if k==KEY_H:
		clean=not clean
		return
	if k==KEY_M:
		muted=not muted
		music.volume_db=-80 if muted else -10
	if k==KEY_F:reduced=not reduced
	if k==KEY_R:
		begin()
		return
	if k==KEY_ESCAPE:
		todo.clear()
		if state=="fight":state="pause"
		elif state=="pause":state="fight"
	if state!="fight":
		if k==KEY_T:easy=not easy
		if k==KEY_ENTER:
			if state=="pause":state="fight"
			else:begin()
		return
	todo[k]=true

func burst(pos,color,power,what):
	fx.append([pos,color,power,what,0.,randf()*6])
	impact=maxf(impact,power)
	freeze=maxf(freeze,.04*power)
	note=what
	flash=.46

func damage_stance(n):
	if broken>0:return
	peace=0.
	balance=maxf(0,balance-n)
	if balance<=0:
		broken=3
		wind=0
		recovery=0
		wait=.82

		relief=0
		seq=0
		burst(Vector2(ex,438),Color("ffbc35"),2.4,"破 势")
		snd(8,.93,-5)

func player_hit():
	if abs(x-ex)>254 or y>149 or (ex-x)*face< -24:return
	if broken<=0 and opening<=0 and not counter:
		if free_hits>=2:
			separate(25,17)
			snd(7,1.14,-6)
			if wind<=0 and y<20:
				rebound=.175
				ef=-face
				contact=Vector2((x+ex)*.5,437)
				burst(contact,Color("a5c6d5"),.94,"架 住")
			else:burst(Vector2(ex-face*51,451),Color("a5c6d5"),.65,"架 住")
			damage_stance(2)
			return
		free_hits+=1
	if counter and gold_cut:
		wound(58,face)
		snd(9,1.17,-3)
		burst(Vector2(ex,438),Color("ffcd47"),2.05,"断金斩")
		fx.back()[5]=face
		damage_stance(29)
		return
	var dmg=38 if counter else (27 if air else [12,16,24][chain])
	wound(dmg,face)
	snd(6 if counter or air or chain==2 else 5,[1.06,.97,.9][chain],-3)
	burst(Vector2(ex-face*33,463),Color("ff8744"),1.65 if counter or air else 1.,"反 击" if counter else ("落 斩" if air else ""))
	damage_stance(22 if counter else 10)

func launch_wave():
	wave_on=true
	wave_dir=ef
	wave_x=ex+ef*216
	snd(10,1.,0)
	impact=maxf(impact,1.28)
	spent=dodged or ((x-ex)*ef>=-23 and (x-ex)*ef<258)
	if spent:enemy_hit()

func advance_wave(dt,old_x):
	if not wave_on:return
	var prior=wave_x
	wave_x+=wave_dir*dt*(1120 if easy else 1390)
	# Sweep both paths, even on the fastest dash frame.
	if not spent and (old_x-prior)*wave_dir>=-42 and (x-wave_x)*wave_dir<=42:
		spent=true
		dodged=dash>.09
		enemy_hit(true)
		if perfect:opens+=1
	if wave_x>1510 or wave_x< -230:wave_on=false

func enemy_hit(projectile=false):
	var close=absf(ex-x)<258 and (x-ex)*ef>=-23
	if not projectile and not close and not dodged:return
	if ultimate>0 or echo>0:return
	if kind!=1 and (dash>.09 or dodged):
		if dodged or dash>.23:
			slow=.48
			echo_ready=true
			perfect=true
			opening=1.75
			free_hits=0
			riposte=1.04
			snd(0,.55,1)
			snd(1,1.46)
			burst(Vector2(x,435),Color("8ff7ff"),1.22,"瞬 身")
		return
	if y>105 and kind==0:return
	safe=0.
	if kind!=2 and (parry>0 or guard):
		deflected=parry>0
		if style==3:arc_branch=2 if deflected else 1
		bind_style=style
		bind_duration=.14 if track==FAST and stroke_id<3 else (.265 if deflected else .18)
		bind_time=bind_duration
		face=-ef
		recovery=0
		contact=Vector2((x+ex)*.5,[432,467,448,408][style])
		if track>=0:
			var p=Vector2(ex,FLOOR_Y)
			var a=trace_point("grip",track_frame(),p,ef)
			var b=trace_point("tip",track_frame(),p,ef)
			contact=a.lerp(b,clampf((absf(x-ex)*.54-absf(ex-a.x))/maxf(1.,absf(b.x-a.x)),.12,.88))
		elif arc and style==3:
			var reach=clampf(absf(ex-x)*.53,75.,111.)
			contact=Vector2(ex+ef*reach,FLOOR_Y-168+(reach-48)*.50)
	if parry>0 and kind!=2:
		separate(12,72 if kind==1 else (48 if track==FAST and stroke_id==3 else 27))
		perfect=true
		opening=1.52 if kind==1 else .86
		free_hits=0
		count+=1
		gold_ready=kind==1
		charge=mini(3,charge+(2 if gold_ready else 1))
		streak+=1
		best=maxi(streak,best)
		riposte=.87 if kind==1 else .58
		parry=0
		posture=minf(100,posture+14)
		cd=0
		if track==FAST:
			run_parries+=1
			snd(3,[1.01,1.14,1.29,.81][stroke_id],-1)
			if stroke_id<3:
				riposte=0
				opening=0
			elif run_parries==4:
				snd(9,1.28,-8)
				riposte=1.05
		elif gold_ready:snd(3,.96,2)
		else:snd(3,[.96,1.09,1.19][(streak-1)%3],0)
		if gold_ready:
			burst(contact,Color("ffbf34"),2.34,"鸣 金")
			freeze=.12
		else:burst(contact,Color("ffd579"),1.56,"弹 反")
		if track==FAST and stroke_id<3:freeze=.026
		damage_stance([22,22,22,34][stroke_id] if track==FAST else (41 if kind==1 else 24))
		return
	streak=0
	if guard and kind!=2:
		free_hits=0
		posture=maxf(0,posture-(55 if kind==1 else 24))
		separate(48 if kind==1 else 32,10)
		snd(7,1.,-5)
		burst(contact,Color("a1b6c8"),.77,"格 挡")
		if posture==0:
			hurt=1.18
			guard=false
			note="失 衡"
		return
	damage_taken+=1
	dash=0
	guard=false
	streak=0
	recap=["白刀可格挡或闪避","黄刀按住 K，临近命中点按可拼刀","红刀出鞘，迎着剑气穿身"][kind]
	hp=maxi(0,hp-([14,21,27][kind] if not easy else [8,12,16][kind]))
	if kind==1 or not (counter and attack>0):
		attack=0
		hurt=.27
		riposte=0
		buffer=0
	separate([52,67,76][kind],9)
	snd(6,.81,-4)
	burst(Vector2(x,466-y),Color("ff4935"),1.35,"受 击")

var move=0
func player(dt,dir,held):
	move=0
	guard=false
	if y>0 or vy>0:
		vy-=1950*dt
		y=maxf(0,y+vy*dt)
	if hurt>0:
		hurt-=dt
		if hurt<=0 and posture<=0:posture=100.
		return
	if echo>0:
		chase(dt)
		return
	if ultimate>0:
		var old=ultimate
		ultimate=maxf(0,ultimate-dt)
		x=lerpf(path_end,path_start,smoothstep(.26,.44,ultimate))
		if old>.265 and ultimate<=.265:
			wound(64,face)
			snd(9,1.,-2)
			burst(Vector2(ex,443),Color("ffd461"),2.9,"一 线 天")
			damage_stance(33)
		return
	if dash>0:
		if todo.has(KEY_J):
			if riposte>0:buffer=dash+.12
			elif (dodged and wind>0) or (wave_on and not spent):buffer=wind+dash+.12
		var prev=dash
		dash=maxf(0,dash-dt)
		x+=dx*315*(smoothstep(0.,.36,prev)-smoothstep(0.,.36,dash))
		if kind!=1 and wind>0 and wind<.17 and absf(x-ex)<237 and prev>wind+.09:dodged=true
		return
	if echo_ready and riposte>0 and (todo.has(KEY_J) or buffer>0):
		echo_ready=false
		echo=.56
		strikes=0
		approach=1 if ex>=x else -1
		if ex+approach*164>1207 or ex+approach*164<73:approach=-approach
		path_start=x
		path_end=ex+approach*164
		face=-approach
		slow=0
		attack=0
		buffer=0
		parry=0
		riposte=0
		snd(0,1.6)
		return
	if dodged and wind>0 and (buffer>0 or todo.has(KEY_J)) and not todo.has(KEY_K):
		buffer=wind+.12
		return
	# A fresh defensive input in the bright window overrides a queued swing.
	var respond=(lit() and todo.has(KEY_SPACE)) or (wind>0 and wind<.32 and todo.has(KEY_K) and cd<=0)
	var can=attack<=0 or (hit and not counter) or respond
	if can and charge==3 and todo.has(KEY_L) and absf(x-ex)<535 and y==0:
		charge=0
		ultimate=.45
		path_start=x
		path_end=clampf(ex+signf(ex-x)*211,73,1207)
		face=1 if ex>x else -1
		attack=0
		buffer=0
		parry=0
		riposte=0
		snd(0,.7)
		return
	if can:
		face=1 if ex>=x else -1
		if todo.has(KEY_SPACE):
			if lit() and kind==2 and absf(x-ex)<344:dodged=true
			dash=.36
			dx=dir if dir else face
			if x+dx*200<45 or x+dx*200>1235:dx=-dx
			attack=0
			parry=0
			buffer=0
			snd(0,1.35)
			return
		if todo.has(KEY_K) and cd<=0:
			parry=precision()
			cd=.275
			snd(0,1.48,-12)
			attack=0
			buffer=0
		if todo.has(KEY_W) and y<=0:
			vy=853.
			y=1
			attack=0
	if todo.has(KEY_J) and not respond:buffer=.25
	if attack>0:
		attack=maxf(0,attack-dt)
		if not hit and attack<=duration*.47:
			hit=true
			player_hit()
		if attack<=0 and buffer<=0:chain=0
	if attack<=0 and buffer>0:
		chain=(chain+1)%3 if hit and last>.94 else 0
		hit=false
		counter=riposte>0
		gold_cut=counter and gold_ready
		gold_ready=false
		air=y>0
		if air:vy=-1050.
		riposte=0
		duration=.51 if counter or chain==2 else .385
		attack=duration
		buffer=0
		parry=0
		snd(0,1.12 if chain==0 else .85)
	guard=attack<=0 and (held or parry>0)
	move=dir
	x+=dir*dt*(159 if guard or attack>0 else 393)
	if attack>0 and not hit and absf(x-ex)>161 and (ex-x)*face>0:
		x+=face*dt*(1690 if gold_cut else (1280 if counter else 411))

func choose():
	sets+=1
	if practice or sets%3==0:
		pattern=FAST
		seq=0
		return
	if lesson==0:
		lesson=1
		pattern=1
		seq=0
		return
	var pool=[0,1,2,6] if life>MAX_LIFE/2 else [0,1,3,4,5,6]
	if easy:pool=[0,1]
	pool.erase(pattern)
	pattern=pool.pick_random()
	seq=0

func ai(dt):
	if broken>0:
		broken-=dt
		if broken<=0:
			free_hits=0
			balance=100
			choose()
		return
	if wind>0:
		var prev=wind
		wind=maxf(0,wind-dt)
		if wind<.00001:wind=0.
		if (wind>.225 or kind==1) and not dodged:ef=1 if x>ex else -1
		if kind>0 and not warning_played and wind<=cue_window():
			warning_played=true
			snd(kind,1.,0.)
		if prev>.145 and wind<=.145:snd(0,1.34 if kind==0 else .94)
		if kind==1 and wind<.18 and absf(x-ex)>190:ex+=ef*minf(absf(x-ex)-190,dt*1620)
		elif kind==2:
			if wind<.05 and not dodged:ex+=ef*minf(maxf(0.,(x-ex)*ef-151),dt*1350)
		elif wind<.16 and (x-ex)*ef>179:ex+=ef*dt*962.
		if wind<=0:
			follow=.38 if track>=0 else 0.
			arc_tail=.6 if style==3 else 0.
			arc_branch=0
			recovery=.28
			seq+=1
			var end=seq>=STRINGS[pattern].size()
			perfect=false
			if kind!=0:finishers+=1
			if kind==2:launch_wave()
			else:enemy_hit()
	
			if kind!=0 and (perfect or (kind==1 and bind_time>0)):opens+=1
			if broken>0:return
			if end or hurt>0:
				var was_fast=pattern==FAST
				if not perfect:free_hits=0
				choose()
				wait=1.32 if life<=MAX_LIFE/2 else 1.62
				if perfect:wait+=.32
				if was_fast:wait=maxf(wait,1.95)
				if easy:wait+=.38
				if hurt>0:wait=maxf(wait,hurt+1.16)
				relief=wait
			elif pattern==FAST:wait=0.
			else:wait=.30 if life<=MAX_LIFE/2 else .36
		return
	wait-=dt
	if wait>0:return
	ef=1 if x>ex else -1
	if absf(ex-x)>239 and STRINGS[pattern][seq][1]!=2:
		ex+=ef*(304 if life<=MAX_LIFE/2 else 256)*dt
	else:
		var next=STRINGS[pattern][seq]
		kind=next[1]
		style=(pattern+seq)%3 if kind==0 else (3 if kind==1 else 4)
		track=FAST if pattern==FAST else ([3,4,5,-1,6][style])
		stroke_id=seq if pattern==FAST else 0
		if pattern==FAST:
			style=[0,1,2,0][seq]
			if seq==0:run_parries=0
		length_=next[0]*(1.22 if easy else 1.)
		warning_played=false
		wind=length_
		dodged=false

func sim(dt,dir,held):
	elapsed+=dt
	step_age+=dt
	step_back(dt)
	follow=maxf(0.,follow-dt)
	arc_tail=maxf(0.,arc_tail-dt)
	bind_time=maxf(0.,bind_time-dt)
	rebound=maxf(0.,rebound-dt)
	safe+=dt
	peace+=dt
	last-=dt
	cd-=dt
	parry-=dt
	buffer-=dt
	recovery-=dt
	relief=maxf(0.,relief-dt)
	opening=maxf(0.,opening-dt)
	riposte-=dt
	if riposte<=0:
		echo_ready=false
		gold_ready=false
	if last<=0:combo=0
	if safe>1.6 and hurt<=0:posture=minf(100,posture+dt*25)
	if peace>3.25 and broken<=0:balance=minf(100,balance+dt*8)
	var old_x=x
	player(dt,dir,held)
	if life>0:advance_wave(dt,old_x)
	if life>0 and hp>0:ai(dt)
	todo.clear()
	if dash<=0 and echo<=0 and ultimate<=0 and absf(x-ex)<142 and y<98:
		var k=1 if x>=ex else -1
		var center=clampf((x+ex)*.5,144,1136)
		x=center+71*k
		ex=center-71*k
	x=clampf(x,73,1207)
	ex=clampf(ex,73,1207)
	if hp<=0 or life<=0:
		state="win" if life<=0 else "lost"
		wait=0.
		wind=0
		guard=false
		todo.clear()

func _physics_process(dt):
	if state=="pause":return
	time+=dt
	for w in wounds:w[2]+=dt
	while wounds.size() and wounds[0][2]>.62:wounds.pop_front()
	if wounds.is_empty() or wounds.back()[2]>.26:
		chip=move_toward(chip,life,dt*225)
	flash-=dt
	impact=maxf(0,impact-dt*6)
	for a in fx:a[4]+=dt
	while fx.size() and fx[0][4]>.54:fx.pop_front()
	for a in ghost:a[3]-=dt
	while ghost.size() and ghost[0][3]<=0:ghost.pop_front()
	if freeze>0:
		freeze-=dt
		return
	if state=="win" or state=="lost":
		step_age+=dt
		step_back(dt)
		wait+=dt
		echo=maxf(0.,echo-dt)
		ultimate=maxf(0.,ultimate-dt)
		attack=maxf(0.,attack-dt)
		y=maxf(0.,y-dt*900.)
		dash=0
		move=0
	if state!="fight":return
	slow-=dt
	if echo>.42 or ultimate>.26 or dash>0 or attack>0 and counter and not hit and not gold_cut:
		ghost.append([x,y,face,.145])
	sim(dt*(.37 if slow>0 else 1.),int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),Input.is_key_pressed(KEY_K))

func _process(dt):
	music.volume_db=move_toward(music.volume_db,-80. if muted else (-18. if special() or (wave_on and not spent) or gold_ready else -10.),dt*55.)
	if state=="pause":
		queue_redraw()
		return
	var shake=impact*2.7 if not reduced else .15
	camera.offset=Vector2(randf_range(-shake,shake),randf_range(-shake,shake)).snapped(Vector2(2,2))
	bg_scroll=lerpf(bg_scroll,(640.-(x+ex)*.5)*.042,dt*4)
	bg.position.x=snappedf(bg_scroll,4.)
	queue_redraw()
	ticks+=1
	if ticks==15 and "--shot" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/blade.png")
		music.stop()
		music.stream=null
		audio.clear()
		await get_tree().create_timer(.2).timeout
		get_tree().quit()

func txt(cx,cy,msg,size=18,c="fff2d1",width=400):
	var fs=48 if size>=30 else 24
	var pos=Vector2(cx-width*.5,cy).snapped(Vector2(2,2))
	draw_string(font,pos+Vector2(2,4),msg,HORIZONTAL_ALIGNMENT_CENTER,width,fs,Color("081425"))
	draw_string(font,pos,msg,HORIZONTAL_ALIGNMENT_CENTER,width,fs,Color(c))

func box(a,b,w,h,c):draw_rect(Rect2(a,b,w,h),Color(c))
func tex(t,pos,s,c,angle=0.):
	draw_set_transform(pos,angle)
	draw_texture_rect(t,Rect2(-s*.5,s),false,Color(c))
	draw_set_transform(Vector2.ZERO)

func fighter(is_p,pos,dir,anim,index,color=Color.WHITE,mirror=false):
	if anim=="Arc" or anim=="LightArc":
		var i=track_frame() if track>=0 else arc_frame()
		var tile=Rect2((i%32)*128,(sprite_row()*4+i/32)*112,128,112)
		draw_set_transform(pos.snapped(Vector2(4,4)),0,Vector2(-dir*4.,-1.32 if mirror else 4.))
		draw_texture_rect_region(atlas if anim=="Arc" else rim,Rect2(-64,-108,128,112),tile,color)
		draw_set_transform(Vector2.ZERO)
		return
	var img=hero[anim] if is_p else foe[anim]
	var size=4.
	var f=dir if is_p else -dir
	var frame=posmod(int(index),int(img.get_width()/200))
	var src=Rect2(frame*200,0,200,200)
	var left=95 if is_p else 92
	var base=122 if is_p else 128
	draw_set_transform(pos.snapped(Vector2(4,4)),0,Vector2(f*size,size*(-.33 if mirror else 1.)))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect_region(img,Rect2(-left,-base,200,200),src,color)
	draw_set_transform(Vector2.ZERO)

# Body plates retain the artist's legs, cloth and head. Replace the baked blade
# so the hands and cutting edge can meet at the actual collision location.
func prepare_poses():
	for low in [false,true]:
		var src=foe["Attack2" if low else "Attack1"].get_image().get_region(Rect2i(0,0,200,200))
		src.convert(Image.FORMAT_RGBA8)
		if low:src.fill_rect(Rect2i(0,90,69,42),Color.TRANSPARENT)
		else:src.fill_rect(Rect2i(85,70,28,22),Color.TRANSPARENT)
		foe["Low" if low else "High"]=ImageTexture.create_from_image(src)

		for row in range(64,136):
			for col in range(53,132):
				if src.get_pixel(col,row).a>.1:src.set_pixel(col,row,Color.WHITE)
		foe["LightLow" if low else "LightHigh"]=ImageTexture.create_from_image(src)

func crossing(pos,dir,player_side):
	var hand=Vector2(37,-86) if player_side else Vector2(38,-151)
	if bind_style==1:hand.y=-58 if player_side else -122
	if bind_style==3 and not player_side:hand.y=-171
	var target=Vector2((contact.x-pos.x)*dir,contact.y-pos.y)
	var t=1.-bind_time/bind_duration
	if crisp:t=0. if t<.30 else (.43 if t<.65 else .88)
	var release=smoothstep(.14,.92,t)
	if player_side and track>=0:
		var flip=1 if bind_style==1 else -1
		var u=smoothstep(.0,.8,t) if deflected else release
		var sweep=sin(u*PI)
		hand+=Vector2(17*sweep-15*u,flip*41*sweep-16*u)
		var roll=flip*.91*u if deflected else .19*u
		return [hand,(target-hand).angle()+roll,0,flip*sweep*.85]
	if arc and player_side and bind_style==3 and deflected:
		hand+=Vector2(-3,-22)*sin(t*PI)
		release=smoothstep(.04,.75,t)
	var turn=1. if player_side else -1.
	var angle=(target-hand).angle()+turn*release*((.96 if player_side else 1.44) if deflected else .32)
	hand+=Vector2(-16,-turn*23)*release
	return [hand,angle,0,release*(1.-release)*3.*turn]

func enemy_pose():
	var high=style==3
	var low=style==4
	var start=Vector2(32,-107)
	var loaded=[Vector2(16,-154),Vector2(22,-82),Vector2(-4,-101),Vector2(8,-184),Vector2(-8,-74)][style]
	var angle=[-1.94,.49,-.36,-2.64,2.96][style]
	var end=[.38,-.54,-.05,.44,-.12][style]
	var pull=smoothstep(0.,maxf(.16,length_-.32),length_-wind)
	var cut=1.-smoothstep(0.,.245 if high else .21,wind)
	var through=0. if wind>0 else smoothstep(0.,.14,.28-recovery)
	var hand=start.lerp(loaded,pull).lerp(Vector2(72 if style==2 else 58,-101 if not low else -83),cut)
	hand.y+=through*(12 if not low else -17)
	var a=lerpf(lerpf(-.89,angle,pull),end,cut*.8+through*.2)
	var trail=sin((cut*.64+through*.36)*PI)*signf(end-angle)
	return [hand,a,kind,trail]

const LIGHT=[Color("f2fcff"),Color("ffdb00"),Color("ff1928")]
func glow_power():
	if wind>0:
		if kind==0:return smoothstep(.0,.09,length_-wind)*(.74+.24*(1.-smoothstep(.15,.34,wind)))
		return 1. if lit() else 0.
	return smoothstep(.08,.28,recovery)

func aura(pos,dir,anim,power,overlay):
	var c=LIGHT[kind]
	var mask="Light"+anim
	var k=power*(.62 if reduced else 1.)
	if overlay:
		fighter(false,pos,dir,mask,0,Color(c,k*(.31 if kind else .19)))
		return
	var body=pos+Vector2(0 if anim=="Arc" else dir*41,-93)
	# Rim and trailing silhouettes stay attached to the animated body.
	if kind and not reduced:
		for i in [2,1]:
			var offset=Vector2(-dir*i*(27+9*sin(time*13)), -i*(18 if kind==1 else 4))
			fighter(false,pos+offset,dir,mask,0,Color(c,k*(.55 if i==1 else .25)))
	for d in [Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]:
		fighter(false,pos+d*8,dir,mask,0,Color(c,k*.92))
	tex(flare,body,Vector2(382,396),Color(c,k*.88))
	for j in 4:
		draw_circle(body,68+j*17,Color(c,.07*k))
	var foot=Vector2(body.x,FLOOR_Y)
	for j in 5:
		draw_line(foot-Vector2(78+j*14,0),foot+Vector2(78+j*14,0),Color(c,.13*k),4+j*5)
	if reduced:return
	for j in (19 if kind else 7):
		var f=fposmod(time*1.64+j*.367,1.)
		var p=foot+Vector2(103*sin(j*12.22),-f*246)
		var axis=Vector2(-dir*8,-30) if kind==1 else Vector2(-dir*41,-6)
		if kind==0:axis=Vector2(0,-18)
		draw_line(p,p+axis,Color(c,k*sin(f*PI)),4)

# The outer edge sweeps above the head, across the waist, or along the thrust.
func blade_wave(pos,dir):
	var u=1.-smoothstep(0.,.205,wind) if wind>0 else 1.+(.28-recovery)*3.6
	if authored and style==3 and wind>0:
		u=clampf((.17-wind)/.17,0.,1.)
	if u<=.01 or u>=1.87:return
	var strength=smoothstep(0.,.48,u)*(1.-smoothstep(1.04,1.87,u))*(.56 if reduced else 1.)
	var c=LIGHT[kind]
	var center=pos+Vector2(dir*24,-113)
	var previous=Vector2.ZERO
	for j in 34:
		var t=j/33.
		var a=clampf(u*.94,0.,1.25)-t*minf(u,.94)
		var pt=Vector2.from_angle(-2.14+2.38*a)*214
		if style==1:pt=Vector2.from_angle(.44-1.28*a)*218
		if style==2:pt=Vector2(282*a,18*sin(PI*a))
		if style==4:pt=Vector2(-193+462*a,38-48*sin(a*PI))
		pt.x*=dir
		pt+=center
		if j>0:
			var width=sin(PI*t)*strength
			draw_line(previous,pt,Color(c,.23*strength),3.+width*86)
			draw_line(previous,pt,Color(c,.91*strength),4.+width*45)
			draw_line(previous,pt,Color(1.,1.,1.,.96*strength),2.+width*13)
			var off=Vector2(0,-21) if style in [2,4] else (pt-center).normalized()*29
			draw_line(previous+off,pt+off,Color(c,.89*width),4.)
		previous=pt

func sword(pos,dir,blade,player_side,painted_arm=false):
	var h=pos+Vector2(blade[0].x*dir,blade[0].y)
	var v=Vector2.from_angle(blade[1])
	v.x*=dir
	var side=v.orthogonal()
	var reach=133 if player_side else 154
	# A waist-level sweep moves in depth, keeping its edge above the boards.
	if blade[2]==2:v.y*=.23
	var tip=h+v*reach
	tip.y=minf(tip.y,FLOOR_Y-5)
	var color=LIGHT[blade[2]] if not player_side else Color("aceaff")
	if not player_side and wind>0 and kind!=0 and not lit():color=Color("625773")
	if clean:color=Color("c5c8d5")
	var energy=not clean and not player_side and wind>0 and (kind==0 or lit())
	var strength=(.54 if reduced else 1.)*glow_power()
	var trail=blade[3]
	if not clean and absf(trail)>.03:
		var previous=tip
		for i in range(1,15):
			var r=i/14.
			var point=h+(tip-h).rotated(-trail*dir*r*1.28)*(1.-r*.16)
			if blade[2]==2:
				var past=Vector2.from_angle(blade[1]-trail*r*1.47)
				point=h+Vector2(past.x*dir,past.y*.23)*reach*(1.-r*.1)
			point.y=minf(point.y,FLOOR_Y-5)
			draw_line(previous,point,Color(color,(1.-r)*.79),4+16*(1.-r))
			draw_line(previous,point,Color(1.,1.,1.,.8*(1.-r)),4.)
			previous=point
	var shoulder=pos+Vector2(dir*(14 if player_side else 4),-122 if player_side else -123)
	var along=(h-shoulder).normalized()
	var bend=sqrt(maxf(0.,43.*43.-shoulder.distance_squared_to(h)*.25))
	var elbow=shoulder.lerp(h,.50)+along.orthogonal()*dir*bend
	if not player_side:elbow=shoulder.lerp(h,.52)+Vector2(-dir*14,17)
	if not painted_arm:
		draw_polyline([shoulder,elbow,h],Color("151021"),18.)
		draw_polyline([shoulder,elbow,h],Color("734157" if player_side else "32346e"),10.)
	if energy:
		draw_line(h,tip,Color(color,.27*strength),32)
		draw_line(h,tip,Color(color,.65*strength),16)
		for i in 5:
			var t=fposmod(time*1.65+i*.2,1.)
			var at=h.lerp(tip,t)+side*sin(t*7+i)*13
			draw_line(at,at-v*12,Color(color,strength),4)
	draw_line(h-v*23,tip,Color("130e25"),10)
	draw_line(h+v*12,tip,color,7)
	draw_line(h+v*14+side*2,tip,Color("fffbe2") if clean or energy or player_side or wind<=0 else Color("94849b"),3)
	draw_line(h+v*11-side*13,h+v*11+side*13,Color("edac52"),5)
	if player_side and not painted_arm:
		var cuff=h.lerp(elbow,.35)
		draw_line(cuff,h,Color("422746"),15.)
		draw_line(cuff,cuff.lerp(h,.38),Color("ddb572"),14.)
		draw_line(h-v*6,h+v*4,Color("e0a375"),11.)
		draw_line(h-v*6-side*4,h+v*4-side*4,Color("ffe1a6"),4.)
	elif not player_side:box(h.x-6,h.y-6,12,12,"cc936c")
	if energy:
		var at=h.lerp(tip,.80)
		tex(flare,at,Vector2.ONE*238*strength,color)
		tex(star,tip,Vector2.ONE*(86 if wind>.24 else 138)*strength,"fffbd3",blade[1])
		if wind<.245:
			draw_line(h,tip,Color("fffdee"),6)
			tex(flare,tip,Vector2.ONE*190*strength,color)
	elif not clean and not player_side and wind>0 and wind<.22:
		tex(spark,tip,Vector2.ONE*54,"ecffff",time*6)

func cut_trail(pos,dir):
	var f=track_frame()
	var beat=BEATS[stroke_id] if track==FAST else 42
	if f<beat-7 or f>beat+6:return
	var energy=smoothstep(beat-7,beat-1,f)*(1.-smoothstep(beat,beat+6,f))
	var c=LIGHT[kind]
	var p=trace_point("tip",f,pos,dir)
	for j in range(1,8):
		var q=trace_point("tip",f-j,pos,dir)
		var w=energy*sin(j*.39)*(.45 if reduced else 1.)
		draw_line(p,q,Color(c,.35*w),34*w+2)
		draw_line(p,q,Color(c,.94*w),17*w+2)
		draw_line(p,q,Color(1,1,1,w),6*w+1)
		p=q

func actor(is_p):
	var blade=[]
	var pos=Vector2(x,FLOOR_Y-y) if is_p else Vector2(ex,FLOOR_Y)
	var dir=face if is_p else ef
	var anim="Idle"
	var n=int(time*8)
	var tint=Color.WHITE
	if is_p:
		if hp<=0:
			anim="Death"
			n=mini(5,int(wait*10))
		elif hurt>0:
			anim="Hurt"
			n=1
		elif echo>0:
			anim="Attack2" if strikes==2 else "Attack1"
			n=3 if strikes==0 else (4 if strikes==1 else 5)
			tint=Color(1.2,1.7,2.)
		elif ultimate>0:
			anim="Attack2"
			n=3 if ultimate>.30 else 5
			tint=Color(1.6,1.4,1.18)
		elif dash>0:
			anim="Run"
			n=int((.36-dash)*22)
			dir=dx
			tint=Color(1.2,1.5,1.6,.75)
		elif rebound>0 and attack>0 and hit:
			anim="Attack1"
			n=0
			var bounce=1.-rebound/.175
			if crisp:bounce=0. if bounce<.25 else (.72 if bounce<.65 else 1.)
			var hand=Vector2(39,-143)
			pos.x-=dir*5*bounce
			blade=[hand,Vector2(absf(pos.x-contact.x)-39,28).angle()-bounce*1.7,0,-sin(bounce*PI)]
		elif attack>0 and gold_cut and not air:
			anim="GoldExchange"
			n=GOLD_LIFT if not hit else (GOLD_STRIKE if attack>duration*.28 else GOLD_SETTLE)
			var angle:float=[-.3,-1.85,-.45,.65][n]
			blade=[GOLD_GRIPS[n],angle,0,1.06 if n==GOLD_STRIKE else 0.]
		elif attack>0:
			anim="Attack2" if chain==1 or air else "Attack1"
			var progress=1.-attack/duration
			n=mini(5,int(progress*7.6)) if progress<.54 else (4 if progress<.79 else 5)
			if crisp:
				n=(4 if progress<.73 else 5) if hit else (0 if progress<.18 else 3)
				progress=(.56 if progress<.73 else .92) if hit else (.0 if progress<.40 else .32)
			if (counter or chain==2) and not air:
				var thrust=smoothstep(.26,.55,progress)*(1.-smoothstep(.68,1.,progress))
				anim="Attack1"
				n=0
				pos.x+=dir*(42*thrust-8.)
				blade=[Vector2(18+58*thrust,-99),lerpf(.94,-.54,thrust) if counter else -.09,0,-sin(thrust*2.55) if counter else .08]
				tint=Color(1.45,1.48,1.27)
		elif bind_time>0 and bind_style==3 and y<=1.:
			anim="GoldExchange"
			n=GOLD_LIFT if deflected and bind_time<bind_duration-.055 else GOLD_BRACE
			if n==GOLD_BRACE:
				var target=Vector2((contact.x-pos.x)*dir,contact.y-pos.y)
				blade=[GOLD_GRIPS[n],(target-GOLD_GRIPS[n]).angle(),0,0.]
			else:
				blade=[GOLD_GRIPS[n],-1.85,0,0.]
		elif bind_time>0 and (track!=FAST or parry<=0):
			anim="Attack1"
			n=0
			pos.x+=dir*(9 if deflected else -6)
			if arc and style==3:pos.x+=dir*(12 if deflected else -9)*sin(PI*bind_time/(.265 if deflected else .18))
			blade=crossing(pos,dir,true)
		elif guard:
			anim="Attack1"
			n=0
			var sweep=sin(PI*clampf(parry/precision(),0.,1.))
			if crisp:sweep=1. if parry>0. else 0.
			pos.x+=dir*sweep*11
			blade=[Vector2(38+24*sweep,-92-34*sweep),lerpf(-1.22,-.38,sweep),0,sweep*.46]
		elif y>0:anim="Jump" if vy>0 else "Fall"
		elif move and state=="fight":
			anim="Run"
			n=int(time*14)
			dir=move
	else:
		if life<=0:
			anim="Death"
			n=mini(6,int(wait*10))
		elif broken>0 and track==FAST and follow>.333 and bind_time>0:
			anim="Arc"
		elif broken>0:
			anim="Hurt"
			n=1
			tint=Color(1.4,1.08,.82)
		elif rebound>0 and wind<=0:
			anim="High"
			n=0
			pos.x-=dir*(32+sin(rebound*PI/.175)*13)
			blade=[Vector2(44,-74),Vector2(absf(pos.x-contact.x)-44,-41).angle(),0,0.]
		elif track>=0 and (wind>0 or follow>0):
			anim="Arc"
		elif arc and style==3 and (wind>0 or arc_tail>0):
			anim="Arc"
		elif authored and style==3 and bind_time>0 and deflected and bind_time<.15:
			anim="Beat9" if bind_time>.095 else ("Beat7" if bind_time>.04 else "Beat4")
			n=0
			pos.x-=dir*4
		elif bind_time>0:
			anim="High"
			n=0
			pos.x-=dir*(32+42*smoothstep(.0,.22,.265-bind_time))
			blade=crossing(pos,dir,false)
		elif authored and style==3 and (wind>0 or recovery>0):
			var pose=Heavy.slot(wind,length_,recovery)
			anim="Beat"+str(pose)
			n=0
			pos.x-=dir*4*Heavy.CELLS[pose][2]
		elif wind>0 or recovery>0:
			anim="Low" if style in [1,4] and wind>.1 else "High"
			n=0
			var load_up=smoothstep(0.,.32,length_-wind)
			var step=1.-smoothstep(0.,.235,wind)
			pos.x+=dir*(-38.-32.*load_up+80.*step*smoothstep(0.,.28,recovery if wind<=0 else .28))
			blade=enemy_pose()
		elif free_hits>=2 and opening<=0:
			anim="High"
			n=0
			pos.x-=dir*34
			blade=[Vector2(38,-106),-1.17,0,0.]
		elif relief>.25 and recovery<=0:
			anim="Idle"
			n=int(time*5)
		elif wait<=0 and state=="fight":
			anim="Run"
			n=int(time*14)
		if life>0 and wounds.size():
			var age=wounds.back()[2]
			if age<.21:
				if wind<=0 and bind_time<=0 and age<.16:
					blade=[]
					anim="Hurt"
					n=1
				if age<.105 and not reduced:tint=Color(4.,2.6,1.9)
	draw_set_transform(Vector2(pos.x,FLOOR_Y),0,Vector2(1,.13))
	draw_circle(Vector2.ZERO,84,Color("0713209f"))
	draw_set_transform(Vector2.ZERO)
	fighter(is_p,Vector2(pos.x,FLOOR_Y+4),dir,anim,n,Color(.54,.75,.88,.33),true)
	var power=glow_power() if not is_p and (anim in ["Low","High","Arc"] or anim.begins_with("Beat")) and not clean and (bind_time<=0 or (wind>0 and track==FAST)) and rebound<=0 else 0.
	if anim=="Arc" and track==6 and not clean and not reduced:
		if wind>0 and wind<.30:
			var grip=trace_point("grip",track_frame(),pos,dir)
			var k=1.-smoothstep(.07,.30,wind)
			tex(star,grip,Vector2(190,56)*k,Color("fff3cd"))
			tex(flare,grip,Vector2(320,74)*k,Color("ff3825"))
		elif follow>.21:
			var k=(follow-.21)/.17
			for j in [2,1]:
				fighter(false,pos-Vector2(dir*j*42,0),dir,"LightArc",0,Color(1.,.075,.13,.58*k/j))
	if power>0:aura(pos,dir,anim,power,false)
	fighter(is_p,pos,dir,anim,n,tint)
	if power>0:
		aura(pos,dir,anim,power,true)
		if anim!="Arc":blade_wave(pos,dir)
	if anim=="Arc" and not clean and broken<=0:
		if track>=0:cut_trail(pos,dir)
		else:arc_trail(pos,dir)
	if blade.size():
		# Attach the runtime blade to the painted grip on the same pixel grid.
		if anim=="GoldExchange":pos=pos.snapped(Vector2(4,4))
		sword(pos,dir,blade,is_p,anim=="GoldExchange")

func panel(px,py,w,h,border="c68748",bgc="0b1127"):
	box(px+8,py-4,w-16,h+10,"090f24")
	box(px-4,py+8,w+8,h-16,"090f24")
	box(px+6,py,w-12,h,border)
	box(px,py+6,w,h-12,border)
	box(px+8,py+4,w-16,h-8,bgc)
	box(px+4,py+8,w-8,h-16,bgc)
	for xx in [px+6,px+w-12]:
		for yy in [py+6,py+h-12]:box(xx,yy,6,6,"ffdd8b")

func bar(left,ratio,st):
	var px=98 if left else 798
	var face_x=18 if left else 1190
	panel(px,46,384,32,"946447")
	var w=roundi(184*ratio)*2
	var start=px+8 if left else px+376-w
	if not left:
		var trail=roundi(184*chip/MAX_LIFE)*2
		box(px+376-trail,52,trail,20,"ffe5a2")
	box(start,52,w,20,"1d645f" if left else "852733")
	box(start,52,w,14,"39c9aa" if left else "ed5437")
	box(start,52,w,4,"a8ffde" if left else "ffb45b")
	for i in range(1,8):box(px+8+i*46,52,2,6,"151831")
	for i in 20:
		var k=px+8+(i if left else 19-i)*18
		box(k,82,16,8,"19162b")
		if i*5<st:box(k,82,16,6,"fac259")
	panel(face_x,20,72,74,"e7bb72","392135" if left else "222349")
	var portrait=hero["Idle"] if left else foe["Idle"]
	draw_texture_rect_region(portrait,Rect2(face_x+8,28,56,56),Rect2(84 if left else 77,69 if left else 73,28,28))
	txt(186 if left else 1090,38,("孤行  "+str(hp)) if left else (str(life)+"  夜枭"+("·狂" if life<=MAX_LIFE/2 else "")),22,"fff1cb",200)

func hud():
	draw_set_transform(-camera.offset)
	box(-10,-12,1300,66,"080e24c9")
	bar(true,hp*.01,posture)
	bar(false,float(life)/MAX_LIFE,balance)
	panel(534,12,212,78,"bb7e41","14152c")
	txt(640,69,"断 势",36,"ffe2a4",180)
	for px in [500,780]:
		box(px,48,12,12,"ea6241")
		box(px+4,44,4,20,"ffd18a")
	for i in 3:
		var xx=111+30*i
		draw_set_transform(Vector2(xx,112)-camera.offset,.785)
		box(-10,-10,20,20,"0b1227")
		box(-7,-7,14,14,"ffe28a" if charge>i else "684c3e")
	draw_set_transform(-camera.offset)
	if state=="ready" or state=="pause" or state in ["win","lost"] and wait>.65:
		var caption={"ready":"破 空","pause":"暂 歇","win":"胜 · 归 鞘","lost":"败 · 再 战"}[state]
		panel(434,286,412,104,"dfac64","0b1329f4")
		txt(640,336,caption,36,"ffe4ac",450)
		txt(640,374,"ENTER 开战   T "+("试刀" if easy else "死斗")+"模式" if state=="ready" else ("ENTER 继续   R 重开" if state=="pause" else "R 再战 · 弹反 %d 次 · %.1f 秒"%[count,elapsed]),21,"80ead9",402)
		if state=="pause":
			panel(296,412,688,206,"946447","091126f7")
			txt(640,606,"V 动作  "+("顿挫" if crisp else "连贯"),20,"8afaff",680)
			txt(640,558,"U 四连   Y 黄刀   I 红刀   M 声音   F 弱特效",20,"ffffff",680)
			txt(640,514,"P 黄刀 "+("弧光" if arc else "试锋")+"     H 特效 "+("关" if clean else "开"),20,"ffffff",660)
			txt(640,456,"T 切换难度   /   当前 "+("试刀" if easy else "死斗"),20,"ffffff",660)
		elif state in ["win","lost"]:
			panel(394,422,492,56)
			txt(640,460,recap if state=="lost" and recap!="" else "红金招化解 %d / %d    受击 %d"%( [opens,finishers,damage_taken] ),20,"ffffff",474)
	else:
		if charge==3 and not (track==FAST and (wind>0 or cue_chain())):txt(328,122,"L 一线天" if absf(x-ex)<535 else "靠近出招",18,"ffdd72")
		if streak>=2:
			box(90,130,140,36,"091327e8")
			txt(160,156,"连弹 x "+str(streak),22,"ffdb88")
		if combo>=2:
			box(1030,104,132,36,"091327e8")
			txt(1096,132,"%d 连斩"%combo,21)
		if broken>0:
			var bx=clampf(ex,110,1170)
			box(bx-70,264,140,36,"211225e8")
			txt(bx,290,"破势 %.1f"%broken,23,"ffdc84")
	box(-20,632,1320,110,"090f21")
	if state=="fight":
		box(0,632,1280,2,"c18655")
		if track==FAST and run_parries==4 and broken>0:
			txt(640,686,"四连弹   ·   破势追击  J",22,"ffdf88",760)
		elif echo_ready and riposte>0:
			txt(640,686,"J   追影三斩",22,"8afaff")
		elif riposte>0:
			txt(640,686,"J   断金斩" if gold_ready else "J   反击",22,"ffdf88")
		elif broken>0:
			txt(640,686,"破势  ·  连按 J 追击",22,"ffe58e",780)
		else:
			txt(640,686,"孤 行     ◇     夜 枭",22,"c89f6c",720)
		draw_set_transform(Vector2.ZERO)
		return
	box(0,632,1280,2,"c18655")
	for pair in [[30,"AD","移动"],[210,"W","跳跃"],[390,"J","连斩"],[570,"K","弹反"],[750,"空格","穿身"],[930,"L","绝技"],[1110,"R","再战"]]:
		var xx=pair[0]
		panel(xx,650,72,40,"8ca4ba","24314b")
		txt(xx+36,678,pair[1],20,"fef1cd",68)
		txt(xx+117,678,pair[2],20,"e9dcc5",80)
	txt(640,712,"白刀可挡可闪   黄刀格挡   红刀闪避    /    U 四连刀   V 换帧   H 特效",18,"90afc5",1270)
	draw_set_transform(Vector2.ZERO)

func draw_rift():
	var d=wave_dir
	var base=Vector2(wave_x,402)
	var detail=not reduced and not clean
	if detail:
		tex(flare,base,Vector2(330,440),Color("ff183499"))
		for i in 20:
			var u=fposmod(i*.618+time*2.,1.)
			var p=base+Vector2(-d*(30+u*186),sin(i*7.5)*120)
			draw_line(p,p-Vector2(d*(24+84*u),0),Color(1.,.12,.18,.84*(1.-u)),4)
	for j in range(3 if detail else 1):
		var last=Vector2.ZERO
		for i in 33:
			var u=(i-16)/16.
			var p=base+Vector2(-d*(u*u*110+j*37),u*(158-j*15))
			if i:
				var w=1.04-u*u
				draw_line(last,p,Color(1,.03,.09,.38 if j==0 else .19),w*(65 if not j else 28))
				draw_line(last,p,Color(1.,.09,.12,1.-.32*j),w*(30 if not j else 9))
				if not j:
					draw_line(last,p,Color("ff9357"),w*16)
					draw_line(last,p,Color("fff6e1"),w*8)
			last=p
	var foot=base+Vector2(-d*102,150)
	tex(flare,foot,Vector2(270,65),Color("ff4224"))
	if detail:
		for j in 12:
			var t=fposmod(j*.381+time*4.,1.)
			var p=foot+Vector2(-d*204*t,-sin(PI*t)*(16+j%5*10))
			draw_line(p,p+Vector2(d*18,6),Color(1.,.66,.28,1.-t),4)

func _draw():
	for a in clouds.slice(0,180):
		var p1=Vector2(fposmod(a.x-time*174,1450)-80,fposmod(a.y+time*(759+int(a.x)%275),825)-65)
		draw_line(p1,p1+Vector2(-4,19),Color("d4f6ff55"),2.)
	for j in 8:
		var pos=Vector2(fposmod(time*116+j*75,1390)-53,472+24*sin(time*.72+j))
		tex(smoke,pos,Vector2(361,144),"dffaff24")
	for j in 29:
		var pos=Vector2(fposmod(91*j-time*72+34*sin(time+j),1440)-60,fposmod(j*167+time*55,681)-42)
		draw_line(pos,pos+Vector2.from_angle(time*4+j)*10,Color("e2492a"),4.)
	if lit() and not clean:box(-16,-12,1312,732,Color(0.015,.02,.06,.13 if reduced else .32))
	if echo>0 or (slow>0 and state=="fight"):
		box(-16,-12,1312,732,Color(.0,.06,.16,.2 if reduced else .49))
	if echo>0 and not reduced:
		fighter(true,Vector2(ex-approach*168,FLOOR_Y-26),approach,"Attack1",5,Color(.23,1.6,2.,.52))
	for g in ghost:
		fighter(true,Vector2(g[0],FLOOR_Y-g[1]),g[2],"Run",2,Color(.32,1.,1.,g[3]*2.2))
	skid(ex,heel.y)
	if y<2:skid(x,heel.x)
	actor(false)
	actor(true)
	if wave_on:draw_rift()
	if echo>0:
		for i in strikes:
			var age=CUTS[i]-echo
			if age>.32:continue
			var axis=Vector2(approach*[222,-222,328][i],[-105,-105,-16][i])
			var center=Vector2(ex,444)
			var alpha=(1.-age/.32)*(.55 if reduced else 1.)
			var tip=center+axis*lerpf(.14,1.,smoothstep(0,.07,age))
			draw_line(center-axis,tip,Color(.04,.64,1.,alpha*.4),22)
			draw_line(center-axis,tip,Color(.17,.96,1.,alpha),9)
			draw_line(center-axis,tip,Color(1.,1.,1.,alpha),4)
	if ultimate>0:
		var start=Vector2(path_start-face*150,503)
		var end=Vector2(path_end+face*145,361)
		var k=smoothstep(.0,.3,ultimate)
		var tip=end.lerp(start,smoothstep(.25,.44,ultimate))
		draw_line(start,tip,Color(1,.52,.1,k*.38),28.*k)
		draw_line(start,tip,Color(1,.87,.33,k),11.*k)
		draw_line(start,tip,Color(1,1,1,k),5.*k)
	for a in fx:
		if clean:break
		var t=a[4]
		var alpha=1.-t/.54
		var c=a[1]
		var size=a[2]*(.52 if reduced else 1.)
		if a[3]=="鸣 金" and t<.39:
			var k=1.-t/.39
			var radius=(34+174*(1.-k*k*k))*(.69 if reduced else 1.)
			for r in [radius,radius*.89]:
				draw_arc(a[0],r,0,TAU,80,Color(1,.72,.13,k),4)
			for j in 12:
				var v=Vector2.from_angle(TAU*j/12.)
				var p=a[0]+v*radius
				var h=v.orthogonal()*7*k
				var u=v*(69 if j%3==0 else 24)*k
				draw_colored_polygon(PackedVector2Array([p-u,p+h,p+u,p-h]),Color(1.,.94,.59,k))
		if a[3]=="断金斩" and t<.24:
			var v=Vector2(348*a[5],-169)
			var k=1.-t/.24
			for w in [38,13,5]:
				draw_line(a[0]-v,a[0]+v,Color(1.,.73 if w>5 else 1.,.1 if w>5 else .9,k*(.29 if w==38 else 1.)),w*k)
		if a[3]=="弹 反":
			if t<.21 and not reduced:
				var k=1.-t/.21
				for d in [-1,1]:
					var tail=Vector2(1,d*.48)*(70+t*598)
					draw_line(a[0]-tail,a[0]+tail,Color(1.,.67,.12,.5*k),10*k)
					draw_line(a[0]-tail,a[0]+tail,Color(1.,1.,.9,k),4*k)
				draw_arc(a[0],34+570*t,0,TAU,48,Color(1.,.76,.29,k*.81),4)
			size*=.88
		if t<.16:
			tex(flare,a[0],Vector2.ONE*266*size,Color(c,(1.-t/.16)*.97))
			tex(star,a[0],Vector2.ONE*133*size,Color(Color.WHITE,1.-t/.16),a[5]+.5*t)
			tex(slash,a[0],Vector2.ONE*(116+t*740)*size,Color(c,.85*(1.-t/.16)),a[5])
		for j in int(31*size):
			var v=Vector2.from_angle(j*2.399+a[5])*(180+j%8*71)*size
			v.y=v.y*.59-127
			var tip=a[0]+v*t+Vector2.DOWN*690*t*t
			draw_line(tip-v*.058*alpha,tip,Color(c,alpha),maxf(2.,4.*alpha))
			draw_line(tip-v*.025*alpha,tip,Color(1,.98,.85,alpha),2.)
	for i in 35:
		var k=fposmod(time*3.1+i*.389,1.)
		draw_set_transform(Vector2(fposmod(132*i,1280),553+i%6*10),0,Vector2(1,.13))
		draw_arc(Vector2.ZERO,1+k*21,0,TAU,18,Color(.88,.96,1.,.62*(1.-k)),2.)
	draw_set_transform(Vector2.ZERO)
	for w in wounds:
		var at=w[0]+Vector2.UP*(24+80*w[2])
		txt(at.x,at.y,str(w[1]),32 if w[1]>=24 else 20,"ffda70" if w[1]>=24 else "fffad7",100)
	
	hud()
