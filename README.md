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

## Vice City Tatili (3. minigame, puansiz mola)
Yaris yok, puan yok: dort oyuncu sahil kenarindaki ormanlik aciklikta gun batiminda eslerini mutlu eder. Her takimin iki gorevi var: once Kanzi'nin cicekcisinden esine cicek, sonra Indy'nin tezgahindan esine kolye. Ruh ucar ve altinlara dokunarak toplar (en cok 3), sovalyesine yaklasinca altin ona akar; sovalye tezgahin onunde Carpi ile satin alir ve hediyeyi esinin (kendi ruhunun) yaninda Carpi ile verir. Ekranin ustunde her takimin iki gorev karti var (cicek ve kolye). Kisa bir mola: cicek 3, kolye 3 altin. Iki takim da bitirince "GOREV TAMAM" ve puansiz sonuc. Plan: `CLAUDE.md` > "Oyun 3: Vice City Tatili". Su an TASLAK: gorunumler yer tutucu (maskotlar referanstan cizilmis yer tutucu), ses yok (yalnizca sinyaller).

Ayri sahnedir; ana sahne (Alev Diyari) degismedi. Acmak icin editorde `sahneler/vice_city_tatili.tscn` > F6, ya da:

    Godot --path . res://sahneler/vice_city_tatili.tscn

| Tus | Sovalye | Ruh |
|---|---|---|
| Sol analog | Yuru | Uc (altina dokun) |
| Carpi | Tezgah onunde satin al; hediye eldeyken esinin yaninda ver | - |
| Options | Duraklat | Duraklat |

Kollar: 0 = mavi sovalye, 1 = mavi ruh, 2 = kirmizi sovalye, 3 = kirmizi ruh. Kol yoksa test icin klavye (`betikler/girdi.gd`, Alev Diyari ile ayni):

| | Hareket | Carpi |
|---|---|---|
| Mavi sovalye | WASD | Space |
| Mavi ruh | TFGH | R |
| Kirmizi sovalye | IJKL | U |
| Kirmizi ruh | Ok tuslari | Enter |

Klavyede Esc duraklatir. Sonuc ekraninda Carpi (ya da her an `[` ya da Turkce klavyede U-umlaut tusu) turu yeniden baslatir.

Denge ve renk degerleri `betikler/tatil_denge.tres` (alanlar `betikler/tatil_denge.gd`, "VARSAYIM" isaretli; `renk_tonlama` 0 = ham dogal renk).

Test (kol gerekmez):

    Godot --headless --path . --script res://betikler/tatil_testi.gd

Ekran goruntusu (hata ayiklama araci; botlar oynar): `Godot --path . res://sahneler/vice_city_tatili.tscn -- --ekran /yol/ekran.png --sahne dukkan`. Sahneler: `giris`, `kart`, `oyun`, `dukkan`, `yetmedi`, `hediye`, `ikinci_kart`, `tamam`, `sonuc`, `maskot_montaj`. Ek bayraklar: `--renk X` (renk derecelendirme gucu), `--tohum N`, `--kirp /yol.png` (`--odak x,y`).

