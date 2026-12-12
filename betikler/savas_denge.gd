class_name SavasDenge
extends Resource

# Son Savas (6. ve son minigame) - tum sayisal degerler. Hicbiri koda gomulmez.
# "tarif" = Emre'nin tarifindeki deger. "VARSAYIM" = tarifte "varsayim" diye gecen ya da tarifte
# hic olmayan, taslak icin secilmis deger; takim oynayip karar verince degisir.
# Konumlar arenanin merkezine gore metre: u, v (izometrik zemin), z yukseklik.
# Ekranda sol = (-u, -v) yonu (mavi), sag = (+u, +v) yonu (kirmizi), yukari = (-u, +v).

# Ortak karakter katmani (karakter_katmani.gd) odun/run hucrelerinde bu esige bakar; Son Savas'ta odun isisi yok, yalniz uyum icin.
@export var duman_esigi := 60.0
@export_group("Arena (dag tepesindeki tapinak terasi)")
# Takim karari (12 Aralik): dag zirvesinde eski tapinak terasi, lav yok, kenar ucurum.
# Teras siniri merkezden aciya bagli yaricap: sinir(a) = arena_yaricapi + harmonikler + kenar dilimi.
# Harmonikler cift katli (2, 4, 6...) ve dilimler karsilikli esit: sinir(a) = sinir(a + 180 derece),
# yani iki takimin tarafi ayni. Gorunen kenar ile dusme cizgisi birebir aynidir.
@export var arena_yaricapi := 9.0           # VARSAYIM: terasin ortalama yaricapi (eski yuvarlak arena 9 m)
@export var kenar_harmonikleri: Array[Vector3] = [   # VARSAYIM: (kat, genlik m, faz) - kat cift olmali
	Vector3(2.0, 0.22, 0.6), Vector3(6.0, 0.18, 0.4)]
# 48 kenar diliminin 24'u (kalan 24 karsi taraf, ayni). Dilim i: aci [i, i+1) x 7,5 derece. VARSAYIM.
# Boru, sunak ve can direklerinin dustugu dilimler disari cikik (+0,3 / +0,35): nesneler kenarda kalir.
@export var kenar_ofsetleri: Array[float] = [
	0.35, -0.1, -0.4, 0.15, -0.25, 0.3, 0.3, -0.05, -0.45, 0.1, -0.2, 0.35,
	0.35, -0.3, 0.05, -0.4, 0.2, 0.3, 0.3, -0.15, -0.35, 0.15, -0.05, 0.35]
@export var kenar_kalinligi := 0.45         # VARSAYIM: zeminin dis seridi (kenar taslari, cizim)
@export var ruh_alani := 10.5               # VARSAYIM: ruh merkezden en fazla bu kadar uzaklasir (ucurum ustu dahil)
@export var kazan_uzakligi := 7.0           # VARSAYIM: sunaklarin merkeze uzakligi (sol mavi, sag kirmizi)
@export var kazan_yaricapi := 0.8           # VARSAYIM: sunagin carpisma yaricapi
@export var kazan_boyu := 1.3               # VARSAYIM (cizim): sunagin ust yuzu (tabla) yuksekligi
@export var sunak_yari_en := 0.62           # VARSAYIM (cizim): sunak govdesinin yari eni
@export var sunak_tabla_yari_en := 0.8      # VARSAYIM (cizim): ust tablanin yari eni
@export var sunak_tabla_kalinligi := 0.22   # VARSAYIM (cizim)
# Terastaki kirik sutunlar (u, v, yaricap, boy). Carpismasi var; karsilikli esit. VARSAYIM.
@export var dekor_sutunlar: Array[Vector4] = [
	Vector4(2.39, 6.58, 0.42, 1.7), Vector4(-2.39, -6.58, 0.42, 1.7),
	Vector4(-6.58, 2.39, 0.42, 2.4), Vector4(6.58, -2.39, 0.42, 2.4)]
