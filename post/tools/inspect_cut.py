"""Check the encoded shot boundaries, timing, visual continuity and audio/video sync."""
from pathlib import Path
from itertools import groupby
from operator import itemgetter
import re,subprocess,json,sys
import numpy as np
import soundfile as sf
import cv2
from scipy.signal import correlate,correlation_lags,find_peaks

D=Path(__file__).resolve().parents[1]
R=D/'review'
source=Path(sys.argv[1]) if len(sys.argv)>1 else D.parent/'BREAKWATER-Trailer.mp4'
out=source.stem.replace(' ','_')
src='--source' in sys.argv
short='--short' in sys.argv
probe=subprocess.check_output(['ffprobe','-v','error','-show_streams','-show_format','-of','json',str(source)])
doc=json.loads(probe)
video=next(x for x in doc['streams'] if x['codec_type']=='video')
print('video:',{k:video.get(k) for k in ('codec_name','width','height','r_frame_rate','nb_frames','duration','pix_fmt','color_space')})
if not short:
    assert (video['width'],video['height'])==(1920,1080)
    assert video['r_frame_rate']=='30/1'
    assert int(video['nb_frames'])==(720 if src else 780)
if not src:
    aud=next(x for x in doc['streams'] if x['codec_type']=='audio')
    print('audio:',{k:aud.get(k) for k in ('codec_name','channels','sample_rate','duration','bit_rate')})
    assert abs(float(video['duration'])-float(aud['duration']))<.06
    meter=subprocess.run(['ffmpeg','-hide_banner','-nostats','-i',str(source),'-af','ebur128=peak=true','-f','null','-'],capture_output=True,encoding='utf-8',errors='replace',check=True).stderr.rsplit('Summary:',1)[-1]
    print(meter.split('[out#')[0].strip())
    # Check waveform alignment across source edits and AAC priming delay.
    ref,sr=sf.read(D/'assets/master.wav')
    test=subprocess.check_output(['ffmpeg','-v','error','-i',str(source),'-vn','-ac','1','-ar',str(sr),'-f','f32le','-'])
    test=np.frombuffer(test,dtype='<f4').astype('float64')
    ref=np.mean(ref,axis=1)
    if short: ref=ref[-round(sr*float(video['duration'])):]
    c=correlate(test,ref,method='fft')
    delay=correlation_lags(len(test),len(ref))[np.argmax(c)]
    print('audio delay: %.3f ms, correlation %.4f'%(delay*1000/sr,c.max()/np.sqrt(np.sum(test**2)*np.sum(ref**2))))
cap=cv2.VideoCapture(str(source))
j=0
rows=[]
last=None
while True:
    ok,img=cap.read()
    if not ok: break
    small=cv2.resize(img,(320,180),interpolation=cv2.INTER_AREA)
    gray=cv2.cvtColor(small,cv2.COLOR_BGR2GRAY).astype(np.int16)
    delta=(gray-last) if last is not None else np.zeros_like(gray)
    last=gray
    q=np.percentile(gray,[1,50,99])
    rows.append([j,j/30,gray.mean(),*q, np.mean(np.abs(delta)), np.mean(delta>40),np.mean((gray>220)&(delta>50)),(gray<6).mean(),(gray>247).mean()])
    j+=1
cap.release()
assert j==int(video['nb_frames']),j
rows=np.array(rows)
np.savetxt(R/(out+'-frames.csv'),rows,fmt='%.5f',delimiter=',',header='frame,seconds,mean,p01,p50,p99,delta,flash,bright_change,black_clip,white_clip')
def spans(ids):
    result=[]
    for _,g in groupby(enumerate(ids),lambda p:p[0]-p[1]):
        xs=list(map(itemgetter(1),g))
        if len(xs)>1: result.append([int(xs[0]),int(xs[-1])])
    return result
print('frames decoded:',j,'dark intervals:',spans(np.where(rows[:,5]<12)[0]),'holds:',spans(np.where(rows[:,6]<.045)[0]))
cuts=[0,120,210,330,450,540,660,720]+([] if src else [780])
if short:cuts=[0,j]
for a,b in zip(cuts,cuts[1:]):
    sel=rows[a:b]
    if not len(sel):continue
    print('frames %3d-%3d  median %.1f, scene change %.1f, mean motion %.2f, clipped %.2f%% black / %.2f%% white'%(a,b-1,sel[:,4].mean(),sel[0,6],sel[:,6].mean(),100*sel[:,9].mean(),100*sel[:,10].mean()))
if not short:
    peaks=find_peaks(rows[:,7]+2*rows[:,8],height=.01,distance=3)[0]
    print('abrupt positive light changes:',[round(int(x)/30,2) for x in peaks])
    times=[0,56,113,129,174,200,214,249,304,332,364,391,429,459,480,530,546,573,606,635,655,667,680,717]
    if not src: times += [729,763]
    expression='select='+'+'.join('eq(n\\,%d)'%i for i in times)+',scale=432:244,tile=4x%d:padding=2:margin=2:color=black'%((len(times)+3)//4)
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(source),'-vf',expression,'-frames:v','1','-q:v','2',str(R/(out+'-sheet.jpg'))],check=True)