## Hayat Kosusu (4. minigame)
Cadi dort oyuncuyu oluler diyarina goturur ve roller tersine doner: ruh kadinlarin ayaklari vardir ve iki dag arasinda dipsiz ucurumun ustundeki yuzen kayalardan kosarlar; sovalyeler hayalet olur ve tuzak kurar. Ekran dikey ikiye bolunur: sol yari 1. kopru (mavi kadin kosar, kirmizi sovalye ruhu tuzak kurar), sag yari 2. kopru (kirmizi kadin, mavi sovalye ruhu); olcek sabit, kamera tam piksel (harfler titremez). Sovalye ruhu rakip koprude menzildeki (3,5 m) en yakin dugmeye Carpi ile basar, Kare ile ~6 m ruh hamlesi yapar; ekranin ortasindaki cizgiye ucarak esinin koprusune gecer ve orada Kare ile yardim eder (dusen esini yakalar ya da tuzagi 3 sn kilitler). Dort tuzak: dusen kaya, kutuk sarkaci, ruh alevi, ruzgar; hepsi kisa uyarilidir ve calistiktan sonra 4 sn bekler. Catal yollarda iki kolun dugmeleri ortak beklemelidir. Kadinin yerde atilmasi bosluga tasmaz (kenarda durur); genis bosluklar yalniz ziplayip havada atilarak gecilir. Olen kadin ~1 sn sonra son checkpoint'te dogar. Kendi kadini bitise (altin isikli hayata donus kapisi) ilk varan takim kazanir; puan sureye gore. Plan: `CLAUDE.md` > "Oyun 4: Hayat Kosusu". Su an TASLAK: gorunumler yer tutucu, ses yok (yalnizca sinyaller).

Ayri sahnedir; ana sahne (Alev Diyari) degismedi. Acmak icin editorde `sahneler/hayat_kosusu.tscn` > F6, ya da:

    Godot --path . res://sahneler/hayat_kosusu.tscn

| Tus | Kosucu (kadin) | Tuzakci (sovalye ruhu) |
|---|---|---|
| Sol analog | Kosu | Ucus |
| Carpi | Ziplama | Rakip koprude en yakin dugmeye bas (3,5 m) |
| Kare | Atilma (yerde kenarda durur) | Rakip koprude ruh hamlesi; esinin koprusunde yardim (yakala / kilitle) |
| Sol analog (ruh) | | Ekranin ortasindaki cizgiye ucunca obur kopruye gecer |
| Options | Duraklat | Duraklat |

Kollar: 0 = mavi sovalye, 1 = mavi kadin, 2 = kirmizi sovalye, 3 = kirmizi kadin. Kol yoksa test icin klavye (planda yok, `betikler/girdi.gd`):

| | Hareket | Carpi | Kare |
|---|---|---|---|
| Mavi sovalye | WASD | Space | Q |
| Mavi kadin | TFGH | R | Y |
| Kirmizi sovalye | IJKL | U | O |
| Kirmizi kadin | Ok tuslari | Enter | Shift |

Klavyede Esc duraklatir. Sonuc ekraninda Carpi (ya da her an `[` ya da Turkce klavyede U-umlaut tusu) turu yeniden baslatir.

Denge degerleri `betikler/kosu_denge.tres` (alanlar `betikler/kosu_denge.gd`, "VARSAYIM" isaretli).

Test (kol gerekmez):

    Godot --headless --path . --script res://betikler/kosu_testi.gd

Ekran goruntusu (hata ayiklama araci; gerekirse botlar oynar): `Godot --path . res://sahneler/hayat_kosusu.tscn -- --ekran /yol/ekran.png --sahne 6_kutuk`. Sahneler: `0_kok_neden` (goruntu bozulmasi olcumu), `1_baslangic`, `2_kosu`, `fark_0`, `fark_30`, `fark_100`, `kamera_hareket` (ardisik iki kare), `4_dusen_kaya_uyari`, `5_isabet`, `6_kutuk`, `7_ruh_alevi`, `8_ruzgar`, `9_catal_yol`, `10_olum`, `11_yeniden_dogma`, `12_yardim_kilit`, `13_yakalama`, `menzil`, `ruh_hamlesi`, `genis_bosluk`, `kil_payi`, `yari_gecis`, `izleyenler`, `15_bitis`, `16_sonuc`, `poz_montaj`, `dugme_montaj`, `fps`. Ek bayraklar: `--fps-olc --sure N`, `--kirp /yol.png` (sahnenin odak noktasi cevresi, %200).

