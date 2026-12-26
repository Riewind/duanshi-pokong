extends SceneTree
const tracks=preload("res://motion.gd").TRACKS
const sizes=Vector2i(128,112)
var plate:Image
var mask:Image
var pose={}
var ink="0a0b1b"
var origin=Vector2(64,108)
func stroke(a,b,col,w=1):
	var v=b-a
	var n=maxi(abs(v.x),abs(v.y))
	for i in n+1:
		var p=Vector2i((a+v*i/maxf(n,1.)).round())
		plate.fill_rect(Rect2i(p-Vector2i(w/2,w/2),Vector2i(w,w)),Color(col))
func tube(a,b,r,s,col):
	var n=maxi(1,ceil(a.distance_to(b)))
	for i in n+1:
		var f=float(i)/n
		var p=Vector2i(a.lerp(b,f).round())
		var rad=lerpf(r,s,f)
		var k=int(rad)
		for j in range(-k,k+1):
			var t=int(sqrt(rad*rad-j*j))
			plate.fill_rect(Rect2i(p.x-t,p.y+j,t*2+1,1),Color(col))
func leg(side,far):
	var h=pose[side+"hip"]
	var k=pose[side+"knee"]
	var a=pose[side+"ankle"]
	var end=pose[side+"toe"]
	tube(k,a,2.7,1.4,"5f6078" if far else "86879b")
	stroke(k.lerp(a,.4),a, "8c8da5" if far else "aeafbd",2)
	stroke(a,end,ink,2)
	stroke(end+Vector2.LEFT,end+Vector2.RIGHT*2,"292039")
	tube(h,k,5.8,4.4,ink)
	tube(h+Vector2.UP,k+Vector2(-1,-1),4,2.6,"19182d" if far else "22203c")
	stroke(h+Vector2.UP*2,k+Vector2(-2,-3),"2d2a4c",2)
	stroke(k+Vector2(-2,3),k+Vector2(2,3),"101128",2)
func arm(side,far):
	var shoulder=pose[side+"shoulder"]
	var e=pose[side+"elbow"]
	var h=pose[side+"wrist"]
	tube(shoulder,e,3.9,3.3,ink)
	tube(e,h,3.4,2.1,ink)
	tube(shoulder,e,2.9,2.3,"1e1d32" if far else "303046")
	tube(e,h,2.5,1.5,"222139" if far else "37384d")
	tube(shoulder,shoulder.lerp(e,.44),3.3,3.1,"242662" if far else "393c87")
	stroke(shoulder+Vector2.UP*2,shoulder.lerp(e,.36)+Vector2.UP*2,"555c9d")
	stroke(e+Vector2.UP,h.lerp(e,.35)+Vector2.UP,"535576")
	tube(h,h,2.1,2.1,"875636" if far else "bc8762")
	var axis=(pose.tip-pose.grip).normalized()
	var cuff=e.lerp(h,.66)
	var normal=(h-e).normalized().orthogonal()
	stroke(cuff-normal*2,cuff+normal*2,"cca25e")
	stroke(h-axis*2,h+axis,"bf7d47",3)
	stroke(h-axis*2+axis.orthogonal(),h+axis+axis.orthogonal(),"ffdaa2")