# Ucurumdan yukselen karli kaya sivrileri (aci derece, sinirdan disari m, yaricap, tepe z). Carpismasi yok;
# yalnizca terasin arka yarisinda (ekranin ust tarafi): oyun alanini ortmesin. VARSAYIM.
@export var kaya_sivrileri: Array[Vector4] = [
	Vector4(112.0, 0.9, 0.85, 1.6), Vector4(146.0, 1.1, 1.0, 2.4), Vector4(170.0, 0.9, 0.7, 1.0),
	Vector4(84.0, 1.0, 0.7, 0.8), Vector4(28.0, 1.0, 0.7, 0.6)]
# Bulut denizinden cikan uzak zirveler (u, v, egim: yaricap / yukseklik, tepe z). Pusla soluk. VARSAYIM.
@export var uzak_zirveler: Array[Vector4] = [
	Vector4(-15.0, 10.0, 0.5, 2.4), Vector4(-7.0, 18.0, 0.55, 1.4), Vector4(-19.0, 1.0, 0.5, 0.8),
	Vector4(7.0, 17.0, 0.55, 0.4), Vector4(15.0, -10.0, 0.6, -1.2), Vector4(-6.0, -16.0, 0.6, -1.6)]
@export var bulut_derinligi := 3.4          # VARSAYIM (cizim): bulut denizi terasin bu kadar altinda
@export var bayrak_direkleri: Array[Vector3] = [   # VARSAYIM (cizim): (u, v, direk boyu); ruzgari gosterir
	Vector3(2.39, 6.58, 1.7), Vector3(-2.39, -6.58, 1.7), Vector3(-6.58, 2.39, 2.4), Vector3(6.58, -2.39, 2.4)]
@export var hafif_esinti := Vector2(0.55, 0.35)   # VARSAYIM (cizim): olay yokken bayrak / kar yonu ve gucu

@export_group("Tur akisi")
@export var geri_sayim := 3.0               # tarif
@export var iksir_fazi_suresi := 40.0       # tarif (varsayim)
@export var gecis_suresi := 2.0             # tarif (varsayim): "DUELLO!" yazisi, sovalyeler yerine gecer
@export var ipucu_suresi := 5.0             # tarif: her fazin ilk 5 sn'sinde tus ipuclari

@export_group("Otlar ve kazan (iksir fazi)")
@export var ot_cesit_basina := 2            # tarif (varsayim): her cesitten ayni anda bu kadar
@export var ot_yeniden_cikma := 5.0         # tarif (varsayim): alinan ot bu kadar sn sonra baska yerde
@export var ot_alma_menzili := 1.5          # tarif
@export var ot_tasima_siniri := 2           # tarif (varsayim)
@export var kazana_atma_menzili := 1.9      # VARSAYIM: "kazanin yaninda" (kazan merkezine uzaklik)
@export var kaynama_suresi := 2.0           # tarif (varsayim)
@export var ot_ic_yaricap := 1.2            # VARSAYIM: otlar merkezden en az bu kadar uzakta cikar
@export var ot_dis_yaricap := 7.0           # VARSAYIM: ... en cok bu kadar (ve kenara en az 1 m)
@export var ot_arasi := 1.3                 # VARSAYIM: iki ot birbirine en az bu kadar uzak
@export var ot_kazan_payi := 2.4            # VARSAYIM: ot bir kazana bundan yakin cikmaz
# Tarifler: iksir sirasi CAN, HIZ, DONDURMA; her biri iki ot cesidinin sirasi (Ot.ADLAR).
@export var tarifler: Array[Vector2i] = [Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5)]   # tarif
@export var sovalye_kazan_payi := 1.35      # VARSAYIM: iksir fazinda sovalye kazanin merkeze bakan yaninda

@export_group("Karistirma (sovalye, iksir fazi)")
@export var ritim_araligi := 0.8            # tarif (varsayim)
@export var ritim_toleransi := 0.12         # VARSAYIM: vurusun +- bu kadar sn icindeki Carpi "iyi"
@export var ritim_halka_buyuk := 2.3        # VARSAYIM: daralan halkanin baslangic yaricapi (m)
@export var guc_en_az := 1.0                # tarif: kalite 0
@export var guc_en_cok := 1.3               # tarif: kalite 1

