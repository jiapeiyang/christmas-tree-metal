import subprocess,sys,json,statistics
from pathlib import Path
for path in sorted(Path('.').glob('*.mp4')):
 info=json.loads(subprocess.check_output(['ffprobe','-v','error','-of','json','-show_streams',str(path)]))['streams'][0]
 print(path, {k:info[k] for k in ('codec_name','width','height','avg_frame_rate','duration','nb_frames','pix_fmt')},flush=True)
 assert info['avg_frame_rate']=='60/1' and float(info['duration'])==30.0
 pixels=subprocess.check_output(['ffmpeg','-nostdin','-v','error','-xerror','-i',str(path),'-vf','scale=36:64:flags=area,format=gray','-f','rawvideo','-'])
 n=36*64
 assert len(pixels)==1800*n
 frames=[pixels[j:j+n] for j in range(0,len(pixels),n)]
 brightness=[sum(f)/n for f in frames]
 delta=[sum(abs(x-y) for x,y in zip(f,g))/n for f,g in zip(frames,frames[1:])]
 print('brightness range',round(min(brightness),2),round(max(brightness),2),'identical frame pairs',delta.count(0),'largest change',round(max(delta),2),'at frame',delta.index(max(delta))+1,flush=True)
