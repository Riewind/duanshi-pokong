extends SceneTree
func _initialize():run.call_deferred()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.begin()
	g.set_physics_process(false)
	var grid=Image.create(4*104,4*100,false,Image.FORMAT_RGBA8)
	grid.fill(Color("626986"))
	var row=Image.create(16*128,112,false,Image.FORMAT_RGBA8)
	var list=[]
	for i in g.Heavy.ORDER.size():
		var n=g.Heavy.ORDER[i]
		var src=g.foe["Beat"+str(n)].get_image()
		var dx=g.Heavy.CELLS[n][2]
		grid.blend_rect(src,Rect2i(32-dx,30,104,100),Vector2i(104*(i%4),100*(i/4)))
		row.blend_rect(src,Rect2i(28-dx,20,128,112),Vector2i(128*i,0))
		var used=src.get_used_rect()
		assert(used.end.y==128 and used.position.x+dx>=28 and used.position.y>=20)
		list.append({"frame":i,"ms":g.Heavy.TICKS[i],"cell":n,"hit":i==11})
	grid.resize(1248,1200,Image.INTERPOLATE_NEAREST)
	grid.save_png("/tmp/poseGrid.png")
	row.save_png("../试锋样片/Heavy.png")
	var fp=FileAccess.open("../试锋样片/Heavy.json",FileAccess.WRITE)
	fp.store_string(JSON.stringify({"size":[128,112],"anchor":[64,108],"length_ms":1380,"frames":list},"  "))
	fp.close()
	g.queue_free()
	await process_frame
	quit()