@export_group("Sovalye (duello)")
# 12 Aralik "hizli tempolu dovus" taslagi (Emre onayladi). Eski degerler yorumda.
@export var sovalye_hizi := 6.5             # VARSAYIM (eski 5, tarif)
@export var donus_hizi := 22.0              # VARSAYIM: kosu yonune donme (1/sn, ustel)
@export var sovalye_yaricapi := 0.45        # VARSAYIM (carpisma)
@export var can := 100.0                    # tarif (varsayim)
@export var can_ust_siniri := 130.0         # tarif (varsayim): can iksiriyle asilabilen sinir
@export var duello_baslangic_uzakligi := 3.2   # VARSAYIM: sovalyeler merkezin iki yaninda
@export var girdi_tamponu := 0.12           # VARSAYIM: erken basilan tus bu kadar sn saklanir
# Hafif vurus (Carpi'ya kisa bas)
@export var hazirlik := 0.08                # VARSAYIM (eski 0,15)
@export var etkin := 0.08                   # VARSAYIM (eski 0,10)
@export var toparlanma := 0.16              # VARSAYIM (eski 0,30); isabette parry / atilmayla iptal
@export var hamle_mesafesi := 0.6           # VARSAYIM: vurusta ileri kisa adim (m, etkin evre boyunca)
@export var kilic_menzili := 1.7            # tarif (varsayim)
@export var kilic_yayi := 60.0              # tarif (varsayim): bakis yonunden +- derece
@export var kilic_hasari := 4.0             # VARSAYIM (eski 12): tempo artinca dovus ~30-50 sn kalsin (bot olcumu, savas_testi 25)
@export var itme := 1.0                     # VARSAYIM (eski 1,2): isabette geri itme (m)
@export var itme_suresi := 0.12             # VARSAYIM (eski 0,15)
@export var sendeleme := 0.18               # VARSAYIM (eski 0,2)
@export var saldiri_hareket_carpani := 0.35 # VARSAYIM: savururken kosu hizi bu orana iner
@export var yonelme_acisi := 70.0           # VARSAYIM: rakip bu aci ve menzil icindeyse savurus ona doner
@export var yonelme_menzili := 2.6          # VARSAYIM
@export var guclu_kilic_carpani := 1.08     # Ali karari 7: %8-10, hedef ayna botta ~%57-60. Olcum N=400 (iksirsiz): 1.00 %53,2 / 1.08 %59,5 / 1.09 %59,8 / 1.10 %59,8 / 1.15 %64,0; dogrusal uyum 58,5 -> 1.073, en yakin aday 1.08
# Yuklu agir vurus (Carpi basili tut, birak): takim karari, degerler VARSAYIM
@export var hafif_tutma_esigi := 0.13       # bundan kisa basma hafif vurus; uzunu yuklemeye gecer
@export var agir_yuk_esigi := 0.35          # en az bu kadar basili tutulursa agir vurus
@export var agir_yuk_en_cok := 0.8          # en cok bu kadar tutulur, sonra kendiliginden cikar
@export var agir_yuk_hiz_carpani := 0.45    # yuklenirken yurume hizi
@export var agir_hazirlik := 0.07           # birakinca inisin baslangici
@export var agir_etkin := 0.10
@export var agir_toparlanma := 0.30
@export var agir_hasar_carpani := 2.2       # hafif hasarin kati
@export var agir_menzil := 2.1
@export var agir_yayi := 70.0
@export var agir_hamle := 0.9               # ileri adim (m)
@export var agir_itme := 3.0
@export var agir_itme_suresi := 0.2
@export var agir_sendeleme := 0.35
@export var parry_kirma_hasar_orani := 0.5  # normal parry agir vurusta: hasarin yarisi
@export var parry_kirma_sendeleme := 0.5
# Atilma (sovalye R2): takim karari, degerler VARSAYIM
@export var atilma_suresi := 0.18
@export var atilma_mesafesi := 4.0
@export var atilma_dokunulmaz := 0.15       # atilmanin ilk bu kadar sn'si vurus ve nesne etkisi iskalar
@export var atilma_beklemesi := 0.9         # atilmanin basindan itibaren
@export var atilma_vurus_penceresi := 0.15  # atilma bittikten sonra bu kadar sn icinde basilan vurus...
@export var atilma_vurus_hazirlik := 0.03   # ...bu kadar hizli cikar (bonus hasar yok)
# Kilic sekmesi (Ali karari 9): ayni karede iki kilic vurusu etkinse kiliclar seker, hasar yok.
@export var sekme_sendeleme := 0.20         # VARSAYIM: ikisi de bu kadar sn sendeler
@export var sekme_itme := 0.5               # VARSAYIM: ikisi de birbirinden bu kadar (m) geri seker
@export var sekme_itme_suresi := 0.12       # VARSAYIM
@export var duraksama_sekme := 0.05         # VARSAYIM: hit-stop
@export var sarsinti_sekme := 6.0           # VARSAYIM (px)
@export var titresim_sekme := Vector3(0.3, 0.3, 0.10)   # VARSAYIM: iki kol

