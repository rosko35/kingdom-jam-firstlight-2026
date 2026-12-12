# Kingdom Jam 2026

Takim oyunu. Godot 4.7.2, GDScript, WebGL.

- Etkinlik: 11-13 Aralik 2026, GDND Community x ACM Student Chapter
- Teslim: Pazar 18.30
- Dosyalar: `GDD.md`, `AI_USAGE.md`, `CREDITS.md`

## Calistirma
1. Godot 4.7.2'yi ac, bu klasoru proje olarak iceri aktar.
2. F5 ile calistir.

## Takim
| Kisi | Rol |
|---|---|
| Emre | Taslak: ana mekanikler ve yer tutucu gorsel tasarim (Claude ile) |
| Kaan | Cizim (Aseprite): uretilen gorunumleri yeniden cizer |
| Emir | Sahne akisi, ara sahneler, ses, HUD ve ekranlar |
| Ali | Mekanik testi, mekanik ve gorsel rotus |

## Alev Diyari (1. minigame)
Gorsel yon ASCII; kurallar `GORSEL_YON.md`, oyun plani `CLAUDE.md`.

Kontroller (4 DualSense; sovalye1, ruh1, sovalye2, ruh2 = cihaz 0,1,2,3):

| Tus | Sovalye | Ruh |
|---|---|---|
| Sol analog | Kosu | Ucus |
| Carpi | Sicrama | Sondurme / odunu kurtarma |
| Kare | Atilma | Ruh ruzgari |
| R2 | Odunu sarma (basili) | Tasinan alevi karsi seride birak |
| Options | Duraklat | Duraklat |

Kol yoksa test icin klavye (planda yok, `betikler/girdi.gd`):

| | Yon | Carpi | Kare | R2 |
|---|---|---|---|---|
| Sovalye 1 | W A S D | Space | Q | E |
| Ruh 1 | T F G H | R | Y | - |
| Sovalye 2 | I J K L | U | O | P |
| Ruh 2 | ok tuslari | Enter | Shift | - |

Denge degerleri `betikler/denge.tres` icinde; koda gomulu deger yok.

## Test
Oynanis dumani testi (kol gerekmez):

    /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://betikler/otomatik_test.gd

Ekran goruntusu alip cikmak:

    /Applications/Godot.app/Contents/MacOS/Godot --path . -- --ekran /tmp/ekran.png --sure 4 --v 60

`--v` sovalyeleri parkurun o metresine koyar (engel bakmak icin).
