#!/usr/bin/env python3
"""Plays Bullet Belles without hands and takes pictures. For an AI or a test machine.
   pip install playwright && playwright install chromium
   python3 start.py --quiet &        (in one window)
   python3 play_example.py [address] (in another, pictures go to ./shots)
All places are in the game's own layout, 540 wide and 960 high."""
import os, sys, time
from playwright.sync_api import sync_playwright
W, H = 405, 720; K = W / 540
COIN, START, DEV, UNLEASH, PAUSE = (368, 776), (270, 805), (478, 24), (430, 905), (50, 28)
WEAPON = (425, 590)                 # floats beside the road at the start. No enemy comes before she has it
OTHER_HEROINE = (380, 470)          # on the "Choose your belle" screen
def row(count, i):                  # line i of a DEV list with `count` lines, from 0
    h = min(76, 725 / count); return (270, 205 + (725 - count * h) * .3 + (i + .5) * h)
with sync_playwright() as p:
    # CHROME=/path/to/chrome uses a browser that is already there
    b = p.chromium.launch(executable_path=os.environ.get('CHROME') or None, args=['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'])   # drop these with a real graphics card
    page = b.new_context(viewport={'width': W, 'height': H}, has_touch=True, is_mobile=True).new_page()
    os.makedirs('shots', exist_ok=True); n = 0
    def shot():
        global n; page.screenshot(path='shots/%03d.jpg' % n, type='jpeg', quality=85); n += 1
    def tap(at, wait=1.0): page.touchscreen.tap(at[0] * K, at[1] * K); time.sleep(wait)
    page.goto(sys.argv[1] if len(sys.argv) > 1 else 'http://127.0.0.1:8000/')
    page.wait_for_function("!document.getElementById('status')", timeout=120000); time.sleep(4)
    shot(); tap(COIN, 4); shot()          # coin in, choose a heroine (Vega is first)
    # tap(OTHER_HEROINE)                    # Nyx
    tap(START, 6); shot(); tap(WEAPON, 2.5); shot()
    # Jump somewhere: DEV, Bosses, Dreadnought, Whole fight. Leave this out to play from the start.
    # tap(DEV); tap(row(11, 4)); tap(row(3, 0)); tap(row(10, 0)); tap((270, 382)); tap((270, 382))
    for step in range(40):                  # run left and right, use the special when it is full
        tap(((120, 270, 420, 270)[step % 4], 720), .8)
        if step % 8 == 7: tap(UNLEASH, .3)
        shot()
    b.close(); print(n, 'pictures in ./shots')