@export_group("Parry")
@export var parry_penceresi := 0.20         # VARSAYIM (eski 0,25)
@export var parry_beklemesi := 0.35         # VARSAYIM (eski 0,5): pencereden sonra
@export var parry_sendeletme := 0.3         # VARSAYIM (eski 0,4): savusturulan saldiran
@export var mukemmel_pencere := 0.08        # VARSAYIM (eski 0,10): pencerenin ilk bu kadar sn'si
@export var mukemmel_yavas_sure := 0.25     # tarif (varsayim): gercek zaman
@export var mukemmel_yavas_olcek := 0.3     # tarif (varsayim): zaman bu hizda akar
@export var mukemmel_sersem := 0.6          # VARSAYIM (eski 0,9; sersemleme en cok ~0,7)
@export var mukemmel_bonus := 0.5           # tarif (varsayim): +%50 hasar
@export var mukemmel_bonus_suresi := 1.5    # tarif (varsayim)

@export_group("Bag hamlesi")
# Takim karari (12 Aralik); degerler VARSAYIM.
@export var bag_en_cok := 100.0
@export var bag_hafif := 10.0               # isabetli hafif vurus
@export var bag_agir := 20.0                # isabetli agir vurus (parry kirma dahil)
@export var bag_parry := 12.0
@export var bag_mukemmel := 30.0
@export var bag_nesne := 10.0               # ruhun tetikledigi nesne rakibe isabet etti
@export var bag_iksir := 8.0                # ruh iksir kullandi
@export var bag_ruh_menzili := 3.0          # ruh kendi sovalyesine bu kadar yakin olmali
@export var bag_kombo := 0.12               # Kare ve Carpi en cok bu kadar arayla basilmali
@export var bag_hazirlik := 0.3
@export var bag_etkin := 0.12
@export var bag_toparlanma := 0.35
@export var bag_yaricap := 3.2
@export var bag_hasar_carpani := 3.0        # hafif hasarin kati
@export var bag_itme := 4.0
@export var bag_sendeleme := 0.45
@export var bag_yavas_olcek := 0.4          # hazirlikta kisa zaman yavaslamasi
@export var bag_yavas_sure := 0.2           # gercek zaman

@export_group("Ruh ve iksirler (duello)")
@export var ruh_hizi := 9.0                 # VARSAYIM (Alev Diyari ile ayni)
@export var ruh_yuksekligi := 1.1           # VARSAYIM (Alev Diyari ile ayni)
@export var iksir_menzili := 3.0            # tarif
# Ali karari 13: 30 kalir (Emre degeri). Denetim #01 olcumu: tek CAN %74-75, Ali 15'e indirmeyi reddetti.
# Ust sinir (can_ust_siniri 130) degismez.
@export var can_iksiri := 30.0              # tarif; kaliteyle olceklenir
@export var hiz_iksiri := 0.30              # tarif (varsayim): kosu ve saldiri hizi +%30
@export var hiz_iksiri_suresi := 6.0        # tarif (varsayim), kaliteyle olceklenir
@export var dondurma := 0.45                # tarif (varsayim): hareket ve saldiri %45 yavas
@export var dondurma_suresi := 4.0          # tarif (varsayim), kaliteyle olceklenir
@export var nesne_menzili := 2.0            # tarif

