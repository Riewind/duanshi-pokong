extends Node2D
# Paint at the characters’ native resolution. The HUD has its own 2x pixel grid.
var field=Image.create(360,200,false,Image.FORMAT_RGBA8)
var r=RandomNumberGenerator.new()
var palette={}
var canvas
func rand(a,b):return r.randi_range(a,b)
func col(c):
	if c is Color:return c
	if not palette.has(c):palette[c]=Color(c)
	return palette[c]
func rect(x,y,w,h,c):
	var a=Rect2i(int(x)+20,int(y)+10,int(w),int(h)).intersection(Rect2i(0,0,360,200))
	if a.has_area():field.fill_rect(a,col(c))
func dot(x,y,c):rect(x,y,1,1,c)
func disk(x,y,rad,c):
	for i in range(-rad,rad+1):
		var d=roundi(sqrt(rad*rad-i*i))
		rect(x-d,y+i,d*2+1,1,c)
func glow(x,y,rad,c):
	for u in range(-rad,rad+1):
		for v in range(-rad,rad+1):
			var pt=Vector2i(x+u+20,y+v+10)
			if not Rect2i(0,0,360,200).has_point(pt):continue
			var w=maxf(0.,1.-Vector2(u,v).length()/rad)
			if w>0:field.set_pixelv(pt,field.get_pixelv(pt).lerp(col(c),floor(w*w*10.)*.065))

func roof(x,y,w,s):
	var deep="10162b" if s else "283956"
	var edge="40617a" if s else "4b7186"
	for i in range(-w,w+1):
		var u=absf(i)/w
		var a=int(y+6*sqrt(u)-7*pow(u,6))
		var b=y+8-int(5*pow(u,5))
		rect(x+i,a,1,b-a+1,deep)
		dot(x+i,a,edge)
		if i%3==0:dot(x+i,a+1,"39516b")
		if abs(i)<w*.82:
			dot(x+i,b,"944138" if s else "563b49")
			if i%4==0:rect(x+i,b+1,1,2,deep)
	for d in [-1,1]:
		rect(x+d*w,y-3,1,4,deep)
		dot(x+d*w,y+4,"ffb24d")

func tower(x,y,levels,s):
	var c="131831" if s else "273a55"
	rect(x-1,y-14,2,17,c)
	for i in 4:rect(x-2,y-i*3-1,4,1,c)
	for l in levels:
		var w=10+l*2
		rect(x-w,y+5,w*2,17,c)
		for i in range(-w+2,w-1,3):
			if rand(0,5)>0:
				rect(x+i,y+9,2,4,"be5540" if s else "b76a50")
				rect(x+i,y+10,1,2,"ffd583")
		roof(x,y,w+8,s)
		y+=14
func twig(x,y,d,n):
	var shade="101020"
	for j in n:
		rect(x,y,5,3,shade)
		x+=d*rand(1,3)
		y+=rand(-2,1)
		if j%3==0:
			for i in 24:
				var dx=rand(-10,10)
				var dy=rand(-6,6)
				var c=["30132b","562037","8a2739","cd3b34","fb6740"][clampi(int((dy+6)/3.)+rand(-1,1),0,4)]
				rect(x+dx,y+dy,rand(1,4),rand(1,3),c)
func lamp(x,y,s):
	glow(x,y,27,"ff7336")
	rect(x-1,0,2,y,"140f21")
	rect(x-1,y,2,19+s,"cb3932")
	rect(x-4,y-8-s,9,17+s*2,"1b1124")
	for i in range(-6-s,7+s):
		var w=4+s-int(abs(i)*.35)
		rect(x-w,y+i,w*2+1,1,"9d2030")
		rect(x-w+1,y+i,w*2-1,1,"ff6028" if i%3!=0 else "de3826")
		if abs(i)<6:rect(x-2,y+i,5,1,"ffd360" if i%3!=0 else "ff963c")
	rect(x-3,y-7-s,7,1,"e0a14b")
	rect(x-3,y+7+s,7,1,"e0a14b")
	rect(x,y+12+s,1,8,"ff8d31")

