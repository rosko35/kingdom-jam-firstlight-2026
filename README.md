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
| Ruh 1 | T F G H | R | Y | 5 |
| Sovalye 2 | I J K L | U | O | P |
| Ruh 2 | ok tuslari | Enter | Shift | Ctrl |

Denge degerleri `betikler/denge.tres` icinde; koda gomulu deger yok.

## Golge Mahzeni (2. minigame)
Karanlik zindanda yerel 2v2. Ruh takiminin tek isigidir; sovalye kendi odasindaki 3 gizli muhru isikta kilicla kirar. Kendi 3 muhrunu ilk kiran kazanir. Her odada isiga kosan, oldurulemeyen bir golem var. Plan: `CLAUDE.md` > "Oyun 2: Golge Mahzeni". Su an TASLAK: gorunumler yer tutucu, ses yok (yalnizca sinyaller).

Ayri sahnedir; ana sahne (Alev Diyari) degismedi. Acmak icin editorde `sahneler/golge_mahzeni.tscn` > F6, ya da:

    Godot --path . res://sahneler/golge_mahzeni.tscn

Ekran dikey ikiye bolunur: sol yari mavi oda, sag yari kirmizi oda; her yari yalnizca kendi odasini gosterir.

| Tus | Sovalye | Ruh |
|---|---|---|
| Sol analog | Kosu (8 yon) | Ucus (duvarlardan gecer, rakip odaya girebilir) |
| Carpi | Kilic: isikta gorunen kendi muhruna vurur (3 vurus) | Sahte kivilcim (yalnizca rakip odada) |
| Kare | Kalkan darbesi: ondeki golemi yavaslatir | - |
| R2 (basili) | - | Isigi buyutur (golemi ceker) |
| Options | Duraklat | Duraklat |

Klavye, Alev Diyari ile ayni duzen (`betikler/girdi.gd`). Sonuc ekraninda Carpi (ya da her an `[` ya da Turkce klavyede U-umlaut tusu) turu yeniden baslatir.

Denge degerleri `betikler/mahzen_denge.tres` (alanlar `betikler/mahzen_denge.gd`, "VARSAYIM" isaretli).

Test (kol gerekmez):

    Godot --headless --path . --script res://betikler/mahzen_testi.gd

Ekran goruntusu (hata ayiklama araci): `Godot --path . res://sahneler/golge_mahzeni.tscn -- --ekran /yol/ekran.png --sahne buyuk_isik --sure 0.7`. Sahneler: `baslangic`, `buyuk_isik`, `vurus`, `rakip`, `yakalanma`, `sonuc`, `en_kotu`. Ek bayraklar: `--aydinlik` (tum oda aydinlik, yalnizca hata ayiklama), `--fps-olc`, `--tohum N`, `--kirp /yol.png --kirp-hedef sovalye|golem`.

## Son Savas (5. minigame)
Turnuvanin son oyunu: karli bir dag zirvesindeki tapinak terasinda yerel 2v2. Once 40 sn IKSIR fazi (ruh ot toplar, sovalye runlu tas sunakta ritimle muhurler), sonra tek rauntluk kilic DUELLOSU (ruh iksir kullanir; ruzgar borusu, can tokmagi ve buz dikenlerini rakibe karsi tetikler). Terasin kenari ucurumdur: dusen sovalye 25 can kaybeder, ruhu onu ~1,2 sn'de geri getirir (olumcul dususte takim kaybeder). Duellonun 15. sn'sinden sonra 1 sn uyarili dag olaylari gelir: ruzgar, yildirim, kaya, buzlanma (giderek sik). Arena daralmaz, lav yok. Cani biten kaybeder. Plan: `CLAUDE.md` > "Oyun 5: Son Savas". Su an TASLAK: gorunumler yer tutucu, ses yok (yalnizca sinyaller).

Ayri sahnedir; ana sahne (Alev Diyari) degismedi. Acmak icin editorde `sahneler/son_savas.tscn` > F6, ya da:

    Godot --path . res://sahneler/son_savas.tscn

| Tus | Sovalye (iksir) | Ruh (iksir) | Sovalye (duello) | Ruh (duello) |
|---|---|---|---|---|
| Sol analog | - | Ucus | Kosu | Ucus |
| Carpi | Muhurle (halka sunaga degince) | Ot al / kendi sunagina birak | Kilic (kisa bas: hafif; basili tut: yuklu agir vurus, normal parry'yi kirar) | Yakindaki nesneyi tetikle |
| Kare | - | - | Parry (ilk 0,08 sn: mukemmel) | Secili iksiri kullan |
| R2 | - | - | Atilma (kisa sure dokunulmaz; kenardan atilirsan dusersin) | Iksir sec |
| Kare + Carpi | - | - | Bag hamlesi (bag gostergesi dolu ve ruh 3 m icindeyken) | - |
| Options | Duraklat | Duraklat | Duraklat | Duraklat |

Klavye, Alev Diyari ile ayni duzen (`betikler/girdi.gd`). Sonuc ekraninda Carpi (ya da her an `[` ya da Turkce klavyede U-umlaut tusu) turu yeniden baslatir. Onceki puanda onde olan takimin guclu kilici icin `SonSavas.onceki_puanlar` (export).

Denge degerleri `betikler/savas_denge.tres` (alanlar `betikler/savas_denge.gd`, "VARSAYIM" isaretli).

Test (kol gerekmez):

    Godot --headless --path . --script res://betikler/savas_testi.gd

Ekran goruntusu (hata ayiklama araci): `Godot --path . res://sahneler/son_savas.tscn -- --ekran /yol/ekran.png --sahne vurus --sure 0.3`. Sahneler: `iksir_fazi`, `iksir_hazir`, `duello_baslangic`, `vurus`, `mukemmel_parry`, `iksir_kullanimi`, `ruzgar_borusu`, `can_sarkaci`, `buz_dikeni`, `son_vurus`, `sonuc`, `en_kotu`; mekan ve dag olaylari: `genel`, `sunak`, `kenar`, `dusme`, `geri_getirme`, `ruzgar`, `yildirim_uyari`, `yildirim`, `kaya_uyari`, `kaya`, `buz`; hizli dovus: `dovus_durusu`, `hafif_gerilme`, `hafif_savurma`, `hafif_takip`, `agir_yukleme`, `agir_isabet`, `parry_kirilmasi`, `atilma`, `bag_hazir`, `bag_hamlesi`, `poz_montaj` (tum yeni pozlar tek resimde). Ek bayraklar: `--fps-olc`, `--tohum N`, `--guclu 0|1`, `--kirp /yol.png --kirp-takim 0|1`.

## Test
Oynanis dumani testi (kol gerekmez):

    /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://betikler/otomatik_test.gd

Ekran goruntusu alip cikmak:

    /Applications/Godot.app/Contents/MacOS/Godot --path . -- --ekran /tmp/ekran.png --sure 4 --v 60

`--v` sovalyeleri parkurun o metresine koyar (engel bakmak icin).