@export_group("Arena nesneleri")
# Takim karari (12 Aralik): dag karsiliklari. Mekanik ve denge eski nesnelerle ayni; kod adlari
# (kovan, sarkac, diken) kaldi. Kovan = RUZGAR BORUSU, sarkac = CAN SARKACI, diken = BUZ DIKENLERI.
@export var nesne_beklemesi := 9.0          # tarif (varsayim)
@export var kovan_konumlari: Array[Vector2] = [   # tarif (varsayim): kenarda 4 ruzgar borusu
	Vector2(7.9, 0.0), Vector2(0.0, 7.9), Vector2(-7.9, 0.0), Vector2(0.0, -7.9)]
@export var kovan_yaricapi := 0.45          # VARSAYIM (cizim ve carpisma)
@export var kovan_boyu := 1.25              # VARSAYIM (boru / boynuz yuksekligi)
@export var kovan_uyari := 0.7              # tarif (varsayim)
@export var kovan_alev_suresi := 1.0        # tarif (varsayim): esinti suresi
@export var kovan_serit_boyu := 6.0         # tarif (varsayim)
@export var kovan_serit_eni := 1.5          # VARSAYIM
@export var kovan_hasari := 15.0            # tarif (varsayim), bir kez
@export var boru_itme := 1.5                # VARSAYIM: esinti rakibi serit yonunde bu kadar iter (m)
@export var boru_itme_suresi := 0.22        # VARSAYIM
# Can sarkaci: iki direk arasinda, terasi ortadan boydan boya gecen hat (ekranda dikey).
@export var sarkac_uclari: Array[Vector2] = [Vector2(-5.8, 5.8), Vector2(5.8, -5.8)]   # VARSAYIM
@export var sarkac_direk_yaricapi := 0.3    # VARSAYIM
@export var sarkac_direk_boyu := 2.6        # VARSAYIM
@export var sarkac_uyari := 0.8            # tarif (varsayim)
@export var sarkac_gecis := 0.9             # VARSAYIM: agirlik hatti bu surede bastan sona gecer
@export var sarkac_eni := 0.85              # VARSAYIM: agirligin carpma yaricapi (m)
@export var sarkac_hasari := 8.0            # tarif (varsayim)
@export var sarkac_itme := 2.5              # tarif (varsayim)
@export var sarkac_sersem := 0.8            # tarif (varsayim)
@export var diken_konumlari: Array[Vector2] = [   # tarif (varsayim): 3 bolge
	Vector2(0.0, 0.0), Vector2(-4.3, 1.8), Vector2(4.3, -1.8)]
@export var diken_yaricapi := 1.35          # VARSAYIM
@export var diken_suresi := 4.0             # tarif (varsayim)
@export var diken_yavaslatma := 0.4         # tarif (varsayim)
@export var diken_hasari := 4.0             # tarif (varsayim): saniyede

@export_group("Ucurum")
# Takim karari (12 Aralik): daralma yok; terasin disina cikan / itilen sovalye duser, ruhu onu geri
# getirir. Dusus cani bitirirse kaybeder. Sayilar VARSAYIM.
@export var dusme_hasari := 25.0            # VARSAYIM
@export var dusme_suresi := 0.45            # VARSAYIM: dusus (sovalye ucurumda kaybolur)
@export var geri_getirme_suresi := 0.75     # VARSAYIM: ruhun isikla geri tasimasi (toplam ~1,2 sn)
@export var inis_dokunulmaz := 1.0          # VARSAYIM: indikten sonra dokunulmaz
@export var geri_getirme_uzakligi := 1.6    # VARSAYIM: inis noktasi merkezden kendi tarafina bu kadar
@export var kenar_uyari_mesafesi := 1.3     # VARSAYIM: kenara bu kadar yakinken zemin kenari parlar, kol titrer
# Ali karari 3 (12 Aralik): ruh dusus aninda sovalyesine yakinsa geri getirme hizli, hasar az.
# Uzak durum (dusme_hasari 25 / geri_getirme_suresi 0.75) degismez.
# Ali karari 8 (Denetim #01 sonrasi): kurtarma ruhun TUSUNA bagli. Dusus suresince (kurtarma_penceresi) ruh
# Carpi'ya basarsa ve BASIS ANINDA ruh ile dusus_bas (kenar noktasi) arasi <= yakin_ruh_menzili ise yakin degerler gecerli;
# basmazsa ya da uzaksa 25 / 0,75 sn. Basis sirasinda ruhun Carpi'si nesne tetiklemez.
@export var kurtarma_penceresi := 0.45      # VARSAYIM: dusus basindan bu sn icinde Carpi kurtarir (= dusme_suresi)
@export var yakin_ruh_menzili := 3.0        # Ali karari 8: Carpi basildigi AN ruh-dusus_bas mesafesi <= bu ise kurtarma
@export var yakin_dusme_hasari := 15.0      # VARSAYIM (Denetim #01, olcum): yakin ruhla dusme hasari
@export var yakin_geri_getirme_suresi := 0.35   # VARSAYIM (Denetim #01, olcum): yakin ruhla geri tasima suresi
@export var titresim_kurtarma_cagri := Vector3(0.25, 0.0, 0.10)   # VARSAYIM: kurtarma penceresi acilinca ruh koluna
@export var titresim_kurtarma := Vector3(0.35, 0.55, 0.18)        # VARSAYIM: basarili kurtarma, iki kol
@export var sarsinti_kurtarma := 6.0                              # VARSAYIM (px)

