extends SceneTree
var g
var fail=0
func check(ok,msg):
	if not ok:fail+=1
	print("PASS " if ok else "FAIL ",msg)
func _initialize():run.call_deferred()
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	for policy in ["spam","guard","read"]:
		g.begin()
		seed(777)
		for i in (10800 if policy=="guard" else 3600):
			if policy=="spam" and i%5==0:g.todo[KEY_J]=true
			if policy=="read":
				if g.wind>0 and g.wind<.107:
					if g.kind==2:g.todo[KEY_SPACE]=true
					elif g.cd<=0:g.todo[KEY_K]=true
				elif g.charge==3:g.todo[KEY_L]=true
				elif g.broken>0 or g.riposte>0:g.todo[KEY_J]=true
			g.sim(1./60.,0,policy=="guard")
			if g.state!="fight":break
		print(policy," ",g.hp," ",g.life," ",g.elapsed)
		check(g.life==0 if policy=="read" else g.hp==0,policy)
	g.begin()
	g.ex=g.x+190
	g.wind=.39
	g.player_hit()
	check(g.wind==.39,"armor")
	check(g.life==g.MAX_LIFE-12 and g.chip>g.life and g.wounds.size()==1,"hit feedback")
	g.player_hit()
	g.player_hit()
	check(g.life==g.MAX_LIFE-24 and g.wounds.size()==2,"guard does not fake damage")
	g.damage_stance(100)
	check(g.wind==0 and g.broken==3,"break")
	for i in 181:g.sim(1./60.,0,false)
	check(g.balance==100,"3 sec recovery")
	g.begin()
	g.ex=g.x+170
	g.todo[KEY_SPACE]=true
	for i in 25:g.sim(1./60.,0,false)
	check(g.face==-1 and g.ex<g.x,"cross and turn")
	g.begin()
	g.ex=g.x+170
	g.charge=3
	g.todo[KEY_L]=true
	for i in 30:g.sim(1./60.,0,false)
	check(g.life==g.MAX_LIFE-64 and g.charge==0 and g.x>g.ex,"ultimate")
	g.begin()
	g.todo[KEY_W]=true
	for i in 16:g.sim(1./60.,0,false)
	g.todo[KEY_J]=true
	g.sim(1./60.,0,false)
	check(g.air and g.vy<0,"dive")
	for easy_mode in [false,true]:
		for special_kind in [1,2]:
			for latency in ([0,10,23,27] if special_kind==2 else ([33,42] if easy_mode else [29,34])):
				g.begin()
				g.easy=easy_mode
				g.ex=g.x+190
				g.pattern=special_kind-1
				g.seq=1
				g.wait=0
				g.sim(1./60.,0,false)
				var frames=0
				var lead=0
				while g.wind>0 and frames<120:
					if g.lit():
						if lead==latency:
							g.todo[KEY_K if special_kind==1 else KEY_SPACE]=true
						lead+=1
					g.sim(1./60.,0,false)
					frames+=1
				check(g.hp==100 and g.perfect and g.riposte>0 and g.wait>1.5,"cue %s easy=%s latency=%d frames, lead=%d, wait=%.2f"%[special_kind,easy_mode,latency,lead,g.wait])
				g.todo[KEY_J]=true
				for i in 52:
					g.sim(1./60.,0,false)
				check(g.life==g.MAX_LIFE-(68 if special_kind==2 else 58) and g.wind==0,"counter lands before next attack")
	g.easy=false
	g.begin()
	g.ex=g.x+190
	g.pattern=1
	g.seq=1
	g.wait=0
	for i in 90:g.sim(1./60.,0,true)
	check(g.hp==73 and g.wait>0,"guard cannot stop red; pause after damage")
	for side in [-1,1]:
		g.begin()
		g.ex=1100 if side==1 else 180
		g.x=g.ex-side*190
		g.pattern=1
		g.seq=1
		g.wait=0
		for i in 140:
			if i==44:g.todo[KEY_SPACE]=true
			if i==49:g.todo[KEY_J]=true
			g.sim(1./60.,0,false)
		check(g.strikes==3 and g.life==g.MAX_LIFE-68 and g.balance==70 and g.hp==100,"buffered chase at wall")
	g.begin()
	g.todo[KEY_SPACE]=true
	for i in 30:g.sim(1./60.,0,false)
	check(g.wounds.is_empty() and not g.echo_ready and g.echo==0,"empty dodge")
	g.begin()
	g.life=9
	g.ex=g.x+180
	g.echo_ready=true
	g.riposte=1
	g.todo[KEY_J]=true
	for i in 10:
		g.sim(1./60.,0,false)
		if g.state=="win":break
	check(g.life==0 and g.strikes==1 and g.state=="win","lethal first cut")
	g.begin()
	check(g.life==g.MAX_LIFE and g.echo==0 and g.wounds.is_empty(),"reset")
	# Test a full three-hit string with fresh taps, a single held guard, and missed taps.
	for mode in ["tap","hold","once"]:
		g.begin()
		g.ex=g.x+191
		g.pattern=6
		g.wait=0
		var taps=0
		var seen=[]
		for i in 230:
			if g.wind>0 and g.wind<=.102 and not seen.has(g.seq):
				seen.append(g.seq)
				if mode=="tap" or (mode=="once" and taps==0):
					g.todo[KEY_K]=true
					taps+=1
			g.sim(1./60.,0,mode!="tap")
			if g.relief>0:break
		check(g.hp==100 and seen.size()==3 and g.count==taps and g.balance==100-24*taps,"ordinary string "+mode)
	for difficulty in [true,false]:
		for behavior in ["early","held","timed","dash"]:
			g.begin()
			g.easy=difficulty
			g.ex=g.x+190
			g.wait=0
			g.pattern=0
			g.seq=1
			var input=false
			for i in 115:
				if g.lit() and not input and (behavior=="early" or g.wind<.11):
					input=true
					if behavior!="held":g.todo[KEY_SPACE if behavior=="dash" else KEY_K]=true
				g.sim(1./60.,0,behavior=="held" or behavior=="early")
				if g.finishers>0:break
			check((g.hp==100 and g.count==1 and g.balance==59) if behavior=="timed" else ((g.hp<100 and g.count==0) if behavior=="dash" else (g.hp==100 and g.count==0 and g.posture==45 and g.opens==1)),"gold "+behavior+" easy="+str(difficulty))
	g.begin()
	g.ex=g.x+180
	g.pattern=1
	g.seq=1
	g.wait=0
	for i in 95:
		if g.wind>0 and g.wind<.11:g.todo[KEY_K]=true
		g.sim(1./60.,0,true)
		if g.finishers:break
	check(g.hp<100 and g.count==0,"red rejects perfect tap")
	for k in [0,1,2]:
		g.begin()
		g.ex=g.x+182
		g.kind=k
		g.style=[0,3,4][k]
		g.wind=.115
		g.length_=1.
		g.todo[KEY_SPACE]=true
		for i in 10:g.sim(1./60.,0,false)
		check((g.hp<100 and not g.echo_ready) if k==1 else (g.hp==100 and g.echo_ready),"dodge color "+str(k))
	for k in [1,2]:
		g.begin()
		g.ex=g.x+185
		g.kind=k
		g.wind=g.cue_window()+.01
		g.length_=1.
		check(g.glow_power()==0 and not g.warning_played,"before glow "+str(k))
		g.sim(1./60.,0,false)
		check(g.glow_power()>0 and g.warning_played and g.lit(),"light and cue sync "+str(k))
	var move_key=InputEventKey.new()
	move_key.pressed=true
	move_key.keycode=KEY_Y
	for art in [true,false]:
		g.arc=art
		g.easy=false
		g._input(move_key)
		var ticks=0
		while g.finishers==0 and ticks<140:
			g.sim(1./60.,0,true)
			ticks+=1
		check(g.style==3 and g.hp==100 and g.posture==45 and ticks in [87,88,89],"Y guard and timing "+str(art))
	for d in [1.04,1.1,1.342]:
		check(g.Heavy.slot(.04,d,0)==10 and g.Heavy.slot(0,d,.28)==11,"contact sync "+str(d))
	g.arc=true
	for branch in 3:
		var stable=true
		for i in 103:
			var p=g.motion[branch][i]
			if p.rear_ankle!=[13,2]:stable=false
			if i<64 and p!=g.motion[0][i]:stable=false
		check(stable,"rear support and shared windup "+str(branch))
		for side in [-1,1]:
			g.begin()
			g.x=630
			g.ex=g.x-side*186
			g.ef=side
			g.style=3
			g.kind=1
			g.pattern=0
			g.seq=1
			g.length_=1.1
			g.wind=.01
			if branch==2:g.todo[KEY_K]=true
			g.sim(1./60.,0,branch==1)
			check(g.arc_branch==branch and g.arc_frame()==66,"contact "+str(branch)+" "+str(side))
			if branch:
				var a=g.trace_point("grip",66,Vector2(g.ex,g.FLOOR_Y),side)
				var b=g.trace_point("tip",66,Vector2(g.ex,g.FLOOR_Y),side)
				check(Geometry2D.get_closest_point_to_segment(g.contact,a,b).distance_to(g.contact)<4.,"within one pixel of blade")
			for i in 38:g.sim(1./60.,0,false)
			check(g.arc_tail<=0 and g.wind==0,"animation exit")
	g.begin()
	check(g.arc_tail==0 and g.arc_branch==0,"reset arc")
	print("DONE ",fail)
	g.music.stream=null
	g.audio.clear()
	g.queue_free()
	await process_frame
	await process_frame
	quit(1 if fail else 0)
