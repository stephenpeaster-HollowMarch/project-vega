"""The approved shield cut out of views/p2-shield-front.jpg: rim, bands and disc are the approved pixels,
the glass is one flat blue and everything outside is flat green. python3 tools/art/shield_template.py <out.png>"""
from PIL import Image, ImageDraw, ImageFilter
import sys
im=Image.open('art/bosses/dreadnought/views/p2-shield-front.jpg').convert('RGB'); K=4
OUT=[(415,323),(490,311),(560,297),(625,274),(680,254),(692,254),(732,293),(737,440),(744,600),(741,625),(735,645),(735,868),(711,919),(618,960),(608,960),(546,919),(481,718),(455,690),(444,648),(381,376)]
GLASS=[(420,393),(443,352),(500,343),(560,330),(620,312),(693,286),(715,309),(718,602),(716,650),(715,884),(698,901),(616,934),(576,907),(511,700),(480,658)]
BANDS=[[(425,436),(530,451),(552,472),(602,491),(602,512),(542,500),(520,483),(434,468)],
 [(720,368),(668,421),(660,447),(632,482),(652,498),(673,466),(682,444),(720,396)],
 [(621,545),(640,545),(657,700),(632,712)],
 [(476,658),(570,685),(583,698),(634,711),(660,700),(652,744),(578,724),(563,709),(500,697)],
 [(728,600),(682,659),(675,682),(653,697),(640,730),(652,744),(688,703),(695,683),(728,640)]]
def mask(polys,ring=False):
    m=Image.new('L',(im.width*K,im.height*K),0); d=ImageDraw.Draw(m)
    for p in polys: d.polygon([(x*K,y*K) for x,y in p],fill=255)
    if ring: d.ellipse([(624.7-33.5)*K,(512.7-39)*K,(624.7+33.5)*K,(512.7+39)*K],fill=255)
    return m
big=im.resize((im.width*K,im.height*K),1); blue=Image.new('RGB',big.size,(146,192,240)); green=Image.new('RGB',big.size,(0,186,56))
glass=Image.composite(big,blue,mask(BANDS,True)); r=Image.new('L',big.size,0); d=ImageDraw.Draw(r); d.ellipse([(624.7-28)*K,(512.7-33)*K,(624.7+28)*K,(512.7+33)*K],fill=255); d.ellipse([(624.7-19.5)*K,(512.7-23)*K,(624.7+19.5)*K,(512.7+23)*K],fill=0); hsv=big.convert('L').point(lambda v:255 if v<185 else 0)
from PIL import ImageChops
glass.paste(blue,(0,0),ImageChops.multiply(r,hsv)); inside=Image.composite(glass,big,mask([GLASS])); o=Image.composite(inside,green,mask([OUT]))
b=(381*K,254*K,744*K,960*K); s=o.crop(b); s=s.resize((int(s.width*1660/s.height),1660),1); c=Image.new('RGB',(1080,1920),(0,186,56)); c.paste(s,((1080-s.width)//2,130)); c.save(sys.argv[1])
