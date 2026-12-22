"""blossoms: the yellow petals in the cherry cell become pale pink ones (run after nature.leaf_sheet)"""
import sys,numpy as np
from PIL import Image
p=sys.argv[1]; im=np.array(Image.open(p).convert('RGBA')).astype(float); c=im[0:256,256:512]
y=np.clip((np.minimum(c[...,0],c[...,1])-c[...,2])/150,0,1)[...,None]; l=c[...,:3].max(-1,keepdims=True)
c[...,:3]=c[...,:3]*(1-y)+l*np.array([1.0,.93,.97])*y; im[0:256,256:512]=c
Image.fromarray(im.clip(0,255).astype('uint8')).save(p)
