#!/usr/bin/env python3
"""Nyx's beam striking a robot: an electric crack, a short sizzle, a dull thump of metal. Three
variations and one for the boss, made here from scratch. python3 tools/audio/nyx_hits.py assets/audio"""
import sys, subprocess, numpy as np
R=44100; rng=np.random.default_rng(7)
def band(x,lo,hi):
    f=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); f*=1/(1+(lo/np.maximum(q,1))**6)*1/(1+(q/hi)**6); return np.fft.irfft(f,len(x))
def hit(length,zap,low,ring,sizzle,seed):
    r=np.random.default_rng(seed); n=int(R*length); t=np.arange(n)/R; o=np.zeros(n)
    # the crack: a buzzing tone that falls two octaves in 50 ms
    p=2*np.pi*np.cumsum(zap*np.exp(-t*26)+zap*.18)/R; o+=.62*np.sign(np.sin(p))*np.exp(-t*34)*.6+.4*np.sin(p*2.01)*np.exp(-t*40)
    o+=.85*band(r.normal(size=n),1400,7800)*np.exp(-t*60)*2.0
    # the sizzle: noise broken into sparks
    gate=(np.interp(t,np.arange(0,length+.02,.007),r.random(int((length+.02)/.007)+1)[:len(np.arange(0,length+.02,.007))])>.52).astype(float); gate=np.convolve(gate,np.ones(60)/60,'same')
    o+=sizzle*band(r.normal(size=n),2600,9500)*gate*np.exp(-t*15)
    # the thump and the metal
    o+=.95*np.sin(2*np.pi*np.cumsum(low*(1+1.3*np.exp(-t*48)))/R)*np.exp(-t*19)
    for k,a in ((1,.30),(1.51,.20),(2.27,.14)): o+=a*np.sin(2*np.pi*ring*k*t+k)*np.exp(-t*(24+8*k))
    o=np.tanh(o*1.5); o*=np.minimum(1,(length-t)/.03); return o/abs(o).max()*.89
for name,a in {'nyx_hit1':(.24,1900,105,640,1.1,1),'nyx_hit2':(.22,2250,118,720,1.0,2),'nyx_hit3':(.26,1650,96,580,1.2,3),'nyx_boss':(.34,1300,74,410,1.3,4)}.items():
    x=(hit(*a)*32767).astype('<i2').tobytes(); subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5','%s/%s.ogg'%(sys.argv[1],name)],input=x,check=True)