func draw_pose(row,i):
	plate=Image.create(128,112,false,Image.FORMAT_RGBA8)
	for key in tracks[row][i]:
		var p=tracks[row][i][key]
		pose[key]=origin+Vector2(p[0],-p[1])
	var w=pose.waist
	var c=pose.chest
	var head=pose.head
	var h=pose.grip
	var tip=pose.tip
	var axis=(tip-h).normalized()
	var normal=axis.orthogonal()
	var old=tracks[row][maxi(i-7,0)].waist
	var lag=clampf(old[0]-tracks[row][i].waist[0],-5,6)
	leg("front_",true)
	arm("front_",true)
	leg("rear_",false)
	tube(c,w,6,5,ink)
	tube(c,w,5,4,"202264")
	tube(c+Vector2(-1,-1),w+Vector2(-3,-1),3.7,1.7,"343780")
	stroke(c+Vector2(-3,0),w+Vector2(-3,-5),"515394",2)
	# Tunic tails lag the hips. Keep the scabbard rooted on the belt.
	tube(w,w+Vector2(12+lag,7-lag),5,1,"181b50")
	tube(w+Vector2(1,0),w+Vector2(11+lag,5-lag),4,1,"30337e")
	stroke(w+Vector2(-6,-2),w+Vector2(4,0),ink,3)
	stroke(w+Vector2(-4,-3),w+Vector2(3,-2),"6c6083")
	var scabbard=w+Vector2(22,9-lag)
	stroke(w+Vector2(-3,-3),scabbard,"100b30",3)
	stroke(w+Vector2(2,-2),scabbard,"342a6b")
	stroke(w,w+Vector2(1,0),"d79546",2)
	tube(c,head,3,2,"171324")
	plate.blend_rect(mask,Rect2i(0,0,10,13),Vector2i(head)-Vector2i(5,8))
	# Small red cord behind the mask, drawn in two planes.
	var cord=head+Vector2(3,-4)
	stroke(cord,cord+Vector2(6,-2),"7e1732",2)
	stroke(cord+Vector2(5,-2),cord+Vector2(12+lag,-3+lag),"d43641",2)
	stroke(cord+Vector2(9+lag,-3+lag),cord+Vector2(17+lag,-6+lag),"f44e4b")
	arm("rear_",false)
	stroke(pose.pommel-axis*2,pose.pommel,"efb654",2)
	stroke(pose.pommel,h+axis*3,"331828",2)
	for wrist in [pose.front_wrist,pose.rear_wrist]:
		stroke(wrist-axis,wrist+axis,"b27040",3)
		stroke(wrist-axis+normal,wrist+axis+normal,"ffe2a7",2)
	stroke(h+axis*2,tip,"81869d",2)
	stroke(h+axis*2,tip,"f5f4e7")
	stroke(h+axis*2-normal*3,h+axis*2+normal*3,"daa45c",2)
	stroke(h+axis*2-normal*2,h+axis*2+normal,"ffe8a4")
	var bounds=plate.get_used_rect()
	if bounds.end.y>108:print("low ",row," ",i," ",bounds)
	assert(bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<128 and bounds.end.y<=108)
func _initialize():
	mask=load("res://assets/foe/Attack1.png").get_image().get_region(Rect2i(76,81,10,13))
	mask.convert(Image.FORMAT_RGBA8)
	var sheet=Image.create(128*32,112*32,false,Image.FORMAT_RGBA8)
	var grid=Image.create(6*104,4*100,false,Image.FORMAT_RGBA8)
	grid.fill(Color("737e95"))
	var picks=[0,9,16,21,30,40,48,53,57,60,63,65,66,69,74,81,88,96]
	for r in 8:
		for i in 120:
			draw_pose(r,i)
			sheet.blit_rect(plate,Rect2i(0,0,128,112),Vector2i((i%32)*128,(r*4+i/32)*112))
			var idx=[0,12,21,28,34,38,42,45,49,53,57,60,64,68,72,76,82,86,90,94,96,100,106,114].find(i) if r==7 else -1
			if idx>=0 and r!=1:
				
				grid.blend_rect(plate,Rect2i(4,11,104,100),Vector2i(idx%6*104,idx/6*100))
	sheet.save_png("res://assets/arc.png")
	for y in sheet.get_height():
		for x in sheet.get_width():
			if sheet.get_pixel(x,y).a>0.1:sheet.set_pixel(x,y,Color.WHITE)
	sheet.save_png("res://assets/arc_mask.png")
	grid.resize(1248,800,Image.INTERPOLATE_NEAREST)
	grid.save_png("../听风工坊/动作检查.png")
	print("BAKED 960")
	quit()
