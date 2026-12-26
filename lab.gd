extends SceneTree
func _initialize():run.call_deferred()
func run():
	root.transparent_bg=true
	var g=load("res://lab_actor.gd").new()
	root.add_child(g)
	g.clean=true
	g.muted=true
	g.bg.visible=false
	g.camera.zoom=Vector2(.25,.25)
	g.set_physics_process(false)
	g.set_process(false)
	for pass_id in 6:
		var mode=pass_id/2
		g.arc=pass_id%2==1
		g.begin()
		g.ex=738
		g.x=552
		g.ef=-1
		g.pattern=0
		g.seq=1
		g.wait=0
		g.sim(1./60.,0,false)
		if mode==0:
			g.x=330
		var sheet=Image.create(10*208,11*112,false,Image.FORMAT_RGBA8)
		for i in 103:
			if i==61 and mode==2:g.todo[KEY_K]=true
			if i>0 and mode!=0:g.sim(1./60.,0,mode==1)
			if mode==0:
				g.x=389
				g.ex=738
				g.kind=1
				g.style=3
				g.wind=maxf(0.,1.1-i/60.)
				g.recovery=.28 if i<66 else 1.38-i/60.
				g.arc_tail=maxf(0,1.7-i/60.)
				g.arc_branch=0
				g.hp=100
			g.time=i/60.
			g.queue_redraw()
			await RenderingServer.frame_post_draw
			var frame=root.get_texture().get_image().get_region(Rect2i(216,120,208,112))
			frame.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(frame,Rect2i(0,0,208,112),Vector2i(i%10*208,i/10*112))
		sheet.save_png("/tmp/arcpass%d.png"%pass_id)
		print("sample ",pass_id," ",g.arc_branch," ",g.hp)
	g.queue_free()
	await create_timer(.2).timeout
	quit()
