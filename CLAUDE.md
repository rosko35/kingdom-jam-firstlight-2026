# Kingdom Jam 2026 - Proje Kurallari

Yeni sohbette once DEVAM_NOTLARI.md'yi oku (son durum, kalici kurallar, acik isler).

4 kisilik takim, 48 saatlik game jam. Teslim: Pazar 18.30. Kurallar icin README.md'ye bak.

## Teknik
- Motor: Godot 4.7.2 stable. Herkes ayni surumu kullanir.
- Dil: sadece GDScript (C# web export'ta calismaz). Hedef: WebGL export, itch.io.
- Proje kokunde `project.godot`. Klasorler (TAKIM KARARI, kesin): `sahneler/`, `betikler/`, `modeller/`, `sesler/`, `efektler/`, `arayuz/`.
- Dosya isimleri snake_case, sahneler kucuk tutulur (oyuncu, dusman, UI ayri sahne).
- Ayni .tscn dosyasini ayni anda iki kisi duzenlemez. Herkes kendi branch'inde calisir, `main` her zaman acilan bir oyun olmali.
- Her ozellikten sonra oyunu calistirip dene. Pazar 12.00'den sonra yeni ozellik eklenmez, sadece hata duzeltme ve polish.

## Is bolumu ve calisma duzeni (12 Aralik, guncel)
Oyun birden cok minigame'den olusur. Her minigame su sirayla ilerler:
1. **Emre + Claude: taslak.** Emre oyunun ana mekaniklerini ve henuz olmayan gorsel tasarimlari Claude ile uretir (kod, yer tutucu gorunumler, game feel taslaklari: kamera, sarsinti, duraksama, efekt taslagi). Ne yapilacagini Emre soyler; Claude Emre'nin tarifine gore uretir. Cikan sey rotuslanmamis ama oynanabilir bir taslaktir; Emre `main`'e gonderir.
2. **Ali: test ve rotus.** Taslagi alir; mekanik testlerini, mekanik rotuslarini (denge, his) ve gorsel rotuslari yapar.
3. **Kaan: cizim.** Claude'un urettigi ve takimda olmayan butun gorunumlerin ustunden gecer; Aseprite'ta yeniden cizer ve iyilestirir. Claude'un gorselleri yer tutucudur, son sanat Kaan'indir.
4. **Emirhan: akis, ses, arayuz.** Oyunun bastan sona hangi sahneleri barindiracagini belirler; ara sahneleri (cutscene; Gemini ile), sesleri ve HUD/ekranlari (ana menu, olum ekrani vb.) hazirlar.

Claude icin kurallar:
- Oyun fikri ve hangi minigame'in yapilacagi takima aittir. Siradaki oyun bu dosyada tanimli degilse UYDURMA, Emre'ye sor.
- Emre'nin tarif ettigi mekanigin ayrintisi belirsizse makul bir secim yap, "varsayim" diye isaretle ve Emre'ye bildir; oynanisi degistiren buyuk kararlarda once sor.
- Baskasinin asamasina ait isi (Ali'nin rotusu, Kaan'in cizimi, Emirhan'in sahne/ses/HUD isi) o kisi ya da Emre acikca istemeden yapma. Yer tutucu gerekiyorsa "yer tutucu" diye isaretle.
- Jam kurali: AI, oyunun sanat diline ve eglence konseptine baskin olmamali. Claude'un urettigi her gorsel ve mekanik `AI_USAGE.md`'ye dogru yazilir; son sanatin ve kararlarin takima ait oldugu boyle belgelenir.

## Turnuva sirasi (Emre, 12 Aralik)
1. Alev Diyari, 2. Golge Mahzeni, 3. Vice City Tatili (tanimli, taslak: "Oyun 3: Vice City Tatili"; puansiz mola / easter egg bolumu), 4. Hayat Kosusu (tanimli, taslak: "Oyun 4: Hayat Kosusu"), 5. Olum Dansi, 6. Son Savas (son oyun).
Tanimli olmayan oyunlari UYDURMA; Emre'ye sor. Puanin oyunlar arasi aktarimi da henuz tanimli degil.
Akis (Emirhan, 13 Aralik; `betikler/akis.gd`, autoload `Akis`): JAM VERSIYONU lobiden `Akis.jam_baslat()` ile baslar (lobi / menu Emre'nin; baglama onda): Hayat Kosusu -> Olum Dansi -> Duello -> "Gizli bolum acildi" karti -> Vice City Tatili (easter egg, puansiz mola) -> final ("Tesekkurler", oyun kazananlari, toplam puan = `puanlar` toplami, varsayim) -> lobi. Her oyunun onunde yukleme / ogretici ekrani ve cadi girisi gelir. TAM VERSIYON (`Akis.tek_oyun("alev_diyari")` / `"golge_mahzeni"`; lobide ayri secenek Emre'nin): Alev Diyari ve Golge Mahzeni tek tek secilir, bitince lobiye donulur. Son Savas jam akisinda ve tam versiyon listesinde YOK (takim karari bekliyor). Oyunlarin sonuc ekraninda Carpi = devam (Akis izler, oyun dondurulur); yukaridaki "turnuva sirasi" jam icin gecersizdir, yalniz bu akis gecerli. Lobi Emre'nin `kol_menusu`'dur; Akis'e baglamak icin yalniz `Akis.jam_baslat()` / `Akis.tek_oyun(anahtar)` / `Akis.lobiye_don()` cagrilir.
Klasik mod (Emre, 13 Aralik; takim karari): oyuna baslama lobisinde "oyna"ya girilince klasik modda hikayeden BAGIMSIZ dort oyun gorunur: Hayat Kosusu, Olum Dansi, Duello, Vice City Tatili. Duello eski "Son Savas"in duello fikrinin bastan yazilmis halidir (bkz. "Oyun: Duello"); `son_savas` dosyalari depoda durur, silinmedi. Lobi / mod ekrani Emirhan'in isi.

## Kol ayari, taraf secimi ve tus ikonlari (13 Aralik, Emre istegi)
- `betikler/kol_ayari.gd` (KolAyari, statik): yuva -> gercek kol eslemesi (`atama`; taraf secimi yapilmadiysa yuva N = cihaz N, eski davranis) ve kol tipi ("ps" / "xbox"; kol adindan ve uretici kimliginden, bilinmiyorsa "ps", elle degistirilebilir). `Girdi.cihaz` artik `KolAyari.cihaz(yuva)` dondurur; oyunlarin kodu degismedi. Yuvalar butun oyunlarda: 0 mavi sovalye, 1 mavi ruh / kadin, 2 kirmizi sovalye, 3 kirmizi ruh / kadin.
- Ikonlar `arayuz/kol_ikon/<ps|xbox>/` (Zacksly, CREDITS.md); Xbox'ta AYNI KONUMDAKI dugme: carpi = A, daire = B, kare = X, ucgen = Y, L1 = LB, R1 = RB, L2 = LT, R2 = RT, Options = Menu. Tus atamasi DEGISTIRILEMEZ (Emre karari), yalniz gosterilir.
- YER TUTUCU menu `sahneler/kol_menusu.tscn` (`betikler/kol_menusu.gd`; ana sahne DEGIL, takim kendi menusuyle degistirecek): ana (OYNA / KONTROLLER), taraf secimi (sol / sag takim, yukari / asagi rol, alt dugme hazir, ust dugme PS <-> Xbox; yuvadaki butun kollar hazir olunca 1 sn sonra `KolAyari.ata`), oyun secimi (7 oyun), kontroller (PS ve Xbox sekmeleri, oyun oyun tus tablosu).
- Oyun ici: her oyuncunun tus simgesi / yazisi kendi kol tipine gore. Dans: Xbox hattinda A / X / B / Y harfli notalar (Xbox renkleri). Duello: HUD beceri karolari (ikon + bekleme), ulti L2 / LT. Hayat Kosusu ve Alev Diyari: ikonlu ipuclari, tuzak dugmesi, rozetler. Vice City, Son Savas, Golge Mahzeni: yalniz yazi. Deneme: `-- --kol-tipi ps,xbox,xbox,ps`.
- BECERI KAROLARI (13 Aralik, Emre istegi; MMORPG cubugu tarzi): `betikler/skill_karo.gd` (SkillKaro.ciz) + `arayuz/skill_ikon/` (7 ikon: kilic_dalgasi, blok, heal, dash, isinlanma, alev_topu, tekme; Emre verdi). Beklemede ikon grilesir, renkli hali ASAGIDAN YUKARI dolar, ustunde kalan saniye; altinda oyuncunun kol tipine gore tus. Duello: alt koselerde takim basina sovalye (dash, tekme, blok, kilic dalgasi) + ruh (alev topu, isinlanma, heal x2) cubugu; kombo ve ziplama karosu yok. Hayat Kosusu: yari alt koselerinde atilma (dash), ruh hamlesi (isinlanma), yardim (blok); HAMLE / YARDIM rozetleri kapali. Alev Diyari ve Son Savas: atilma (dash), Son Savas parry (blok); Golge Mahzeni: kalkan (blok), kivilcim (alev_topu). Uymayan beceriye ikon konmadi.
- YAZILI TUS IPUCLARI KAPALI (Emre, 13 Aralik): yedi oyunda ilk 5 sn karakter ustu / alt satir ipuclari cizilmez (dosya basina bayrak: `ipuclari_goster` / `IPUCU_GOSTER` / `YAZILI_IPUCU`; true = eski hal). Planlardaki "ilk 5 sn tus ipuclari" maddeleri bu kararla gecersiz. Dans'ta "KOL N" etiketi + dort dugme, Duello'da "K1 SOVALYE" etiketleri kaldi.
- ANA MENU, AYARLAR, DURAKLATMA (13 Aralik, Emre karari): acilis sahnesi `sahneler/kol_menusu.tscn` (takimin `arayuz/menu/` sheet'leriyle; Oyuna Basla -> taraf secimi -> Emirhan'in akisi `Akis.jam_baslat()` (7 oyunluk liste menuden ACILMAZ; Alev Diyari, Golge Mahzeni, Son Savas yalniz ana menudeki Ayarlar > Goruntu > "Deneysel" satirindan, `Akis.tek_oyun` ile), Ayarlar, Cikis; "KONTROLLER" ogesi ayarlarin icine tasindi). `sahneler/ayarlar_paneli.tscn` (`ac()`, `kapandi`): Ses (genel / muzik / efekt), Goruntu (tam ekran / pencere), Kontroller (PlayStation / Xbox tus tablosu, titresim); degerler `betikler/ayarlar.gd` (Ayarlar, statik; diske yazilmaz). Yedi oyunda `DuraklatmaMenusu` dugumu (`betikler/duraklatma_menusu.gd`): Devam / Ayarlar / Taraf Sec (ayni oyuna doner, tur bastan) / Ana Menu; Options eskisi gibi duraklatir. `KolMenusu.acilis_ekrani` / `donus_sahnesi` gecisleri tasir.
- SEFFAF HUD (13 Aralik, Emre karari): yedi oyunda HUD panellerinin koyu zemini ve cercevesi YOK; barlar (bos kismi yari saydam) ve konturlu yazi kalir. Yeni HUD ogesi eklenirken koyu panel zemini konmaz.
- TEK YAZI TIPI ve SKOR TABLOSU (13 Aralik, Emre karari): arayuz yazilari (HUD, menu, ayarlar, duraklatma, yukleme, sonuc) Grenze Gotisch (`Stil.gotik_yazi()`), metinler Turkce harfli ve Bas Harf Buyuk (gotik buyuk harfle okunmaz); ASCII dunya tek aralikli kalir. Sonuc ekranlari ortak `betikler/sonuc_tablosu.gd` (SonucTablosu.ciz; menu butonu gorunumu) ile cizilir. ISTISNA: Vice City Tatili (easter egg) kendi yazi tipinde ve kendi gorev kartlariyla (zemin %88) kalir; seffaf HUD ve tek yazi tipi kararlari ona UYGULANMAZ. Uc deneysel oyunun oyun ici HUD yazilari henuz tek aralikli.
- DOGRULANMADI: gercek kolla otomatik tanima, menunun tus mantigi, tarayici (WebGL). Ali'nin yukleme ekrani (ogretici) hala PS simgeli ve menuye bagli degil.

## Commit
- Kisa ve aciklayici commit mesajlari. Commit mesajlarina `Co-Authored-By` satiri ekleme (takim karari).

## AI kullanim kaydi
- Her AI destekli degisiklikten sonra `AI_USAGE.md` dosyasina tek satir ekle: ne, hangi dosya, kim yaptirdi.
- Bu dosya dogru tutulur. AI kullanimini asla eksik veya yanlis yazma, jam kurallari beyan disi kullanimi diskalifiye sayar.
- Harici asset (gorsel, ses, font, kutuphane) `CREDITS.md` dosyasina kaynak ve lisansiyla yazilir.

---

# Oyun: Alev Diyari - Yapim Plani

Kaynak: takimin "Alev Diyari - Yapim Plani" belgesi (The Bond, 1. minigame, yerel 2v2, kol destekli).

## Plana baglilik (Claude icin kural)
- Bu bolum oyunun tek kaynagidir. Mekanik, deger, engel, kontrol, sahne yapisi ve kapsam buradan alinir.
- Burada yazmayan bir mekanik, engel, yetenek, ekran, mod ya da ozellik KENDILIGINDEN ekleme. Emre (taslak) ya da Ali (rotus) acikca isterse eklenir ve bu dosyaya islenir.
- Burada yazan bir degeri ya da davranisi kendiliginden degistirme. Denge ve his degisikligi Ali test edip karar verince (ya da Emre taslakta isteyince) yapilir.
- Plan bir seyi acik birakiyorsa ya da iki yer celisiyorsa tahmin etme, takima sor. Bilinen celiskiler en altta "Acik noktalar" basliginda.
- "Sure kalirsa" basligindaki isler, sart isler bitmeden ve takim acikca istemeden yapilmaz.
- Takim plani degistirirse once bu dosya guncellenir, sonra kod.

## 0. Gorsel yon: ASCII (takim karari)
Kaynak: `GORSEL_YON.md` (Desktop'taki belge). Kurallari oradan alinir, burada ozeti:
- Sahne hucre hucre boyanmis bir tablodur: her hucre bir malzemeye aittir, malzeme kendi harf takimini ve kendi renk rampasini getirir, isik o rampada bir konum secer.
- Her hucre once dolgu (ayni tonun %30-66'si), ustune harf cizer. Harflerin arasi siyah kalmaz.
- Zemin hucresi 6x10 px, yazi 10 px. 1920x1080 tuvalde 320 sutun x 108 satir.
- Izgara dunyaya cividir: kamera kayinca harfler yer degistirmez.
- 2:1 dimetrik izometrik izdusum: `X = (u+v)*0,7071`, `Y = (u-v)*0,3536 - z*0,8660`. Parkur sol alttan sag uste uzanir.
- Yasaklar (GORSEL_YON 10. bolum): tek rampayi tum ekrana uygulamak, harflerin arasini siyah birakmak, buyuk hucre, ekrana bagli izgara, kareden kareye degisen gurultu, bulaniklik/bloom.

Bunun koda yansimasi (Claude karari, takim degistirebilir):
- Dunya 3B dugumlerle degil, 2B izometrik izdusumle kurulur. Konumlar metre cinsinden `(u, v, z)`; `u` yanal, `v` parkur boyunca, `z` yukseklik. Carpismalar kutu testiyle elde yapilir, Godot 3B fizigi kullanilmaz.
- Zemin, lav ve engeller tek bir `canvas_item` golgelendiricisinde hucre hucre hesaplanir (`efektler/zemin.gdshader`). Engeller golgelendiriciye kucuk bir veri dokusuyla gecilir.
- Karakterler ayri bir katmanda, kendi ince hucresiyle (3,6x6 px) cizilir: basit bir iskeletin uzuvlari harf izgarasina serpilir.
- Bunun sonucu olarak 5.1'deki `Node3D` sahne agaci ve 5.3'teki carpisma katmanlari bu bolumde kullanilmaz; 6. bolumdeki modeller yerine ayni oge listesi ASCII malzemesi/figuru olarak karsilanir.

## 0.1 Bu bolumde sovalye (takim karari)
- Sovalye kilic ve kalkan TASIMAZ. Tek tasidigi sey kutsal odundur ve odun SIRTINDA baglidir.
- Bu, 7.1'deki "sol el odunu gogse yakin tutar" satirinin yerine gecer.

## 0.2 Kamera ve karakter belirginligi (Emre'nin taslagi, 12 Aralik; takim degistirebilir)
- Kamera tek ekran kalir ama yakinlasti: olcek sovalyeler yan yanayken 80 px/birim, en acik durumda 34 (onceki 48 ve 29). Kadraja iki sovalye, iki ruh, ondeki 12 m yol ve 8 m'den yakinsa lav girer; fark acildikca yumusakca uzaklasir (12 m farkta ~58, 24 m farkta ~44).
- Karakterler zeminden ayrilsin diye: opak ic dolgu, cevrede 1 hucrelik koyu kontur, ayak altinda takim renginde halka (`denge.gd` > `karakter_belirginlik` = 2). 1 = takim renginde keskin neon kenar, 0 = eski hal.
- Bolunmus ekran denendi, vazgecildi; kodu `bolunmus_ekran` anahtariyla kapali duruyor.
- Atilmada toz izi, sicramada kalkis pufu, sovalyeye kosu pozu eklendi. Dort koldan duraklatma, tutusma/lav titresimi, 0,1 sn kisa duraksama ve ses icin olay sinyalleri (`alev_diyari.gd`) de bu taslaktan gelir.

## 1. Ozet
Cadi her sovalyeye kutsal bir odun verir. Iki takim yan yana iki seritte, alevlerle dolu bir parkurda ayni anda kosar. Sovalye odunu yakmadan bitise tasir; esinin ruhu onundeki alevleri kisa sureligine sondurur. Arkadan lav gelir, yavas kalan takim yanar.

- Tek tur: 45-55 saniye (12 Aralik Ali karari: 240 m / 5 m/sn ~48 sn; eski hedef 75-90 sn bu parkurla tutmuyordu). Oyuncu: 4 (takim basina 1 sovalye + 1 ruh).
- Takim renkleri: mavi / kirmizi.

Planin varsayimlari (takim farkli karar verirse ilgili bolum degisir):
- Gorsel: ASCII. TAKIM KARARI (kesin): oyun izometrik ve ASCII ile cizilir (`GORSEL_YON.md`). Bunu tekrar sorma.
- Ekran: tek ekran. Iki serit yan yana; tek kamera iki sovalyeyi birden kadrajda tutar.
- Odun: isi gostergesi var; aninda yanmaz, tutusur ve ruhun kurtarmasi icin kisa sure tanir.
- Gorev dagilimi: 2 programci, 1 modelci/animator, 1 efekt-ses-arayuz sorumlusu.

## 2. Mekanikler

### 2.1 Sovalye
- Hareket: sol analog cubukla 8 yonlu kosu. Kendi seridinin disina cikamaz.
- Sicrama: zemindeki bosluklari ve alcak alevleri asar. Sabit yukseklik, havada yon kontrolu var.
- Atilma: kisa, hizli ileri hamle. Alevin icinden gecirir ama odunu isitir; bekleme suresi var.
- ~~Odunu sarma~~ 12 Aralik Ali karari: R2 oyundan kaldirildi, sarma yok.

### 2.2 Kutsal odun (isi gostergesi)
- Isi 0-100. Alev alaninin icindeyken artar, disindayken yavasca duser.
- 100 olunca odun tutusur. 3 saniyelik geri sayim baslar; kol titrer, odun alev alir.
- Kurtarma: ruh bu 3 saniye icinde odunun ustune gelip sondururse isi 50'ye iner, oyun devam eder. Oyundaki "bag" ani budur.
- Kurtarilamazsa: odun yanar; sovalye oldugu yerde 2,5 saniye diz coker, cadi yeni odun verir. Geri isinlanma yok; ceza kaybedilen zamandir, lav durmaz.

### 2.3 Ruh
- Hareket: serbest ucar, engellerden ve bosluklardan etkilenmez. Sovalyeden en fazla 12 m uzaklasabilir; bag gerilir ve geri ceker.
- Sondurme: yakinindaki alevi 3 saniye sondurur. Her kullanim enerji harcar; enerji kendiliginden dolar.
- Odunu kurtarma: ayni tus, tutusmus odunun yanindayken odunu sondurur. Enerji harcamaz, 6 saniye bekleme suresi var.
- Ruh ruzgari: enerji tam doluyken kullanilir; sovalyeye 2 saniye %30 hiz verir, enerjinin tamamini harcar.
- ~~Alev tasima~~ 12 Aralik Ali karari: R2 oyundan kaldirildi, ruh alev tasimaz ve rakip seride birakmaz.
  Rekabet yalnizca yaristir.
- Buhar sicramasi (13 Aralik, Emre karari; sayilar varsayim): ruh bir alevi sondurdugunde o engelin yerinde
  0,5 sn buhar kalir. Ruhun KENDI sovalyesi bu surede buharin icinden gecerse (bir buhardan bir kez) 0,6 sn
  +%60 kosu hizi alir. Rakip seridin sovalyesi etkilenmez.
- Tam zamaninda sondurme (13 Aralik, Emre karari; sayilar varsayim): ruh bir alevi, kendi sovalyesi o alevin
  alanina girmeden en cok 0,4 sn once (sovalye su an alanin disinda ve mevcut hiz/yonuyle 0,4 sn icinde
  girecekse; duz cizgi tahmini, ates topunun hareketi dahil) sondururse harcanan enerjinin yarisi geri verilir.
- Kil payi (13 Aralik, Emre karari; sayilar varsayim): (a) sovalye yanan bir alev duvarinin kenarindan degmeden
  <= 0,45 m siyrilarak (yanindan ileri) gecerse, (b) gayzer puskurmeden <= 0,3 sn once gayzer alanindan cikarsa,
  (c) ates topunun ustunden sicrayarak gecerse (havadayken topun isi yaricapinda ve isi yuksekliginin ustunde
  bir an, ustune inmeden) 0,8 sn +%25 hiz. Ayni engelden 2 sn icinde ikinci odul yok.
- Hiz bonuslari (ruh ruzgari, buhar, kil payi) UST USTE BINMEZ; en yuksek carpan gecerlidir. Diz cokme bonusu bitirir.
- Sinyaller (`alev_diyari.gd`): `buhar_sicramasi(takim)`, `tam_zamaninda(takim)`, `kil_payi(takim, tur)`
  (tur: "duvar" / "gayzer" / "top"). Yer tutucu gorseller `betikler/alev_katmani.gd` (ortak
  `karakter_katmani.gd`'yi genisletir, ortak dosya degismedi).

### 2.4 Engeller (yalnizca bu alti engel var)
| Engel | Davranis | Nasil asilir |
|---|---|---|
| Alev duvari | Seridin bir kismini kapatan sabit alev. | Ruh sondurur ya da yandan dolasilir. |
| Alev gayzeri | Yerdeki delikten 1 sn uyari, 1,5 sn puskurme, 2 sn bosluk dongusu. | Zamanlamayla gecilir; ruh sondururse bir dongu atlar. |
| Yuvarlanan ates topu | Seridi enine, ileri geri kat eder. | Sicrama ya da ruhun sondurmesi. |
| Yanan kopru | Ustune basilinca 1,5 sn sonra coker; alti lav. | Durmadan gecilir. Ruh sonduremez. |
| Kor yagmuru | Yerde kirmizi halka belirir, 1 sn sonra kor duser. | Halkadan cikilir; ruh havadaki koru sondurebilir. |
| Kizgin zemin | Ustunde duruldugu surece odunu yavasca isitir. | Hizli gecilir ya da odun sarilir. |

### 2.5 Lav
- Baslangictan 8 saniye sonra parkurun basindan ilerlemeye baslar, iki seritte ayni hizadadir.
- Hizi parkur boyunca artar; hatasiz kosan sovalye her zaman onunde kalabilir.
- Sovalyeye degdigi an o takim yanar ve turu kaybeder.
- Ondeki lavi ceker: lav, ondeki sovalyenin 24 m'den fazla gerisinde kalamaz; gerekirse hizlanip arayi kapatir. Boylece iki sovalye hep ayni ekrana sigar.
- Lav yaklastikca o takimin seridi kizarir, gurleme sesi yukselir, kol titrer.

### 2.6 Sunaklar
Parkur 3 bolum; her bolumun sonunda her seritte bir sunak. Sovalye gecince sunak yanar, odunun isisi sifirlanir, ruhun enerjisi dolar. Sunak donus noktasi (checkpoint) DEGILDIR.

### 2.7 Kazanma ve cadinin puani
| Durum | Sonuc | Puan |
|---|---|---|
| Odunla bitise ilk varan takim | Turu kazanir | 5 |
| Bitise ikinci varan takim | Kaybeder ama tamamlamistir | 2 |
| Lavda yanan takim | Kaybeder | 0 |
| Iki takim da yanarsa | Daha uzaga giden kazanir | Kazanan 1, diger 0 |
| Ayni karede bitis | Beraberlik | Ikisine de 5 |
| Ayni yerde yanma | Beraberlik | Ikisine de 1 |

12 Aralik takim karari: bitirmek acik ara en degerli sonuc olsun diye puanlar 3/1/0/2'den 5/2/0/1'e cekildi.

### 2.8 Kontroller (PS5 DualSense)
| Tus | Sovalye | Ruh |
|---|---|---|
| Sol analog | Kosu | Ucus |
| Carpi | Sicrama | Sondurme / odunu kurtarma |
| Kare | Atilma | Ruh ruzgari |
| Options | Duraklat | Duraklat |

Kontrol notu (12 Aralik Ali karari): R2 kaldirildi; oyun Sol analog, Carpi, Kare ve Options ile oynanir.

### 2.8.1 Tetik efektleri (12 Aralik Ali karari)
Her onemli olay ekranda, kolda ve seste ANINDA ve ayri ayri okunur. En az su anlarin her biri kendine ait,
digerleriyle karismayan bir geri bildirim alir: odun tutustu, odun yandi (sersemleme), ruh odunu kurtardi,
ruh alev sondurdu, enerji yetmedi, sunak yandi, bitise varis, lavda yanma, kopru coktu, gayzer puskurdu.
13 Aralik (Emre karari) eklenen anlar, yer tutucu: buhar sicramasi (buhar halkasi + sovalye arkasinda beyaz
buhar izi, sovalye kolunda kisa desen), tam zamaninda (ruhun ustunde "TAM ZAMANINDA!" + kucuk halka, ruh
kolunda cift vurus), kil payi (sovalyenin ustunde "KIL PAYI!" + sari kivilcim ve bonus suresince sari iz,
sovalye kolunda kisa desen).
Kurtarma ve sondurme ani ozellikle belirgin olur (plan 8: buhar patlamasi sondurmenin en onemli gorsel karsiligi).
Araclar: ASCII parcacik, kisa duraksama, ekran sarsintisi, figur ustunde kisa yazi/simge, kol titresimi, ses sinyali.

### 2.9 Baslangic denge degerleri
Ilk deneme degerleri; ilk oynanabilir surumden sonra takim oynayarak ayarlar. Hepsi tek bir kaynak dosyasinda (or. `denge.tres`) tutulur, koda gomulmez.

| Deger | Baslangic |
|---|---|
| Parkur uzunlugu | 240 m (3 bolum x 80 m) |
| Serit genisligi | 8 m |
| Sovalye kosu hizi | 5 m/sn |
| Atilma | 12 m/sn, 0,25 sn surer, 2,0 sn bekleme, oduna +20 isi (12 Aralik: 1,2 sn'de atilma spami en hizli stratejiydi) |
| Sicrama | 1,2 m yukseklik, yaklasik 3 m mesafe |
| Odun isinmasi | Alev icinde +85/sn, kizgin zeminde +26/sn, disarida -9/sn (12 Aralik denemesinden sonra; onceki 60/15/-15 cok kolaydi) |
| Tutusma suresi | 3 sn |
| Yeni odun bekleme suresi | 2,5 sn |
| Ruh ucus hizi | 9 m/sn |
| Ruh bag siniri | 12 m |
| Sondurme | 2,5 m menzil, alev 3 sn sonuk kalir, 30 enerji (12 Aralik denemesi) |
| Odunu kurtarma | Isi 50'ye iner, enerji harcamaz, 6 sn bekleme (12 Aralik: 4 sn'de ruh odunu olumsuz kiliyordu) |
| Ruh ruzgari | 2 sn, +%30 hiz, enerjinin tamami |
| Ruh enerjisi | 100 ust sinir, +7/sn dolum (12 Aralik: +12 ile ruh her engeli sonduruyordu) |
| Lav | 8 sn gecikme, 3 m/sn ile baslar, bitiste 6,0 m/sn (12 Aralik: 5,1'de lav yalnizca 24 m kuraliyla ilerliyordu, tehdit degildi) |
| Lavin ondekine en fazla uzakligi | 24 m (12 Aralik: 32 m'de geri kalan takim hic cezalanmiyordu) |
| Kamera olcegi (px/birim; ASCII surumde ortografik size yerine) | Sovalyeler yan yanayken 80, en acik durumda 34 (0.2) |
| Buhar sicramasi (13 Aralik, varsayim) | buhar 0,5 sn kalir; kendi sovalyesine 0,6 sn +%60 hiz (`buhar_suresi`, `buhar_hiz_suresi`, `buhar_hizi`) |
| Tam zamaninda (13 Aralik, varsayim) | pencere 0,4 sn; sondurme enerjisinin %50'si geri (`tam_zamaninda_penceresi`, `tam_zamaninda_iade`) |
| Kil payi (13 Aralik, varsayim) | duvar <= 0,45 m, gayzer <= 0,3 sn, ates topu ustunden; 0,8 sn +%25 hiz; ayni engelden 2 sn tekrar yok (`kil_payi_*`) |
| Hiz bonuslari | ust uste binmez, en yuksek carpan (ruzgar x1,3, buhar x1,6, kil payi x1,25) |

### 2.10 Parkur dizilim kurallari (12 Aralik denemesinden sonra, takim degistirebilir)
Ilk denemede oyun "dumduz kosup geciliyor" diye fazla kolay bulundu. Olculen sorun: odunu
guvenilir sekilde isitan tek engel alev duvari ve kizgin zemindi, ikisi de seyrekti.
- Alev duvari derinligi 3 m (5 m/sn kosuda 0,6 sn icinde kalma).
- "Ite" duvarlar seridin ortasini da kapatir (or. yan -1, genislik 6 -> u -4..+2), yoksa oyuncu
  iki yan duvarin arasindan dumduz geciyor. Slalom: bir sola, bir saga.
- Yanan kopru derinligi en cok 5 m: cokme suresi 1,5 sn, tam hizda 5 m 1,0 sn surer. Daha uzunu
  kacinilmaz olum olur.
- Serit ortasindan dumduz kosanin isisiz kalacagi aralik 3 sn'yi gecmemeli.
- Sunaga sicak varilmali (sunak isiyi sifirlar); bolum araliklari bos birakilmaz.

## 3. Ekip gorev dagilimi (12 Aralik, guncel)
| Kim | Rol | Isler |
|---|---|---|
| Emre | Taslak: mekanik ve gorsel tasarim (Claude ile) | Her minigame'in ana mekanikleri, olmayan gorsellerin yer tutucu tasarimi, game feel taslaklari; taslagi `main`'e gonderir. |
| Ali | Test ve rotus | Mekanik testleri, mekanik rotuslari (denge, his), gorsel rotuslar. |
| Kaan | Cizim (Aseprite) | Uretilen ve takimda olmayan butun gorunumleri yeniden cizer ve iyilestirir. |
| Emirhan (Emir) | Akis, ara sahneler, ses, arayuz | Oyunun sahne listesi (bastan sona), cutscene'ler (Gemini ile), ses ve muzik, HUD ve ekranlar (ana menu, olum ekrani vb.). |

Kendini tanitma kurali (Claude icin):
- Biri oturumda kendini tanittiginda (or. "ben Kaan") yukaridaki tablodan rolunu bul ve o role gore yardim et.
- Kisi kendini tanitmadiysa is atamadan once kim oldugunu sor. Tabloda olmayan biri gelirse rol uydurma, sor.
- Baskasinin rolune ait isi, o kisi ya da Emre acikca istemeden yapma.
- Asagidaki "Adim adim yapim" bolumundeki (A)(B)(C)(D) harfleri Alev Diyari'nin ilk planindan kalmadir; guncel is bolumu bu tablodur.

Ortak kural: ayni sahne dosyasini ayni anda iki kisi duzenlemez; kim neye dokunuyorsa takima haber verir.

## 4. Adim adim yapim
Sureler toplam yaklasik 20 saatlik calismaya gore; jam suresi farkliysa oranlar korunur. Her asamanin sonunda oyun calisir durumda olmali.

**Asama 0 - Kurulum (1 saat, herkes)**
- Git deposu, Godot 4.7.2 projesi, .gitignore. (B)
- Klasorler: `sahneler/`, `betikler/`, `modeller/`, `sesler/`, `efektler/`, `arayuz/`. (B) (bkz. Acik noktalar)
- Proje Ayarlari: pencere 1920x1080, esnetme modu `viewport` (ASCII hucresi tuval pikseline sabitlensin diye; `canvas_items` kipinde `FRAGCOORD` pencere pikseline doner), doku suzmesi `Nearest`. (B)
- 4 kol baglanir, Godot'nun hepsini ayri cihaz gordugu dogrulanir. (A)
- Olcek: 1 birim = 1 metre, sovalye 1,8 m. (C)
- Ses veri yollari: Muzik, Efekt, Ortam. (D)

**Asama 1 - Gri kutu prototip (4 saat)**
- Kapsul sovalye: kosu, sicrama, atilma. Girdiyi cihaz numarasina gore okuyan `OyuncuGirdisi` betigi. (A)
- Kure ruh: ucus, sovalyeye 12 m bag siniri. (A)
- Yan yana iki duz serit ve iki sovalyeyi kadrajlayan tek ortografik kamera (mesafeye gore uzaklasir). (B)
- Kirmizi kutudan alev duvari: icine girince sinyal verir, `sondur(sure)` fonksiyonu var. (B)
- Sovalye, ruh ve odun icin kaba taslak modeller. (C)
- Yer tutucu sesler: adim, sondurme, tutusma. Gostergelerin kagit taslagi. (D)
- Hedef: iki takim yan yana kosabiliyor, ruh kutuyu kapatip acabiliyor.

**Asama 2 - Cekirdek dongu (5 saat)**
- Odun isi sistemi: isinma, soguma, tutusma, 3 sn sayac, yaninca 2,5 sn bekleme ve yeni odun. (A)
- Ruhun sondurmesi, enerji, odunu kurtarma, ruh ruzgari. (A)
- Lav: ilerleyen alan, hiz egrisi, ondekine 24 m siniri, degince takimi eleme. (B)
- Sunaklar, bitis cizgisi, tur akisi: geri sayim -> oyun -> sonuc -> puan. (B)
- Sovalye ve ruhun son modelleri, iskelet ve ilk uc animasyon: bekleme, kosu, sicrama. (C)
- Gostergeler: odun isisi, ruh enerjisi, lav mesafesi, ilerleme cubugu. (D)
- Hedef: bastan sona oynanabilen, kazanani belli, cirkin ama eksiksiz bir tur. Bu noktada dort kisi birlikte oynayip denge degerlerini ayarlar.

**Asama 3 - Engeller ve parkur (4 saat)**
- Gayzer, ates topu, yanan kopru. (B)
- Kor yagmuru, kizgin zemin; titresim olaylari. (A)
- Engel modelleri ve zemin karolari; kalan sovalye animasyonlari. (C)
- Parkur dizilir: 1. bolum ogretir (tek tek engeller), 2. bolum birlestirir, 3. bolum sikistirir. Iki serit birebir ayni. (D)
- Hedef: tam uzunlukta parkur, tum engeller calisiyor.

**Asama 4 - Gorsellik ve ses (4 saat)**
- AnimationTree baglantilari: hareket durumuna gore gecisler. (A + C)
- Kamera sarsintisi, vurus aninda kisa duraksama, kamera yakinlasma sinirlarinin ayari. (B)
- Ruh animasyonlari, yari saydam ruh golgelendiricisi, dekor modelleri. (C)
- Alev, duman, buhar, kivilcim parcaciklari; lav golgelendiricisi; tum ses efektleri ve muzik. (D)

**Asama 5 - Test ve teslim (2 saat, herkes)**
- Ekip disindan dort kisiye aciklama yapmadan oynatilir; takildiklari yerler not edilir.
- Denge son kez ayarlanir: iki takim da genelde bitise varabilmeli, lav son bolumde tehdit olmali.
- Teslim oncesi kontrol listesi (bolum 11) bastan sona gecilir.
- Disa aktarilir, temiz bir bilgisayarda dort kolla denenir.

## 5. Godot teknik kurulum

### 5.1 Ana sahne agaci
```
AlevDiyari (Node)                  <- tur akisi betigi
├─ Dunya (Node3D)
│  ├─ Serit1 (Node3D)              <- zemin, engeller, sunaklar
│  ├─ Serit2 (Node3D)              <- Serit1 sahnesinin kopyasi, X ekseninde kaydirilmis
│  ├─ Lav (Area3D)
│  ├─ Sovalye1, Ruh1, Sovalye2, Ruh2
│  ├─ WorldEnvironment, DirectionalLight3D
│  ├─ Kamera (Camera3D)            <- iki sovalyeyi kadrajlayan betik
├─ Arayuz (CanvasLayer)
└─ Sesler (Node)                   <- muzik ve ortam sesleri
```

### 5.2 Dikkat edilecek noktalar
- Dort kol: Giris Haritasi eylemleri oyunculari ayirmaz. Her oyuncuya bir cihaz numarasi verilir, girdi dogrudan o cihazdan okunur:
```gdscript
# oyuncu_girdisi.gd
@export var cihaz := 0
func yon() -> Vector2:
    var v := Vector2(Input.get_joy_axis(cihaz, JOY_AXIS_LEFT_X),
                     Input.get_joy_axis(cihaz, JOY_AXIS_LEFT_Y))
    return v if v.length() > 0.2 else Vector2.ZERO
func sicrama() -> bool:
    return Input.is_joy_button_pressed(cihaz, JOY_BUTTON_A)   # DualSense: Carpi
func titret(zayif: float, guclu: float, sure: float) -> void:
    Input.start_joy_vibration(cihaz, zayif, guclu, sure)
```
- Tek ekran kamerasi: hayattaki iki sovalyenin orta noktasini yumusakca takip eder, aralarindaki mesafeye gore `size` degerini 14 ile 24 arasinda degistirir. Bir takim elenince kalan sovalyeye odaklanir.
- Izometrik kamera: Camera3D, projeksiyon Orthogonal, donus X = -35, Y = 45 derece. Parkur ekranda sol alttan sag uste uzanir; kadrajin alt kenarinda lav, ustunde sovalyelerin onundeki en az iki engel gorunur.
- Alevler: her engel bir Area3D; ortak bir temel betikten turer ve `sondur(sure)` fonksiyonu vardir. Ruh, menzilindeki `sondurulebilir` grubundaki en yakin dugumu cagirir.
- Seritlerin esitligi: parkur tek sahne (`serit.tscn`) olarak kurulur, ana sahnede iki kez kullanilir.
- Sesler: dunyadaki sesler normal AudioStreamPlayer ile calinir (konumlu degil). Sol seridin sesleri hafif sola, sagdakinin hafif saga kaydirilir.

### 5.3 Carpisma katmanlari
| Katman | Ad | Kim kullanir |
|---|---|---|
| 1 | Zemin | Zemin karolari, kopruler, duvarlar |
| 2 | Sovalye | Sovalyelerin govdesi |
| 3 | Ruh | Ruhlarin algilama alani |
| 4 | Tehlike | Alevler, ates topu, kor, kizgin zemin |
| 5 | Lav | Lav alani ve kopru altindaki lav |
| 6 | Tetikleyici | Sunaklar, bitis cizgisi, kopru basma alani |

## 6. Modeller
Oncelik: Sart = onsuz oyun anlasilmaz; Iyi olur = Asama 4'te; Kalirsa = sure artarsa. Uslup: dusuk poligonlu, duz renkli.

| Model | Ayrinti | Oncelik |
|---|---|---|
| Sovalye | Tek model, iskeletli, 3-5 bin ucgen. Pelerin ve migfer tuyu takim renginde. Bir elinde odun icin kemik yuvasi. | Sart |
| Ruh | Belden asagisi duman gibi incelen yari saydam kadin silueti, basit iskelet (govde, kollar, bas, 3 kuyruk kemigi). Takim renginde parlar. | Sart |
| Kutsal odun | Runlu kisa kutuk. Uc hal, tek modelde malzeme degisimiyle: saglam, tuten (runler turuncu), yanan. | Sart |
| Zemin karolari | 4x4 m bazalt karo: duz, catlak, kenar, kose. Kizgin zemin icin kor damarli ayri karo. | Sart |
| Lav yuzeyi | Duz duzlem; hareketi golgelendirici verir. On kenar icin kabaran dalga modeli. | Sart |
| Alev duvari tabani | Uzun yarik ya da komur hendegi. Alevin kendisi parcaciktir. | Sart |
| Gayzer deligi | Kenarlari kararmis yuvarlak delik; uyari sirasinda ici parlar. | Sart |
| Ates topu | Catlaklarindan isik sizan kaya kuresi. | Sart |
| Yanan kopru | 4-5 ayri tahta kalas (cokerken dagilsin) ve iki zincir. | Sart |
| Sunak | Tas kaide ve mesale kabi; iki hal: sonuk, yaniyor. | Sart |
| Bitis kapisi | Tas kemer ve cadinin muhru; varista acilan iki kanat. | Sart |
| Kor parcasi | Kucuk, koseli parlak tas. | Iyi olur |
| Serit ayirici | Iki serit arasinda alcak obsidyen duvar ya da lav kanali. | Iyi olur |
| Dekor | Sivri kayalar, komurlesmis agac, iskelet kalintisi, kirik sutun. | Iyi olur |
| Cadi | Baslangicta ve bitiste duran sabit pozlu figur ya da heykel. | Kalirsa |

## 7. Animasyonlar

### 7.1 Sovalye
Tum animasyonlarda sol el odunu gogse yakin tutar; odun sol el kemigine baglidir.

| Animasyon | Dongu | Aciklama | Oncelik |
|---|---|---|---|
| Bekleme | Evet | Nefes alir, odunu kollar, arada arkaya bakar. | Sart |
| Kosu | Evet | Odunu koruyarak one egik kosu; 8 yonde govde donusuyle. | Sart |
| Sicrama: kalkis | Hayir | 0,15 sn comelip itme. | Sart |
| Sicrama: havada | Evet | Bacaklar toplu, pelerin dalgalanir. | Sart |
| Sicrama: inis | Hayir | 0,2 sn dizleri kirarak yere basma. | Sart |
| Atilma | Hayir | Omuz onde, pelerinle yuzunu kapatarak ileri firlama. | Sart |
| Odun tutustu | Evet | Odunu kol boyu uzakta tutup telasla kosma. | Sart |
| Lavda olum | Hayir | Geriye sendeleyip lavda kaybolma; odunu havaya kaldirir. | Sart |
| Odun yandi | Hayir | Kule bakip dizlerinin ustune cokme; diz cokme (2,5 sn) boyunca SERSEMLEME: basinin ustunde donen yildiz/kivilcim halkasi ve sallanan bas, sersemledigi uzaktan okunur (12 Aralik Ali karari). | Sart |
| Yeni odunu alma | Hayir | Onunde beliren odunu yakalayip ayaga kalkma (1,5 sn). | Iyi olur |
| Zafer | Evet | Odunu basinin ustune kaldirma. | Iyi olur |
| Yenilgi | Evet | Yere cokup basini egme. | Iyi olur |
| Geri sayim durusu | Evet | Kosuya hazir, one egik bekleme. | Kalirsa |

### 7.2 Ruh
| Animasyon | Dongu | Aciklama | Oncelik |
|---|---|---|---|
| Suzulme | Evet | Yerinde hafifce yukselip alcalir, kuyruk dalgalanir. | Sart |
| Ucus | Evet | Gidis yonune egilir, kollar geride, kuyruk uzar. | Sart |
| Sondurme | Hayir | Iki elini one uzatip ufler; 0,4 sn. | Sart |
| Odunu kurtarma | Hayir | Sovalyenin eline egilip odunu avuclarina alir. | Iyi olur |
| Ruh ruzgari | Hayir | Kollarini acip sovalyeyi arkadan iter. | Iyi olur |
| Enerji bitti | Evet | Soluklasir, omuzlari duser, titrer. | Iyi olur |
| Bag gerildi | Hayir | Sovalyeye dogru geri cekilirken elini uzatir. | Kalirsa |
| Sevinc / uzuntu | Evet | Tur sonu: sovalyenin cevresinde doner / yuzunu kapatir. | Kalirsa |

### 7.3 Cevre ve kamera
| Oge | Animasyon | Nasil yapilir |
|---|---|---|
| Alev duvari | Yanma, sonme (0,3 sn kuculme), yeniden alevlenme (0,5 sn). | Parcacik yayimini ac/kapat + isik enerjisini Tween ile degistir. |
| Gayzer | Uyari parlamasi, puskurme, sonme. | AnimationPlayer: malzeme parlamasi ve parcacik tetikleme. |
| Ates topu | Yuvarlanma. | Kodla dondurme ve ileri geri hareket. |
| Yanan kopru | Titreme (1,5 sn), kalaslarin dusmesi. | Kalaslari RigidBody3D'ye cevirip birakma. |
| Kor yagmuru | Halkanin daralmasi, korun dusmesi, carpma. | Tween + parcacik. |
| Sunak | Yanma ani: alevin yukselmesi. | AnimationPlayer. |
| Bitis kapisi | Kanatlarin acilmasi. | AnimationPlayer. |
| Lav | Yuzey akisi, on dalganin kabarmasi. | Golgelendirici (kayan gurultu dokusu). |
| Odun | Runlerin isiya gore parlamasi. | Isi degerini malzemenin emisyon gucune baglama. |
| Kamera | Sarsinti (tutusma, gayzer, kopru cokusu); acildikca uzaklasma, yaklastikca yakinlasma. | Kamera betiginde gurultu tabanli sarsinti. |

## 8. Gorsel efektler
| Efekt | Nerede | Not |
|---|---|---|
| Alev | Tum ates engelleri | GPUParticles3D, yukari dogru, saridan kirmiziya renk gecisi, eklemeli karisim. |
| Duman | Alevlerin ustu, yanan odun | Seyrek, koyu gri, yavas. |
| Kivilcim | Alevler, ates topu, lav | Kucuk, hizli, kisa omurlu. |
| Buhar patlamasi | Sondurme ani | Beyaz, tek seferlik, hizli dagilir. Sondurmenin en onemli gorsel karsiligi. |
| Ruh izi | Ruhun arkasi | Takim renginde soluk parcacik seridi. |
| Bag cizgisi | Sovalye ile ruh arasi | Ince, parlak cizgi; gerildikce titrer ve rengi acilir. |
| Odun tuttu / tutustu | Odun | Isi 60'i gecince ince duman, 100'de alev. |
| Ruzgar cizgileri | Ruh ruzgari sirasinda sovalye | Arkaya dogru beyaz cizgiler. |
| Toz | Kosu, inis, atilma | Ayak altinda kucuk bulut. |
| Lav kabarcigi ve isi pusu | Lav | Yuzeyde patlayan kabarciklar; sure kalirsa ekran bukulmesi. |
| Kor uyari halkasi | Kor yagmuru | Yerde daralan kirmizi halka. |
| Serit kizarmasi | Lav yaklasinca | Tehlikedeki takimin seridinde zemini kaplayan kirmizi parlama. |
| Takim halkasi | Dort karakterin ayak alti | Takim renginde ince halka. |

## 9. Ses
Bicim: kisa efektler `.wav`, muzik ve ortam donguleri `.ogg`. Sik calan seslerin (adim, kivilcim) 3-4 cesidi olur, her calista perde +-%10 oynatilir.

### 9.1 Sovalye
| Ses | Ne zaman | Not |
|---|---|---|
| Adim (tas zemin) | Kosarken her adimda | 4 cesit; zirh singirtisi ustune bindirilmis. |
| Adim (tahta kopru) | Koprude | 3 cesit, boguk ve catirtili. |
| Sicrama | Kalkis | Kisa efor sesi + kumas hisirtisi. |
| Inis | Yere basinca | Agir zirh tok sesi. |
| Atilma | Atilma ani | Hizli "vuss" + pelerin. |
| Aci sesi | Aleve degince | Kisa inleme; 2 cesit. |
| Lavda olum | Lav yakalayinca | Ciglik + cizirti, sonu boguk. |

### 9.2 Kutsal odun
| Ses | Ne zaman | Not |
|---|---|---|
| Tutme | Isi 60'i gecince, dongu | Hafif cizirti; isi arttikca sesi yukselir. |
| Tutusma | Isi 100 olunca | Sert alevlenme; oyunun en belirgin uyari sesi. |
| Yanma sayaci | Tutusma suresince, dongu | Hizlanan citirti ya da kalp atisi. |
| Kurtarildi | Ruh odunu sondurunce | "Tisss" + yumusak can. |
| Yandi | Sayac bitince | Kuru catirti + kule donusme. |
| Yeni odun | Cadi yenisini verince | Kisa, tekinsiz fisilti. |

### 9.3 Ruh
| Ses | Ne zaman | Not |
|---|---|---|
| Suzulme | Surekli, dongu | Cok hafif ugultu; hiza gore perdesi yukselir. |
| Sondurme | Yetenek kullanilinca | Ufleme + buhar tislamasi. |
| Enerji yetersiz | Enerji yokken tusa basinca | Kisik, bos bir "puf". |
| Enerji doldu | Enerji 100 olunca | Tek, ince can. |
| Ruh ruzgari | Yetenek kullanilinca | Yukselen ruzgar + koro benzeri tek nota. |
| Bag gerildi | Menzil sinirinda | Gerilen tel sesi. |

### 9.4 Engeller ve lav
| Ses | Ne zaman | Not |
|---|---|---|
| Alev duvari | Yanarken, dongu | Gur ates ugultusu. |
| Alev sondu | Ruh sondurunce | Tislama; sondurme sesiyle ust uste biner. |
| Alev yeniden yandi | 3 sn sonra | Kisa alevlenme; oyuncuya uyari. |
| Gayzer uyarisi | Puskurmeden 1 sn once | Yukselen tislama. |
| Gayzer puskurmesi | Puskurme ani | Patlamali gurleme. |
| Ates topu | Yuvarlanirken, dongu | Tas yuvarlanmasi + ates. |
| Kopru catirtisi | Basilinca | Gerilen tahta ve zincir. |
| Kopru cokusu | 1,5 sn sonra | Kirilma + lava dusen parcalarin cizirtisi. |
| Kor dususu | Havadayken | Alcalan islik. |
| Kor carpmasi | Yere degince | Tok patlama + kivilcim. |
| Kizgin zemin | Ustundeyken, dongu | Hafif cizirti. |
| Lav gurlemesi | Surekli, dongu | Derin ugultu; lav yaklastikca yukselir. |
| Lav kabarcigi | Rastgele | "Glup" sesleri, 3 cesit. |
| Lav alarmi | Lav 6 m'den yakinken | Hizlanan davul ya da nabiz. |

### 9.5 Oyun akisi ve arayuz
| Ses | Ne zaman | Not |
|---|---|---|
| Cadinin acilis sozu | Tur basinda | Kisa kahkaha ya da tek cumle; seslendirme yoksa yalnizca kahkaha. |
| Geri sayim | 3, 2, 1 | Uc davul vurusu. |
| Basla | Tur baslangici | Gong ya da boru. |
| Sunak yandi | Sovalye sunaktan gecince | Alevlenme + onay cani. |
| Bitise varis | Ilk takim kapidan gecince | Tas kapi acilmasi + zafer ezgisi. |
| Tur kaybedildi | Kaybeden takim icin | Dusen, kisa ezgi. |
| Puan verme | Cadi puan dagitirken | Her puan icin bozuk para / run sesi. |
| Menu: gezinme, onay, geri | Menulerde | Uc kisa, kuru ses. |
| Oyuncu katildi | Kol baglanip tusa basinca | Takima gore iki farkli nota. |
| Duraklat | Options | Tum seslerin kisildigi kisa "vup". |

### 9.6 Muzik ve ortam
- Ana muzik: davul agirlikli, gergin, 60-90 sn'lik dongu.
- Son bolum katmani: ondeki sovalye 3. bolume girince eklenen daha hizli vurmali katman. Ayni tempoda iki ayri dosya, ikincisinin sesi acilir.
- Zafer ve yenilgi ezgileri: 3-5 saniyelik iki kisa parca.
- Ortam: uzak gurleme, ruzgar ve arada uzak patlamalar iceren dongu.

### 9.7 Kol titresimi
| Olay | Kim | Titresim |
|---|---|---|
| Odun isiniyor (60 ustu) | Sovalye | Hafif, surekli; isiyla artar. |
| Odun tutustu | Sovalye ve ruh | Guclu, kesik kesik, 3 sn. |
| Sondurme basarili | Ruh | Kisa, tek vurus. |
| Lav yakin | Sovalye | Dusuk, ugultulu; mesafe azaldikca artar. |
| Gayzer / kopru cokusu yakinda | Sovalye | Orta, 0,3 sn. |
| Inis, atilma | Sovalye | Cok kisa, hafif. |

## 10. Arayuz
- Odun isi gostergesi: sovalyenin basinin ustunde, dunyaya bagli kucuk cubuk; maviden kirmiziya doner, tutusunca yanip soner.
- Ruh enerjisi: ruhun cevresinde halka; dolunca parlar.
- Ilerleme cubugu: ekranin ust ortasinda; iki sovalyenin ve lavin konumu tek cizgide.
- Takim etiketleri: sol ve sag ust kosede takim rengi ve oyuncu simgeleri; seritlerin zemin kenarlari da takim renginde.
- Geri sayim ve sonuc ekrani: buyuk rakamlar; sonucta kazanan, sureler ve cadinin verdigi puan.
- Ilk 5 saniye tus ipuclari: her karakterin ustunde tus simgeleri. Ayri bir ogretici bolum YOK.

## 11. Teslim oncesi kontrol listesi
- Dort kol da dogru karaktere bagli; oyun sirasinda bir kol kopunca oyun durakliyor.
- Iki serit birebir ayni; hicbir takimin yolu daha kisa ya da kolay degil.
- Odun tutusunca ruhun kurtarmasi icin sure gercekten yetiyor.
- Kamera en uzak durumdayken bile dort karakter ve odun isi gostergeleri okunuyor.
- Ondeki sovalye ne kadar acarsa acsin iki sovalye de ekranda kaliyor; bir takim elenince kamera digerine geciyor.
- Iki takim ayni karede bitirirse ya da ayni karede yanarsa sonuc belli.
- Ruh, sovalyeden uzaklasip ekran disinda kaybolamiyor.
- Sondurulen alev yeniden yanarken sovalye icindeyse haksiz olum olmuyor (yanmadan once 0,5 sn uyari).
- Atilma ile duvarlarin ya da serit ayiricinin icinden gecilemiyor.
- Her sesin duzeyi dengeli; odun tutusmasi ve lav alarmi muzigin ustunden duyuluyor.
- Tur bitince puanlar bir sonraki minigame'e aktariliyor.
- Oyun, disa aktarilmis haliyle baska bir bilgisayarda aciliyor.

## 12. Sure kalirsa (takim acikca istemeden yapilmaz)
- ~~Karsi seride mudahale~~ 12 Aralik'ta yapildi, ayni gun Ali'nin karariyla R2 ile birlikte kaldirildi.
- Ikinci parkur duzeni: ayni engellerle farkli dizilim.
- Cadinin mudahalesi: geride kalan takimin onundeki bir alevi sondurur ya da ondekinin onune kor yagdirir.

## 13. Ucretsiz kaynaklar
Hazir varlik kullanilacaksa once paketin lisansi ve jam kurallarinin izin verip vermedigi kontrol edilir; kullanilan her sey `CREDITS.md`'ye yazilir.
- KayKit, Quaternius, Kenney: dusuk poligonlu karakter, zindan ve dekor paketleri.
- Mixamo: insansi iskelete hazir kosu, sicrama, dusme animasyonlari.
- Freesound, Kenney ses paketleri: ates, adim, arayuz sesleri.
- jsfxr: tarayicida hizli arayuz ve uyari sesi uretimi.
- Audacity: kesme, dongu yapma, ses duzeyi esitleme.

## Acik noktalar (takim karar verecek, Claude tahmin etmez)
1. Hedef platform: Teknik bolumu WebGL/itch.io diyor; plan 4 DualSense, kol titresimi ve "baska bir bilgisayarda acilma" uzerine kurulu. Tarayicida 4 kol ve titresim destegi dogrulanmadi.
2. Sure: plan 20 saatlik calismaya gore; jam 48 saat. Plan "oranlari koruyun" diyor, asama saatleri takvime oturtulmadi.
3. "1. minigame" ve "puanlar bir sonraki minigame'e aktariliyor": diger minigame'ler ve puanin nereye aktarilacagi planda tanimli degil.
4. ~~Bosluga dusme cezasi~~ 12 Aralik Ali karari: bosluga / coken koprunun altina dusmek lava degmek sayilir, takim yanar. Havadaki (sicrayan) sovalye koprunun cokme sayacini baslatmaz.
5. Korun sovalyeye carpmasinin sonucu planda yazmiyor. Simdilik oduna tek seferlik isi bindiriyor (`denge.tres` > `kor_carpma_isisi`, varsayilan 30).
6. Serit ayiricinin genisligi planda yok; simdilik 4 m.
7. Web disa aktarimda yazi tipi: ASCII atlasi simdilik sistem yazi tipinden (`SF Mono`/`Menlo`) uretiliyor. Tarayicida bu yoktur; tek aralikli bir yazi tipi depoya eklenip `CREDITS.md`'ye yazilmali.

---

# Oyun 2: Golge Mahzeni - Yapim Plani

Kaynak: Emre'nin tarifi (12 Aralik). Su anki hali oynanabilir TASLAK: gorunumler yer tutucu (Kaan yeniden cizer), ses yok (sinyaller var, Emirhan baglar). Alev Diyari plani (yukarisi) bu bolumden etkilenmez. "Takim karari" yazanlar kesin; "varsayim" yazanlar takim oynayip degistirebilir. Burada yazmayan mekanik eklenmez (Alev Diyari'daki "plana baglilik" kurallari burada da gecerli).

Dosyalar: sahne `sahneler/golge_mahzeni.tscn` (ana sahne degil; `Godot --path . res://sahneler/golge_mahzeni.tscn`), betikler `betikler/golge_mahzeni.gd` (tur akisi), `mahzen.gd` (odalar, carpisma, yol bulma, muhur yerlesimi), `mahzen_sovalye.gd`, `mahzen_ruh.gd`, `golem.gd`, `muhur.gd`, `mahzen_titresim.gd`, `mahzen_katmani.gd` (karakter cizimi), `mahzen_arayuz.gd` (yer tutucu HUD), `mahzen_malzeme.gd`, golgelendirici `efektler/mahzen.gdshader`, denge `betikler/mahzen_denge.tres`, test `betikler/mahzen_testi.gd`.

## G1. Ozet
- Zifiri karanlik bir mahzende yerel 2v2 (4 kol: cihaz 0 = sovalye 1, 1 = ruh 1, 2 = sovalye 2, 3 = ruh 2; mavi / kirmizi).
- Ruh takimin tek isik kaynagidir. Sovalye, kendi odasina gizlenmis 3 muhru isikta bulup kilicla kirar.
- Kendi 3 muhrunu ilk kiran takim kazanir. Takim karari.
- Her odada bir golem var: oldurulemez, sagir, isiga duyarli. Takim karari: her odanin AYRI golemi var.

## G2. Ekran ve odalar
- Ekran dikey ikiye bolunur: sol yari (960x1080) mavi oda, sag yari kirmizi oda. Her yari YALNIZCA kendi odasini gosterir; komsu oda hic gorunmez.
- Iki oda dunyada yan yana, ortak bir duvarla bitisik; yerlesimleri birebir ayni (sutunlar, muhur yerleri, golem devriyesi, baslangiclar).
- Takim karari: sovalyeler kendi odasindan cikamaz; yalnizca ruhlar duvarlardan gecip rakip odaya girer ve o yarida gorunur. Ruh iki odanin toplam alanindan cikamaz.
- Ortak duvar iki odada da okunur bir "perde / gecit" duvari olarak cizilir (mor, yavas dalgalanan; karanlikta da hafif seziliyor - varsayim).
- Oda 16 x 16 m, ortak duvar 1 m, 4 sutun (2x2) - varsayim. Kamera yari basina: olcek 72 px/birim (yakin) ile 48 (odanin ~%77'si; tum oda 37 ister) arasi, golem 7 m'den yakinsa kadraja alinir, oda disina tasmaz - varsayim.
- Ortam (ASCII): tas doseme, yuksekligi olan duvarlar (arka duvarlar yuksek, on duvarlar alcak), sutunlar, sonuk mesale yuvalari, moloz ve kemik, muhurler (gizliyken gorunmez, isikta parlar, kirilinca catlak ve sonuk), golem.

## G3. Isik
- Isik disi zifiri karanlik. Isik alani keskin hucrelidir; merkezden kenara kademe kademe kararir (6 kademe - varsayim). Bulaniklik / parlama / kare basina gurultu yok.
- Isik kaynaklari: ruhlar (bulunduklari odayi aydinlatir, rakip oda dahil) ve sahte kivilcimlar.
- Sovalyenin isigi yok; karanlikta takim halkasi ve silik siluetiyle bulunur (varsayim). Golem karanlikta yalnizca iki parlayan goz; isikta tamamen gorunur.
- R2 basili tutuldukca isik buyur: en az ~1,2 m (12 Aralik Ali karari: 1,8 m'de R2'siz sessiz tarama en hizli yoldu; kesin deger olcumle), en cok 7 m; buyume 4 m/sn, kuculme 6 m/sn.
- Muhurler yalnizca bir isik alanindayken gorunur ve kirilabilir.

## G4. Golem (her odada bir tane)
- Devriye 1,4 m/sn (sabit dongu). Odasindaki bir isigin yaricapi 2,4 m'yi asinca ona kosar.
- Kosu hizi isikla artar: esikte 2 m/sn, en buyuk isikta 6,2 m/sn (sovalyeden hizli). Birden cok isik varsa en buyuge gider; sahte kivilcim her zaman en guclu sayilir.
- Isik esigin altina inince son gordugu yere gider, 1,5 sn bekler, devriyeye doner.
- Golemin odagi daima sovalyedir (12 Aralik Ali karari, oyun testi): isik golemi uyandirir ve cagirir; uyanik golem (kovalama/arama) kendi sovalyesini bir isikta (kendi ruhunun isigi ya da kivilcim) gorurse isiga/ruha degil dogrudan sovalyeye kosar. Ruh bir kosede buyuk isik yakip golemi oyalayamaz. Rakip ruhun isigi sovalyeyi golemine gostermez (G6). Yakalanma sonrasi sakin pencerede sovalye hedef alinmaz.
- Takim karari: sovalyeye degerse (~1,1 m) sovalye 2,5 sn sersemler ve o takimin EN SON kirdigi muhur yeniden kapanir; golem 2 sn yerinde kukrer. Kisa duraksama 0,1 sn ve o yarida sarsinti.
- Ruhlara zarar veremez. Sutun ve duvarlardan gecemez; yol bulma ile dolasir, takilmaz.

## G5. Sovalye
- Sol analog: 8 yonlu kosu, 5 m/sn, ekrana gore.
- Carpi: kilic. 1,3 m icindeki, ISIKTA gorunen kendi muhruna vurur; 3 vurusta kirilir; vuruslar arasi 0,35 sn. Bos savurma da animasyon oynatir.
- ODAK ISIGI (13 Aralik, Emre karari; sayilar varsayim): ruhun isigi DAR iken (R2 basili degil, yaricap en kucuge 0,1 m'den yakin) ruh KENDI odasinda kendi kirilmamis muhrune <= 1 m durursa muhur 1 sn'de isinir (muhurun cevresinde dolan halka, yer tutucu; ruh koluna hafif titresim). Ruh uzaklasir, isigi buyutur ya da rakip odaya gecerse 0,5 sn'de sogur; isinmis muhur soguma bitene kadar isinmis sayilir (varsayim). Isinmis muhur 2 vurusta kirilir (kirilma esigi isinmisken 2). Rakip ruh hicbir muhru isitmaz. Muhur yine yalniz isikta gorunur / kirilir; golem kurallari degismez.
- Kare: kalkan darbesi. Onundeki 2,6 m icindeki golemi 2,5 sn %35 hiza dusurur; 5 sn bekleme.
- Kilic ve kalkan yalnizca bu oyundaki sovalye figurunde var (Alev Diyari'da yok). Rakip sovalyeyi itmek YOK.

## G6. Ruh
- Sol analog: serbest ucus 9 m/sn, ekrana gore; bag siniri yok.
- R2: isigi buyutur (G3). Rakip odadayken ruhun isigi o odanin golemini CEKMEZ; rakibe tek sabotaj kivilcimdir (12 Aralik Ali karari, Denetim #01).
- Carpi: sahte kivilcim, yalnizca RAKIP odada (kendi odasinda bos "puf"). 4 sn yasar, 7 m'lik isik gibi davranir, golemi en yuksek hizla ceker, gercekten aydinlatir; 9 sn bekleme.
- Bedeli: ruh rakip odadayken kendi odasi karanliktadir.

## G7. Tur akisi ve puan
- 3 sn geri sayim -> oyun -> sonuc. Muhur yerleri her tur rastgele ama iki odada AYNI (aynalanmis degil); sutun ve golem baslangicina dusmez, birbirine en az 5 m.
- Kendi 3 muhrunu ilk kiran kazanir. Sure siniri 60-75 sn (12 Aralik Ali karari; 120 sn'nin %12-18'i kullaniliyordu, kesin deger olcumle): dolunca daha cok muhur kiran kazanir, esitse berabere.
- Puan: kazanan 5, kaybeden 2. Ayni karede 3. muhur: ikisine de 5 (Alev Diyari gibi); sure dolunca esitlik: 2-2 (12 Aralik Ali karari, Denetim #01).
- Options (herhangi bir kol) duraklatir / devam ettirir. Tur basinda bagli olan bir kol koparsa oyun durur (Alev Diyari ile ayni). Sonuc ekraninda Carpi turu yeniden baslatir.

## G8. Kontroller (PS5 DualSense)
| Tus | Sovalye | Ruh |
|---|---|---|
| Sol analog | Kosu | Ucus |
| Carpi | Kilic (isiktaki kendi muhru) | Sahte kivilcim (rakip odada) |
| Kare | Kalkan darbesi | - |
| R2 (basili) | - | Isigi buyut |
| Options | Duraklat | Duraklat |

## G9. Denge degerleri (`betikler/mahzen_denge.tres`)
Hepsi tek kaynakta; koda gomulu deger yok. Takim oynayip ayarlar.

| Deger | Baslangic |
|---|---|
| Oda | 16 x 16 m, ortak duvar 1 m, 4 sutun 1,2 m (varsayim) |
| Isik | ~1,2 - 7 m; +4 / -6 m/sn; 6 kademe (kademe varsayim) |
| Golem | devriye 1,4; fark esigi 2,4 m; 2 -> 6,2 m/sn; arama 2 m/sn, 1,5 sn bekleme; kukreme 2 sn; yaricap 0,6 m (varsayim) |
| Sovalye | 5 m/sn; yaricap 0,5 m (varsayim); kilic 1,3 m, 3 vurus, 0,35 sn |
| Kalkan | 2,6 m, onde 70 derece (varsayim), 2,5 sn %35 hiz, 5 sn bekleme |
| Yakalanma | sersem 2,5 sn, son muhur kapanir, sonrasinda 2 sn koruma ve golem kukremeden sonra devriyeye doner (12 Aralik: 1 sn'de yakalanmalarin %97'si zincirdi), duraksama 0,1 sn |
| Ruh | 9 m/sn; kivilcim 4 sn, 7 m, 9 sn bekleme |
| Muhur | 3 adet; aralari >= 5 m; duvara >= 2 m, sutuna >= 1 m, golem ve sovalye baslangicina >= 3 m (paylar varsayim) |
| Odak isigi (13 Aralik, Emre karari; varsayim) | `odak_mesafesi` 1 m, `odak_isik_payi` 0,1 m, `odak_isinma_suresi` 1 sn, `odak_soguma_suresi` 0,5 sn, `odak_vurus_sayisi` 2, `odak_halka_hucre` 12 (cizim), `titresim_muhur_isindi` (0,2, 0,1, 0,1 sn) |
| Tur | geri sayim 3 sn; 60-75 sn; puan 5 / 2 / ayni kare 5-5 / sure dolunca esit 2-2 |
| Kamera | 72 - 48 px/birim (varsayim) |
| Titresim | golem 8 m'den yaklasinca artan dusuk ugultu; yakalanma guclu 0,5 sn; muhur vurusu kisa; muhur kirilmasi orta; kivilcim birakma kisa (siddetler varsayim) |

## G10. Kaan'in yeniden cizecegi gorunumler (simdi yer tutucu ASCII)
- Sovalye: kilic ve kalkanli hal; kilic savurma, kalkan darbesi, sersem (bas ustunde donen yildizlar) pozlari.
- Ruh (Alev Diyari ile ayni figur), isik alaninin kenari.
- Golem: devriye yurumesi, kosu (one egik), kukreme (kollar havada), kalkanla yavaslamis (kambur); karanlikta iki goz.
- Muhur: gizli, aydinlikta parlayan, vuruldukca catlayan (1-2 vurus), kirik, yeniden kapanan hal.
- Sahte kivilcim (4 sn, son 0,6 sn soner).
- Oda: tas doseme karolari, arka duvar tuglalari, sonuk mesale yuvalari, sutunlar, moloz, kemik, ortak perde duvari.
- Parcaciklar: muhur vurus kivilcimi, kirilma patlamasi, kapanma (ters akan run), kalkan halkasi, kivilcim alevi, golem adim tozu.

## G11. Emirhan'in baglayacagi sinyaller ve ekranlar
Sinyaller `GolgeMahzeni` dugumunde (ses calinmaz):
`geri_sayim_degisti(kalan)`, `tur_basladi`, `isik_degisti(takim, yaricap)` (0,1 m adimla), `golem_fark_etti(oda)`, `golem_devriyeye_dondu(oda)`, `golem_yakaladi(takim)`, `muhur_gorundu(takim, sira)`, `muhur_vuruldu(takim, sira)`, `muhur_kirildi(takim, sira)`, `muhur_kapandi(takim, sira)`, `kilic_savruldu(takim)`, `kalkan_vurdu(takim, isabet)`, `kivilcim_birakildi(takim)`, `kivilcim_bos(takim)`, `ruh_oda_degistirdi(takim, oda)`, `takim_kazandi(takim)`, `tur_bitti(puanlar)`, `duraklatildi_degisti(durum)`, `muhur_isindi(takim, sira)` ve `muhur_sogudu(takim, sira)` (13 Aralik odak isigi; sogudu kirilan isinmis muhurde de yayilir).

Yer tutucu ekranlar (`betikler/mahzen_arayuz.gd`): yari basina ust panel (takim adi, muhur sayaci `[x][ ][ ]`, kivilcim ve kalkan bekleme, isik yaricapi, uyarilar "RUHUN RAKIP ODADA" / "RAKIP RUH ODANDA!" / "SERSEM"), ust ortada kalan sure, ortada geri sayim ve sonuc paneli, ilk 5 sn yari basina tus ipuclari, duraklatma yazisi, yarilari ayiran cizgi. Ana menu, sahne gecisleri, ara sahneler ve muzik bu taslakta YOK.

## G12. Varsayimlar ve acik noktalar (takim karar verecek)
1. Golem devriye rotasi: odanin arka yarisinda 6 noktali dongu (varsayim). Rota, oda boyutu ve sutun dizilimi oynanarak degisebilir.
2. Sovalyenin karanlikta gorunurlugu: silueti %80 kararir, takim halkasi tam parlak (varsayim). Daha zor isteniyorsa `sovalye_karanlik` artar.
3. ~~1 sn koruma~~ (12 Aralik Ali karari, Denetim #01): 2 sn koruma, golem kukremeden sonra devriyeye doner.
4. Kalkan "onundeki": bakis yonunun +-70 derecesi (varsayim).
5. ~~Esitlik puani~~ (12 Aralik Ali karari, Denetim #01): ayni karede 3. muhur 5-5, sure dolunca esitlik 2-2.
6. Puanin turnuvada nereye aktarilacagi tanimli degil (Alev Diyari acik nokta 3 ile ayni).
7. Ruh rakip odadayken kendi odasi tamamen karanlik; bu bedelin yeterli olup olmadigi oynanarak gorulmeli.
8. Golem karanlikta sagir ve kor: yalnizca isiga tepki verir; karanlikta yuruyen sovalyeye ancak devriye yolunda carparsa yakalar (tarife gore).
9. Gercek kolla oynanis hissi ve tarayici performansi olculmedi (yalnizca masaustunde, pencereli olcum).
10. 12 Aralik Ali kararlari (Denetim #01): golemin ustunde yalnizca '!' (fark etti) simgesi; golem yakinlik ve 'fark etti' titresimi yalnizca golem isiktayken ya da kovalarken, ruh yalnizca kendi odasindayken titrer; kalkan karanlikta da calisir ama karanlikta isabet/iska titresimi yok; rakip ruhun isigi senin muhurlerini de aydinlatir (bilincli risk-odul); golem figuru performans icin sadelesir (Kaan'a haber).
11. Bolunmus ekran takim karari DEGIL (Ali, 12 Aralik): esnek; tek ekran denenebilir.
12. Acik: kilicin rengi (Kaan), kivilcimin son 0,6 sn'de kuculmesi (plan 4 sn 7 m diyor), test kisayollari.
13. Odak isigi (13 Aralik) varsayimlari: "dar isik" = R2 basili degil ve yaricap <= en kucuk + 0,1 m; mesafe ruh ile muhur arasi yatay; isinmis muhur soguma (0,5 sn) bitene kadar 2 vurusta kirilir; yarim kalan isinma da 0,5 sn hizinda geri sogur; ses yoneticisine (Emirhan) yeni sinyaller baglanmadi. Gercek kolla denenmedi.

---

# Oyun 3: Vice City Tatili - Yapim Plani

Kaynak: Emre'nin tarifi (12 Aralik) ve ayni gunku / 13 Aralik renk duzeltmeleri. Turnuvanin 3. bolumu: PUANSIZ MOLA / easter egg bolumu (acik dunya suc oyunlarindaki "esine cicek / kolye al" gorev kartina gonderme). Su anki hali oynanabilir TASLAK: gorunumler yer tutucu ASCII ve yer tutucu cizilmis maskotlar (Kaan yeniden cizer), ses yok (sinyaller var, Emirhan baglar), menu / ara sahne / sahne gecisi yok. "Takim karari" yazanlar kesin (Emre'nin tarifi); "varsayim" yazanlar takim oynayip degistirebilir. Burada yazmayan mekanik eklenmez (Alev Diyari'daki "plana baglilik" kurallari burada da gecerli).

Dosyalar: sahne `sahneler/vice_city_tatili.tscn` (ana sahne degil; `Godot --path . res://sahneler/vice_city_tatili.tscn`), betikler `betikler/vice_city_tatili.gd` (tur akisi, altin, satin alma, hediye, maskot tepkileri, kamera, isiklar, sinyaller, ekran goruntusu araci), `tatil_sovalye.gd`, `tatil_ruh.gd`, `tatil_figur.gd` (sovalye ve ruh pozlari; Olum Dansi'nin silahsiz figurunu kullanir), `tatil_maskot.gd` (Kanzi ve Indy `_draw` cizimi), `tatil_katmani.gd` (figur, altin, mallar, maskotlar, tabela yazilari, balonlar, parcacik; `karakter_katmani.gd`'yi genisletir; maskotlar acilista dokuya pisirilir), `tatil_arayuz.gd` (gorev karti, baslik, GOREV TAMAM, sonuc, yer tutucu HUD), `tatil_titresim.gd`, `tatil_malzeme.gd` (malzemeler ve palet), `tatil_bot.gd` (yalnizca test / ekran araci), golgelendiriciler `efektler/tatil.gdshader` (zemin), `efektler/tatil_figur.gdshader` (figur katmani derecelendirmesi), `efektler/tatil_renk.gdshaderinc` (ortak renk derecelendirme fonksiyonu), denge `betikler/tatil_denge.tres` (alanlar `tatil_denge.gd`), test `betikler/tatil_testi.gd`. Ortak dosyada tek degisiklik: `betikler/karakter_katmani.gd` (geri uyumlu, varsayilani kapali iki alan: `figur_dolgu` -1 = eski dolgu carpani, `figur_ton_dolgu` 0,45 = eski ton dolgusu; yalniz Vice City Tatili degistirir, diger oyunlarin cizimi ayni).

## V1. Ozet
- Yaris YOK, puan YOK, kimse kaybetmez (takim karari). Dort oyuncu ayni ekranda, ayni haritada (bolunmus ekran yok).
- Kollar: cihaz 0 = mavi sovalye, 1 = mavi ruh, 2 = kirmizi sovalye, 3 = kirmizi ruh. Klavye Alev Diyari ile ayni (`betikler/girdi.gd`).
- Her takimin iki gorevi sirayla: 1) HANIMA CICEK (Kanzi'nin cicekcisinden), 2) ESINE KOLYE AL (Indy'nin kolyecisinden). Ruh altin toplar ve sovalyesine getirir; sovalye tezgahtan alir ve esine (kendi ruhuna) verir.
- Iki takim da iki gorevi bitirince "GOREV TAMAM" seridi, eslerin kalpleri, maskotlarin sevinci, sonra sonuc ekrani (puansiz). Sure siniri yok (varsayim).

## V2. Ekran ve harita
- Tek ekran, SABIT olcek (64 px/m, varsayim), kamera tam piksel; butun harita tek kadrajda. Izometrik izdusum ve ASCII kurallari Alev Diyari 0. bolum ile ayni; izgara dunyaya civili.
- Harita (takim karari): sahil kenarinda ormanlik aciklik, gun batimi. Arkadan one: gok, gunes, deniz, kopuk, kum, cimenli aciklik, kenarlarda palmiye ve orman zemini, onde calilar. Kumda iki kucuk tezgah: solda CICEKCI (Kanzi), sagda KOLYECI (Indy); seritli tente, kameraya bakan neon tabela (yazi karakter katmaninda), tezgahta mallar (cicek saksilari / kolyeler).
- Sovalye kuma ve acikliga yuruyebilir, denize ve tezgahin arkasina gecemez; tezgah ve palmiye govdesi carpisir (varsayim). Ruh daha genis alanda ucar. Oyuncular arasi carpisma YOK (tarif).

## V2.1 Renk yonu (takim karari, Emre 12-13 Aralik; ucuncu hali gecerli)
Once palet boyama, sonra pastel denendi; ikisi de begenilmedi. Gecerli yaklasim "DOGAL RENK + RENK DERECELENDIRME + NEON ISIK":
1. Malzemeler gercek dunya renginde: kum kum rengi, cimen / yaprak yesil, govde kahverengi, deniz mavi-turkuaz, tezgah ahsap ve boyali tente (`betikler/tatil_malzeme.gd`). Karakterler ve maskotlar kendi renginde.
2. Golgelendiricide split-toning (`efektler/tatil_renk.gdshaderinc`, zemin ve figur katmani ortak): golgeler mora (#3B146B -> #7B208F), orta tonlar hafifce macenta-pembeye, acik tonlar mercan / turuncu-sariya. Guc tek deger: `renk_tonlama` (varsayilan 0,45; 0 = ham dogal renk; 0 / 0,45 / 0,8 karsilastirildi, 0,45 secildi, Emre son karari verir). Figur katmani kendi zayif degeriyle derecelenir: `figur_tonlama` 0,12 (13 Aralik; eskiden renk_tonlama x 0,6 figurleri karartiyordu).
3. Neon isik: iki tabela (cicekci macenta, kolyeci pembe-turuncu), dort palmiye dibi lambasi (mercan pembe) ve ufuktaki gun batimi (yonlu) hucre rengine renkli isik ekler; mesafeyle surekli ve yumusak azalir, zemine isik havuzu duser. Altinlarin cevresine kucuk sicak isik (okunurluk). Bloom, bulaniklik, kareden kareye gurultu YOK; parlama hissi yalniz hucre renginden.
4. Gok alacakaranlik: ustte koyu mor-lacivert, ufukta macenta / mercan serit. Oynanis alani (aciklik, orman zemini, calilar) kumsala yakin parlaklikta (13 Aralik, Emre: "koyu haki-bordo, camurlu"): `zemin_isigi` 1,3 ek aydinlatma ve daha acik, sicak altin-yesil cim / kumlu orman zemini / cali rampalari (ortam isigi 0,78).
. Karakterler (13 Aralik, Emre: "neredeyse siyah"): figur isigi 2,1 (eski 1,32), ic dolgu renk carpani 0,72 (`figur_dolgu`; ortak varsayilan 0,3), ruh takim renginin acik tonuna kayar (`ruh_ton` 0,8, dolgu `ruh_dolgu` 0,85): mavi / kirmizi pelerin ve tuy canli, ruh acik mavi / acik pembe. Koyu ince kontur ve ayak alti takim halkasi aynen kalir.
Palet (derecelendirme ve vurgu): koyu mor #3B146B, mor #7B208F, macenta #C9349B, mercan pembe #F36A78, mercan #F87572, turuncu #FF9B55, sicak sari #FFB458. Baslik ve GOREV TAMAM seridi bu paletten; gorev karti koyu lacivert (V5).

## V3. Maskotlar (takim karari)
- CICEKCI: maymun Kanzi; KOLYECI: kedi Indy (Kingdom Jam ekibinin maskotlari). Referans: Kanzi lacivert goril, sari yuz / karin / el-ayak; Indy beyaz uzun govdeli kedi, boynunda mor kulaklik, renkli pati uclari, siyah kuyruk ucu.
- ASCII DEGIL: `_draw` ile basit sekillerden yer tutucu cizim (`tatil_maskot.gd`), acilista dokuya pisirilir, tezgahin arkasinda, okunur boyda (~96 x 106 px, varsayim).
- Tepkiler: bekleme (hafif salinim), sovalye 4 m'den yaklasinca el sallama + balon, satista basparmak / gulen yuz, altin yetmeyince Kanzi saskin ("?") / Indy somurtuk, bolum sonunda sevinc. Balon metinleri kisa ve Turkce (varsayim).

## V4. Altin ve gorevler
- Haritada ayni anda 6 altin (iki takim ortak; varsayim, Emre 13 Aralik); alinan altin 2 sn sonra baska yerde cikar (varsayim). Altin ASCII degil: `_draw` ile cizilmis yuvarlak para (sicak sari dolgu, koyu ince kontur, ic acik halka, ortada yildiz, parlama vurgusu), acilista dokuya pisirilir; haritada ~30 px cap, yavasca suzulur ve doner (yatayda daralip genisler), yerde eliptik golge. Ruhun tasidigi, sovalyeye akan altin ve kart sayaci ayni paranin kucuk hali.
- RUH ucar, dokununca altini alir (en cok 3 tasir, tarif); sovalyesine 1,9 m'den yakinken tasidigi altin ona akar.
- SOVALYE yurur; siradaki urunun tezgahinin onunde Carpi = satin al. Altin yetmezse maskot tepkisi + kisa yazi ("ALTIN YETMEDI x/y"). Yanlis tezgahta kisa ipucu ("ONCE CICEK" / "CICEK TAMAM, SIRA KOLYEDE"). Alinan hediye elde tasinir; esine (kendi ruhuna) 2,3 m'den yakin Carpi = ver (kalpler, ruhun sevinc pozu). Esi uzaktaysa "ESINE YAKLAS".
- Fiyat: cicek 3, kolye 3 altin (TAKIM KARARI, Emre 13 Aralik). Bolum kisa bir mola: 45-60 sn hedefi kalkti. Rakibe engel olmak, hediye dusurmek YOK.

## V5. Akis
- Giris 3 sn: baslik "VICE CITY TATILI" (kendi cizimimiz: kalin, egik, paletin sicak renkleriyle harf harf gecis, koyu mor kontur), kisa yazi (cadinin konusmasi yerine; ara sahne Emirhan'in). Geri sayim.
- Oyun (Emre 13 Aralik, referans gorev kartina gore yeniden): takim basina IKI kart alt alta (cicek ustte, kolye altta, 8 px ara); mavi sol ust, kirmizi sag ust; en 420 px. Duz, hafif yuvarlak koseli koyu lacivert panel (#1B2440, %88); cerceve, neon kontur, kalin yan serit ve yuvarlak rozet YOK; ust kenarda ince pembe-mor gecis cizgisi. 1. satir: kucuk KARE portre (mercan zemin, bizim sovalyenin bustu, takim renginde tuy; `_draw` ile cizilip dokuya pisirilir) + kalin, dar, buyuk harfli beyaz baslik (30 px; sistem yazi tipi Impact > Haettenschweiler > Arial Narrow > Arial) + kucuk takim renkli nokta. 2. satir: pembe nokta + kalp + "Esin bunu takdir edecek". 3. satir: duz beyaz orantili aciklama (17 px; Segoe UI > Arial > Helvetica), 1-2 satir; etkin kartta altinda kucuk para simgesi ve sari sayac `x / fiyat` (eldeyse "ELDE - esine gotur"). Etkin gorev tam opak, siradaki soluk; biten gorevde portrenin ustunde kucuk tik ve kart soluk. Kart metinleri Turkce harfli ("HANIMA CICEK", "ESINE KOLYE AL"; yazi tipinde glif yoksa ASCII). Bitiren cift digerini beklerken kartlarin altinda "Diger cift bekleniyor..." yazar; GOREV TAMAM aninda yazmaz. Hicbir oyunun yazi tipi dosyasi, logosu ya da portresi kullanilmadi.
- Iki takim bitince "GOREV TAMAM" seridi (4 sn), sonra sonuc (PUAN YOK, "MOLA BITTI", iki ciftin bitis suresi). Carpi (0,8 sn sonra) yeniden baslatir. Options (herhangi bir kol) duraklatir; tur basinda bagli bir kol koparsa oyun durur.
- Ilk 5 sn karakterlerin ustunde tus ipuclari ve altta tek satir aciklama.

## V6. Kontroller (PS5 DualSense)
| Tus | Sovalye | Ruh |
|---|---|---|
| Sol analog | Yuru | Uc (altina dokununca alir) |
| Carpi | Tezgah onunde: satin al. Hediye eldeyken esinin yaninda: ver | - |
| Options | Duraklat | Duraklat |

## V7. Denge degerleri (`betikler/tatil_denge.tres`)
Hepsi tek kaynakta; koda gomulu deger yok. Takim oynayip ayarlar.

| Deger | Baslangic |
|---|---|
| Akis | giris 3 sn; ipucu 5 sn; GOREV TAMAM 4 sn; yeniden 0,8 sn |
| Hareket | sovalye 4,6 m/sn, ruh 6 m/sn; sovalye yaricap 0,4 m (varsayim) |
| Altin | 6 tane, yeniden cikma 2 sn (varsayim, Emre 13 Aralik), cap 30 px, alma 0,95 m, ruh en cok 3, aktarma 1,9 m (varsayim; 3 tarif) |
| Dukkan | cicek 3, kolye 3 (TAKIM KARARI, Emre 13 Aralik); satin alma 1,6 m; verme 2,3 m; maskot selami 4 m |
| Harita | olcek 64 px/m; tezgahlar (-5,5 / 5,5, -5,6); tente 3,1 m; 8 palmiye, 8 cali (varsayim) |
| Renk | renk_tonlama 0,45; figur_tonlama 0,12; figur_isigi 2,1; figur_dolgu 0,72; ruh_ton 0,8, ruh_dolgu 0,85; zemin_isigi 1,3; ortam isigi 0,78; doygunluk siniri 0,6; tabela isigi 4,2 m / 1,1; 4 lamba 3 m / 0,5-0,55; altin isigi 1,3 m / 0,55 (varsayim) |
| Titresim | altin, aktarma, satis, yetmedi, hediye, tamam (siddetler varsayim) |

Bot olcumu (`tatil_testi`, 6 tohum, 13 Aralik degerleriyle): bolum ortalama ~10,9 sn (takimlar 7-13 sn; insanlar muhtemelen daha yavas). Kisa mola bolumu olarak kabul (Emre).

## V8. Kaan'in yeniden cizecegi gorunumler (simdi yer tutucu)
- Maskotlar Kanzi ve Indy (cizilmis sekil): bekleme, el sallama (2 kare), satis, red (Kanzi saskin, Indy somurtuk), sevinc.
- Silahsiz sovalye (Olum Dansi figuru) yurume, hediye tasima, verme, zafer; ruh ucus ve sevinc.
- Tezgahlar, tente, neon tabela, mallar (cicek saksilari, kolyeler), elde cicek ve kolye, altin, palmiyeler, calilar, deniz, kum, aciklik, gok ve gunes.
- Gorev karti portresi, baslik yazisi (son hali takimin), kalpler, konfeti ve kivilcimlar.

## V9. Emirhan'in baglayacagi sinyaller ve ekranlar
Sinyaller `ViceCityTatili` dugumunde (ses calinmaz):
`geri_sayim_degisti(kalan)`, `tur_basladi`, `gorev_basladi(takim, gorev)` (1 cicek, 2 kolye), `altin_toplandi(takim)`, `altin_verildi(takim, adet)`, `satin_alindi(takim, urun)`, `altin_yetmedi(takim, urun)`, `hediye_verildi(takim, urun)`, `gorev_tamam(takim, gorev)`, `bolum_tamam`, `tur_bitti(sonuc)` (puan yok), `duraklatildi_degisti(durum)`, `maskot_tepki(dukkan, tepki)` (0 Kanzi, 1 Indy; "selam" / "satis" / "red" / "sevinc").
Yer tutucu ekranlar (`betikler/tatil_arayuz.gd`): giris basligi, gorev kartlari, alt ipucu, GOREV TAMAM seridi, sonuc paneli, duraklatma yazisi. Ara sahne noktasi: giris (cadinin talimati) - taslakta YOK.

## V10. Varsayimlar ve acik noktalar (takim karar verecek)
1. Maskot izni: Kanzi ve Indy'nin oyunda kullanilmasini jam ekibi KENDISI rica etti (Emre, 12 Aralik); `CREDITS.md`'de yazili. Oyundaki cizimler referanstan uretilmis yer tutucudur.
2. "Vice City" adi baskasinin markasina ait bir isim; takim riski bilerek secti. Baslik bizim cizimimiz; hicbir oyunun yazi tipi, logosu ya da HUD gorseli kullanilmadi, gorev metinleri bizim Turkce metnimiz.
3. Fiyatlar 3 / 3 takim karari; altin sayisi 6 ve yeniden cikma 2 sn varsayim; insanla denenmedi.
4. Sure siniri yok; biri hic bitirmezse bolum bitmez (gerekirse sinir eklenir, takim karari).
5. Dunya yazilari ASCII (Turkce harf yok, diger oyunlarla ayni yazi tipi); gorev kartlari sistem yazi tipiyle Turkce harfli (V5; tarayicida Impact / Segoe UI yoksa yedek yazi tipine duser, OLCULMEDI). Kalpler ve altin cizilmis sekil.
6. Renk derecelendirme gucu ve isiklar: 0 / 0,45 / 0,8 karsilastirmasindan 0,45 secildi; gercek ekranda ve tarayicida denenmedi.
7. Gercek kolla his, titresim siddetleri ve tarayici performansi olculmedi.

---

# Oyun 4: Hayat Kosusu - Yapim Plani

Kaynak: Emre'nin tarifi (12 Aralik) ve ayni gunku duzeltmesi (goruntu bozulmasi, bolunmus ekran, tuzak dugmeleri, ruh hizi ve hamlesi, genis bosluklar, atmosfer, his). Su anki hali oynanabilir TASLAK: gorunumler yer tutucu ASCII ve yer tutucu cizilmis sekil (Kaan yeniden cizer), ses yok (sinyaller var, Emirhan baglar), menu / ara sahne / sahne gecisi yok. "Takim karari" yazanlar kesin (Emre'nin tarifi); "varsayim" yazanlar takim oynayip degistirebilir. Burada yazmayan mekanik eklenmez (Alev Diyari'daki "plana baglilik" kurallari burada da gecerli).

Dosyalar: sahne `sahneler/hayat_kosusu.tscn` (ana sahne degil; `Godot --path . res://sahneler/hayat_kosusu.tscn`; iki yari: `Zemin0/1` golgelendirici, `Yari0/1/Karakterler` cizim katmani), betikler `betikler/hayat_kosusu.gd` (tur akisi, tuzak etkileri, yardim, ruh hamlesi, yari degistirme, iki kamera, puan, sinyaller), `kosu_parkur.gd` (kaya dizilimi, genis bosluklar, tuzak / dugme / checkpoint / catal yerleri, zemin sorgulari), `kosu_kosucu.gd` (ayakli kadin: kosu, ziplama, atilma ve kenarda durma, dusus, olum, yeniden dogma), `kosu_tuzakci.gd` (sovalye ruhu: ucus, hamle, bulundugu kopru), `kosu_tuzak.gd`, `kosu_figur.gd` (kadin ve hayalet sovalye pozlari), `kosu_katmani.gd` (yari basina figur, kutuk, fener, kapilar, izleyen ruhlar, parcacik; dugme / sayac / rozet / yazi `_draw` sekilleri ayri dogrusal suzgecli alt dugumlerde), `kosu_arayuz.gd` (yer tutucu HUD), `kosu_titresim.gd`, `kosu_malzeme.gd`, `kosu_bot.gd` ve `kosu_ekran.gd` (yalnizca test / ekran araci), golgelendirici `efektler/kosu.gdshader` (yari basina: kayalar, zincirler, daglar, paralaks katmanlari, ruh nehri, iskelet elleri, isiklar), denge `betikler/kosu_denge.tres` (alanlar `kosu_denge.gd`), test `betikler/kosu_testi.gd`. Ortak dosyada tek degisiklik: `betikler/karakter_katmani.gd` (geri uyumlu; `cizim_alani` alani bos kaldikca eski ekran ayiklamasi aynen calisir, diger oyunlarin cizimi degismez).

## H1. Ozet
- Cadi dort oyuncuyu OLULER DIYARINA goturur; roller tersine doner (takim karari): ruh kadinlarin AYAKLARI vardir ve KOSARLAR; sovalyeler HAYALETTIR (ici bos yari saydam zirh, parlayan gozler, belden asagisi duman, ucar) ve TUZAKCIDIR.
- Iki dag arasinda dipsiz bir ucurumun ustunde yuzen kayalardan iki kopru; soguk, tekinsiz renkler (takim karari). Iki kopru birebir ayni.
- Kendi kadini bitis dagina ilk varan takim kazanir; puan 5/2 (H8).
- Hedef tur suresi 60-90 sn (12 Aralik Ali karari); ilk taslakta botlarla 100-150+ sn surdu, tuzakci zayiflatilir (uyari, menzil, hayalet hizi; degerler olcumle).

## H2. Capraz eslesme ve BOLUNMUS EKRAN (takim karari, 12 Aralik)
- Serit / kopru 0'da mavi kadin kosar, kirmizi sovalye ona tuzak kurar; kopru 1'de kirmizi kadin kosar, mavi sovalye ona tuzak kurar. Sovalye yalnizca RAKIP kadinin koprusundeki dugmelere basar; kendi esinin koprusunde yalnizca YARDIM eder (H6).
- Kollar: cihaz 0 = mavi sovalye, 1 = mavi kadin, 2 = kirmizi sovalye, 3 = kirmizi kadin.
- Ekran dikey ikiye bolunur: SOL yari (960x1080) 1. kopru (mavi kadin + kirmizi sovalye ruhu), SAG yari 2. kopru (kirmizi kadin + mavi sovalye ruhu). Ortada ince ayirici cizgi.
- Olcek SABIT 72 px/m (varsayim; eskiden 80 -> 22 degisiyordu). Her yarinin kamerasi kendi kosucusunu yumusakca izler, 5 m ileriye bakar (varsayim), kosucu yarinin sol-alt tarafinda (~225, 727) durur; kamera her karede TAM PIKSELE yuvarlanir. Kosucu guvenli alandan cikmasin diye kamera gerekirse itilir. Olum / dogmada kamera sicramaz, en cok 3000 px/sn kayar (varsayim).
- Sovalye ruhu bulundugu yarida gorunur ve o yarinin gorunen alanindan (kenara 46 px, ustte 70 px HUD payi; varsayim) cikamaz. Yarinin IC kenarina (ekranin ortasi) dogru ucarken kenara varirsa obur kopruye / yariya gecer; gectigi yerde iki yarida da kisa kenar isareti (takim renginde serit ve oklar) belirir. Dis kenardan cikamaz.
- Rakibin nerede oldugu ust ortadaki ilerleme cubugundan okunur.
- Izometrik izdusum ve ASCII kurallari Alev Diyari 0. bolum ile ayni; izgara dunyaya civili.
- GORUNTU BOZULMASININ KOK NEDENI (dogrulandi): eski tek kamerada olcek her kare degisiyordu (yakinlasma / uzaklasma) ve kamera yarim piksele kayabiliyordu; ikisi de butun harf izgarasini her karede yeniden ornekleyip tum ekranda harf titremesi / bulanik his yapiyordu, figurler ekrana bagli izgaraya oturdugu icin zemine gore titriyordu. Olcum (`kosu_ekran.gd` `0_kok_neden`, koyu zemin haric harf pikselleri): tam piksel 13x7 px kayma sonrasi goruntu %99,0 ayni (yalnizca otelenir), olcek 72 -> 72,5 sonrasi ayni yerde %85,4, yarim piksel kamera sonrasi %55,2 ayni kaliyor. Kamera kayarken ardisik iki karede otelenmis ortusme %96,3 (animasyonlu isik ve paralaks dahil).

## H3. Kosucu (ayakli ruh kadin)
- Sol analog: 8 yonlu kosu ~6 m/sn (tarif, varsayim). Carpi: ziplama ~1,3 m yukseklik, ~3,4 m mesafe, havada yon kontrolu (tarif). Kenardan cikinca 0,08 sn ziplama izni (varsayim).
- Kare: atilma ~3 m (0,18 sn), 1,5 sn bekleme, havada bir kez (tarif).
- Takim karari (12 Aralik): YERDE atilma bosluga tasmaz; kayanin kenarinda (6 cm pay) durur (`atilma_kenarda` sinyali). Genis bosluk ancak ziplayip havada atilarak gecilir (H7).
- Kayanin ustunden 0,45 m asagi inen kosucu duser (varsayim); dususten 0,8 sn sonra olur (bu pencerede esi yakalayabilir, H6). Duserken asagidaki ruh nehrine karisarak kaybolur.
- Olum: ~1 sn icinde dagilir ve SON checkpoint'te isik sutunuyla yeniden belirir; dogunca ~1 sn dokunulmaz (tarif). Olum sayaci tutulur; olunen yerde 3 sn soluk hayalet izi kalir.
- His (yer tutucu): kosuda one egilme ve toz, ziplamada uzama, iniste basilma, atilmada silik iz, kenarda dururken denge pozu.

## H4. Tuzakci (sovalye ruhu)
- Sol analog: serbest ucus ~10 m/sn, aninda hizlanir (12 Aralik Ali karari). Koprunun disina en cok 9 m. Bosluktan etkilenmez.
- Baslangic (takim karari): her ruh RAKIP koprunun ILK tuzak dugmesinin 1 m yaninda baslar (o yarida). Geri sayimda her yarida "N. KOPRU / X KADIN KOSAR / Y SOVALYE RUHU TUZAK KURAR" yazar.
- Carpi: rakip koprudeyken menzildeki (3 m (12 Aralik Ali karari)) EN YAKIN dugmenin tuzagini tetikler. Menzildeki dugme beyaz dis halka ve cizilmis Carpi simgesiyle isaretlenir.
- Kare: rakip koprude RUH HAMLESI (takim karari): cubuk yonune (cubuk yoksa baktigi yone) ~6 m kisa isinlanma (0,1 sn), 1,2 sn bekleme (varsayim degerler). Esinin koprusunde Kare = YARDIM (H6).
- Basinca once UYARI, sonra ETKI, sonra BEKLEME (4 sn, etki bitince baslar). Beklemedeki tuzak calismaz.
- Bosa giden tuzak: ruh omuz duser pozu ("bosa") ve "BOSA GITTI" yazisi; tuzakciya hafif titresim.
- KANDIRMA ODULU (13 Aralik, Emre karari; sayilar varsayim): tuzak bosa gittiginde o koprunun kosucusu tuzagin kayasina <= 6 m ise (kaya kutusuna yatay uzaklik) kosucu 1,2 sn +%25 kosu hizi alir (yalniz kosu / havada yon hizi; atilma ve itilme degil; olumde biter) ve o tuzagin dugmesi 4 yerine 6 sn bekler (catalda obur kol da 6 sn, ortak bekleme). Kosucunun ustunde "KANDIRDIN!" yazisi, kisa hiz izi, kosucu koluna hafif titresim (yer tutucu).

## H5. Tuzaklar (yalnizca bu dort tuzak var, takim karari)
| Tuzak | Uyari | Etki | Asilir |
|---|---|---|---|
| Dusen kaya | ~0,75 sn (kaya titrer, isaret yanip soner) | Kaya 0,5 sn'de ucuruma coker, ~3 sn sonra geri yukselir | Uyarida kayadan atla / atil |
| Kutuk (sarkac) | ~0,68 sn | Kayanin ustunu bir yandan obur yana super (0,8 sn); degen kosucuyu yana iter (ucurum) | Ziplayarak ustunden ya da arkasinda bekleyerek |
| Ruh alevi | ~0,75 sn | Kayanin ustu ~1 sn yanar (1,7 m boy: ziplayarak asilmaz, varsayim) | Kayadan cikarak |
| Ruzgar | ~0,9 sn (12 Aralik Ali karari) | 0,25 sn icinde kayadaki kosucuyu yana ve yukari firlatir | Havada olmak ya da kayadan cikmak |
Dokunulmazken kutuk, alev ve ruzgar etkilemez; dusen kaya yine coker (zemin gider).
- Dugmeler ASCII degil, `_draw` sekli (acilista bir kez dokuya pisirilir): tur basina simge ve renk (dusen kaya mor, kutuk pembe, ruh alevi yesil, ruzgar buz beyazi), halka tuzagi kuracak ruhun takim renginde. Durumlar: hazir, menzilde (buyur, beyaz dis halka, X), uyari (beyaz, daralan halka), etkin (dolu, titrer), bekleme (soluk, dolan daire sayaci), kilitli (esin renginde asma kilit ve kalan sure). Dugmeden tuzagin kayasina ince cizgi.
- Isabet: 0,08 sn kisa duraksama (iki yari birlikte durur, adil), yalnizca o yarida sarsinti, kosucu beyaz parlar ve ruh zerrelerine dagilir (varsayim).
- KIL PAYI: kosucu tuzak calismadan en cok 0,3 sn once kayadan ayrildiysa (ya da kutuk 1 m'den az farkla iskaladiysa) yalnizca gorsel agir cekim hissi (silik izler), kivilcim ve "KIL PAYI!" yazisi; oyun saati bozulmaz.

## H6. Yardim (esinin sovalyesi, Kare)
- Kendi esinin koprusunde (yariya gecmis olmali), 6 sn ortak bekleme (12 Aralik Ali karari):
  1) Dusen esini yakala: es dusus halindeyken 3 m icindeyse (varsayim) onu 0,35 sn'de son guvenli kayaya tasir.
  2) Kilit: yakindaki (2,5 m) tuzagi 4 sn kilitler (12 Aralik Ali karari); kilitli tuzaga basilamaz.
- Ikisi de yoksa bos "puf" (titresim), bekleme harcanmaz.

## H7. Catal yol, genis bosluk ve parkur
- Catal yol: parkurda 4 yerde iki kol (sol / sag); iki kolun dugmeleri yan yana, ORTAK bekleme (tarif).
- Genis bosluk (takim karari, 12 Aralik): 4,8 m (varsayim; yalniz ziplama ~3,4 m, zipla + havada atilma ~6,4 m). Ilki 1. bolumde tuzaksiz (ogretir), sonraki uc tanesi tuzakli kayalarla. Diger bosluklar en cok 2 m. Iki kopru ayni.
- Parkur 238,2 m: baslangic dagi (olulerin kapisi), 4 checkpoint (+ baslangic), bitis dagi (HAYATA DONUS kapisi, oyundaki tek sicak renk: altin isik). Serit basina 14 tuzak (dusen 5, kutuk 2, alev 5, ruzgar 2; bolum basina 2/3/3/3/3) (12 Aralik Ali karari); 1. bolum dusen ve alevi ogretir, kutuk ilk kez 2. bolum genis bosluk inis kayasinda, ruzgar 3. bolumde. Catal turleri sirayla dusen, alev, dusen, alev. Uyarilar x1,5 (Ali karari bandi, deger olcumle).
- Tuzaksiz bot 40,5 sn (tarif 35-40; genis bosluklar ~2 sn ekledi). Tur siniri 150 sn.

## H8. Kazanma ve puan
- Kendi kadini bitise ilk varan takim kazanir. Ikinci takim da bitirene ya da sure dolana kadar tur surer.
- Esit sure: daha az olen kazanir; o da esitse berabere. Sure dolarsa: daha ileride olan kazanir (esitse olume gore).
- Puan (12 Aralik Ali karari): `puan_kipi` 1, kazanan 5, kaybeden 2, berabere 5-5. Asagidaki sureye gore kip (0) kullanilmaz.
- Puan (varsayim sayilar, `puan_kipi` 0): ilk bitiren 5; ikinci bitiren her baslayan 10 sn fark icin 1 kaybeder (en az 1); bitiremeyen parkurun yarisini gectiyse 1, yoksa 0; ikisi de bitiremezse onde olan 2; berabere 5-5. Basit secenek (`puan_kipi` 1): kazanan 5 / kaybeden 2.
- Akis: 3 sn geri sayim -> yaris -> sonuc. Options (herhangi bir kol) duraklatir; tur basinda bagli olan bir kol koparsa oyun durur. Sonuc ekraninda Carpi (0,8 sn sonra) turu yeniden baslatir.

## H9. Kontroller (PS5 DualSense)
| Tus | Kosucu (kadin) | Tuzakci (sovalye ruhu) |
|---|---|---|
| Sol analog | Kosu | Ucus (ic kenardan obur yariya gecer) |
| Carpi | Ziplama | En yakin dugmeye bas (rakip kopru, 3 m) |
| Kare | Atilma (yerde kenarda durur) | Rakip koprude: ruh hamlesi. Esinin koprusunde: yardim (yakala / kilitle) |
| Options | Duraklat | Duraklat |

## H10. Denge degerleri (`betikler/kosu_denge.tres`)
Hepsi tek kaynakta; koda gomulu deger yok. Takim oynayip ayarlar.

| Deger | Baslangic |
|---|---|
| Kosucu | 6 m/sn; ziplama 1,3 m / 3,4 m; atilma 3 m, 0,18 sn, 1,5 sn bekleme, havada 1; kenar payi 0,06 m; dusus 0,8 sn; olum 1 sn; dokunulmazlik 1 sn |
| Tuzakci | 10 m/sn (aninda); basma menzili 3 m (Ali karari); kopru disina 9 m; ekran payi 46 px, ust pay 70 px; ilk dugmeye 1 m |
| Ruh hamlesi | 6 m, 0,1 sn, 1,2 sn bekleme |
| Yardim | kilit 2,5 m / 4 sn; yakalama 3 m / 0,35 sn; 6 sn ortak bekleme (12 Aralik Ali karari) |
| Dusen kaya | uyari 0,75; etki 3 sn (cokme 0,5, yukselme 0,7, derinlik 9 m) |
| Kutuk | uyari 0,68; etki 0,8; kol 4,2 m; itme 8 m/sn yana + 3 m/sn yukari; itilme 0,3 sn |
| Ruh alevi | uyari 0,75; etki 1 sn; boy 1,7 m |
| Ruzgar | uyari 0,9 (Ali karari); etki 0,25; firlatma 8,5 m/sn yana + 5,5 m/sn yukari |
| Tuzak beklemesi | 4 sn (etki bitince; catalda ortak) |
| Kandirma odulu (13 Aralik, Emre karari; varsayim) | `kandirma_mesafesi` 6 m, `kandirma_hiz_suresi` 1,2 sn, `kandirma_hiz_orani` 0,25, `kandirma_beklemesi` 6 sn (normal bekleme + 2 sn), `titresim_kandirma` (0,18, 0,12, 0,1 sn) |
| Parkur | 238,2 m, genis bosluk 4,8 m (4 tane), serit aralik 10 m, 4 checkpoint, 4 catal; serit basina 14 tuzak (5/2/5/2) |
| Tur | geri sayim 3; sinir 150 sn; ipucu 5 sn |
| Puan | 5 / 2, berabere 5-5 (`puan_kipi` 1, Ali karari) |
| Kamera | SABIT 72 px/m; ileri 5 m; yumusatma 5/sn, en hizli 3000 px/sn; yan takip %70 |
| His | duraksama 0,08 sn; kil payi penceresi 0,3 sn; sarsinti kaya 7, kutuk 9, olum 6, isabet 8 px; kosucu olcegi 1,15, ruh 1,2 |
| Titresim | olum, tuzak yakini (4 m), checkpoint, ziplama, kil payi, kenarda durma; basma, isabet, bosa gitme, yardim, hamle, yari degistirme (siddetler varsayim) |

## H11. Kaan'in yeniden cizecegi gorunumler (simdi yer tutucu)
- Ayakli ruh kadin: bekleme, kosu (one egik), havada, atilma, itilme, dusus, yakalanma, dogma, kenarda denge, zafer, yenilgi; olum dagilmasi ve hayalet izi; isabet parlamasi.
- Hayalet sovalye: ici bos yari saydam zirh, parlayan iki goz, takim renginde tuy, duman kuyrugu; suzulme, ucus, hamle (silik izler), dugmeye basma, yardim, bosa gitme pozu.
- Dugmeler (ASCII DEGIL, cizilmis sekil): dort tur simgesi, hazir / menzilde / uyari / etkin / bekleme / kilitli halleri, baglanti cizgisi; HAMLE / YARDIM rozetleri; yari degistirme kenar isareti.
- Ortam: yuzen kayalar (sarkit tabanli), kayalari tutan dev zincirler, olulerin kapisi (baslangic), altin isikli hayata donus kapisi (bitis), uzak iki dag, derin sis, asagida soluk yesil ruh nehri (suruklenen yuz ve eller), dev iskelet elleri ve kaburgalar, suzulen ruh isiklari, mavi-yesil ruh fenerleri, kopruyu izleyen ruh kalabaligi (olumde dagilir).
- Tuzaklar: dusen kaya isareti ve cokmesi, kutuk sarkaci, ruh alevi sutunu, ruzgar cizgileri; kilit zinciri.

## H12. Emirhan'in baglayacagi sinyaller ve ekranlar
Sinyaller `HayatKosusu` dugumunde (ses calinmaz):
`geri_sayim_degisti(kalan)`, `tur_basladi`, `zipladi(takim)`, `atildi(takim)`, `atilma_kenarda(takim)`, `tuzak_uyari(serit, tur)`, `tuzak_calisti(serit, tur, takim)`, `tuzak_bosa_gitti(serit, tur)`, `tuzak_isabet(serit, tur, takim)`, `tuzak_hazir(serit, sira)`, `kil_payi(takim)`, `kandirma_odulu(takim)` (13 Aralik; takim = odulu alan kosucu), `kosucu_oldu(takim, neden)`, `yeniden_dogdu(takim)`, `checkpoint(takim, sira)`, `yardim_kilit(takim)`, `yardim_yakaladi(takim)`, `ruh_hamlesi(takim)`, `ruh_yari_degisti(takim, oda)`, `catal_secildi(serit, yon)`, `kosucu_bitirdi(takim, sure)`, `takim_kazandi(takim)`, `tur_bitti(sonuc)`, `duraklatildi_degisti(durum)`.

Yer tutucu ekranlar (`betikler/kosu_arayuz.gd`): ortada ayirici cizgi, ust ortada ince ilerleme cubugu (iki kosucu, checkpointler, altin bitis) ve kalan sure, her yarinin ust kosesinde kucuk bilgi (kopru, kosan takim, sure / BITTI, olum), yari basina bildirimler, geri sayimda yari basina rakam ve rol paneli, "KOS!", ilk 5 sn karakter ustu tus ipuclari, duraklatma yazisi, sonuc kutusu. Ara sahne noktasi: tur oncesi cadinin oyunculari oluler diyarina goturmesi (Emirhan, Gemini) - taslakta YOK. Ana menu ve sahne gecisleri de YOK.

## H13. Varsayimlar ve acik noktalar (takim karar verecek)
1. Parkur 238 m; tuzaksiz bot 40,5 sn (tarif 35-40 sn hedefinin biraz ustu; genis bosluklar ekledi).
2. Denge (12 Aralik, Revizyon #1, insan benzeri tepkili bot, 192 kosu): tur ortancasi 76,4 sn (hamleli 80,8), bitmeyen 0; tuzak basina isabet %24-33 (hedef %30-40'in alt ucu); bolum basina olum 1,09 / 1,16 / 0,46 / 0,32 / 0,45 (zorluk sona dogru dusuyor, B4 sonu - B5 basi ~7,7 sn tuzaksiz). Gercek kolla dogrulanmadi.
3. Ruzgar havadaki kosucuyu etkilemez ama etki penceresi inisine denk gelirse firlatir.
4. Klavye testi icin Esc duraklatir (planda yok; kolda Options).
5. Kutuk zemin izgarasinda (6x10) cizilir, figurler ince hucrede.
6. Puanin turnuvada nereye aktarilacagi tanimli degil.
7. Gercek kolla his, bait / bekle oyununun eglencesi, yari degistirmenin anlasilirligi ve tarayici performansi olculmedi.
8. Isabet duraksamasi iki yariyi birlikte durdurur (adil; obur yaridaki oyuncu da 0,08 sn durur). Yalnizca o yariyi durdurmak istenirse ayri saat gerekir.
9. Ruh yalnizca ic kenara dogru ucarken yari degistirir; kamera kaydigi icin kenara itilmek gecis sayilmaz.
10. Paralaks katmanlari tam hucre adimlariyla kayar (harfler bulanmasin diye); cok yavas kamerada uzak katmanlar adim adim gorunebilir.
13. Karakter gorunumu (13 Aralik, Emre istegi; yalniz cizim): `kosu_figur.gd` ASCII iskeletleri Kaan'in "ruh sovalye ve esi" tasarimina gore guncellendi (Kaan'in gorsellerine bakilarak; Kaan'in kendi iskelet kodu degil). Kadin: yere degen takim renkli elbise, altin kusak, krem sal, uzun orgu sac (mavi sari / kirmizi kizil), ten; etek bilek ustunde biter, altindan bacak (kalca-diz-bilek) ve pabuc her pozda gorunur (Emre: govde ayaklardan kopuk duruyordu). Hayalet sovalye: sivri vizor, vizor bandi, sorguc, 4 yirtik pelerin dili, dizden asagi sis (H11'deki "ici bos zirh, iki goz, duman kuyrugu" tarifi eskidi). `figur.gd` enum sonuna TEN, KIZIL. Karakter cizimi yari basina ~+0,45 ms. Vizor / sorguc oyun boyunda zayif okunuyor; hamle, yardim, bosa, dusus yalniz montajda goruldu.
12. Piksel efektler (13 Aralik, Emre istegi; yalniz sunum, kural degismedi): `betikler/kosu_efekt.gd`, yari basina bir `Efektler` dugumu; ziplama / inis tozu, atilma izi, olum, yeniden dogma, checkpoint, dort tuzak, kil payi, kandirma, ruh hamlesi, yari degistirme, yardim, bitis. Depodaki CC0 sheet'ler (`efektler/piksel/`), soguk palete yuklemede boyanir; 2. turda alti an Leira PixelFX'in kendi efektlerine gecti (olum Soul rise, yeniden dogma Respawn beam, checkpoint Heal, isabet Hit spark, hamle Blink out, bitis Holy pillar; `liste_kosu.tsv`, (c) Leira Studio). `kosu_denge` > `piksel_efekt` false = kapali. Hamle, yari degistirme, kilit, yakalama, ruzgar efektleri gozle gorulmedi.
11. Kandirma odulu (13 Aralik) varsayimlari: mesafe kaya kutusunun kenarina yatay uzaklik (kayanin ustundeyse 0); +%25 havadaki yon hizina da uygulanir (ziplama mesafesi o sure biraz uzar); olumde odul biter; kosucu bot kandirmayi bilerek aramaz. Gercek kolla denenmedi.

---

# Oyun 5: Olum Dansi - Yapim Plani

Kaynak: Emre'nin tarifi (12 Aralik). Su anki hali oynanabilir TASLAK: gorunumler yer tutucu ASCII (Kaan yeniden cizer), ses ve muzik yok (sinyaller ve gorsel metronom var, Emirhan baglar), menu / ara sahne / sahne gecisi yok. "Takim karari" yazanlar kesin (Emre'nin tarifi); "varsayim" yazanlar takim oynayip degistirebilir. Burada yazmayan mekanik eklenmez (Alev Diyari'daki "plana baglilik" kurallari burada da gecerli).

Dosyalar: sahne `sahneler/olum_dansi.tscn` (ana sahne degil; `Godot --path . res://sahneler/olum_dansi.tscn`), betikler `betikler/olum_dansi.gd` (tur akisi, nota kararlari, puan / carpan / bag, kamera, sinyaller, ekran goruntusu araci), `dans_dizisi.gd` (tohumlu nota dizisi), `dans_oyuncu.gd` (oyuncu durumu), `dans_figur.gd` (silahsiz sovalye ve ruh dans pozlari), `dans_katmani.gd` (figur, seyirci, cadi, fener, bag isigi, parcacik cizimi; `karakter_katmani.gd`'yi genisletir), `dans_arayuz.gd` (karakterlerin ustunden dusen notalar, hedef halkalari, carpan rozetleri ve yer tutucu HUD), `dans_titresim.gd`, `dans_bot.gd` (yalnizca test / ekran araci), `dans_malzeme.gd`, golgelendirici `efektler/dans.gdshader` (taverna), denge `betikler/dans_denge.tres` (alanlar `dans_denge.gd`), test `betikler/dans_testi.gd`. Ortak dosyalarda iki degisiklik: `betikler/girdi.gd` (geri uyumlu; Ucgen, Daire, L1, R1, L2 dugmeleri ve klavye karsiliklari eklendi; eski tus adlari ve davranisi ayni) ve `betikler/karakter_katmani.gd` (12 Aralik: varsayilani KAPALI uc alan `figur_ton`, `figur_kontur`, `figur_gri`; yalniz Olum Dansi'nin parlama / grilesme geri bildirimi kullanir, diger oyunlarin cizimi degismez). `figur.gd` degismedi (sovalye orada sirtinda odunla cizildigi icin Olum Dansi kendi figurunu kurar).

## D1. Ozet
- Ortacag tavernasinin ortasindaki yuvarlak dans pistinde yerel 2v2 ritim oyunu (4 kol: cihaz 0 = sovalye 1, 1 = ruh 1, 2 = sovalye 2, 3 = ruh 2; mavi / kirmizi). Tek ekran, sabit kamera.
- Takim karari: karakterler YURUMEZ; oyuncu yalnizca tuslara basar, figur poza girer. Sovalyeler silahsiz (kilic, kalkan, odun yok).
- Her oyuncunun kendi nota hatti var (12 Aralik: karakterin ustunden duser, D2); esler FARKLI notalar alir; iki takimin dizisi AYNI (adil).
- Bir tur 60 sn (varsayim), 3 asama, tempo 90 -> 126 BPM. Puani yuksek olan cift kazanir.
- Takim karari (12 Aralik, Emre oyun testi: "cok zor"): oyun yalniz DORT tusla oynanir (Carpi, Kare, Daire, Ucgen; omuz tuslari L1/R1/L2/R2 YOK), zorluk %10 azaltildi (tempo, nota dolulugu, dusme suresi, pencereler, aralik; D8) ve tus simgeleri ASCII degil cizilmis sekil (D2).

## D2. Ekran
Takim karari (12 Aralik, Emre ve takim oyun testi: "sol ve saga o kadar odaklandik ki karakterlerin kendisini goremiyoruz ve ekran cok kalabalik"): notalar karakterin ustunden tek sira ve seffaf duser, yan seritler yok, carpan karakterin yaninda, geri bildirim karakterde. Eski 4 yan serit duzeni (sutunlar, alicilar, serit basliklari, serit alti bilgi) KALKTI.
- Tek ekran, sahne tum ekrani kaplar. Karakterler buyudu ve ekranin alt-orta kismina indi (kamera 96 -> 118 px/m, pist merkezi y 640 -> 872); ust kisim nota yolu. Soldan saga hatlar: mavi sovalye (x~453), mavi ruh (~718), kirmizi ruh (~1202), kirmizi sovalye (~1467); komsu hatlar arasi en az ~266 px (varsayim).
- Her karakterin tam ustunde TEK ince dikey hat: o oyuncunun notalari ekranin ustunden (y~34) karakterin basinin ustundeki HEDEF HALKASINA duser (dusme suresi ayni, 1,76 sn); nota halkayla ust uste geldigi an basilir. Hat icin yalnizca cok silik ince kilavuz cizgisi; arkada panel / cerceve / zemin yok.
- Hedef halkasi: basin biraz ustunde (pistten 2,65 m, varsayim; bekleme ve dort tus pozunda figurun tepesi halkanin altinda kalir), takim renginde ince halka; vurusla hafif nabiz atar, basinca parlar. Halka karakterin DURUS yerine sabittir: poz, ruhun figurde esine yaklasmasi ve tekleme titremesi halkayi oynatmaz (zamanlama okunur kalsin).
- SEFFAF notalar: uzakta ~%45, halkaya yaklastikca ~%90 opak (varsayim); taverna zemininde kaybolmasinlar diye koyu ince konturlu (halka ve sembolun cevresi) ve cok hafif koyu icli. Notalar karakter katmaninin USTUNDE cizilir (govde notayi kapatmaz).
- Takim karari: tus simgeleri ASCII degil, `_draw` ile cizilmis sekil (carpi = iki capraz cizgi, kare, daire, ucgen); renkler: ucgen yesil, daire kirmizi, carpi mavi, kare pembe. Sutun yok: tusu sekil + renk soyler. Sekiller acilista bir kez dokuya cizilir, her karede doku basilir (FPS).
- Kombo: yan yana iki sekil, aralarinda kisa bag. Tutma: seklin ustunde ayni renkte yari saydam kuyruk, ucta kucuk nokta; tutulurken sekil halkada durur. Esli figur notasi: iki esin notalari altin halkali ve aralarinda yatay kesik altin bag. Final: dort hatta ayni anda buyuk, altin halkali parlayan sekil.
- Geri bildirim karakterin kendisinde (12 Aralik takim karari): dogru basista karakter takim renginde kisa parlar (kontur ve hucre rengi; 0,22 sn, bloom yok) + adim pozu oturur + hedef halkasinda halka patlamasi (mukemmelde altin ve buyuk, iyide kucuk takim renkli). Kacirinca / yanlis basinca / erken birakinca: karakter kisa sure grilesir ve titrer (tekleme pozu, 0,45 sn), halka kirmizi yanip soner (0,4 sn), nota soluk griye donup halkanin altina dusup kaybolur. Yazi YALNIZ "MUKEMMEL" icin: basin ustunde kucuk ve 0,3 sn. "IYI / KACTI / YANLIS / ERKEN" yazilari yok.
- Carpan: her oyuncunun carpani (x2, x3, x4, bag ile x8) karakterinin yaninda (esinin olmayan tarafinda, bel hizasinda) kucuk rozet; x1'de gosterilmez, kademe degisince kisa nabiz atar; bag bonusunda takim renginde. Seri, isabet yuzdesi ve ilerleme oyun sirasinda gosterilmez, yalniz sonuc ekraninda.
- Bag bonusu: ciftin arasindaki parlayan bag + takim renginde zemin halkasi kalir; "BAG BONUSU!" buyuk yazisi kisa (1,1 sn).
- Ortak notalar (13 Aralik, Emre karari; yalniz sunum, kural degismez): bir takimin iki esinin ortak notalari (D4) duserken aralarinda takim renginde INCE DUZ cizgi (2 px; esli figurun kesik altin bagindan ayri) ve her notada takim renginde ince dis halka; biri vurulunca / kacinca cizgi gider. Ciftin arasinda, hedef halkalari hizasinda bag ilerlemesi icin 2 kucuk nokta (bos halka / dolu takim renkli; birlikte vurulan her ortak nota bir nokta doldurur); bag acilinca noktalar kaybolur (bag gorseli devralir), hata sayaci sifirlayinca bosalir. Degerler `dans_denge` "Sunum: ortak notalar" (varsayim); `ortak_isaret` false eski hal.
- Ust orta: kalan sure + asama (kucuk). Ust koseler: iki takimin puani (kucuk, takim renginde); hatlarin ustune binmez. Asama yazisi orta kutunun altinda, kucuk ve 1,4 sn.
- Hangi hat kimin: hedef halkasi takim renginde; turun ilk 5 saniyesinde her karakterin ustunde "KOL N  SOVALYE / RUH" etiketi, alt ortada tek satir tus ipucu ("Nota halkaya gelince ayni tusa bas" + sekiller); sonra kaybolur.
- Kapanis pozu ve sonuc ekraninda hatlar, halkalar ve rozetler cizilmez.
- Karakter figurleri buyudugu icin figur hucresi 3,2x5,4 yerine 3,84x6,48 px cizilir (`figur_hucre_olcegi` 1,2; varsayim, FPS icin; plandaki karakter hucresi 3,6x6 = 1,125).
- Dunya (taverna, karakterler) ASCII kalir. 12 Aralik: taverna ve figurler biraz aydinlatildi (ortam isigi 0,42 -> 0,56, cift havuzlari 0,55 -> 0,75, figur isigi 1,2 -> 1,38; bloom / bulaniklik yok).
- Ortada taverna (yer tutucu): tahta doseme, ortada yukseltilmis parke dans pisti (pirinc halka, yildiz), arka duvarlarda tas somine (sol) ve sise raflari + tezgah (sag), duvar mesaleleri, yan masalar ve ficilar, ciftlerin ustunde asili fenerler, arkada ve yanlarda seyirci, arka ortada cadi (izler).
- Gorsel metronom: her vurusta pistin kenarindan merkeze dogru daralan halka, mesaleler, fenerler ve hedef halkalari nabiz atar (ustteki vurus noktalari ve BPM yazisi 12 Aralik'ta kalkti).
- 13 Aralik (Emre karari): seyirci figurleri CIZILMEZ (`dans_denge` > `seyirci_goster` false; cicek ve parilti de cikmaz; `seyirci` sinyali ve durumu surer). Eski not: seyirci oldugu gibi kalir (sayi ve davranis ayni); 12 Aralik'ta arka yaydaki iki seyirci ruhlarin hattinin tam arkasina dustugu icin a = +-2,3'ten +-2,75'e kaydi.

## D3. Tuslar ve asamalar
- 1. asama (0-20 sn): yalniz Carpi, Kare, Daire; yavas (~2 vurusta bir nota).
- 2. asama (20-40 sn): + Ucgen ve tutma notalari; daha hizli (~vurus basina).
- 3. asama (40-60 sn): ayni dort tus, en hizli (yarim vurus yuvalari) + seyrek iki tuslu kombolar (~%12, varsayim). Takim karari: kombolar yalniz tek basparmakla basilabilen KOMSU ciftler: Carpi+Kare, Carpi+Daire, Ucgen+Kare, Ucgen+Daire; karsilikli Carpi+Ucgen ve Kare+Daire YOK. Tutarken baska tus notasi seyrek (%30, varsayim) ve yalniz tutulan tusa komsu tus (varsayim).
- Varsayim: 3. asamada yarim vurustaki nota yalniz onceki notanin tusunu tekrarlar ya da komsu tusa gecer (parmak karistiran karsilikli ziplama yok; `yarim_vurus_komsu`).
- Dizi tohumludur (ayni tohum = ayni dizi) ve calinabilir: ayni oyuncuya ardisik iki nota arasi en az 0,286 sn, ayni tus tekrari en az 0,374 sn (varsayim).
- Tempo zamanla dogrusal artar (90 -> 126 BPM); notalar vuruslara (3. asamada yarim vuruslara) oturur.

## D4. Isabet, puan, carpan, bag
- Pencereler: MUKEMMEL +-0,055 sn, IYI +-0,12 sn, disi KACTI (varsayim degerler; 12 Aralik %10 genisledi, eski 0,05 / 0,11). Notaya 0,24 sn'den yakin ama pencere disi basis = KACTI; daha uzak / yanlis tus = YANLIS (bos basis).
- Puan: mukemmel 100, iyi 60, x etkin carpan. Puan ASLA dusmez.
- Takim karari: hata (yanlis tus, kacan nota, bos basis, erken birakilan tutma) yalnizca o oyuncunun carpanini 1'e indirir; karakter tekler (0,45 sn sendeleme); takim bag bonusundaysa bag biter.
- Carpan kisiye ozel: 8 isabet x2, 16 isabet x3, 24 isabet x4 (ust sinir varsayim).
- Skor kartopu (12 Aralik Ali karari): taban esikleri 6 / 12 (taban en cok x3), bag x2, bag dahil toplam en cok x5 (`carpan_tavani`). Hata kurali ayni kalir. Olcum (20 tohum): kusursuz / %20 kaciran 3,67 kat (eski ~6,8), kusursuz / %5 1,45.
- BAG BONUSU: iki es ayni anda carpan bonusundayken (ikisi de x2 ve ustu) her biri 3 isabet daha yaparsa ikisinin carpani 2 katina cikar; biri hata yapana kadar surer (x8'e kadar). Cok belirgin: esler el ele parlayan bag, yerde takim renginde halka ve isik, fenerler takim rengine doner, "BAG BONUSU!" yazisi (kisa), iki esin carpan rozeti takim renginde (12 Aralik: ust panel rozeti ve serit alti "BAG" yazisi kalkti). Yorum (varsayim): bonusa giris isabeti sayilmaz, sonraki 3 isabet sayilir.
- Bag bonusu "ayni anda" vuruslarla dolar (12 Aralik Ali karari): eslerin ayni vurusa dusen notalarini ikisi de isabetle vurmasi bagi doldurur (yukaridaki 'her biri 3 isabet' yorumunun yerine). Uygulama: dizi iki akista ayni ana dusen tek/kombo/tutma notalarini 'ortak' isaretler (esli ve final haric); takim 2 ortak notayi iki esle birlikte isabetle vurunca bag acilir, x2 sarti yok, hata bagi bitirir. Ilk bag ort. ~10 sn. ~~Ortak notalar ekranda isaretli degil (acik soru)~~ 13 Aralik, Emre karari: ortak notalar ekranda isaretli (ince takim renkli bag + dis halka, 2 noktalik bag ilerlemesi; D2). Sayilar varsayim.

## D5. Ek oyun ogeleri (Emre'nin tarifi)
- Esli figur notasi: iki esin seridinde ayni anda, altin halkali ve seritler arasinda altin "FIGUR" bagli nota. Ikisi de vurursa figur pozu (sirayla DONDURME, KALDIRMA, EGILME) ve +300 x ortalama carpan; biri kacirirsa figur bozulur, ikisi de tekler, yalniz kaciranin carpani sifirlanir. 4 figur notasi: 12, 25, 36, 49. sn civari (varsayim).
- Tutma notasi: basili tutuldukca puan akar (40/sn x carpan, varsayim), figur doner; erken birakmak hata (ERKEN); dogru birakis (bitise 0,12 sn kala ya da sonra) bir isabet daha sayilir. 3. asamada seyrek olarak tutarken komsu tusa basilan notalar gelir.
- Seyirci (yalniz gorsel, puana etkisi yok): carpan x3 ve ustu ya da bag bonusunda o tarafin seyircisi tezahurat eder (kupalar havada, pistteki cifte cicek atar); hatadan sonra 1,2 sn sessizlik; 4 sn icinde 3 hata = "BUU!" yuhu (varsayim degerler).
- Final notasi: dort oyuncuya ayni anda tek buyuk nota (Carpi, varsayim). Iki es de vurursa kapanis pozu (sovalye diz coker, ruh ustunde suzulur), +1500, seyirci tezahurat; kacirilirsa "kapanis bozuldu".

## D6. Akis ve puan
- 3 sn geri sayim -> dans (60 sn) -> final notasi ve 3 sn kapanis pozu -> sonuc ekrani (iki takimin skoru, en uzun seri, isabet yuzdesi, kazanan, turnuva puani). Esit skor = BERABERE.
- Turnuva puani: kazanan 5, kaybeden 2; berabere 5-5 (12 Aralik Ali karari).
- Options (herhangi bir kol) duraklatir / devam ettirir. Tur basinda bagli olan bir kol koparsa oyun durur. Sonuc ekraninda Carpi turu yeniden baslatir (her an `[` ya da Turkce klavyede U-umlaut da).

## D7. Kontroller (PS5 DualSense)
| Tus | Sovalye | Ruh |
|---|---|---|
| Carpi / Kare / Daire | Notaya bas (1. asamadan) | Notaya bas |
| Ucgen | Notaya bas (2. asamadan) | Notaya bas |
| Iki komsu tus birlikte | Kombo (3. asama) | Kombo |
| Basili tutma | Tutma notasi | Tutma notasi |
| Options | Duraklat | Duraklat |
Takim karari: yalniz bu dort tus; L1 / R1 / L2 / R2 Olum Dansi'nda kullanilmaz (`girdi.gd`'deki okuma kodu diger oyunlar icin kalir). Sol analog kullanilmaz (karakterler yurumez).

## D8. Denge degerleri (`betikler/dans_denge.tres`)
Hepsi tek kaynakta; koda gomulu deger yok. Takim oynayip ayarlar. 12 Aralik (Emre karari): zorluk %10 azaltildi; parantez icinde eski deger. Yeni degerler varsayim.

| Deger | Baslangic |
|---|---|
| Tur | geri sayim 3 sn; final notasi 60. sn (varsayim); kapanis pozu 3 sn; ilk 4 vurus bos |
| Asamalar | 0-20 / 20-40 / 40-60 sn; tempo 90 -> 126 BPM dogrusal (100 -> 140); nota dusme suresi 1,76 sn (1,6) |
| Tuslar | 1. asama Carpi/Kare/Daire; 2. ve 3. asama + Ucgen; kombo ciftleri X+Kare, X+Daire, Ucgen+Kare, Ucgen+Daire |
| Nota yogunlugu | yuva adimi 1 / 1 / 0,5 vurus; doluluk %40,5 / %64,8 / %55,8 (%45 / %72 / %62); tutma %0 / %16 / %14, 2-3 vurus; kombo %12 (%30); tutarken nota %30 (%50). Olcum (10 tohum, oyuncu basina nota/sn): 0,53 / 0,93 / 1,10; ayni uretecle eski degerler 0,66 / 1,09 / 1,31 -> %20 / %15 / %16 daha seyrek |
| Calinabilirlik | en kisa aralik 0,286 sn (0,26), ayni tus 0,374 sn (0,34), tutma sonrasi 0,33 sn (0,3), figur notasi cevresi 0,55 sn, final oncesi 1,6 sn bos; 3. asamada yarim vurus notasi ayni / komsu tus |
| Pencere | mukemmel 0,055 (0,05), iyi 0,12 (0,11), bos basis siniri 0,24 sn (0,22) |
| Puan | 100 / 60 x carpan; tutma 40/sn x carpan; carpan esikleri 6 / 12 (en cok x3), bag x2, toplam tavan x5 (Ali karari 1, olcumle) |
| Bag | her biri 3 isabet; katsayi 2 |
| Figur / final | figur +300 x ortalama carpan, 1,1 sn poz; final +1500 (Carpi) |
| Seyirci | tezahurat x3 ve ustu ya da bag; sessiz 1,2 sn; yuh 4 sn icinde 3 hata |
| Pozlar | dogru basis pozu en cok 0,34 sn; tekleme 0,45 sn |
| Turnuva | 5 / 2, berabere 5-5 (Ali karari) |
| Ses gecikmesi | elle ayarlanan tek deger, varsayilan 0 sn (Ali karari; kalibrasyon ekrani yok) |
| Kamera | sabit 118 px/m (12 Aralik, eski 96), pist merkezi ekranda y 872 (eski 640); figur olcegi 1,1, ruh olcegi 1,25, figur hucresi x1,2 (FPS icin; Son Savas 1,4) |
| Sunum (12 Aralik) | hat tepesi y 34 px; hedef halkasi pistten 2,65 m; nota opakligi %45 -> %90; parlama 0,22 sn; MUKEMMEL yazisi 0,3 sn; hata halkasi 0,4 sn (hepsi varsayim) |
| Ortak notalar (13 Aralik, Emre karari) | bag cizgisi 2 px, opaklik 0,8 (nota opakligiyla carpilir); dis halka notadan 4 px disarida, 2 px; bag noktasi yaricap 6 px, ara 18 px, opaklik 0,9; `ortak_isaret` true (hepsi varsayim) |
| Titresim | isabet hafif kisa; hata guclu kisa; carpan kademesi, bag, figur, final giderek guclu (siddetler varsayim) |

## D9. Kaan'in yeniden cizecegi gorunumler (simdi yer tutucu ASCII)
- Silahsiz sovalye (takim renginde capraz kusak, pelerin, migfer tuyu) ve ruh: bekleme (tempoyla salinim), 4 tus pozu (Carpi = X kollar, Kare = kare kollar, Daire = bas ustunde halka, Ucgen = tek kol yukari + diz), kombo (iki pozun karisimi), tutma donusu, tekleme, bag (ele uzanma), uc figur (dondurme, kaldirma, egilme), kapanis, zafer, yenilgi. Poz montaji: `--sahne poz_montaj`.
- Taverna: tahta doseme, parke pist ve pirinc halka, tas somine ve ates, sise raflari, tezgah, mesaleler, masa ve tabureler, ficilar, asili fenerler.
- Seyirci (normal / tezahurat / sessiz / yuh) ve cadi.
- Dusen notalar (seffaf, koyu ince konturlu), kombo / tutma / figur / final notalari, hedef halkasi ve halka patlamalari, carpan rozeti (Emirhan'in HUD'u ile birlikte). Tus simgeleri cizilmis sekil (takim karari); yeniden cizilecekse sekil + renk korunur, notalar zemin ustunde okunur kalmali (seffaf ama konturlu).
- Karakter geri bildirimi: takim renginde kisa parlama (kontur + hucre), grilesme + titreme; sprite'a gecilirse ayni iki hal korunur.
- Parcaciklar: mukemmel altin kivilcim (halkada), carpan kademesi kivilcimi, bag halkasi, figur ve kapanis patlamasi, cicekler.

## D10. Emirhan'in baglayacagi sinyaller, ekranlar ve MUZIK
Sinyaller `OlumDansi` dugumunde (ses calinmaz):
`geri_sayim_degisti(kalan)`, `tur_basladi`, `vurus(sayi)`, `asama_degisti(asama)`, `nota_isabet(takim, rol, tus, kalite)` (kombo tusu or. "ucgen+daire"; kalite "mukemmel" / "iyi"), `nota_kacti(takim, rol)`, `yanlis_tus(takim, rol)`, `tutma_basladi(takim, rol)`, `tutma_bitti(takim, rol, basarili)`, `carpan_degisti(takim, rol, carpan)` (etkin carpan, bag dahil), `bag_bonusu_basladi(takim)`, `bag_bonusu_bitti(takim)`, `esli_figur(takim, basarili, tur)`, `final_pozu(takim, basarili)`, `seyirci(takim, durum)`, `takim_kazandi(takim)`, `tur_bitti(sonuc)`, `duraklatildi_degisti(durum)`. Rol 0 sovalye, 1 ruh.

MUZIK: oyunun saati muzik saatidir. `tur_basladi` aninda muzik 0. sn'den baslamali; tempo `denge.bpm(t)` (90 -> 126 BPM dogrusal, `tur_suresi` boyunca), vurus zamanlari `dizi.vuruslar` (sn) ve her vurusta `vurus(sayi)` yayilir. Muzik bu tempo egrisine uymali (ya da tersine: muzik secilirse BPM degerleri ona gore ayarlanir; notalar vuruslara oturdugu icin dizi kendiliginden uyar). Duraklatmada `muzik_t` durur, muzik de durmali. Ses gecikmesi (latency) ayari ve muzikle senkron OLCULMEDI.

Yer tutucu ekranlar (`betikler/dans_arayuz.gd`, 12 Aralik duzeni, bkz. D2): ust koselerde kucuk takim puanlari, ust ortada kalan sure + asama, karakterlerin ustunden dusen notalar ve hedef halkalari, karakter yaninda carpan rozeti, yalniz MUKEMMEL icin kucuk yazi, geri sayim, kucuk asama yazisi, ilk 5 sn karakter ustu "KOL N" etiketleri ve alt ortada tek satir tus ipucu, sonuc paneli (skor, en uzun seri, isabet, turnuva puani), duraklatma yazisi. Ana menu, sahne gecisleri ve ara sahneler bu taslakta YOK. Emirhan icin: HUD'u yeniden yaparken hatlarin (karakterlerin ustu) ve karakterlerin onune kutu koyulmamali; sesler ve titresim sinyalleri degismedi.

## D11. Varsayimlar ve acik noktalar (takim karar verecek)
1. Tur 60 sn, pencereler, puanlar, carpan ust siniri (x4), tutma ve figur sayilari: hepsi varsayim; gercek oyuncuyla denenmedi.
2. ~~Bag bonusu yorumu~~ (12 Aralik Ali karari): bag ayni anda vuruslarla dolar (D4). Eski: ikisi de x2'ye girdikten SONRA her biri 3 isabet. "x2'ye girdikleri an + 3" baska okunabilir.
3. ~~Puan farki~~ (12 Aralik Ali karari, tavan x5 ile 3,67 kat). Eski not: kusursuz cift ~89-100 bin, %20 nota kaciran cift ~13 bin (bag x2 ve x4 ust uste x8 yapiyor). Denge: bag katsayisi ya da carpan ust siniri dusurulebilir.
4. Esli figur basarisizliginda ikisi de tekler ama yalniz kaciranin carpani sifirlanir (tarif). Figur basariliyken bonus, figuru tamamlayan isabetten sonraki carpanla hesaplanir.
5. Final notasi Carpi; final oncesi 1,6 sn bos (varsayim). Final 60. sn'ye en yakin vurusta.
6. ~~Berabere 2-2~~ (12 Aralik Ali karari): berabere 5-5.
7. Tutma notasinin dogru birakisi ayrica bir isabet (seri +1) sayilir; isabet yuzdesinde nota basina bir kez.
8. Pencere disi ama 0,24 sn icindeki dogru tus KACTI sayilir (o nota kacar); daha uzak basis bos basistir (hata). Bu ikisi de carpani sifirlar.
9. Klavye: ayni anda cok tus basiliyken klavye "ghosting" yapabilir; gercek oyun kolla.
10. Gercek kolla his, ses gecikmesi, muzik senkronu ve tarayici performansi OLCULMEDI. Masaustu pencereli olcum (Intel Iris Xe): en kotu sahne (3. asama, iki bag, tezahurat) ~60-63 FPS, 1. asama ~72-78 FPS; figur cizimi darbogaz (figur olcegi 1,4 -> 1,1 indirildi). 12 Aralik (4 tus, sekil simgeler): en kotu sahne ~63 FPS, 1. asama ~82 FPS (sekiller dokudan basilmasaydi arayuz kare basina ~9 ms yiyordu). 12 Aralik (dusen notalar, buyuk karakterler, figur hucresi x1,2): en kotu sahne ~62-67 FPS, 1. asama ~82 FPS; arayuz ~0,7 ms (yan seritlerle ~1-3 ms), figur cizimi yine darbogaz (~9 ms). Figur hucresi x1,125'te (3,6x6) en kotu sahne ~60 FPS.
15. Buyucu (13 Aralik, Emre istegi; yalniz sunum): arka ortadaki ASCII cadi sablonunun yerinde Kaan'in RUH YIYEN BUYUCUSU; oyunun kendi ASCII cizicisiyle (`Figur.buyucu(durum, t)`; `figur.gd`'ye geri uyumlu ek: 5 yeni malzeme enum SONUNDA, iskelet fonksiyonu). Surekli `bekleme`; bag bonusu / basarili esli figur / basarili kapanista `kahkaha`; asama 2 ve 3'e geciste `buyu` (1,6 sn, sonra bekleme). `beslenme` ara sahneler icin (Ali / Emirhan), oyunda kullanilmiyor. `dans_denge` > `buyucu_figur` false = eski sablon. Kahkaha ve buyu kareleri gozle gorulmedi.
14. Piksel efektler (13 Aralik, Emre istegi; yalniz sunum, kural degismedi): `betikler/dans_efekt.gd`, `Efektler` dugumu (karakterlerin ustunde, nota / HUD katmaninin altinda); mukemmel / iyi isabet, kacan nota, carpan kademesi, bag baslangici / bitisi, esli figur, kapanis pozu, seyirci parilti, mesale ve somine alevi. Depodaki CC0 sheet'ler + 2. turda Leira PixelFX'in kendi efektleri (`liste_dans.tsv`, (c) Leira Studio): kacan nota Miss whiff (yazisi "ISKA", rozetin ustunde, olcek 1), carpan Combo chain (rozetin ustunde), mukemmel Critical hit, bag Blessing, esli figur Star rating, kapanis Confetti + Firework burst, mesale Torch. `dans_denge` > `piksel_efekt` false = kapali (`piksel_ates` yalniz alevler). Bilinen kusur: "COMBO" yazisi Ingilizce ve gomulu; mesale alevinin altinda sert kenar.
13. 12 Aralik sunum varsayimlari (gercek oyuncuyla denenmedi): nota opakligi %45 -> %90, hedef halkasinin yuksekligi, hat yerleri ve kamera; uzaktaki notalar turuncu arka duvar ustunde soluk kalabiliyor (opaklik ya da kontur artirilabilir).
11. Taverna ve seyirci yerlesimi, figur yerleri, kamera: varsayim.
12. Zorluk %10 azaltma (12 Aralik) gercek oyuncuyla denenmedi; doluluk x0,9 ve tempo x0,9 birlikte uygulandigi icin nota yogunlugu ~%15-20 dustu (1. asama en cok). Kombo ve tutarken oranlari (%12, %30), komsu tus kurallari varsayim.

---

# Oyun 6: Son Savas - Yapim Plani

Kaynak: Emre'nin tarifi (12 Aralik) ve ayni gunku duzeltmesi: "lavli bir atmosfer istemiyoruz, cember daralmasini bosverelim; dagin ustunde bir tepe; kazan, kazan oldugu ve cemberi pek guzel durmuyor". Su anki hali oynanabilir TASLAK: gorunumler yer tutucu ASCII (Kaan yeniden cizer), ses yok (sinyaller var, Emirhan baglar), menu / ara sahne / sahne gecisi yok. Turnuvanin SON (6.) minigame'i; 3. (Vice City Tatili, puansiz mola bolumu) ve 4. (Hayat Kosusu) taslak olarak tanimli (bkz. "Turnuva sirasi"). "Takim karari" yazanlar kesin (Emre onayladi); "varsayim" yazanlar takim oynayip degistirebilir. Burada yazmayan mekanik eklenmez (Alev Diyari'daki "plana baglilik" kurallari burada da gecerli).

Dosyalar: sahne `sahneler/son_savas.tscn` (ana sahne degil; `Godot --path . res://sahneler/son_savas.tscn`), betikler `betikler/son_savas.gd` (tur akisi, kurallar, kamera, sinyaller, ekran goruntusu araci), `savas_arena.gd` (teras siniri, otlar, sunaklar, nesneler), `dag_olaylari.gd` (dag olaylari: zamanlama, torba, etkiler), `savas_sovalye.gd` (dusus ve geri getirme dahil), `savas_ruh.gd`, `kazan.gd` (sunak; kod adi `kazan` kaldi), `ot.gd`, `arena_nesnesi.gd`, `savas_titresim.gd`, `savas_katmani.gd` (karakter, nesne ve efekt cizimi), `savas_arayuz.gd` (yer tutucu HUD), `savas_malzeme.gd`, golgelendirici `efektler/savas.gdshader`, denge `betikler/savas_denge.tres` (alanlar `savas_denge.gd`), test `betikler/savas_testi.gd`. Ortak dosyada tek degisiklik: `betikler/figur.gd` (geri uyumlu; altin kilic rengi, "sendeleme" / "karistirma" (sunagi muhurleme) / "zafer" / "olum" kilic pozlari ve `savas_pozu()` hizli dovus pozlari. Yalnizca bu durum adlariyla calisir; Alev Diyari ve Golge Mahzeni figurleri degismez).

## S1. Ozet
- Karli bir dag zirvesindeki tapinak terasinda yerel 2v2 (4 kol: cihaz 0 = sovalye 1, 1 = ruh 1, 2 = sovalye 2, 3 = ruh 2; mavi / kirmizi). Tek ekran, tek kamera. Lav YOK (takim karari).
- Iki faz: IKSIR (40 sn) -> 2 sn "DUELLO!" gecisi -> DUELLO (tek raunt). 3 sn geri sayimla baslar, sonuc ekraniyla biter.
- Iksir fazinda ruh ot toplar, sovalye kendi sunaginin basinda ritimle muhurler. Duelloda sovalyeler kilicla dovusur; ruh iksirleri kullanir ve arena nesnelerini rakibe karsi tetikler. Duellonun 15. sn'sinden sonra dag olaylari baslar.
- Terasin kenari ucurumdur; arena daralmaz (takim karari).
- Cani 0'a inen sovalyenin takimi kaybeder. Takim karari: tek raunt.

## S2. Mekan: dag zirvesinde tapinak terasi (takim karari)
- Duzensiz, catlak tas plakalar (Voronoi derzli), uzerinde run parcalari (merkezde iki run halkasi), kar birikintileri ve yosun. Lav ve kor yok.
- Terasin kenari duzensiz ama sinir olarak acik okunur: kenarda beyaz kenar taslari, altinda kayalik ucurum yuzu. Sinir tek fonksiyonla tanimli (`SavasArena.sinir(aci)`; golgelendirici ayni formulu kullanir), ortalama 9 m (varsayim), nokta simetrik (iki taraf esit).
- Dekor: arka tarafta karli kaya sivrileri, kirik sutunlar (carpisir), ruzgarla dalgalanan takim renkli bayraklar. Asagida bulut denizi, uzakta puslu karli zirveler.
- Soguk palet (gri-mavi tas, beyaz kar, puslu gok); takim renkleri, sunaklar, borular ve karakterler one cikar.
- Kamera: iki sovalyeyi her zaman kadrajda tutar; yan yanayken 80 px/birim, en acik 60 (varsayim). Iksir fazinda iki sunak ve tum teras gorunur. Son vurusta yenilene yakinlasir (120, varsayim).

## S3. IKSIR fazi (40 sn)
- 6 ot cesidi: kan cicegi, altin kok, ruzgar otu, simsek yapragi, buz dikeni, ay mantari. Ortak havuz: her cesitten 2 ot terasta. Alinan ot 5 sn sonra BASKA bir yerde yeniden cikar.
- Tarifler (iki takim icin ayni, fazin basindan beri ekranda):
  - CAN = kan cicegi + altin kok
  - HIZ = ruzgar otu + simsek yapragi
  - DONDURMA = buz dikeni + ay mantari
- Ruh: sol analogla ucar. Carpi: 1,5 m icindeki otu alir (en cok 2 ot tasir). Kendi sunaginin yaninda Carpi: tasidigi otlari sunaga birakir. Rakip sunaga ot birakilamaz.
- Sunak (takim karari; eski "kazan"): runlu tas kurban tasi, ustunde "SUNAK" yazar. Bir tarifin iki otu da ustundeyse 2 sn "islenir", iksir sisesi tablada belirir ve sunaktan takim renginde isik sutunu yukselir. Runler takim renginde parlar. Her iksirden takim basina en cok 1. Yanlis ya da fazla otlar sunakta bekler (iksir yapmaz, HUD'da "fazla").
- Sovalye sunagin basinda durur, yurumez. Her 0,8 sn'de bir ritim halkasi sunagin kenarina iner; halka degerken Carpi = iyi muhurleme (kilic kabzasiyla sunaga vurus; +-0,12 sn, varsayim). Her vurusta yalnizca ilk basis sayilir. Mekanik eski "karistirma" ile birebir ayni; yalnizca adi ve gorunusu degisti.
- Muhurleme kalitesi = iyi vurus / gecen vurus (0..1). Iksir gucu = 1,0 + 0,3 x kalite (1,0 - 1,3). HUD'da kalite cubugu ve carpan.
- Faz bitince islenmekte olan iksir hazir sayilir (varsayim). Sonra 2 sn "DUELLO!" gecisi: sovalyeler terasin iki yanina yurur.

## S4. DUELLO
12 Aralik: Emre "dovus yavan, karakterler kutuk gibi" dedi; duello hizli tempoya cekildi. Sayilarin hepsi VARSAYIM (takim oynayip ayarlar), uc yeni hamle (atilma, yuklu agir vurus, bag hamlesi) TAKIM KARARI. Mekan degisikligi bu bolumu degistirmedi.
- Sovalye: sol analogla 8 yonlu kosu, 6,5 m/sn, aninda hizlanir, ekrana gore. Kostugu yone hizla doner; dururken 9 m icindeki rakibe doner (dovus durusu). Rakip 70 derece ve 2,6 m icindeyse savurus ona doner (yonelme yardimi, varsayim).
- Girdi tamponu 0,12 sn: bir eylem bitmeden basilan Carpi / Kare / R2 eylem bitince calisir.
- Carpi (kisa basis) = hafif vurus: hazirlik 0,08, etkin 0,08, toparlanma 0,16 sn; etkin evrede 0,6 m ileri adim (rakibin icine girmez). Menzil 1,7 m, onde +-60 derece. Hasar 4, itme 1 m, vurulan 0,18 sn sendeler. Isabet ettiyse toparlanma parry ya da atilmayla iptal edilebilir. Isabette 0,05 sn kisa duraksama, sarsinti, iki kola titresim.
- Carpi basili (takim karari) = yuklu agir vurus: 0,13 sn'den uzun basis yuklemeye gecer (kilic kor gibi parlar ve titrer, yuruyus %45). 0,35 sn'de yuk dolar; birakinca (ya da 0,8 sn'de kendiliginden) 0,07 sn sonra vurur: 2,2x hasar, menzil 2,1 m, +-70 derece, 0,9 m ileri adim, 3 m itme, 0,35 sn sendeleme. 0,35 sn'den once birakilirsa hafif vurus gecikmesiz cikar. NORMAL parry'yi kirar (savunan yari hasar alir, 0,5 sn sendeler, "PARRY KIRILDI!"); yalnizca MUKEMMEL parry durdurur. Yuklenirken vurulan sovalyenin yuku bozulur. Kare yuku birakip parry'ye, R2 atilmaya gecer. Isabette 0,10 sn duraksama, daha guclu sarsinti.
- R2 (takim karari) = atilma: 0,18 sn'de 4 m, cubuk yonune (cubuk yoksa baktigi yone). Ilk 0,15 sn kilic, arena nesneleri ve dag olaylarina dokunulmaz; 0,9 sn bekleme. Atilma terasin kenarindan da cikarabilir (ucuruma duser, S7). Atilma bittikten sonraki 0,15 sn icinde baslayan hafif vurusun hazirligi 0,03 sn (atilma vurusu). Toz izi ve 2-3 hayalet goruntu.
- Kare = parry: 0,20 sn pencere, sonra 0,35 sn bekleme. Pencerede gelen hafif vurus hasar vermez; saldiran 0,3 sn sendeler.
- Mukemmel parry (pencerenin ilk 0,08 sn'si): zaman 0,25 sn %30, savunanin 1,5 sn icindeki ilk vurusu +%50; saldiran 0,6 sn sersem. Agir vurusu da durdurur.
- Bag hamlesi (takim karari): her takimin 0-100 bag gostergesi var (can cubugunun altinda). Dolum: hafif isabet +10, agir isabet (parry kirma dahil) +20, parry +12, mukemmel parry +30, ruhun arena nesnesi rakibe isabet +10, iksir kullanimi +8. Gosterge dolu ve ruh sovalyeye 3 m icindeyse Kare + Carpi (0,12 sn icinde birlikte) = bag hamlesi: 0,3 sn hazirlik (ruh sovalyeye akar, kilic takim renginde, kisa yavas cekim %40 / 0,2 sn), sonra 3,2 m yaricapta donerek savurus: 3x hafif hasar, 4 m itme. Parry'lenemez, atilmayla kacilir. Gosterge sifirlanir. Ruh uzaktaysa hamle cikmaz, "RUH UZAKTA" yazisi; gosterge dolu kalir.
- Sersem en cok ~0,7 sn (mukemmel parry 0,6). Can tokmaginin sersemi (0,8 sn, S6) degistirilmedi.
- Can 100. Can iksiri en cok 130'a cikarir.
- Pozlar: dovus durusu, hizli kosu, hafif vurus (gerilme / savurma / takip), agir yukleme ve agir vurus, atilma, parry, yonlu sendeleme, bag hamlesi, sersem (yildizlar), olum, zafer, muhurleme. Pozlar arasi 0,06 sn yumusak gecis.
- Efektler (yer tutucu): hafif / agir / bag icin farkli kilic izleri, isabet kivilcimi, agir ve bag icin yer dalgasi, yukleme parcaciklari, atilmada hayalet goruntu ve toz (karli zeminde kar tozu), bag dolunca sovalye ile ruh arasinda parlayan bag cizgisi.

## S5. Ruh (duelloda) ve iksirler
- Serbest ucus (teras + ucurum ustu, merkezden en cok 10,5 m, varsayim). Takim karari: iksirler duelloda her an kullanilabilir.
- R2: secili iksiri degistirir. Kare: secili iksiri kullanir. Tek kullanimlik.
- Menzil 3 m: CAN ve HIZ icin ruh kendi sovalyesine, DONDURMA icin rakip sovalyeye 3 m icinde olmali; degilse bos "puf" (iksir harcanmaz). Ucurumdan dusmekte olan sovalyeye iksir verilemez.
- Etkiler (iksir gucuyle carpilir, 1,0 - 1,3): CAN +30 can (ust sinir 130); HIZ 6 sn kosu ve saldiri %30 hizli; DONDURMA rakip 4 sn %45 yavas (buz hucreleri).
- Carpi: 2 m icindeki en yakin arena nesnesini tetikler (S6).

## S6. Arena nesneleri (yalnizca bu uc nesne)
Takim karari: mekanikler eski uc nesneyle ayni, gorunusleri dag temasina gore degisti. Hepsi ortak; her biri tetiklendikten sonra 9 sn bekler (iki takim icin de). Yalnizca tetikleyenin RAKIP sovalyesini etkiler; uyari ve etki tetikleyenin takim renginde. Nesnenin ustunde bekleme sayaci.

| Nesne (eski ad) | Kac tane | Davranis |
|---|---|---|
| Ruzgar borusu / boynuzu (alev kovani) | 4, kenarda tas kaide ustunde pirinc boynuz | 0,7 sn uyari (yerde tarama, kaide agzi parlar), sonra iceri dogru 6 m x 1,5 m sert esinti seridi 1 sn. Icindeki rakip bir kez 15 hasar ve serit yonunde ~1,5 m itme (varsayim). |
| Can tokmagi (zincirli sarkac) | 1 hat, merkezden gecer; iki direk arasinda gerili halat | Iki direkten biri tetikler. 0,8 sn uyari, sonra tapinak cani hat boyunca 0,9 sn'de gecer (ses dalgasi halkalari). Carptigi rakip 8 hasar, 2,5 m itme, 0,8 sn sersem. |
| Buz dikenleri (diken plakasi) | 3 bolge (merkez + 2) | Hemen 4 sn buz sivrileri cikar. Ustundeki rakip %40 yavas, 4 hasar/sn. |

## S7. Ucurum (takim karari; eski "daralan arena" ve lav kaldirildi)
- Arena hic daralmaz. Terasin kenari ucurumdur: yuruyerek, atilarak ya da bir itmeyle (kilic, agir vurus, bag hamlesi, ruzgar borusu, can tokmagi, kaya, ruzgar) kenardan cikan sovalye duser.
- Kenar uyarisi: sovalye kenara 1,3 m'den yakinsa o kesimde zemin kenari takim renginde parlar ve sovalyenin kolu hafif titrer (varsayim).
- Dusme: 25 hasar (varsayim). Sovalye 0,45 sn'de ucurumda kaybolur; sonra ruh onu 0,75 sn'de isikla geri tasir ve kendi tarafinda merkezden 1,6 m uzaga indirir (toplam ~1,2 sn). Indikten sonra 1 sn dokunulmaz (yanip sonen halka; varsayim). Dusus sirasinda sovalye vurulamaz, itilemez, iksir alamaz.
- Dusme hasari cani 0'a indirirse sovalye geri getirilmez, takimi kaybeder.
- Geri getirme ruhun eylemine baglidir (12 Aralik Ali karari, Denetim #01): sovalye duserken ruh ona 3 m icindeyse ve Carpi'ya basarsa hizli kurtarir (dusme hasari 15, geri getirme kisa); basmazsa ya da uzaksa yukaridaki degerler (25). Uygulama: dususte aninda 15 hasar, 0,45 sn pencere ('[X] YAKALA!'); ruh yetisirse 0,35 sn'de geri getirir, yetisemezse pencere kapaninca +10. Pencerede ruhun Carpi'si nesne tetiklemez. Sayilar varsayim.
- Inis dokunulmazligi sovalyenin ilk eylemiyle (vurus, parry, atilma, bag) biter (12 Aralik Ali karari, Denetim #01).

## S8. Dag olaylari (takim karari; degerler VARSAYIM)
- Duellonun 15. sn'sinde ilk olayin uyarisi gelir. Aralik 9 sn'den baslar, 60 sn icinde dogrusal olarak 4 sn'ye iner. Her olaydan once 1 sn uyari (yerde isaret + kisa yazi + hafif titresim).
- Dort olay: ruzgar, yildirim, kaya dusmesi, buzlanma. Sira tohumlu bir torbadan gelir (dordu de bir kez cikmadan tekrar yok, torbalar arasinda ust uste ayni olay yok); ayni tohum = ayni sira. Iki takim icin adil: konumlar iki sovalyeye simetrik ya da sirayla secilir.
- Ruzgar: 2,5 sn boyunca iki sovalyeyi ayni yone 2,2 m/sn surukler; bu yondeki itmeler en cok +%50 uzar. Ekranda teras ustunde akan beyaz ruzgar cizgileri, bayraklar ve kar ruzgar yonune doner.
- Yildirim: uyarida bir sovalyenin yakininda (en cok 0,9 m sapma) sari halka; carpinca 1,6 m icindeki sovalyeler 14 hasar ve 0,5 sn sersem. Hedef takim sirayla degisir. Beyaz parlama 0,18 sn.
- Kaya dusmesi: uyarida kayanin gececegi serit isaretlenir ("KAYA!"); sonra 0,8 m yaricapli kaya teras boyunca 13 m/sn yuvarlanir. Carptigi sovalye (takim basina bir kez) 10 hasar ve 2,5 m itme.
- Buzlanma: merkezden en cok 6 m uzakta 3 m yaricapli buz bolgesi, 8 sn surer, ayni anda en cok 2. Buzda sovalye kayar (hiz istenene yavasca yaklasir) ve itmeler %60 uzar.
- Atilmanin dokunulmazligi (ilk 0,15 sn) ve inis dokunulmazligi olaylardan korur.
- Dag olaylari son cani alamaz (12 Aralik Ali karari): olay hasari, olayin itmesiyle dusus ve ruzgar/buz suresince kenardan dusus sovalyeyi en az 1 canda birakir; son darbeyi oyuncular vurur.
- HUD: ust ortada "SIRADAKI: <OLAY>" ve kalan saniye; olay sirasinda "DAG OLAYI <AD>".

## S9. Bitis
- Cani 0'a inen kaybeder (kilic ya da olumcul dusus; dag olayi son cani alamaz, S8). Ayni karede ikisi de 0'a inerse ANI OLUM (12 Aralik Ali karari, Denetim #01): ikisi 1 canla kalir, ilk kilic isabeti kazanir (tek raunt istisnasi, yalniz beraberlikte). Ani olumde yalniz kilic isabeti oldurur; olay, nesne ve dusus oldurmez, CAN iksiri kullanilamaz, baslangicta 0,6 sn koruma (varsayim, Ali onayi bekleniyor).
- Ayni karede iki kilic vurusu birbirine denk gelirse kiliclar seker, hasar yok; ikisi de kisa sendeler (12 Aralik Ali karari, Denetim #01).
- Son vurus: 0,8 sn agir cekim (zaman %25, varsayim) ve kamera yakinlasmasi; sure gercek zamanla sayilir, oyun asla donmaz. Sonra sonuc ekrani (kazanan, canlar, duello suresi); Carpi yeniden baslatir.
- Can %30'un altina inince kalp atisi titresimi ve o tarafta ekran kenarinin harf hucreleriyle kizarmasi.
- Options (herhangi bir kol) duraklatir / devam ettirir; tur basinda bagli bir kol koparsa oyun durur.

## S10. Guclu kilic
- Takim karari: onceki minigame'lerin toplam puaninda ONDE olan takimin kilici fazla vurur. Esitse kimse. 12 Aralik Ali karari: %15 -> %8-10 (botlarda %15 2'ye 1 kazandiriyordu; deger olcumle secilir, hedef ~%57-60).
- Disaridan `SonSavas.onceki_puanlar = [mavi, kirmizi]` (export) verilir; turnuva akisi henuz yok, simdilik elle ya da `--guclu 0|1` ile.
- Gorunus: altin, daha uzun, parlayan kilic; HUD'da "GUCLU KILIC +%8" rozeti.

## S11. Kontroller (PS5 DualSense)
| Tus | Sovalye (iksir) | Ruh (iksir) | Sovalye (duello) | Ruh (duello) |
|---|---|---|---|---|
| Sol analog | - (sunak basinda) | Ucus | Kosu | Ucus |
| Carpi | Muhurle (ritim) | Ot al / kendi sunagina birak | Kilic (kisa: hafif; basili tut: yuklu agir vurus) | Arena nesnesini tetikle |
| Kare | - | - | Parry | Secili iksiri kullan |
| R2 | - | - | Atilma | Iksir sec |
| Kare + Carpi | - | - | Bag hamlesi (gosterge dolu, ruh 3 m icinde) | - |
| Options | Duraklat | Duraklat | Duraklat | Duraklat |

Ilk 5 sn her fazin tus ipuclari ekranin altinda. Klavye duzeni Alev Diyari ile ayni (`betikler/girdi.gd`).

## S12. Denge degerleri (`betikler/savas_denge.tres`)
Hepsi tek kaynakta; koda gomulu deger yok. "VARSAYIM" isaretliler tarifte olmayan ya da "varsayim" denen degerler.

| Deger | Baslangic |
|---|---|
| Teras | ortalama yaricap 9 m, duzensiz kenar (harmonikler + 24 aynali ofset), kenar seridi 0,45 m; ruh alani 10,5 m; sunaklar merkezden 7 m, carpisma 0,8 m (hepsi varsayim) |
| Tur | geri sayim 3 sn, iksir 40 sn, gecis 2 sn, ipucu 5 sn |
| Otlar | cesit basina 2, yeniden cikma 5 sn, alma 1,5 m, tasima 2, sunaga birakma 1,9 m (varsayim), isleme 2 sn; otlar merkezden en cok 7 m (varsayim) |
| Muhurleme | ritim 0,8 sn, tolerans +-0,12 sn (varsayim), guc 1,0 - 1,3 |
| Sovalye | 6,5 m/sn, donus 22/sn, can 100 (ust sinir 130), girdi tamponu 0,12 sn |
| Hafif kilic | 0,08 / 0,08 / 0,16 sn; 0,6 m ileri adim; 1,7 m; +-60 derece; 4 hasar; 1 m itme; 0,18 sn sendeleme; savururken kosu %35 |
| Agir vurus | tutma esigi 0,13 sn, yuk 0,35 sn, en cok 0,8 sn, yuklerken %45 yuruyus; 0,07 / 0,10 / 0,30 sn; 2,2x hasar; 2,1 m, +-70 derece; 0,9 m adim; 3 m itme; 0,35 sn sendeleme; parry kirma: yari hasar, 0,5 sn sendeleme |
| Atilma | 0,18 sn, 4 m, dokunulmaz 0,15 sn, bekleme 0,9 sn; atilma vurusu penceresi 0,15 sn, hazirlik 0,03 sn |
| Parry | pencere 0,20, bekleme 0,35, saldirani sendeletme 0,3 sn |
| Mukemmel parry | ilk 0,08 sn; 0,25 sn %30 zaman; 0,6 sn sersem; +%50, 1,5 sn |
| Bag hamlesi | gosterge 100; hafif +10, agir +20, parry +12, mukemmel +30, nesne +10, iksir +8; ruh 3 m; kombo 0,12 sn; 0,3 / 0,12 / 0,35 sn; 3,2 m; 3x hasar; 4 m itme; 0,45 sn sendeleme; yavas cekim %40, 0,2 sn |
| Duraksama (hit-stop) | hafif 0,05, agir 0,10, bag 0,14 sn |
| Iksir | menzil 3 m; can +30; hiz %30, 6 sn; dondurma %45, 4 sn |
| Nesneler | tetik 2 m, bekleme 9 sn; ruzgar borusu 0,7 / 1 sn, 6 x 1,5 m, 15 hasar, itme 1,5 m / 0,22 sn (varsayim); can tokmagi 0,8 sn uyari, 0,9 sn gecis (varsayim), 8, 2,5 m, 0,8 sn; buz dikenleri 4 sn, %40, 4/sn |
| Ucurum | dusme 25 hasar, dusus 0,45 sn, geri getirme 0,75 sn, inis merkezden 1,6 m, inis dokunulmaz 1 sn, kenar uyarisi 1,3 m (hepsi varsayim) |
| Dag olaylari | ilk 15. sn; aralik 9 -> 4 sn, 60 sn'de; uyari 1 sn; ruzgar 2,5 sn, 2,2 m/sn, itme +%50; yildirim 1,6 m, 14 hasar, 0,5 sn sersem, sapma 0,9 m, parlama 0,18 sn; kaya 0,8 m, 10 hasar, 2,5 m itme, 13 m/sn, yol sapmasi 4 m; buz 3 m, 8 sn, en cok 2, kavrama 2,4/sn, itme x1,6, merkezden en cok 6 m (hepsi varsayim) |
| Bitis | agir cekim 0,8 sn, %25 (varsayim), dusuk can %30 |
| Guclu kilic | +%8 (carpan 1.08; botlarda bonuslu taraf %58) |
| Kamera | 80 - 60 px/birim, son vurus 120 (varsayim); sarsinti isabet 5, agir 12, bag 16, yildirim 12, kaya 9, dusme 8, digerleri 11 / 10 / 14 px (varsayim) |
| Titresim | isabet, parry, mukemmel, muhurleme, iksir, nesne, kalp atisi; atilma, yuk dolu, agir, parry kirildi, bag doldu, bag hamlesi; kenar (surekli, zayif), dusme (guclu), dag olayi isabeti, dag olayi uyarisi (hafif) (siddetler varsayim) |
| Gorunus (cizim) | sunak boyu 1,3 m, sutunlar, kaya sivrileri, uzak zirveler, bulut derinligi 3,4 m, bayrak direkleri, hafif esinti (varsayim) |

Kaldirilan degerler: `daralma_baslangici`, `daralma_suresi`, `arena_en_kucuk`, `daralma_uyarisi`, `lav_hasari`, `lav_hiz_carpani`, `titresim_lav`.

Bot olcumu (savas_testi 25, dag olaylari acik, iksirsiz durmadan saldiran botlar): duello ortalama ~25 sn. Insanlarin iskalari ve can iksiri ile hedef 30-50 sn; ilk gercek oyunda ayarlanmali.

## S13. Kaan'in yeniden cizecegi gorunumler (simdi yer tutucu ASCII)
- Sovalye (kilic-kalkanli figur): muhurleme (kabzayla sunaga vurus), parry, sersem, olum (simdi diz cokme pozu), zafer; altin guclu kilic; hizli dovus pozlarinin hepsi (S4).
- Dusus ve geri getirme: ucuruma kayip dusme, ruhun isikla geri tasimasi (simdi takim renginde hayalet iz ve halka), inis dokunulmazlik halkasi.
- Ruh (Alev Diyari figuru) ve tasidigi otlar; 6 ot; 3 iksir sisesi.
- Sunak: runlu tas kurban tasi, "SUNAK" yazisi, ustte iksir siseleri, takim renginde isik sutunu, parlayan runler.
- Ruzgar borusu (tas kaide + pirinc boynuz, esinti), can tokmagi (iki direk, halat, tapinak cani, ses dalgalari), buz dikenleri (inik / cikik).
- Teras: catlak tas plakalar, run parcalari ve halkalari, kar ve yosun, kenar taslari, ucurum yuzu, kaya sivrileri, kirik sutunlar, bayraklar, bulut denizi, uzak zirveler.
- Dag olaylari: ruzgar cizgileri ve savrulan kar, yildirim uyari halkasi / simsek / parlama, yuvarlanan kaya ve iz, buz bolgesi ve parilti.
- Parcaciklar: kilic izi, isabet ve parry kivilcimi, mukemmel parry patlamasi, iksir parcaciklari, buz hucreleri, ot alma / birakma, sunak run kivilcimlari, kar tozu.

## S14. Emirhan'in baglayacagi sinyaller ve ekranlar
Sinyaller `SonSavas` dugumunde (ses calinmaz):
`geri_sayim_degisti(kalan)`, `faz_degisti(faz)` ("iksir" / "gecis" / "duello" / "son_vurus" / "sonuc"), `ot_alindi(takim, cesit)`, `ot_kazana_atildi(takim, cesit)` (sunaga birakildi), `iksir_hazir(takim, tur)` (tur: "can" / "hiz" / "dondurma"), `karistirma(takim, isabet)` (muhurleme vurusu), `duello_basladi`, `kilic_savruldu(takim)`, `kilic_isabet(vuran, hasar)`, `parry(takim, mukemmel)`, `iksir_kullanildi(takim, tur)`, `iksir_bos(takim)`, `nesne_uyari(tur)`, `nesne_tetiklendi(takim, tur)`, `nesne_isabet(takim, tur)` (takim = etkilenen sovalye; tur: "ruzgar_borusu" / "can_sarkaci" / "buz_dikeni"), `ucurumdan_dustu(takim)`, `geri_getirildi(takim)`, `dag_olayi_uyari(tur)`, `dag_olayi(tur)`, `dag_olayi_isabet(takim, tur)` (tur: "ruzgar" / "yildirim" / "kaya" / "buz"), `dusuk_can(takim)`, `son_vurus(kazanan)` (2 = berabere), `takim_kazandi(takim)`, `tur_bitti(sonuc)` (sozluk: kazanan, metin, can), `duraklatildi_degisti(durum)`.
Hizli dovus: `atilma(takim)`, `agir_yukleniyor(takim)`, `agir_vurus(takim, isabet)`, `parry_kirildi(takim)`, `bag_doldu(takim)`, `bag_hamlesi(takim, isabet)`. `kilic_savruldu` etkin evrenin basinda (hafif, agir, bag) yayilir.
Kaldirilan sinyaller: `arena_daralmaya_basladi`, `lavda(takim, icinde)`.

Yer tutucu ekranlar (`betikler/savas_arayuz.gd`): ustte iki takim paneli (iksir fazinda muhurleme kalitesi, tarifler, sunak icerigi ve durum; duelloda can cubugu, bag gostergesi, atilma beklemesi, iksir yuvalari, etkiler ("BUZDA", "KORUNUYOR", "SERSEM" vb.), guclu kilic rozeti), ust ortada sure kutusu (iksir suresi; duelloda siradaki dag olayi ve kalan saniye ya da suren olayin adi), geri sayim, "DUELLO!" gecisi, mukemmel parry cercevesi, dusuk can kenar kizarmasi, sonuc paneli, ilk 5 sn tus ipuclari, duraklatma yazisi. Nesne beklemeleri dunyada nesnenin ustunde.

Ara sahne noktasi: sonuc ekrani (`tur_bitti`) turnuvanin sonu. Final / toren ara sahnesi ve sahne gecisi Emirhan'in; bu taslakta YOK.

## S15. Varsayimlar ve acik noktalar (takim karar verecek)
1. ~~Puan~~ (12 Aralik Ali karari): Son Savas'i kazanan turnuvayi kazanir; onceki puanlar yalnizca guclu kilici (S10, +%8) belirler. Sonuc metni kazanan TAKIMI (sovalye ve ruhu) yazar; son metin Emirhan'in.
2. `onceki_puanlar` disaridan elle veriliyor; 4. (Hayat Kosusu) minigame puaninin aktarimi tanimli degil (3. Vice City Tatili puansizdir) (Alev Diyari acik nokta 3). 5. oyun Olum Dansi'dir.
3. Iksir fazi bitince islenmekte olan iksir hazir sayiliyor (varsayim).
4. Ruh ucurumun ustunde de ucabiliyor, cezasi yok (merkezden 10,5 m, varsayim).
5. Dusme hasari 25, geri getirme ~1,2 sn ve 1 sn inis dokunulmazligi varsayim (yakin ruhla daha az, S7). Sovalye yuruyerek de kenardan dusebilir (Ali 12 Aralik: boyle kalir) (kenar uyarisi var); "yuruyerek dusulmesin, yalnizca itmeyle" istenirse kucuk degisiklik.
6. Dag olaylarinin butun sayilari varsayim (S8). Olaylar takim tutmaz; yildirim hedefi sirayla iki takima gider.
7. Can tokmaginin gecis suresi (0,9 sn) ve carpma eni tarifte yok (varsayim). Iki direk ekranda ust uste gorundugu icin halat ekranda dikey bir cizgi gibi duruyor; Kaan cizerken ya da direkler yer degistirerek duzeltilebilir.
8. Buz dikenleri uyari vermeden hemen cikar (eski diken plakasi gibi); boru ve tokmagin uyarisi var.
9. Ot "buz dikeni" ile nesne "buz dikenleri" ayni adi tasiyor; karisirsa birinin adi degismeli (takim karari).
10. Olum pozu simdilik diz cokme pozu + yere dusen kilic; Kaan ayri bir yikilma pozu cizebilir.
11. Gercek kolla oynanis hissi, titresimin elde hissi ve tarayici performansi olculmedi. Masaustu pencereli olcum, en kotu sahne (butun nesneler + 4 olay): ~64 FPS.
12. Hizli dovus sayilarinin hepsi varsayim; hafif hasar 4 bot olcumune gore secildi, insanla dogrulanmadi.
13. Bag hamlesi Kare + Carpi ile (0,12 sn icinde). Bag doluyken Kare'ye once basilirsa 0,12 sn icinde gelen Carpi parry'yi bag hamlesine cevirir (varsayim).
14. Buz dikenlerinin hasari bag gostergesine sayilmaz (varsayim). Atilmanin dokunulmazligi diken hasarini da onler.
15. Can tokmaginin sersemi 0,8 sn (tarifte); "sersem en cok ~0,7" hedefinin disinda birakildi.

---

# Oyun: Duello - Yapim Plani

Kaynak: Emre'nin tarifi (13 Aralik): "hikayeden bagimsiz duello oyununu bastan yaziyorum". Klasik modun dort oyunundan biri. Eski "Oyun 6: Son Savas" bolumu ve dosyalari bu oyundan etkilenmez (ikisi ayri sahne). Su anki hali oynanabilir ve cilali TASLAK: gorunumler yer tutucu (Kaan'in yeni ASCII sovalyesi ve ruh cizimi kullanilir; pozlar, arena ve efekt yerlesimi Claude'un taslagi, son sanat Kaan'in), ses yok (sinyaller var, Emirhan baglar), menu / lobi / sahne gecisi yok. "Takim karari" yazanlar kesin (Emre'nin tarifi); "varsayim" yazanlar takim oynayip degistirebilir. Burada yazmayan mekanik eklenmez (Alev Diyari'daki "plana baglilik" kurallari burada da gecerli).

Dosyalar: sahne `sahneler/duello.tscn` (ana sahne degil; `Godot --path . res://sahneler/duello.tscn`; kok `Duello`, cocuklar `Zemin`, `Karakterler`, `Efektler`, `Arayuz`), mantik `betikler/duello.gd` (tur akisi, sim, isabet cozumu, kamera, sinyaller, ekran araci; basindaki yorum sunum sozlesmesidir), `duello_arena.gd`, `duello_sovalye.gd`, `duello_ruh.gd`, `duello_mermi.gd` (alev topu), `duello_titresim.gd`, `duello_bot.gd` (yalniz test / ekran araci), sunum `duello_figur.gd` (pozlar ve mikro animasyon), `duello_katmani.gd` (`karakter_katmani.gd`'yi genisletir), `duello_efekt.gd` (piksel sprite efekt havuzu), `duello_zemin.gd` + `duello_malzeme.gd` + `efektler/duello.gdshader` (tas arena), `duello_arayuz.gd` (yer tutucu HUD, `arayuz_stil.gd` gotik stili), denge `betikler/duello_denge.tres` (alanlar ve varsayilanlar `duello_denge.gd`), test `betikler/duello_testi.gd`, olcum `betikler/duello_olcumu.gd`, piksel efektler `efektler/piksel/` (`liste.tsv` kare bilgisi ve kaynaklar). Ortak dosyalarda degisiklik YOK.

## DU1. Ozet (takim karari)
- Battlerite / Brawlhalla turunde (yalniz tur ve tempo referansi), cok hizli, bol yetenekli yerel 2v2 arena dovusu. Tek ekran, sabit kamera. Kollar: cihaz 0 = mavi sovalye, 1 = mavi ruh, 2 = kirmizi sovalye, 3 = kirmizi ruh.
- Arenada kullanilabilir nesne YOK; yalniz kolonlar. Arena tastan, "cok da buyuk degil".
- Dort oyuncunun da cani var. Bir takimin ikisi de dusunce raundu rakip alir. 2 raunt; 1-1 olursa 3. raunt.
- Gorsel yon (Emre): karakterler ve arena ASCII; efektler GERCEK PIKSEL SPRITE olarak ustune basilir (Emre'nin Leira PixelFX uygulamasindaki CC0 efektler; `CREDITS.md`). Bu, "0. Gorsel yon"a bu oyun icin bilincli istisnadir.
- Animasyon sarti (Emre): "kutuk gibi hissettirmesin", butun hareketlerde mikro animasyon.

## DU2. Sovalye (takim karari: kombo, stamina, dash, ziplama, tekme; sayilar varsayim)
- Sol analog: kosu 7,5 m/sn. Can 260 (13 Aralik 3. tur; once 180). Stamina 150; harcadiktan 0,45 sn sonra 45/sn dolar (13 Aralik Emre: iki kez guclendirildi; ilk 100 / 0,6 / 30, can 140). Stamina yetmezse hamle cikmaz ("YORGUN").
- Kare = 3'lu kombo: hasar 8 / 8 / 15, stamina 10 / 10 / 16; ucuncu vurus bitiricidir ve 3,5 m iter. Sonraki vurus icin pencere 0,35 sn. Menzil 1,9 m, +-65 derece; yakin rakibe yonelme yardimi.
- Daire = dash: 0,15 sn'de 5 m, ilk 0,12 sn dokunulmaz, stamina 22, bekleme 0,4 sn. Dash bitiminden 0,2 sn icinde Kare = dash vurusu (Claude'un ek fikri).
- Carpi = ziplama: 0,5 sn, tepe 1,6 m, stamina 8; alev toplari alttan gecer. Havada Kare = dalis vurusu: inis noktasinda 2,2 m alan, 12 hasar (Claude'un ek fikri).
- Ucgen = tekme: 5 hasar, 5,5 m geri itme, stamina 18, bekleme 1 sn. Itilen oyuncu kolona / duvara carparsa +8 hasar ve 0,6 sn sersem (carpma Claude'un ek fikri).
- Kilicin etkin karesi alev topuna denk gelirse top geri seker (sahiplik gecer, hiz x1,2; Claude'un ek fikri). Sektirilen top 0,25 sn baska topla carpismaz.
- 13 Aralik (Emre karari; butun sayilar varsayim, `duello_denge.gd`, yalniz bot-bot olculdu):
  - R1 = BLOK / PARRY: 0,28 sn pencere, stamina 12, bekleme 0,55 sn; pencerede kilic, hucum, tekme, kaldiran tekme, dalis ve kilic dalgasi hasar vermez, alev topu geri seker (sahiplik gecer). Ilk 0,10 sn MUKEMMEL PARRY: saldiran sovalye 0,5 sn sendeler, top x1,5 hiz ve x1,25 hasarla doner, 24 stamina iade, bekleme sifirlanir. Buyuk patlama bloklanamaz.
  - HUCUM: dash bitiminden 0,2 sn icinde Kare, 5,5 m ve +-50 derece icindeki en yakin dusmana kilitlenip kayar ve vurur (8 hasar, stamina 16); kolon / duvardan gecmez; hedef 1,6 m'den yakinsa ya da yoksa eski dash vurusu. 2. vurus sayilir.
  - KOMBO DALLARI (2. vurustan sonra kombo penceresinde): Ucgen = havaya kaldiran tekme (6 hasar, hedef 0,55 sn havada ve sersem; ruh kalkmaz, yalniz sersemler), Carpi = sicrayip dalis (stamina 20, sonra mevcut dalis). Kare yine bitirici.
  - L1 = KILIC DALGASI (yeni skill): stamina 45, bekleme 6 sn; one dogru 4,6 m giden 2,2 m eninde kesik, 18 hasar, 3 m itme; her dusmana bir kez vurur, dusman alev topunu keser, bloklanir, kalkan emer, ziplayan ustunden gecer.
  - AGIR VURUS (13 Aralik, Emre karari; sayilar varsayim, `agir_*`): yeni tus yok, KARE BASILI. Kisa basis kombo olarak gecikmesiz cikar; 0,15 sn basili kalinca yukleme (0,4 sn, yuruyus %40; dolunca ya da birakinca vurur; 0,1 sn'den once birakilirsa iptal, kombo surer; erken birakma hasari %60'tan baslar). 26 hasar, stamina 30, 2,3 m, +-45 derece, 3 m itme, 0,4 sn sendeleme, toparlanma 0,35 sn. Normal blogu kirar (yari hasar + sendeleme), mukemmel parry durdurur; yuklenirken hasar yuku bozar; dash / ziplama / blok iptal eder. Sinyaller `agir_yukleniyor(takim)`, `agir_vurus(takim, isabet)`; efekt Leira Sword overhead cleave. Dalis inisi Leira Sword leap slam. Bot agir vurusu neredeyse hic kullanmiyor; insanla denenmedi.
  - Efektler: Leira PixelFX "moves" kategorisinden disa aktarilan 6 kilic sheet'i (`efektler/piksel/leira_moves_sword_*`; (c) Leira Studio, CC0 DEGIL, `CREDITS.md`).

## DU3. Ruh (takim karari: top, isinlanma, kalkan + deflect, toplarin carpismasi; sayilar varsayim)
- Sol analog: ucus 8 m/sn. Can 160 (13 Aralik Emre: duello uzasin diye; eski 85, 110). Mana 100, 17/sn dolar.
- Kare = alev topu: 19 m/sn, 14 hasar, mana 18, atis araligi 0,32 sn, hafif nisan yardimi; dost atesi yok. Kolona / duvara carpinca soner.
- Carpi = isinlanma: cubuk yonune 6,5 m, mana 20, bekleme 3 sn, kisa dokunulmazlik.
- Daire = HEAL kendine, Ucgen = HEAL esine (13 Aralik Emre karari: kalkan ve deflect TAMAMEN kalkti; sayilar varsayim). 2,5 sn'de toplam 45 can (ust siniri gecmez), hedef hasar yerse KESILIR. Mana 30, bekleme 7 sn (ortak). Esine heal icin es ayakta ve 8 m icinde olmali, degilse "ES UZAKTA", bir sey harcanmaz. Alev topu artik yalniz sovalyenin kilici ve blok / parry'siyle seker. Efektler: Leira "Regeneration" ve "Heal plus numbers".
- BOND ULTI (L2; 13 Aralik Emre karari, sayilar varsayim): takim basina ORTAK bar (0-100). Verilen hasarin %38'i doldurur, esler 6 m icindeyse x1,5; yenen hasarin %16'si de doldurur. Raunt arasinda sifirlanmaz, kullaninca sifirlanir. Dolunca "BOND ULTI HAZIR", iki esin basinda L2 simgesi; takimdan herhangi biri L2'ye basar. SINEMATIK (Emre, 3. tur): 0,15 sn tam donma, sonra birikim / verme / aura boyunca dunya x0,15 akar ve DORT oyuncu da girdi alamaz; kamera cifte 115 px/m'e yakinlasir (yalniz bu an; olcek tam sayi, kamera tam piksel), ust / alt sinema bantlari, kenar kararmasi, takim renginde "Bond Ulti!" basligi, HUD panelleri gizlenir; savurmada kamera geri acilir, yaylim +-55 derece genis acilip hedefe kivrilir, her isabette sarsinti, son isabette buyuk patlama. Akis: ruh buyuk alev topu biriktirir (0,6 sn), sovalyeye verir (0,25 sn), sovalye "Fighting Spirit Aura"ya burunur (top govdede emilir 0,22 sn, aura 0,5 sn, takim renginde, savurma boyunca surer) ve en yakin dusmana kilitlenen 5 topluk gudumlu yelpaze atar (top basina 18 hasar). Iki es animasyon boyunca kilitli ve dokunulmaz. Kismen kacilir: dash / isinlanma / ziplama atlatir, blok hasari yariya indirir (sektirmez), kolon keser. Es dusmusse zayif hali: yalniz ruh = tek buyuk gudumlu top (40), yalniz sovalye = 3 top.
- Farkli takimlarin iki alev topu havada carpisirsa carpistiklari noktada BUYUK PATLAMA: 4 m yaricap, merkezde 30 / kenarda 12 hasar, 4,5 m itme; iki takimi da etkiler.

## DU4. Arena, raunt ve puan
- Arena 24 x 15 m tas dikdortgen (13 Aralik Emre: 22 x 14'ten buyutuldu), cevresi duvar; 4 kolon (+-5, +-3,6; yaricap 0,7 m, boy 3,3 m). Oyuncular birbirine carpmaz; kolon ve duvar carpisir (varsayim).
- 3 sn geri sayim -> raunt. Ilk 2 raundu alan kazanir. Raunt arasi 2,5 sn; raunt siniri 60 sn (dolunca toplam can yuzdesi yuksek olan alir; esitse ANI OLUM: herkes 1 can). Cift nakavtta raunt tekrar oynanir (varsayim).
- His: isabette kisa duraksama (0,04 - 0,18 sn), ekran sarsintisi, son nakavtta 0,7 sn agir cekim. Kamera sabit 67 px/m (arena buyuyunce 73'ten indi), tam piksel (olcek degisirse harf izgarasi titrer; Hayat Kosusu H2).
- Puan: kazanan 5, kaybeden 2 (varsayim; diger oyunlarla ayni). Sonuc ekraninda Carpi yeniden baslatir. Options (herhangi bir kol) duraklatir.

## DU5. Kontroller (PS5 DualSense)
| Tus | Sovalye | Ruh |
|---|---|---|
| Sol analog | Kosu | Ucus |
| Kare | Kombo (3 vurus); basili tut: agir vurus; havada dalis; dash sonrasi dash vurusu | Alev topu |
| Carpi | Ziplama | Isinlanma |
| Daire | Dash | Heal (kendine) |
| Ucgen | Tekme; 2 vurustan sonra havaya kaldiran tekme | Heal (esine, 8 m) |
| L2 | Bond Ulti (bar dolunca) | Bond Ulti (bar dolunca) |
| R1 | Blok / parry | - |
| L1 | Kilic dalgasi | - |
| Options | Duraklat | Duraklat |

Klavye (`betikler/girdi.gd`, degismedi): mavi sovalye WASD + Space (Carpi) / Q (Kare) / Z (Ucgen) / X (Daire) / 2 (R1) / 1 (L1); kirmizi sovalyede R1 = 9, L1 = 8; mavi ruh TFGH + R / Y / V / B; kirmizi sovalye IJKL + U / O / M / virgul; kirmizi ruh ok tuslari + Enter / Shift / Numpad 8 / Numpad 6. Esc duraklatir. Komut satiri: `-- --bot` (dort bot), `--botlar 1,2,3` (tek basina deneme), `--zorluk 0..1`, `--ekran <png> --sahne <ad>`.

## DU6. Olcum (botlarla, 120 mac, zorluk 0,7; insanla DENENMEDI)
Raunt ortalama 26,9 sn (p10 18,4 / p90 36,8), mac ~82 sn. Nakavt nedeni: yakin dovus %51 (kombo %38, bitirici %8, tekme %3, duvar %2), top %32, patlama %17. Rauntta ilk dusen: sovalye %62. Raunt basina 43 top, 2,8 buyuk patlama, 6,1 deflect, 2,1 kilicla sektirme. Mavi %45 / kirmizi %55 (baska bir 300 maclik denemede %51 / %49; yapisal taraf farki gorulmedi, kesin degil).

## DU7. Kaan'in yeniden cizecegi gorunumler (simdi yer tutucu)
- Sovalye pozlari: bekleme, kosu, kombo 1 / 2 / 3, dash, dash vurusu, ziplama, dalis, inis, tekme, sendeleme, sersem, yerde, zafer.
- Ruh: tek parca PNG oldugu icin atis ve kalkan pozlari egme / germe ile yapildi, kollar ayri oynamiyor; kollu pozlar (atis, kalkan basma, isinlanma) cizilirse baglanir.
- Arena: tas plakalar, arma, duvar kemerleri, sancaklar, mesaleler, kolonlar, basamaklar. Heal ve Bond Ulti gorselleri, alev topu izi.
- Piksel efektler hazir CC0 sprite'lardir (`efektler/piksel/`); takim isterse Kaan kendi efektleriyle degistirir.

## DU8. Emirhan'in baglayacagi sinyaller ve ekranlar
Sinyaller `Duello` dugumunde (ses calinmaz): `geri_sayim_degisti(kalan)`, `raunt_basladi(no)`, `raunt_bitti(no, kazanan)` (2 = berabere), `kombo_savruldu(takim, adim)`, `kombo_isabet(takim, adim)`, `dash(takim)`, `zipladi(takim)`, `dalis_vurusu(takim, isabet)`, `tekme(takim, isabet)`, `duvara_carpti(takim, rol)`, `top_atildi(takim)`, `top_isabet(takim, hedef_rol)`, `top_sektirildi(takim)`, `top_deflect(takim)`, `toplar_carpisti()`, `isinlandi(takim)`, `kalkan_basildi(takim)`, `kalkan_kirildi(takim)`, `hasar_aldi(takim, rol, miktar)`, `nakavt(takim, rol)`, `ani_olum_basladi()`, `takim_kazandi(takim)`, `tur_bitti(sonuc)` (sozluk: kazanan, rauntlar, puanlar, metin), `duraklatildi_degisti(durum)`; 13 Aralik: `blok(takim)`, `parry(takim, mukemmel)`, `hucum(takim, isabet)`, `kombo_dal(takim, tur)` ("kaldir" / "dalis"), `kilic_dalgasi(takim)`, `dalga_isabet(takim, hedef_rol)`, `heal_basladi(takim, hedef_rol)`, `heal_kesildi(takim, hedef_rol)`, `heal_bitti(takim, hedef_rol)`, `ulti_doldu(takim)`, `ulti_basladi(takim)`, `ulti_top_verildi(takim)`, `ulti_dalga(takim)`, `ulti_isabet(takim, hedef_rol)`, `ulti_bitti(takim)`, `agir_yukleniyor(takim)`, `agir_vurus(takim, isabet)`. KALDIRILDI (kalkan gitti): `top_deflect`, `kalkan_basildi`, `kalkan_kirildi`. Rol 0 sovalye, 1 ruh.
Yer tutucu ekranlar (`betikler/duello_arayuz.gd`): ust koselerde takim panelleri (sovalye ve ruh can cubugu, stamina / mana, beceri beklemeleri, raunt isaretleri), ust ortada raunt ve sure, geri sayim, raunt sonu, ANI OLUM, sonuc paneli, ilk 5 sn tus ipuclari, duraklatma. Klasik mod lobisi ve sahne gecisi bu taslakta YOK.

## DU9. Varsayimlar ve acik noktalar (takim karar verecek)
1. Butun sayilar varsayim (`duello_denge.gd`); Emre'nin tarifindeki kararlar yalniz yetenek listesi, deflect, toplarin carpisip patlamasi, stamina dengesi, kolonlu tas arena, 2 raunt + 1-1'de 3. raunt.
2. Claude'un ek fikirleri (Emre "baska fikrin varsa ekleyebilirsin" dedi; begenilmezse cikarilir): kilicla top sektirme, dalis vurusu, dash vurusu, tekmeyle duvara / kolona carpma hasari ve sersemi, tekmenin kalkani kirmasi, raunt siniri ve ani olum.
3. Denge yalniz bot-bot olculdu. Sovalye hala daha sik ilk dusuyor (%62); dalis ve tekme botta az kullaniliyor.
4. Gercek kol hissi, titresim siddetleri, tarayici (WebGL) performansi ve sistem yazi tipi olculmedi.
5. Puanin turnuvada / klasik modda nereye aktarilacagi tanimli degil.
6. 13 Aralik eklemeleri (blok / parry, hucum, kombo dallari, kilic dalgasi) sonrasi 60 bot maci: raunt ort. 22,8 sn; ilk dusen RUH %67 (once %44): hucum ruhu fazla cezalandiriyor olabilir (ruh cani ya da hucum menzili / hasari; Ali karari). Botlarin parry'lerinin cogu mukemmel, insanda dusuk olur. Insanla denenmedi.
10. BEKLEYEN ISLER (Emre, 13 Aralik; HENUZ YAPILMADI, Emre cila bitince isteyecek): (a) ve (b) YAPILDI (agir vurus, leap slam; DU2). (c) KONTROL SADELIGI: juri kor test yapacak, kontroller olabildigince az ve karisik olmayan sekilde olmali; tus atamalari AYARLAR ekranindan degistirilebilir / gosterilebilir olacak sekilde tasarlanacak (ayarlar ekrani Emirhan'in alani; su an sovalyede 8, ruhta 5 eylem var).
9. Hasar / heal sayilari (13 Aralik, Emre istegi; yalniz sunum): her hasarda hedefin ustunde Leira "Pop damage number" ile GERCEK hasar; 15 ve ustu "Crit star number" gorunumu; hasar sayilari KIRMIZI, kritik koyu kirmizi (`sayi_olcek` 2, `sayi_kritik_olcek` 1); alev topu ucusu / isabeti / buyuk patlama Leira Fireball / Explosion / Big explosion (5. tur); heal her 9 canda yesil "+N" (toplam gercek miktar). Rakam atlasi (`leira_dmg_*`), ayni anda en cok 14 sayi (`sayi_kritik_esik`, `sayi_azami`, `heal_sayi_adimi`). Kritik gorunum ve yaylimdaki kalabalik kare olarak dogrulanmadi; normal rakamlar kucuk (~24 px).
8. 13 Aralik 3. tur (can 260 / 160, heal 45, sinematik, buyuk HUD barlari: can 290x24 px + sayi, stamina / mana 10 px, ulti 16 px) sonrasi 60 bot maci: raunt ort. 33,4 sn, mac ~114 sn; ilk ulti 14,5. sn; raunt basina 3,5 ulti (takim basina ~1,75); ulti basina 2,28 / 5 isabet; ilk dusen ruh %51; mavi %50. Sinematikte dunya etiketleri gizlenmiyor; bag cizgisi, son patlama ve kameranin geri acilisi kare olarak gorulmedi.
7. 13 Aralik 2. tur (heal, can 180 / 110, Bond Ulti) sonrasi 60 bot maci: raunt ort. 23,8 sn, mac ~81 sn; ilk dusen ruh %59; raunt basina 1,95 ulti (takim basina ~1), ilk ulti ort. 16,8. sn; ulti basina 1,78 / 5 top isabet (botlar dash ile kaciyor), nakavtlarin %18'i ulti; heal raunt basina 2,5, 1,7'si hasarla kesiliyor. "Heal plus numbers" efektindeki rakamlar sabit (+25 / +8), gercek miktarla uyusmuyor. L2 klavye: mavi sovalye C, mavi ruh N, kirmizi sovalye nokta, kirmizi ruh Numpad 1.

---

# Yukleme ekrani ve cadi girisi - TASLAK

Kaynak: Ali'nin istegi (13 Aralik). Ekran / akis Emirhan'in alani; bunlar ORNEK / YER TUTUCU. Sahne akisina (turnuva sirasi) baglanmadi.
- `sahneler/yukleme_ekrani.tscn` (`betikler/yukleme_ekrani.gd`, `--oyun AD`): her minigame oncesi sahte yukleme + 3 panellik ogretici; paneller oyunun kendi kliplerini oynatir (`arayuz/yukleme/*.ogv`). Dort oyuncu Carpi ile hazir olunca ya da Options / Esc ile gecer.
- Cadi girisi (`betikler/cadi_girisi.gd`): gecerken oyun sahnesi kurulur, agac duraklatilir; buyucu (`arayuz/cadi_girisi/buyucu.png`) oyunun atmosferine uygun kisa cumlesini (`OYUNLAR[..]["cadi"]`, Claude'un metni) Turkce yazi (harf harf) ve INGILIZCE sesle (`sesler/cadi/<oyun>.wav`, Gemini TTS, Vindemiatrix sesi; Ali karari: yazi Turkce, ses Ingilizce) soyler, kahkaha atip gider; sure sese gore (~9-13 sn). Sonra oyunun geri sayimi baslar. Son Savas'ta cadi girisi YOK (Ali karari; `cadi` bos). Options / Esc atlar. Kapatmak: `cadi_girisi = false` ya da `--cadisiz`. Cumle degisirse ses yeniden uretilmeli.
- Oyun sahnesi dogrudan acilirsa cadi gelmez. Duraklama sirasinda oyunun ilk karesi (geri sayimin "3"u dahil) karartmanin arkasinda gorunur.