## Olum Dansi (5. minigame)
Ortacag tavernasinin dans pistinde yerel 2v2 ritim oyunu, tek ekran. Karakterler yurumez. Yan nota seritleri yok (12 Aralik takim karari): her oyuncunun notalari kendi karakterinin tam ustunden, yari saydam olarak, karakterin basinin ustundeki takim renkli hedef halkasina duser; nota halkaya geldigi an ayni tusa basilir. Esler farkli notalar alir, iki takimin dizisi ayni. Yalniz dort tus: Carpi, Kare, Daire, Ucgen; notalar cizilmis sekil olarak gelir (ucgen yesil, daire kirmizi, carpi mavi, kare pembe; sutun yok, tusu sekil + renk soyler). Geri bildirim karakterin kendisinde (dogru basista takim renginde parlar, hatada grilesir ve titrer); carpan karakterin yaninda kucuk rozet. 60 sn, 3 asama (tempo 90 -> 126 BPM): 1. asama Carpi / Kare / Daire, 2. asama + Ucgen ve tutma notalari, 3. asama en hizli + seyrek iki tuslu kombolar (yalniz komsu tuslar: Carpi+Kare, Carpi+Daire, Ucgen+Kare, Ucgen+Daire). Hata yalniz o oyuncunun carpanini sifirlar, puan dusmez. Iki es birlikte carpandayken 3'er isabet daha = BAG BONUSU (ikisinin carpani 2 kat). Esli figur notalari, final notasi, seyirci tepkileri. Plan: `CLAUDE.md` > "Oyun 5: Olum Dansi". Su an TASLAK: gorunumler yer tutucu, ses ve muzik yok (yalnizca sinyaller ve gorsel metronom).

Ayri sahnedir; ana sahne (Alev Diyari) degismedi. Acmak icin editorde `sahneler/olum_dansi.tscn` > F6, ya da:

    Godot --path . res://sahneler/olum_dansi.tscn

| Tus | Sovalye ve Ruh |
|---|---|
| Carpi / Kare / Daire | Nota (1. asamadan) |
| Ucgen | Nota (2. asamadan) |
| Iki komsu tus birlikte | Kombo (3. asama) |
| Basili tut | Tutma notasi |
| Options | Duraklat |

Kol yoksa test icin klavye (planda yok, `betikler/girdi.gd`):

| | Carpi | Kare | Daire | Ucgen |
|---|---|---|---|---|
| Sovalye 1 | Space | Q | X | Z |
| Ruh 1 | R | Y | B | V |
| Sovalye 2 | U | O | , | M |
| Ruh 2 | Enter | Shift | Num 6 | Num 8 |

Sonuc ekraninda Carpi (ya da her an `[` ya da Turkce klavyede U-umlaut tusu) turu yeniden baslatir. Duraklatma yalnizca koldaki Options ile.

Denge degerleri `betikler/dans_denge.tres` (alanlar `betikler/dans_denge.gd`, "VARSAYIM" isaretli).

Test (kol gerekmez):

    Godot --headless --path . --script res://betikler/dans_testi.gd

Ekran goruntusu (hata ayiklama araci; dort oyuncuyu botlar oynar): `Godot --path . res://sahneler/olum_dansi.tscn -- --ekran /yol/ekran.png --sahne bag_bonusu`. Sahneler: `geri_sayim`, `ipucu`, `asama1`, `isabet_mukemmel`, `kacti_tekleme`, `carpan_x3`, `bag_bonusu`, `esli_gelen`, `esli_figur`, `tutma`, `asama3_kombo`, `final_gelen`, `final_pozu`, `sonuc`, `seyirci`, `en_kotu`, `poz_montaj` (tum pozlar tek resimde). Ek bayraklar: `--sure N`, `--fps-olc`, `--tohum N`, `--kirp /yol.png --kirp-oyuncu 0..3`, `--kirp-alan x,y,en,boy,/yol.png` (bir karakter ve nota hattinin yakin kirpimi).

