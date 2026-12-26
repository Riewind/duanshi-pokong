"""Draw the four gold-exchange poses at the hero sprite's native resolution."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent / "assets" / "hero"
source = Image.open(ROOT / "Attack1.png").convert("RGBA")
hat = source.crop((85, 68, 108, 83))

# Feet use the same ground line as the hero's original sprites.
# Each drawing records hips, shoulders, front knee and foot, back foot, elbow and grip.
POSES = [
    ((93, 104), (90, 91), (101, 110), (107, 120), (80, 120), (93, 99), (105, 92)),
    ((95, 101), (95, 86), (102, 110), (107, 120), (82, 120), (105, 90), (109, 77)),
    ((100, 102), (109, 90), (113, 109), (119, 120), (81, 120), (116, 97), (126, 99)),
    ((101, 103), (106, 92), (113, 110), (119, 120), (88, 120), (103, 102), (114, 104)),
]
ink = "#2d1926"
cloth = "#482e30"
trim = "#a9919b"
gold = "#d2aa77"

def draw_sheet(poses, filename):
    sheet = Image.new("RGBA", (200 * len(poses), 200))
    for index, (hip, shoulder, knee, foot, back, elbow, grip) in enumerate(poses):
        img = Image.new("RGBA", (200, 200))
        d = ImageDraw.Draw(img)
        wx, wy = hip
        sx, sy = shoulder
        kx, ky = knee
        fx, fy = foot
        bx, by = back
        ex, ey = elbow
        hx, hy = grip
        # Wide sewn trousers and a fixed front sole give the poses a ground anchor.
        d.polygon([(wx-7, wy-4), (wx+3, wy+2), (bx+6, by-3), (bx+1, by), (bx-4, by), (bx-4, by-4)], fill="#37232a")
        d.polygon([(wx-7, wy), (wx+7, wy-4), (kx+5, ky-3), (fx+3, fy-3), (fx+4, fy+1), (fx-6, fy+1), (kx-5, ky+2), (wx-7, wy+8)], fill=cloth)
        d.line([(wx+4, wy+1), (kx+2, ky), (fx-2, fy-2)], fill="#65474b", width=2)
        d.line([(bx-4, by+1), (bx+4, by+1)], fill=ink, width=2)
        d.line([(fx-5, fy+1), (fx+5, fy+1)], fill=ink, width=2)
        # Scabbard and coat tails lag behind the chest.
        d.line([(wx+3, wy-2), (wx-27, wy+9+(index % 2)*3)], fill="#49305e", width=4)
        d.line([(wx-3, wy), (wx-25, wy+8+(index % 2)*3)], fill="#634888", width=1)
        d.polygon([(sx-6, sy-4), (sx+7, sy-3), (wx+8, wy+1), (wx+3, wy+3), (wx+1, wy+15), (wx-11, wy+13), (wx-8, wy+2)], fill="#745a69")
        d.polygon([(sx+1, sy-2), (sx+6, sy), (wx+3, wy+1), (wx-3, wy+10), (wx-7, wy+12), (wx-2, wy-3)], fill=trim)
        d.line([(wx-7, wy), (wx+7, wy-1)], fill="#592c44", width=3)
        d.line([(sx+1, sy-6), (sx-4, sy-5), (sx-13-index*2, sy-1-index*2)], fill="#a61841", width=3)
        img.alpha_composite(hat, (sx-7, sy-20-(1 if index == 1 else 0)))
        # The grip is painted at the same coordinate the game uses to attach the blade.
        d.line([shoulder, elbow, grip], fill=ink, width=8, joint="curve")
        d.line([shoulder, elbow, grip], fill="#573644", width=5, joint="curve")
        d.line([(sx, sy-2), (ex, ey-2)], fill="#744b58", width=2)
        cuff = ((ex+hx*2)//3, (ey+hy*2)//3)
        d.line([cuff, grip], fill=gold, width=4)
        d.rectangle((hx-1, hy-1, hx+1, hy+1), fill="#ecc696")
        sheet.alpha_composite(img, (index * 200, 0))
    sheet.save(ROOT / filename)


if __name__ == "__main__":
    draw_sheet(POSES, "GoldExchange.png")