@export_group("Dag olaylari")
# Takim karari (12 Aralik): ruzgar, yildirim, kaya dusmesi, buzlu zemin. Her olayin 1 sn uyarisi var.
# Sira tohumlu karisik torba (her dortlu turda her olay bir kez), iki takima esit. Sayilar VARSAYIM.
@export var olay_baslangici := 15.0         # duellonun bu saniyesinde ilk olayin uyarisi
@export var olay_araligi_bas := 9.0         # iki olay uyarisi arasi (baslangic)
@export var olay_araligi_son := 4.0         # ... zamanla buna iner
@export var olay_sikisma_suresi := 60.0     # ilk olaydan bu kadar sonra aralik en kisa
@export var olay_uyari := 1.0
# Ali karari 5+11 (12 Aralik): olay hasari son cani alamaz; ruzgar / buz SURESINCE kenardan dusus (yurume dahil)
# oldurmez; son darbeyi oyuncular vurur.
@export var olay_en_az_can := 1.0           # Ali karari 5+11: olay hasarindan sonra en az bu kadar can kalir
@export var olay_itme_penceresi := 0.6      # Ali karari 5+11: olay itmesinden bu sn sonra olan dusus olay dususu sayilir (olumcul degil)
@export var ruzgar_suresi := 2.5
@export var ruzgar_hizi := 2.2              # sovalyeyi ruzgar yonunde surukleme (m/sn)
@export var ruzgar_itme_carpani := 0.5      # ruzgar yonundeki itme en cok bu kadar uzar (+%50)
@export var yildirim_yaricapi := 1.6
@export var yildirim_hasari := 14.0
@export var yildirim_sersem := 0.5
@export var yildirim_sapma := 0.9           # halka hedef sovalyeden en cok bu kadar sapar (m)
@export var yildirim_parlama := 0.18        # beyaz parlama suresi (sn, hucre bazli)
@export var kaya_yaricapi := 0.8
@export var kaya_hasari := 10.0
@export var kaya_itme := 2.5
@export var kaya_hizi := 13.0               # m/sn: terasi ~1,6 sn'de gecer
@export var kaya_yol_sapma := 4.0           # kaya yolu merkezden en cok bu kadar kayar (m)
@export var buz_yaricapi := 3.0
@export var buz_suresi := 8.0
@export var buz_en_cok := 2
@export var buz_kavrama := 2.4              # buzda hiz istenene ustel yaklasir (1/sn): kayar
@export var buz_itme_carpani := 1.6
@export var buz_merkez_siniri := 6.0        # buz bolgesinin merkezi merkezden en cok bu kadar uzakta

@export_group("Bitis")
@export var son_vurus_suresi := 0.8         # tarif (varsayim): gercek zaman
@export var son_vurus_olcek := 0.25         # VARSAYIM: agir cekimde zamanin hizi
@export var dusuk_can_esigi := 0.30         # tarif: canin %30'u
# Ani olum (Ali karari 10): ayni karede ikisi de 0'a inerse (kilic ya da olumcul dusus) uzatma.
@export var ani_olum_can := 1.0             # Ali karari 10: ikisi bu canla kalir
@export var ani_olum_koruma := 0.6          # VARSAYIM: baslangicta iki sovalyeye inis dokunulmazligi (ilk eylemle biter, karar 12)
@export var ani_olum_yazi := 1.5            # VARSAYIM: HUD "ANI OLUM!" yazisi suresi
@export var ani_olum_yavas_olcek := 0.4     # VARSAYIM
@export var ani_olum_yavas_sure := 0.35     # VARSAYIM (gercek zaman)
@export var sarsinti_ani_olum := 10.0       # VARSAYIM (px)

