"""Stereo linked lookahead control. Measure the mastered WAV and the encoded deliverable."""
from mixer import *
from scipy.ndimage import maximum_filter1d, uniform_filter1d
import re,subprocess

def meter(file):
    o=subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',str(file),'-af','ebur128=peak=true','-f','null','-'],capture_output=True,encoding='utf8',errors='replace',check=True).stderr.rsplit('Summary:',1)[-1]
    print(o[:325])
    return float(re.search(r'I:\s+(-?[\d.]+)',o).group(1))
score=sf.read(OUT/'score.wav')[0]
fx=sf.read(OUT/'effects.wav')[0]
env=np.max(abs(fx),axis=1)
duck=uniform_filter1d(maximum_filter1d(env,size=8400),size=5400)
duck=np.clip((duck-.2)*.35,0,.34)
mix=score*(1-duck[:,None])*.90+fx*.85
mix=filt(mix,29,18000)
def master(gain):
    x=mix*db(gain)
    # Peak anticipation, gain reduction and an 85 ms smoothing window on longer crests.
    th=db(-1.85)
    p=np.amax(np.abs(x),axis=1)
    def limit(win,smooth,ratio):
        pk=maximum_filter1d(p,size=win)
        sm=uniform_filter1d(pk,size=smooth)
        return np.minimum(1,th/(sm*ratio+1e-7))
    a=np.minimum(limit(950,930,.98),limit(5400,4050,.77))
    y=x*a[:,None]
    path=ASSETS/'master.wav'
    sf.write(path,y,RATE,subtype='PCM_24')
    return meter(path)
gain=0
for _ in range(4):
    level=master(gain)
    if abs(-14-level)<.27:break
    gain+=(-14-level)*1.15
print('Stereo mix gain',gain)
