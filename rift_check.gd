extends SceneTree
var g
var fails=0
func check(ok,msg):
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",msg)

func _initialize():run.call_deferred()
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.muted=true
	for side in [-1,1]:
		for easy in [false,true]:
			for mode in ["near","guard","jump","dash"]:
				g.begin()
				g.easy=easy
				g.pattern=1
				g.seq=1
				g.wait=0
				g.ex=640-side*380
				g.x=g.ex+side*(190 if mode=="near" else 745)
				for i in 100:
					g.sim(1./60.,0,true)
					if g.wave_on:break
				check(g.wave_on and g.wave_dir==side and (g.hp==100)==(mode!="near"),"release "+mode)
				if mode=="jump":g.todo[KEY_W]=true
				for i in 70:
					if mode=="dash" and not g.spent and absf(g.wave_x-g.x)<207:g.todo[KEY_SPACE]=true
					if g.echo_ready:g.todo[KEY_J]=true
					g.sim(1./60.,0,mode=="guard")
				if mode=="dash":
					check(g.hp==100 and g.opens==1 and g.life==g.MAX_LIFE-68,"cross and chase")
				else:
					check(g.hp==(84 if easy else 73) and g.damage_taken==1,"single hit "+mode)
	for k in [0,1]:
		g.begin()
		g.easy=false
		g.ex=g.x+190
		g.pattern=0
		g.seq=k
		g.wait=0
		for i in 90:
			if g.wind>0 and g.wind<.11:g.todo[KEY_K]=true
			g.sim(1./60.,0,false)
			if g.perfect:break
		check(g.charge==k+1 and g.gold_ready==(k==1) and g.balance==[76,59][k],"parry reward")
		g.todo[KEY_J]=true
		for i in 26:g.sim(1./60.,0,false)
		check(g.life==g.MAX_LIFE-[38,58][k] and g.balance==[54,30][k],"counter")
	g.begin()
	check(not g.wave_on and not g.gold_ready and not g.gold_cut,"reset")
	print("RIFT DONE ",fails)
	g.queue_free()
	await process_frame
	quit(1 if fails else 0)