func _ready():
	r.seed=237
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for y in range(-10,190):
		var a=col("101432").lerp(col("437ba0"),floor(clampf(y/73.,0,1)*21)/21.)
		rect(-20,y,360,1,a.lerp(col("9edde0"),clampf((y-62)/35.,0,1)))
	glow(161,53,67,"7af0ee")
	disk(161,53,27,"9bd6d1")
	disk(161,53,25,"fee8ae")
	disk(161,51,23,"fff5d3")
	for i in 30:
		var x=rand(144,178)
		var y=rand(35,71)
		if Vector2(x-161,y-53).length()<21:rect(x,y,rand(1,4),1,"ffedbd")
	for i in 38:
		var x=rand(-22,320)
		var y=rand(16,74)
		var c=field.get_pixel(x+20,y+10).lerp(col("85b7ce"),.42)
		if x<98 or x>208:
			for j in 4:rect(x+rand(-15,17),y+rand(0,3),rand(10,37),1,c)
	for j in 3:
		for x in range(-20,340):
			var a=absf(x-160)
			var y=int(90+16*j-a*.16+9*sin(x*.088+4*j)+3*sin(x*.35+j)+3*sin(x*.19)+rand(-1,1))
			var c=["4c85a0","36597b","263959"][j]
			rect(x,y,1,140,c)
			if x%3==0:rect(x,y,1,rand(2,16),["6297ae","446886","344866"][j])
			if j>0 and x%5==0:rect(x,y-3,1,6,c)
		if j==0:tower(226,57,5,false)
		if j==1:tower(88,80,4,false)
		for k in 22:rect(rand(-10,320),rand(94,116)+j*5,rand(5,49),1,"6498aa")
	for i in 22:
		var x=i*17-14
		var y=rand(102,118)
		rect(x-10,y+6,20,17,"1b2845")
		for k in range(-7,8,3):rect(x+k,y+9,1,rand(1,4),"ffb862")
		roof(x,y,13,true)
	for side in [-1,1]:
		var left=side==1
		var x=3 if left else 316
		tower(x,39,6,true)
		for i in 58:
			var dx=int(i*.31)
			rect(x+side*dx-7,119-i*2,14,3,"0b1226")
			if i in [26,34,42,47,52,56]:twig(x+side*dx,119-i*2,side,rand(11,26))
		twig(x+side*43,10,side,26)
		lamp(x+side*25,59,2)
		lamp(x+side*54,41,0)
	for y in range(94,138):
		for x in range(-20,340):
			var pix=field.get_pixel(x+20,y+10)
			var strength=floor(sin(PI*(y-94)/52.)*5.)*.064
			field.set_pixel(x+20,y+10,pix.lerp(col("84cace"),strength))
	for i in range(-20,342,20):
		rect(i,117,4,21,"131c32")
		rect(i-1,116,6,3,"0b182a")
		rect(i,116,4,1,"5e9cac")
		rect(i,119,1,16,"3d4655")
		rect(i,121,4,1,"a64b34")
	for y in [124,132]:
		rect(-20,y,360,3,"10172e")
		rect(-20,y,360,1,"546a82")
	rect(-20,138,360,52,"0a1021")
	for i in range(138,159):
		rect(-20,i,360,1,col("42637b").lerp(col("0f172e"),(i-138)/21.))
	for i in 750:
		var x=rand(-20,340)
		var y=rand(138,157)
		var c=["273149","1b2747","527597","35516d"][i%4]
		if abs(x-27)<rand(1,12) or abs(x-290)<rand(1,12):c=["d55b32","a73a2b","ffa545"][i%3]
		if abs(x-160)<rand(1,32) and i%3==0:c="a2c6bd"
		rect(x,y,rand(1,7),1,c)
	for y in [139,146,157]:
		rect(-20,y,360,1,"0e1630")
		for x in range(-20,340,25):rect(x+rand(0,13),y,1,7,"1a2338")
	for i in 60:rect(rand(0,320),rand(138,158),rand(1,3),1,"cf4731")
	canvas=ImageTexture.create_from_image(field)
	queue_redraw()
func _draw():
	draw_texture_rect(canvas,Rect2(-80,-40,1440,800),false)
