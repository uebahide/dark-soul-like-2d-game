"""サブ武器の音を作る。【装備・錬成担当のファイル】
使い方：python3 tools/art/sub_sounds.py  →  assets/audio/sub_<id>_use.wav・_hit.wav（32000Hz・モノラル・16bit）
C の中の式を直すと音が変わる。左が使った音、右が当たった音。道具（swish・bell・boom など）は spell_sounds.py。
"""
import os, wave
from spell_sounds import *

def flutter(d, rate, lo, hi):      # バタバタ回る音
    return noise(d, lo, hi) * (.5 + .5 * np.sin(2 * np.pi * rate * t(d))) ** 3
def clicks(ts, f=2400): return mix(*[(a, bell(f * (1 + .1 * (i % 3)), .06, .012, (1, 1.7, 2.9))) for i, a in enumerate(ts)])

C = {
'bow': (mix((0, tone(210, 150, .35, .09, .001, (1, .6, .5, .3))), (0, cut(.05) * .7), (.01, swish(.22, 2, 14) * .9)),
        mix((0, thud(190, .22, .045, .9)), (0, cut(.09) * 1.3), (.02, tone(330, 300, .25, .06, .002, (1, .5)) * .5))),
'boomerang': (shape(flutter(.75, 17, 3, 26), .15, .5) * 3 + shape(sweep(420, 300, .75, (1,), .06), .2, .6) * .12,
        mix((0, bell(520, .16, .035, (1, 1.6, 2.7))), (0, cut(.1) * 1.4), (.03, thud(200, .15, .04, .4)))),
'whip': (mix((0, shape(noise(.26, 2, 16), .85, .1) * 2.4), (0, shape(sweep(260, 1500, .26), .9, .1) * .15)),
        rev(mix((0, nz(.05) * env(.05, .0003, .008) * 2.6), (.004, nz(.12) * env(.12, .0003, .02)), (0, tone(1900, 420, .12, .03)), (.02, cut(.1) * .8)), .7, .4, 1)),
'gun': (rev(mix((0, nz(.12) * env(.12, .0002, .022) * 2.6), (0, boom(.55, 62) * 1.3), (.01, lp(nz(.5), 6) * env(.5, .001, .1) * 4), (.36, clicks([0, .07], 1800) * .35)), 1.2, .35, 2),
        mix((0, thud(120, .3, .08, 1.4)), (0, bell(760, .3, .06, (1, 1.51, 2.6)) * .6), (0, cut(.12) * 1.5))),
'hookshot': (mix((0, thud(230, .12, .03, .7) * .8), (0, clicks(np.arange(0, .34, .026), 2100) * .8), (0, shape(sweep(340, 900, .36, (1, .4)), .5, .3) * .18), (0, swish(.3, 2, 14) * .7)),
        rev(mix((0, bell(1150, .5, .12, (1, 1.52, 2.41, 3.8))), (0, thud(170, .2, .05, .6)), (0, cut(.05))), .6, .3, 1)),
'bomb': (mix((0, swish(.24, 6, 34) * .9), (.02, noise(.8, 1, 3) * shape(np.ones(int(SR * .8)), .05, .5) * .8), (.04, crack(16, .7, 2600, 5200, .004, 4) * .25)),
        rev(mix((0, nz(.1) * env(.1, .0003, .03) * 2), (0, boom(1.5, 38) * 1.5), (0, lp(nz(1.4), 11) * env(1.4, .003, .32) * 6), (.12, crack(24, .9, 200, 900, .025, 6) * .5)), 1.2, .3)),
'knife': (mix((0, swish(.12, 1, 7) * 1.1), (0, bell(3200, .22, .05, (1, 1.48)) * .4)),
        mix((0, cut(.05) * 1.8), (0, tone(620, 260, .09, .025) * .8), (.01, bell(2500, .18, .04, (1, 1.5)) * .5))),
'torch': (mix((0, shape(noise(.5, 7, 60), .3, .6) * 3.4), (0, shape(noise(.5, 2, 9), .35, .6) * .8), (.08, crack(12, .35, 1200, 3200, .006, 8) * .5)),
        mix((0, lp(nz(.4), 5) * env(.4, .004, .09) * 3), (0, thud(130, .2, .05, .5)), (.03, crack(12, .3, 1400, 3800, .007, 9) * .7))),
'hammer': (mix((0, shape(noise(.42, 16, 110), .8, .15) * 4.5), (0, shape(sweep(70, 150, .42, (1, .4)), .8, .15) * .35)),
        rev(mix((0, boom(1.1, 40) * 1.5), (0, nz(.07) * env(.07, .0004, .02) * 1.8), (0, bell(240, .7, .16, (1, 2.1, 3.4)) * .5), (.06, crack(26, .6, 130, 700, .03, 5) * .9)), 1.0, .28)),
'mirror': (rev(mix((0, bell(1319, .9, .28, (1, 1.5, 2, 3))), (.05, bell(1976, .8, .25, (1, 2)) * .6), (0, shape(sweep(1200, 3600, .25), .7, .2) * .2)), 1.0, .5),
        rev(mix((0, bell(1760, .8, .22, (1, 1.34, 2.2, 3.1))), (0, cut(.05)), (.03, sweep(2600, 900, .2) * env(.2, .001, .06) * .5), (.06, bell(2637, .7, .2, (1, 2)) * .5)), .9, .45)),
}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/audio')
if __name__ == '__main__':
    for k, pair in C.items():
        for part, x, v in (('use', pair[0], .85 if k == 'gun' else .5), ('hit', pair[1], .85)):
            x = x[:int(SR * (1.6 if k == 'bomb' else 1.0))].copy(); n = min(len(x) // 3, int(SR * .25)); x[-n:] *= np.linspace(1, 0, n) ** 2
            x = norm(x, v)
            w = wave.open(os.path.join(OUT, f'sub_{k}_{part}.wav'), 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
