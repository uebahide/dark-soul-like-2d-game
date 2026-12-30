# 主人公の動きの音を作る（録音なし、計算だけ）。  python3 tools/art/hero_sounds.py → assets/audio/air_jump.wav
# 決まり：32000Hz・モノラル・16bit。
import os, wave
import numpy as np
SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio', '')


def save(name, x, peak):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    with wave.open(OUT + name + '.wav', 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype('<i2').tobytes())


def air_jump():
    """二段ジャンプ：空気をける「ボッ」と、広がる風の「シュッ」。"""
    rng = np.random.default_rng(7)
    n = int(SR * 0.30); t = np.arange(n) / SR
    # ける音：低い音が すばやく下がる
    f = 190.0 * np.exp(-t * 22.0) + 62.0
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 26.0)
    # 風：ざらざらした音を、高い所から低い所へ しぼっていく
    noise = rng.standard_normal(n)
    spec = np.fft.rfft(noise); fr = np.fft.rfftfreq(n, 1 / SR)
    spec *= np.exp(-((fr - 1500.0) / 1300.0) ** 2)
    wind = np.fft.irfft(spec, n)
    wind /= np.max(np.abs(wind))
    env = np.minimum(1.0, t / 0.012) * np.exp(-t * 13.0)
    # 中くらいの高さの「パッ」（携帯の小さなスピーカーでも聞こえるように）
    snap = np.sin(2 * np.pi * 640.0 * t) * np.exp(-t * 70.0) * 0.35
    return thump * 0.9 + wind * env * 0.75 + snap


if __name__ == '__main__':
    save('air_jump', air_jump(), 0.6)
    print('hero sounds ok')
