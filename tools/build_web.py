"""Build the single-threaded WebGL release without changing desktop texture imports."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
cli = argparse.ArgumentParser()
cli.add_argument("--godot", default="godot", help="Godot 4.5.1 executable")
cli.add_argument("--template", type=Path, help="optional web_nothreads_release.zip")
args = cli.parse_args()

def run(*params):
    subprocess.run([args.godot, "--headless", "--path", str(project), *params],check=True)

def configure(path, options):
    text=path.read_text(encoding="utf-8")
    for key, value in options.items():
        pattern = "^"+re.escape(key)+"=.*$"
        text,n=re.subn(pattern,lambda _:key+"="+str(value),text,flags=re.M)
        if not n: raise ValueError("Missing setting "+key)
    path.write_text(text,encoding="utf-8")

with TemporaryDirectory(prefix="bw-export-") as work:
    project=Path(work)/"game"
    shutil.copytree(root/"game",project,ignore=shutil.ignore_patterns(".godot","buildtools"))
    out=Path(work)/"web"
    out.mkdir()
    configure(project/"project.godot",{
        "renderer/rendering_method":'"gl_compatibility"',
        "anti_aliasing/quality/use_taa":"false",
        "lights_and_shadows/directional_shadow/size":2048,
        "lights_and_shadows/positional_shadow/atlas_size":1024,
        "config/features":'PackedStringArray("4.5", "GL Compatibility")',
        "window/stretch/aspect":'"keep"'
    })
    if args.template:
        template=args.template.resolve(strict=True).as_posix()
        configure(project/"export_presets.cfg",{"custom_template/release":json.dumps(template)})
    for cfg in (project/"assets").glob("*.import"):
        image=cfg.with_suffix("")
        if image.suffix in (".jpg",".hdr",".png") and image.stem not in ("title","breakwater"):
            # Reduce GPU memory. Use the same decoded material maps on devices without S3TC.
            size=1024 if image.stem in ("deck","deck_n","cliff","storm","wall","dark","paint","slab") else 512
            overrides={"process/size_limit":size,"detect_3d/compress_to":0}
            if image.suffix==".jpg":
                overrides.update({"compress/mode":1,"compress/lossy_quality":0.84})
            configure(cfg,overrides)
    run("--import")
    run("--script","res://main.gd","--check-only")
    run("--export-release","Web",str(out/"game.html"))
    files=[out/("game."+suffix) for suffix in ("js","wasm","pck","audio.worklet.js","audio.position.worklet.js")]
    if not all(f.is_file() and 0<f.stat().st_size<100*1024**2 for f in files):
        raise RuntimeError("Invalid web export")
    sizes={f.name:f.stat().st_size for f in files}
    dest=root/"docs"
    dest.mkdir(exist_ok=True)
    for f in files:shutil.copy2(f,dest/f.name)
    (dest/"sizes.json").write_text(json.dumps(sizes,indent=2)+"\n",encoding="utf-8")
    print("Web export:",sizes)
