#!/usr/bin/env python3
"""(Writes into art/bosses/duel/film. Move both film_duel files to tools/bridge3d/films to put them in the game.)
One joined film for the duel, from Stephen's three clips: the charge, the broken
attack, the attack that lands. Many key pictures, so the browser can jump at once.
No sound: the game makes it. Give it the 1080p versions of the SAME drafts and
everything still fits (picture numbers and places are shares of the picture).
  join.py [charge] [broken] [landed]"""
import subprocess, sys, os
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))
F='art/bosses/duel/film/'; IN=(sys.argv[1:]+[F+'charge-draft.bin',F+'broken-draft.bin',F+'landed-draft.bin'][len(sys.argv)-1:])
W,H=720,1272
def pictures(path):
    w,h=map(int,subprocess.check_output(['ffprobe','-v','error','-select_streams','v','-show_entries','stream=width,height','-of','csv=p=0',path]).decode().strip().strip(',').split(',')[:2])
    raw=subprocess.run(['ffmpeg','-loglevel','error','-i',path,'-fps_mode','passthrough','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE,check=True).stdout
    n=w*h*3; return [Image.frombuffer('RGB',(w,h),raw[i:i+n]) for i in range(0,len(raw),n)]
def cut(im,x0=0.,y0=0.,zoom=1.):
    w,h=im.size; return im.resize((W,H),Image.LANCZOS,box=(x0*w,y0*h,(x0+1/zoom)*w,(y0+1/zoom)*h))
charge,broken,landed=map(pictures,IN); out=[]
at=lambda film,n: film[n-1] # pictures count from 1
# The charge, without the first two (they show the reference pictures).
out+=[cut(at(charge,n)) for n in range(3,290)]
# Broken: the same pose as his last picture, only farther off. It starts at the
# same size, head on head, and the hits throw him back.
for n in range(62,153):
    u=min(1,(n-62)/11); u=1-(1-u)**3; zoom=1.70**(1-u)
    hx,hy=.54+.02*u,.30; x0=min(max(.56-hx/zoom,0),1-1/zoom); y0=min(max(.30-hy/zoom,0),1-1/zoom)
    out.append(cut(at(broken,n),x0,y0,zoom))
# Landed: his blade fills the picture, white, then she lies on the ground.
hit=[33,34,35,36]; white=Image.new('RGB',(W,H),(255,252,240)); out+=[cut(at(landed,n)) for n in hit]+[white]
for i,n in enumerate(range(58,115)): p=cut(at(landed,n)); out.append(Image.blend(p,white,.75*(1-i/5)) if i<5 else p)
marks=[95,191,287,287+91,len(out)]; print('cuts',marks,[round(m/24,4) for m in marks])
ff=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r','24','-i','-','-an','-c:v','libx264','-preset','slow','-crf','23','-g','12','-force_key_frames',','.join('%.4f'%(m/24) for m in marks[:-1]),'-pix_fmt','yuv420p','-movflags','+faststart','-f','mp4','art/bosses/duel/film/film_duel_charge.bin'],stdin=subprocess.PIPE)
for p in out: ff.stdin.write(p.tobytes())
ff.stdin.close(); assert ff.wait()==0
Image.open('assets/duel/marks.png').convert('RGBA').save('art/bosses/duel/film/film_duel_marks.bin','WEBP',quality=88)
