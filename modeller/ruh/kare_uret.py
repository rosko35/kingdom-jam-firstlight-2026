"""Kaan'in tek ruh karesinden (48x96) animasyon kareleri: suzulme 8, ucus 8, sondurme 4.
Claude ile yazildi. Calistirma (bu klasorde): python3 kare_uret.py  (numpy, Pillow gerekir)
Yalnizca piksel kaydirma (en yakin ornekleme) ve renk acma; yeni piksel cizilmez.
Oyun bu atlaslari dogrudan gostermez: karakter_katmani.gd her ASCII hucresini buradan ornekler."""
import math
import numpy as np
from PIL import Image

KAYNAK = "ruh_mavi_kaan_kaynak.png"
W, H = 48, 96
AX, AY = 24, 44           # ankraj (govde koku)
BEL = 46                  # kuyruk bu satirdan asagisi
SON = 84                  # kuyruk ucu
MAVI = np.array([74, 168, 255], float)
KIRMIZI = np.array([255, 90, 74], float)

src = np.asarray(Image.open(KAYNAK).convert("RGBA")).astype(float)


def ornekle(dx, dy):
    """cikis(y,x) = kaynak(y - dy, x - dx), tamsayiya yuvarlanmis (en yakin)."""
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    sy = np.rint(yy - dy).astype(int)
    sx = np.rint(xx - dx).astype(int)
    ok = (sy >= 0) & (sy < H) & (sx >= 0) & (sx < W)
    out = np.zeros_like(src)
    out[ok] = src[sy[ok], sx[ok]]
    return out


def alanlar(faz, kuyruk_gen, kuyruk_dalga, kuyruk_uzama, kol_dy, kol_acil, kol_dalga):
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    dx = np.zeros((H, W))
    dy = np.zeros((H, W))
    # kuyruk: belden asagi asagiya akan dalga, uca dogru genisler
    t = np.clip((yy - BEL) / (SON - BEL), 0.0, 1.0)
    dx += kuyruk_gen * t ** 1.4 * np.sin(faz - kuyruk_dalga * t * math.pi)
    dy += kuyruk_uzama * t
    # kollar: govdeden uzaklastikca etkisi artar (yalnizca ust govde bandinda)
    yan = np.abs(xx - AX)
    k = np.clip((yan - 7.0) / 14.0, 0.0, 1.0) * np.clip((58.0 - yy) / 10.0, 0.0, 1.0) * np.clip((yy - 12.0) / 6.0, 0.0, 1.0)
    isaret = np.sign(xx - AX)
    dy += k * (kol_dy + kol_dalga * np.sin(faz + isaret * 0.9))
    dx += k * isaret * kol_acil
    return dx, dy


def ac(img, oran, alfa_ek=0.0):
    out = img.copy()
    a = out[..., 3] > 0
    out[a, :3] = out[a, :3] + (255.0 - out[a, :3]) * oran
    out[a, 3] = np.minimum(255.0, out[a, 3] * (1.0 + alfa_ek))
    return out


def kareler():
    satirlar = []
    # 0: suzulme (8 kare, bir dongu)
    s = []
    for k in range(8):
        f = math.tau * k / 8
        s.append(ornekle(*alanlar(f, 2.2, 1.2, 0.0, 0.0, 0.0, 0.8)))
    satirlar.append(s)
    # 1: ucus (8 kare): kuyruk geride uzar ve daha cok savrulur, kollar geriye (asagi) iner
    s = []
    for k in range(8):
        f = math.tau * k / 8
        s.append(ornekle(*alanlar(f, 3.2, 1.6, 2.0, 1.5, -1.0, 0.6)))
    satirlar.append(s)
    # 2: sondurme (4 kare, 0,4 sn): kollar one/yukari itilir ve acilir, ruh parlar
    s = []
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    for kol_dy, sx, sy, parla in ((-1.0, 1.00, 1.00, 0.15), (-1.5, 1.08, 1.04, 0.45),
                                  (-1.0, 1.04, 1.02, 0.30), (0.0, 1.00, 1.00, 0.10)):
        dx, dy = alanlar(0.0, 1.2, 1.0, 0.0, kol_dy, 0.0, 0.0)
        dx = dx + (xx - AX) * (1.0 - 1.0 / sx)     # ankrajdan disari kabarma
        dy = dy + (yy - AY) * (1.0 - 1.0 / sy)
        s.append(ac(ornekle(dx, dy), parla, parla * 0.4))
    s += [np.zeros_like(src)] * 4
    satirlar.append(s)
    return satirlar


def atlas(satirlar):
    A = np.zeros((H * len(satirlar), W * 8, 4))
    for r, s in enumerate(satirlar):
        for c, img in enumerate(s):
            A[r * H:(r + 1) * H, c * W:(c + 1) * W] = img
    return A


def kirmizi(A):
    out = A.copy()
    a = out[..., 3] > 0
    out[a, :3] = np.clip(out[a, :3] + 0.5 * (KIRMIZI - MAVI), 0, 255)
    return out


def kaydet(A, ad):
    Image.fromarray(np.clip(np.rint(A), 0, 255).astype(np.uint8), "RGBA").save(ad)


if __name__ == "__main__":
    A = atlas(kareler())
    kaydet(A, "ruh_mavi.png")
    kaydet(kirmizi(A), "ruh_kirmizi.png")
    print(A.shape)