@export_group("Kamera")
@export var kamera_yakin := 80.0            # tarif: px / izdusum birimi (Alev Diyari 0.2 ile ayni)
@export var kamera_uzak := 60.0             # VARSAYIM: en acik durumda (tum arena)
@export var kamera_son_vurus := 120.0       # VARSAYIM: son vurusta yakinlasma
@export var kamera_yumusatma := 5.0         # VARSAYIM
@export var kamera_olcek_hizi := 3.0        # VARSAYIM
@export var sarsinti_isabet := 5.0          # VARSAYIM (px; eski 6)
@export var sarsinti_agir := 12.0           # VARSAYIM
@export var sarsinti_bag := 16.0            # VARSAYIM
@export var sarsinti_mukemmel := 11.0       # VARSAYIM
@export var sarsinti_sarkac := 10.0         # VARSAYIM
@export var sarsinti_son_vurus := 14.0      # VARSAYIM
@export var sarsinti_yildirim := 12.0       # VARSAYIM
@export var sarsinti_kaya := 9.0            # VARSAYIM
@export var sarsinti_dusme := 8.0           # VARSAYIM
@export var duraksama_isabet := 0.05        # VARSAYIM (eski 0,06): hafif vurus hit-stop
@export var duraksama_agir := 0.10          # VARSAYIM
@export var duraksama_bag := 0.14           # VARSAYIM

@export_group("Karakter cizimi")
@export var figur_olcegi := 1.4             # Alev Diyari ile ayni
@export_range(0, 2) var karakter_belirginlik := 2   # Alev Diyari 0.2 ile ayni anlam
@export var poz_gecisi := 0.06              # VARSAYIM: iki poz arasi yumusak gecis (sn)
@export var halat_bekleme_opakligi := 0.3   # VARSAYIM (Denetim #01): can sarkaci halati beklemedeyken opaklik (env kullanir)

@export_group("Titresim - VARSAYIM")
# zayif, guclu, sure
@export var titresim_isabet_alan := Vector3(0.6, 0.8, 0.18)
@export var titresim_isabet_veren := Vector3(0.25, 0.35, 0.08)
@export var titresim_parry := Vector3(0.3, 0.45, 0.1)
@export var titresim_mukemmel := Vector3(0.8, 1.0, 0.3)
@export var titresim_karistirma := Vector3(0.15, 0.25, 0.06)
@export var titresim_iksir := Vector3(0.25, 0.3, 0.15)
@export var titresim_nesne := Vector3(0.6, 0.7, 0.25)
@export var titresim_kenar := Vector2(0.22, 0.0)       # surekli: kenara yakin (zayif, guclu)
@export var titresim_dusme := Vector3(0.9, 1.0, 0.35)
@export var titresim_olay := Vector3(0.7, 0.8, 0.25)    # yildirim / kaya isabeti
@export var titresim_olay_uyari := Vector3(0.15, 0.0, 0.08)
@export var titresim_kalp := Vector3(0.0, 0.7, 0.09)    # kalp atisi tek vurusu
@export var kalp_araligi := 0.85                         # iki vurus arasi (sn); vurus ciftli
@export var titresim_yenileme := 0.25
@export var titresim_atilma := Vector3(0.2, 0.0, 0.06)
@export var titresim_yuk_hazir := Vector3(0.3, 0.2, 0.06)
@export var titresim_agir_alan := Vector3(0.8, 1.0, 0.25)
@export var titresim_agir_veren := Vector3(0.4, 0.6, 0.12)
@export var titresim_parry_kirildi := Vector3(0.7, 0.9, 0.22)
@export var titresim_bag_doldu := Vector3(0.3, 0.3, 0.15)
@export var titresim_bag := Vector3(1.0, 1.0, 0.35)
