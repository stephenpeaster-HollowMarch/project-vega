import sys; sys.path.insert(0,'/tmp/claude-0/s/083671405296/scratchpad/fight')
from guide import *
O=(226,112,48); K=(168,96,62); C=(30,28,30)
def limb(d,pts,w,c):
    d.line(pts,fill=c,width=w,joint='curve')
    for p in pts: d.ellipse([p[0]-w/2,p[1]-w/2,p[0]+w/2,p[1]+w/2],fill=c)
# frame, cannon, cannon offset, hip shift
L=[(11,(66,34),0),(16,(73,33),0),(24,(78,32),0),(33,(76,32),0),(39,(67,14),0),(44,(65,34),0),(51,(57,34),0),(57,(60,34),0)]
o=Image.new('RGB',(2400,1240))
for i,(n,an,_) in enumerate(L):
    if n==39: an=(73,33)
    im=frame('b',n); hx,hy=head(im); a=np.asarray(im).astype(int); H,W=a.shape[:2]; yy,xx=np.mgrid[:H,:W]; mx=a.max(2)
    skin=(a[...,0]>140)&(a[...,0]-a[...,2]>50)
    hair=(a.min(2)>130)
    m=((xx>hx+92)&(yy>hy+45)&(yy<hy+236)&~hair)|((xx>hx+150)&(yy>=hy+236)&(yy<hy+340)&(mx<150))|((xx>hx+128)&(yy>=hy+236)&(yy<hy+262))
    # what sticks out at the left is the old barrel
    if n in (24,33): m|=(xx<hx-84)&(yy>hy+60)&(yy<hy+235)&(mx<110)
    fire=(a[...,0]>185)&(a[...,1]>120)&(a[...,2]<90); m|=fire&(((xx<hx-70)&(n in (24,33)))|(xx>hx+92))&(yy<hy+300)
    m=nd.binary_dilation(m,iterations=2); a[m]=G
    im=Image.fromarray(a.astype('uint8')); d=ImageDraw.Draw(im)
    paste(im,'c_%d_%d'%an,(hx+178,hy+192),.547)
    limb(d,[(hx+62,hy+150),(hx+118,hy+228)],50,O); limb(d,[(hx+118,hy+228),(hx+136,hy+284)],29,K); limb(d,[(hx+137,hy+288),(hx+141,hy+297)],33,C)
    im.save(S+f'mockwt/mockups/fight-stance/k_{n:02d}.jpg',quality=95); o.paste(im.crop((150,130,900,1024)).resize((500,596)),(i%4*600,i//4*620)); ImageDraw.Draw(o).text((i%4*600,i//4*620),str(n),fill='white')
o.save(S+'shots/look3.png')
