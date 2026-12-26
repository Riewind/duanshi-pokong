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
		for mode in ["hit","guard","deflect","cut","block","armored","miss"]:
			g.begin()
			g.x=640
			g.ex=640-side*190
			g.ef=side
			g.face=-side
			g.wait=5
			if mode in ["cut","block","armored"]:
				if mode=="block":g.free_hits=2
				if mode=="armored":g.wind=.63
				g.player_hit()
			else:
				g.guard=mode=="guard"
				g.parry=.1 if mode=="deflect" else 0.
				if mode=="miss":g.ex=640-side*360
				g.enemy_hit()
			var start=Vector2(g.x,g.ex)
			var prev=absf(g.x-g.ex)
			var ok=true
			for i in 10:
				g.sim(1./60.,0,false)
				if absf(g.x-g.ex)+.01<prev:ok=false
				prev=absf(g.x-g.ex)
			var dx=(g.x-start.x)*side
			var de=(start.y-g.ex)*side
			var d={"hit":[52,9],"guard":[32,10],"deflect":[12,27],"cut":[8,27],"block":[25,17],"armored":[8,27],"miss":[0,0]}[mode]
			check(ok and absf(dx-d[0])<.05 and absf(de-d[1])<.05,"%s mirrored %s: %.1f %.1f"%[mode,side,dx,de])
			if mode=="armored":check(g.wind>0,"armor kept")
		g.begin()
		g.x=73 if side<0 else 1207
		g.ex=g.x-side*180
		g.ef=side
		g.enemy_hit()
		for i in 12:g.sim(1./60.,0,false)
		check(g.x==(73 if side<0 else 1207) and absf(g.x-g.ex)>180,"wall and attacker recoil")
	for crisp in [true,false]:
		g.crisp=crisp
		for easy in [false,true]:
			g.easy=easy
			g.begin()
			g.x=545
			g.ex=735
			g.wait=.35
			var hits=[]
			var drawings={}
			var count=0
			for i in 165:
				if g.wind>0 and g.wind<.101 and g.cd<=0 and g.freeze<=0:g.todo[KEY_K]=true
				g._physics_process(1./60.)
				if g.wind>0:drawings[g.track_frame()]=1
				if count!=g.count:
					count=g.count
					hits.append(i)
			check(hits==([78,99,120,152] if easy else [68,85,102,128]),"contact frames "+str(hits))
			check(drawings.size()<=23 if crisp else drawings.size()>70,"distinct sword poses "+str(drawings.size()))
	g.begin()
	g.separate(50,45)
	g.begin()
	check(g.remaining==Vector2.ZERO and g.slide==0.,"reset")
	print("SNAP DONE ",fails)
	g.queue_free()
	await process_frame
	quit(1 if fails else 0)