## Son Savas (6. minigame)
Turnuvanin son oyunu: karli bir dag zirvesindeki tapinak terasinda yerel 2v2. Once 40 sn IKSIR fazi (ruh ot toplar, sovalye runlu tas sunakta ritimle muhurler), sonra tek rauntluk kilic DUELLOSU (ruh iksir kullanir; ruzgar borusu, can tokmagi ve buz dikenlerini rakibe karsi tetikler). Terasin kenari ucurumdur: dusen sovalye 25 can kaybeder, ruhu onu ~1,2 sn'de geri getirir (olumcul dususte takim kaybeder). Duellonun 15. sn'sinden sonra 1 sn uyarili dag olaylari gelir: ruzgar, yildirim, kaya, buzlanma (giderek sik). Arena daralmaz, lav yok. Cani biten kaybeder. Plan: `CLAUDE.md` > "Oyun 6: Son Savas". Su an TASLAK: gorunumler yer tutucu, ses yok (yalnizca sinyaller).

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

## Duello (klasik mod)
Hikayeden bagimsiz, cok hizli yerel 2v2 arena dovusu (tas arena, 4 kolon). Sovalye: Kare 3'lu kombo (stamina), Daire dash, Carpi ziplama (havada Kare = dalis), Ucgen tekme (geri itme; duvara carpan sersemler). Ruh: Kare alev topu, Carpi isinlanma, Daire heal kendine, Ucgen heal esine (hasar yerse kesilir; kalkan ve deflect 13 Aralik'ta kalkti). L2 = BOND ULTI (ortak bar dolunca: ruh buyuk alev topu biriktirip sovalyeye verir, sovalye 5 topluk gudumlu yaylim atar). Iki takimin toplari havada carpisirsa buyuk patlama. Herkesin cani var; 2 raunt, 1-1 olursa 3. raunt. Plan: `CLAUDE.md` > "Oyun: Duello". Karakterler ve arena ASCII, efektler CC0 piksel sprite (`CREDITS.md`). Su an TASLAK: gorunumler yer tutucu, ses yok (yalnizca sinyaller).

    Godot --path . res://sahneler/duello.tscn
    Godot --path . res://sahneler/duello.tscn -- --bot          (dort bot oynar)
    Godot --path . res://sahneler/duello.tscn -- --botlar 1,2,3 (yalniz mavi sovalye insan)

13 Aralik eklemeleri (sovalye): R1 blok / parry, L1 kilic dalgasi, dash sonrasi Kare = hedefe kilitlenen hucum, 2 vurustan sonra Ucgen = havaya kaldiran tekme / Carpi = dalis.

Klavye: mavi sovalye WASD + Space (ziplama) / Q (kombo) / Z (tekme) / X (dash) / 2 (blok) / 1 (kilic dalgasi); kirmizi sovalyede blok 9, dalga 8; mavi ruh TFGH + R (isinlanma) / Y (alev topu) / B (heal) / V (esine heal) / N (bond ulti); mavi sovalyede bond ulti C; kirmizi sovalye IJKL + U / O / M / virgul; kirmizi ruh ok tuslari + Enter / Shift / Numpad 6 / Numpad 8. Esc duraklatir.

Test ve olcum: `Godot --headless --path . --script res://betikler/duello_testi.gd`, `... --script res://betikler/duello_olcumu.gd -- --n 60`. Ekran goruntusu: `-- --ekran /yol/ekran.png --sahne patlama` (sahneler: baslangic, dovus, kombo, bitirici, tekme, duvar, dash, zipla, dalis, top, sektirme, kalkan, kalkan_sovalye, deflect, patlama, isinlanma, nakavt, raunt_arasi, ani_olum, sonuc).

## Test
Oynanis dumani testi (kol gerekmez):

    /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://betikler/otomatik_test.gd

Ekran goruntusu alip cikmak:

    /Applications/Godot.app/Contents/MacOS/Godot --path . -- --ekran /tmp/ekran.png --sure 4 --v 60

`--v` sovalyeleri parkurun o metresine koyar (engel bakmak icin).
