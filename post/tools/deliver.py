"""Prepare the final streaming MP4 from the rendered picture and the 24-bit stereo printmaster."""
from pathlib import Path
import subprocess, sys
POST=Path(__file__).resolve().parents[1]
V=POST/'review'/'picture.mp4'
A=POST/'assets'/'master.wav'
F=POST.parent/'BREAKWATER-Trailer.mp4'
def run(*args): subprocess.run(list(map(str,args)),check=True)
run('ffmpeg','-v','error','-y','-i',V,'-i',A,'-map','0:v:0','-map','1:a:0','-c:v','copy',
    '-c:a','aac','-b:a','320k','-ar','48000','-ac','2','-movflags','+faststart',
    '-metadata','title=BREAKWATER','-metadata','description=In-engine gameplay trailer. Original music: Undertow.',
    '-metadata:s:a:0','title=Undertow | Stereo','-metadata:s:v:0','title=BREAKWATER | 1080p',F)
run(sys.executable,POST/'tools'/'inspect_cut.py',F)
