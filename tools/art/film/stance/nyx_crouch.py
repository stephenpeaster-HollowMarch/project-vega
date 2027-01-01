# A GUIDE, never art: how deep she crouches between kneeling (60) and the step (65). Her body of 65 set lower over her own boots, the
# right boot still where it stands in 60. The picture is then drawn new from it, with her whole sheet.
import numpy as np
from PIL import Image
G='/home/user/project-vega/art/characters/nyx/getup/'; DOWN=46; OVER=78 # how much lower; how far 65 stands to the right of 60 on the sheet
a,b=(np.asarray(Image.open(G+n+'.jpg').convert('RGB').resize((1024,1024))).astype(int) for n in ('065','060'))
on=lambda p: ~((p[...,1]>p[...,0]+50)&(p[...,1]>p[...,2]+50)); A,B=on(a),on(b); Y,X=np.mgrid[:1024,:1024]
leg=A&(X<440)&(Y>742); swing=A&(X>585)&(Y>846); body=A&~leg&~swing&~((X<440)&(Y>712)); out=np.zeros_like(a); out[:]=(0,225,0)
boot=B&(X>440)&(X<560)&(Y>740); ys,xs=np.nonzero(boot); out[ys,xs+OVER]=b[ys,xs]
ys,xs=np.nonzero(leg); out[ys,xs]=a[ys,xs]
ys,xs=np.nonzero(body); ok=ys+DOWN<1024; out[ys[ok]+DOWN,xs[ok]]=a[ys[ok],xs[ok]]
Image.fromarray(out.astype('uint8')).save(G+'guide-062.jpg',quality=94)
