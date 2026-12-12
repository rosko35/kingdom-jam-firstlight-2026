# Kingdom Jam 2026 - Proje Kurallari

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
`geri_sayim_degisti(kalan)`, `tur_basladi`, `isik_degisti(takim, yaricap)` (0,1 m adimla), `golem_fark_etti(oda)`, `golem_devriyeye_dondu(oda)`, `golem_yakaladi(takim)`, `muhur_gorundu(takim, sira)`, `muhur_vuruldu(takim, sira)`, `muhur_kirildi(takim, sira)`, `muhur_kapandi(takim, sira)`, `kilic_savruldu(takim)`, `kalkan_vurdu(takim, isabet)`, `kivilcim_birakildi(takim)`, `kivilcim_bos(takim)`, `ruh_oda_degistirdi(takim, oda)`, `takim_kazandi(takim)`, `tur_bitti(puanlar)`, `duraklatildi_degisti(durum)`.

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
