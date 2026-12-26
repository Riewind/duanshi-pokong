extends SceneTree
var g
var fail=0
func check(ok,msg):
	if not ok:fail+=1
	print("PASS " if ok else "FAIL ",msg)
func press(k,down=true):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func _initialize():run.call_deferred()
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.muted=true
	var shots="--capture" in OS.get_cmdline_user_args()
	var sheet=Image.create(320*10,170*20,false,Image.FORMAT_RGBA8)
	for assist in [false,true]:
		for policy in ["tap","hold","one","miss"]:
			g.easy=assist
			press(KEY_U)
			press(KEY_U,false)
			check(g.practice and g.pattern==7 and g.seq==0,"U practice")
			var clicks=[]
			var hits=[]
			var old=0
			var active=shots and policy=="tap" and not assist
			for tick in 205:
				if g.wind>0 and g.wind<.101 and not g.seq in clicks and g.freeze<=0:
					clicks.append(g.seq)
					if policy=="tap" or (policy=="one" and g.seq==0) or (policy=="miss" and g.seq!=1):
						press(KEY_K)
						press(KEY_K,false)
				if policy=="hold" and tick==0:press(KEY_K)
				g._physics_process(1./60.)
				if old!=g.count:
					old=g.count
					hits.append(tick)
				if active and tick<200:
					g.queue_redraw()
					await RenderingServer.frame_post_draw
					var img=root.get_texture().get_image()
					img.convert(Image.FORMAT_RGBA8)
					if tick in [56,62,73,83,86,98,105,120,126,133,150]:img.save_png("/tmp/bt%d.png"%tick)
					img.resize(320,180,Image.INTERPOLATE_NEAREST)
					sheet.blit_rect(img,Rect2i(0,0,320,170),Vector2i(tick%10*320,tick/10*170))
			if policy=="hold":press(KEY_K,false)
			print(policy,assist," ",hits," hp ",g.hp," balance ",g.balance," posture ",g.posture," time ",g.broken)
			if policy=="tap":
				check(g.hp==100 and g.count==4 and g.broken>0 and g.run_parries==4,"chain and break")
				check(hits.size()==4 and hits[3]-hits[2]>hits[2]-hits[1] and hits[2]-hits[1]<24,"fast fast delayed")
			elif policy=="hold":check(g.hp==100 and g.count==0 and g.balance==100,"hold guard")
			else:check(g.hp<100 and g.count==1 and g.relief>0,"miss interrupts string")
	if shots:sheet.save_png("/tmp/four.png")
	g.queue_free()
	await process_frame
	await process_frame
	print("BEAT DONE ",fail)
	quit(1 if fail else 0)
