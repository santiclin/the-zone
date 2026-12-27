"""Название поверх рендеров scripts/blender/promo.py: виньетка, буквы с золотым переходом и потёртостью.
python scripts/ui/promo_title.py <путь к Oswald-Bold.ttf>  ->  art/promo/icon.png (512), thumbnail.png (1920x1080)
Шрифт Oswald (OFL) лежит в папке установленного Roblox: content/fonts."""
import os, shutil, subprocess, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")); DIR = os.path.join(ROOT, "art", "promo")
shutil.copy(sys.argv[1], os.path.join(DIR, "title.ttf"))
GRUNGE = os.path.join(ROOT, "art", "ui", "grunge.png")


def build(raw, out, w, h, shade, lines, final):
    draw = ",".join(f"drawtext=fontfile=title.ttf:text='{t}':fontsize={s}:x={x}:y={y}:fontcolor=white" for t, s, x, y in lines)
    top, low = min(l[3] for l in lines), max(l[3] + l[1] * 1.3 for l in lines)
    f = (f"[0:v]scale={w}:{h},format=gbrp,{shade}[bg];"
         f"color=black:s={w}x{h},format=gray,{draw}[m0];[1:v]scale={w}:{h},format=gray,negate,eq=contrast=1.25:brightness=0.12[g];[m0][g]blend=all_mode=multiply[m];[m]split[ma][mb];"
         f"color=black:s={w}x{h},format=gbrp,geq=r='lerp(246,176,clip((Y-{top})/{low - top},0,1))':g='lerp(214,112,clip((Y-{top})/{low - top},0,1))':b='lerp(140,38,clip((Y-{top})/{low - top},0,1))'[gold];"
         f"[mb]gblur=sigma={h / 90}[glow];color=black:s={w}x{h},format=gbrp[dark];[dark][glow]alphamerge[sh];[bg][sh]overlay=0:{h // 240}[b2];"
         f"[gold][ma]alphamerge[tx];[b2][tx]overlay,scale={final}:flags=lanczos[o]")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", raw, "-i", GRUNGE, "-filter_complex", f, "-map", "[o]", "-frames:v", "1", out], cwd=DIR, check=True)


# тень под буквами: у иконки снизу, у обложки слева
def dim(k): return "geq=" + ":".join(f"{c}='{c}(X,Y)*({k})'" for c in "rgb")
build("icon_raw.png", "icon.png", 1024, 1024, dim("1-0.82*pow(clip((Y-620)/404,0,1),1.2)"), [("THE ZONE", 236, "(w-text_w)/2", 716)], "512:512")
build("thumb_raw.png", "thumbnail.png", 1920, 1080, dim("(1-0.62*pow(clip((900-X)/900,0,1),1.1)*clip((Y-420)/300,0,1))*(1-0.35*pow(clip((Y-760)/320,0,1),1.5))"),
      [("THE ZONE", 270, "96", 610), ("ТИХИЙ СИГНАЛ", 78, "100", 868)], "1920:1080")
