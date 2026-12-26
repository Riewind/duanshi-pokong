extends RefCounted
# Timings in seconds. Preserve the authored foot line (row 127) and the
# planted rear foot (column 105). End the anticipation on the combat clock.
const CELLS=[
	["Idle",0,0],["Attack1",3,-2],["Attack1",2,-2],["Attack1",0,-1],
	["Attack2",3,-1],["Attack2",2,0],["Set",0,0],["Lift",0,0],
	["Turn",0,0],["Drop",0,1],["Edge",0,-1],["Attack2",0,2],
	["LowReturn",0,2],["Recover",0,0]]
const TICKS=[0,110,195,297,416,550,693,824,904,970,1020,1100,1190,1260,1330,1380]
const ORDER=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,1,0]
static func slot(wind,total,recovery):
	var ms=1380.-1000.*recovery
	if wind>0:
		ms=1000.*(1.1-wind)
		if wind>.276:ms=824.*(total-wind)/maxf(.001,total-.276)
	for k in range(TICKS.size()-1,-1,-1):
		if ms+.001>=TICKS[k]:return ORDER[k]
	return 0

static func line(page,a,b,c):
	var steps=maxi(absi(b.x-a.x),absi(b.y-a.y))
	for i in steps+1:
		var point=Vector2(a).lerp(Vector2(b),float(i)/maxi(steps,1)).round()
		page.set_pixelv(Vector2i(point),Color(c))

# In-between blade angles at native sprite resolution. Arm, garment and
# head clusters are taken from the CC0 overhead stance and follow-through.
static func forge(foe):
	for spec in [["Set",2,119,71],["Lift",2,108,52],["Turn",2,85,39],["Drop",3,53,55],["Edge",3,32,85],["LowReturn",0,32,114],["Recover",0,38,97]]:
		var img=foe.Attack2.get_image().get_region(Rect2i(200*spec[1],0,200,200))
		img.convert(Image.FORMAT_RGBA8)
		var h=Vector2i(89,76) if spec[1]==2 else Vector2i(89,79)
		if spec[1]==0:
			h=Vector2i(64,112)
			img.fill_rect(Rect2i(30,108,34,22),Color.TRANSPARENT)
		else:
			for y in range(70,84):
				for x in range(89,125):
					var c=img.get_pixel(x,y)
					if c.r>.63 and c.b>.63:img.set_pixel(x,y,Color.TRANSPARENT)
		if spec[0]=="Edge":
			img=foe.High.get_image()
			img.convert(Image.FORMAT_RGBA8)
			h=Vector2i(66,92)
			for y in range(7):
				line(img,Vector2i(65,90+y),Vector2i(83,94+y),["1c192c","35334a","35334a","292939","201c32","151424","111122"][y])
			img.fill_rect(Rect2i(65,91,5,4),Color("b97d59"))
			line(img,Vector2i(66,91),Vector2i(69,92),"e5b182")
		var tip=Vector2i(spec[2],spec[3])
		var normal=Vector2i(Vector2(tip-h).normalized().orthogonal().round())
		line(img,h+normal,tip,"777994")
		line(img,h,tip,"ebeff5")
		line(img,h-normal*2,h+normal*2,"bc8a58")
		# Whole-pixel offsets at the sash. Keep both boots fixed.
		var lean={"Set":1,"Lift":2,"Turn":1,"Drop":-2}.get(spec[0],0)
		if lean:
			var chest=img.get_region(Rect2i(0,0,200,102))
			img.fill_rect(Rect2i(0,0,200,102),Color.TRANSPARENT)
			img.blit_rect(chest,Rect2i(0,0,200,102),Vector2i(lean,0))
		foe[spec[0]]=ImageTexture.create_from_image(img)
	for i in CELLS.size():
		var data=CELLS[i]
		var img=foe[data[0]].get_image().get_region(Rect2i(data[1]*200,0,200,200))
		img.convert(Image.FORMAT_RGBA8)
		foe["Beat"+str(i)]=ImageTexture.create_from_image(img)
		for y in range(30,130):
			for x in range(20,135):
				if img.get_pixel(x,y).a>.1:img.set_pixel(x,y,Color.WHITE)
		foe["LightBeat"+str(i)]=ImageTexture.create_from_image(img)
