class_name KosuDenge
extends Resource

# Hayat Kosusu (4. minigame) - tum sayisal degerler. Hicbiri koda gomulmez.
# "tarif" = Emre'nin tarifindeki deger ("takim karari" yazanlar Emre onayli).
# "VARSAYIM" = tarifte "varsayim" diye gecen ya da hic olmayan, taslak icin secilmis deger.
# Konumlar metre: u yanal, v parkur boyunca, z yukseklik. Iki seridin merkezi u = -/+ serit_aralik / 2.
# Parkurun kaya dizilimi kosu_parkur.gd'de (seviye verisi); oradaki uzunluklar da metredir.

# Ortak karakter katmani (karakter_katmani.gd) bu alanlara bakar; Hayat Kosusu'nda odun yok, yalniz uyum icin.
@export var duman_esigi := 60.0
@export var figur_olcegi := 1.0                # ortak katman carpani; olcek figurlerde (kosu_figur.gd) uygulanir
@export_range(0, 2) var karakter_belirginlik := 2

@export_group("Tur")
@export var geri_sayim := 3.0                  # tarif (diger oyunlar gibi)
@export var sure_siniri := 150.0               # VARSAYIM (tarif): dolunca daha ileride olan "daha iyi"
@export var ipucu_suresi := 5.0                # tarif: ilk 5 sn rol ve tus ipuclari

@export_group("Parkur")
@export var serit_aralik := 10.0               # VARSAYIM: iki koprunun merkezleri arasi (m; her kopru kendi yarisinda cizilir)
@export var serit_yari := 4.5                  # VARSAYIM: kosucu bu yanal siniri asamaz (yalniz dag duzluklerinde etkili)
@export var bitis_payi := 1.5                  # VARSAYIM: bitis dagina cikinca bitis cizgisine kalan (m)
@export var dag_derinligi := 40.0              # VARSAYIM: baslangic / bitis dagi duzlugunun boyu (cizim)
@export var hayalet_omru := 3.0                # tarif (onayli ek fikir): olunen yerdeki soluk hayalet izi (sn; VARSAYIM)
@export var genis_bosluk := 4.8                # takim karari (zipla + atil), deger VARSAYIM: yalniz ziplamayla (~3,6 m)
                                               # gecilmez, ziplayip havada atilmayla (~6,4 m) gecilir

@export_group("Kosucu (ayakli ruh kadin)")
@export var kosu_hizi := 6.0                   # tarif ~6 m/sn (varsayim)
@export var ziplama_yuksekligi := 1.3          # tarif ~1,3 m (varsayim)
@export var ziplama_mesafesi := 3.4            # tarif ~3,4 m (varsayim); tam hizda
@export var cayote_suresi := 0.08              # VARSAYIM: kenardan cikinca ziplamaya izin verilen kisa sure
@export var atilma_mesafesi := 3.0             # tarif ~3 m (varsayim)
@export var atilma_suresi := 0.18              # VARSAYIM: atilmanin suresi (havada yukseklik korunur)
@export var atilma_beklemesi := 1.5            # tarif 1,5 sn (varsayim)
@export var havada_atilma := 1                 # tarif: havada bir kez
@export var kenar_payi := 0.06                 # VARSAYIM: yerde atilma kayanin kenarindan bu kadar icerde durur
                                               # (takim karari: yerde atilma bosluga tasmaz; sahte adim araci)
@export var dusus_esigi := 0.45                # VARSAYIM: kaya ustunun bu kadar altina inen kosucu artik inemez (dusus)
@export var dusus_suresi := 0.8                # VARSAYIM: dusus baslayinca olume kadar (esin yakalama penceresi)
@export var olum_suresi := 1.0                 # tarif ~1 sn: dagilma + son checkpoint'te yeniden belirme
@export var dokunulmazlik := 1.0               # tarif ~1 sn (varsayim): tuzaklar etkilemez
@export var olum_nedeni_suresi := 2.0          # VARSAYIM: tuzaktan sonra bu sure icinde dusus = o tuzak "oldurdu"
@export var kil_payi_suresi := 0.3             # VARSAYIM: tuzak calismadan en cok bu kadar once kayadan cikan = "KIL PAYI"
@export var denge_mesafesi := 0.35             # VARSAYIM: duran kosucu kenara bu kadar yakinsa denge toplama pozu

@export_group("Tuzakci (sovalye ruhu)")
@export var ucus_hizi := 10.0                  # Ali karari 12 Aralik (tuzakci zayiflar, eski 14): 10 m/sn, aninda hizlanir; 6 altina inmez
@export var ruh_yuksekligi := 2.2              # VARSAYIM: tuzakcinin suzuldugu yukseklik (cizim)
@export var basma_menzili := 3.0               # Ali karari 12 Aralik (tuzakci zayiflar, eski 3,5): 3 m; en yakini secilir
@export var ucus_payi := 9.0                   # VARSAYIM: kopru merkezinden en cok serit_yari + bu kadar (m) uzaklasabilir
@export var ekran_payi := 46.0                 # VARSAYIM: tuzakci yarisinin kenarina bu kadar (px) yaklasabilir (kadrajda kalir)
@export var ust_pay := 70.0                    # VARSAYIM: yarinin ustunde ilerleme cubugu / bilgi icin bos birakilan (px)
@export var hamle_mesafesi := 6.0              # takim karari (ruh hamlesi: rakip kopruda Kare), ~6 m (varsayim)
@export var hamle_suresi := 0.1                # VARSAYIM: hamlenin suresi (neredeyse isinlanma)
@export var hamle_beklemesi := 1.2             # VARSAYIM (~1,2 sn)
@export var baslangic_dugme_payi := 1.0        # VARSAYIM: tuzakci rakip koprunun ILK dugmesinin bu kadar yaninda baslar

@export_group("Yardim (esin sovalyesi)")
@export var kilit_menzili := 2.5               # tarif: yakindaki (2,5 m) tuzak
@export var kilit_suresi := 4.0                # Ali karari 12 Aralik (eski tarif 3): 4 sn kilit
@export var yakalama_menzili := 3.0            # VARSAYIM: dusen esi yakalama menzili (yatay, m)
@export var yakalama_suresi := 0.35            # VARSAYIM: yakalanip kayaya geri tasinma
@export var yardim_beklemesi := 6.0            # Ali karari 12 Aralik (eski 10): 6 sn; kilit ve yakalama ortak

@export_group("Tuzaklar")
# Uyari (tarif 0,35-0,6 sn, tuzaga gore), etki suresi ve bekleme (tarif 4-5 sn, varsayim).
# Bekleme ETKI BITINCE baslar (VARSAYIM): bekleme suresince tuzak calismaz, kosucu bu pencerede gecer.
@export var dusen_uyari := 0.75             # Ali karari 12 Aralik: ~x1,5-1,6 (eski 0,5); 0,75 sn olcumle secildi (Revizyon #1)
@export var dusen_etki := 3.0                  # tarif ~3 sn sonra geri yukselir
@export var dusen_cokme := 0.5                 # VARSAYIM: kaya bu surede asagi iner
@export var dusen_yukselme := 0.7              # VARSAYIM: etkinin son bu kadar sn'sinde geri yukselir
@export var dusen_derinlik := 9.0              # VARSAYIM: kayanin indigi derinlik (m)
@export var kutuk_uyari := 0.68             # Ali karari 12 Aralik: ~x1,5-1,6 (eski 0,45); 0,68 sn olcumle secildi (Revizyon #1)
@export var kutuk_etki := 0.8                  # VARSAYIM: sarkacin kayanin bir ucundan obur ucuna gecisi
@export var kutuk_yaricapi := 0.32             # VARSAYIM
@export var kutuk_alt := 0.55                  # VARSAYIM: sarkacin en alcak noktasinda kutugun merkez yuksekligi
@export var kutuk_kol := 4.2                   # VARSAYIM: sarkac kolu (m)
@export var kutuk_itme := 8.0                  # VARSAYIM: carptigi kosucuyu yana iter (m/sn)
@export var kutuk_itme_yukari := 3.0           # VARSAYIM
@export var itilme_suresi := 0.3               # VARSAYIM: itilen kosucu bu sure kontrolsuz
@export var alev_uyari := 0.75              # Ali karari 12 Aralik: ~x1,5-1,6 (eski 0,5); 0,75 sn olcumle secildi (Revizyon #1)
@export var alev_etki := 1.0                   # tarif ~1 sn
@export var alev_boyu := 1.7                   # VARSAYIM: ziplayarak asilamaz (ziplama 1,3 m)
@export var ruzgar_uyari := 0.9                # Ali karari 12 Aralik (eski 0,35 -> 0,5 -> 0,9)
@export var ruzgar_etki := 0.25                # VARSAYIM: bu pencerede kayadaki kosucu firlatilir
@export var ruzgar_hizi := 8.5                 # VARSAYIM: yatay firlatma (m/sn)
@export var ruzgar_yukari := 5.5               # VARSAYIM
@export var tuzak_beklemesi := 4.0             # tarif 4-5 sn (varsayim); catal yolda iki kol ORTAK
@export var tuzak_yakini := 4.0                # VARSAYIM: kosucu uyaridaki tuzaga bu kadar yakinsa kolu titrer

@export_group("Kandirma odulu (13 Aralik, Emre karari; sayilar VARSAYIM)")
# Bosa giden tuzagin kayasina bu kadar yakin olan kosucu (tuzakciyi kandirdi) kisa hiz alir;
# o tuzagin dugmesi normal beklemesi yerine kandirma_beklemesi kadar bekler (catalda ortak).
@export var kandirma_mesafesi := 6.0           # VARSAYIM: kosucu - tuzagin kayasi (kaya kutusuna yatay uzaklik, m)
@export var kandirma_hiz_suresi := 1.2         # VARSAYIM (sn)
@export var kandirma_hiz_orani := 0.25         # VARSAYIM: kosu hizina +%25 (atilma ve itilme etkilenmez)
@export var kandirma_beklemesi := 6.0          # VARSAYIM: normal tuzak_beklemesi (4) yerine

@export_group("Kazanma ve puan")
# puan_kipi 0 = sureye gore (Emre'nin tarifi, VARSAYIM sayilarla), 1 = basit (kazanan 5 / kaybeden 2).
@export_range(0, 1) var puan_kipi := 1          # Ali karari 12 Aralik: 5/2, berabere 5-5; sureye gore puan kullanilmaz
@export var puan_taban := 5                    # VARSAYIM: bitiren takim 5 uzerinden baslar, ilk bitiren +0
@export var puan_fark_adimi := 10.0            # VARSAYIM: ikinci bitiren her 10 sn fark icin 1 puan kaybeder
@export var puan_en_az := 1                    # VARSAYIM: bitiren en az 1 puan alir
@export var puan_bitiremeyen_esik := 0.5       # VARSAYIM: bitiremeyen parkurun bu kadarini gectiyse 1, yoksa 0
@export var puan_sure_doldu_kazanan := 2       # VARSAYIM: ikisi de bitiremezse daha ileride olan 2 alir
@export var puan_basit: Vector2i = Vector2i(5, 2)   # Ali karari 12 Aralik (puan_kipi 1)
@export var puan_berabere := 5                 # Ali karari 12 Aralik: ayni sure ve ayni olum = ikisine de 5

@export_group("Kamera")
# Takim karari (12 Aralik, Emre oyun testi): BOLUNMUS EKRAN, SABIT OLCEK. Sol yari 1. kopru (serit 0,
# mavi kadin), sag yari 2. kopru (serit 1, kirmizi kadin). Olcek hic degismez (harf izgarasi dunyaya
# civili kalir; ara olceklerde harfler ezilip titremez); kamera konumu tam piksele yuvarlanir.
@export var kamera_olcegi := 72.0              # VARSAYIM: px / metre (eski tek ekranda 80 - 22 arasi degisiyordu)
@export var kamera_ileri := 5.0                # VARSAYIM: kamera merkezi kosucunun bu kadar onunde (m): kosucu yarinin sol altinda
@export var kamera_yumusatma := 5.0            # VARSAYIM: takip yumusakligi (1/sn); olum / dogmada sert atlamaz
@export var kamera_en_hizli := 3000.0          # Ali karari 12 Aralik: kameranin en hizli kaymasi (px/sn); olum / dogmada kesmez, hizla kayar
@export var kamera_yan_takip := 0.7            # VARSAYIM: kosucunun yanal (u) hareketinin kameraya gecen orani
@export var sarsinti_sonumu := 26.0            # VARSAYIM: px / sn
@export var duraksama := 0.08                  # takim karari (tuzak ani vurgusu): isabette kisa duraksama (sn, deger varsayim)
@export var piksel_efekt := true                # 13 Aralik (Emre): ASCII ustune piksel sprite efekt katmani (kosu_efekt.gd); false = kapali (yalniz sunum)
@export var kosucu_olcegi := 1.15              # VARSAYIM: ayakli kadin figur olcegi
@export var tuzakci_olcegi := 1.2              # VARSAYIM: sovalye ruhu figur olcegi
@export var sarsinti_kaya := 7.0               # VARSAYIM: kaya dusmesi (px; yalnizca o yarida)
@export var sarsinti_kutuk := 9.0              # VARSAYIM: kutuk isabeti (px)
@export var sarsinti_olum := 6.0               # VARSAYIM
@export var sarsinti_isabet := 8.0             # VARSAYIM: ruzgar / kutuk isabeti

@export_group("Titresim (zayif, guclu, sure)")
# Kosucu: olum, tuzak yakini, checkpoint, kil payi. Tuzakci: basma, isabet, bosa gitme, hamle, yari
# degistirme (tarif ve 12 Aralik ekleri). Siddetler VARSAYIM.
@export var titresim_olum := Vector3(0.6, 1.0, 0.45)
@export var titresim_yakin := Vector3(0.25, 0.0, 0.12)
@export var titresim_checkpoint := Vector3(0.3, 0.45, 0.2)
@export var titresim_zipla := Vector3(0.08, 0.12, 0.06)
@export var titresim_basma := Vector3(0.2, 0.35, 0.1)
@export var titresim_isabet := Vector3(0.45, 0.8, 0.25)
@export var titresim_bosa := Vector3(0.06, 0.0, 0.08)
@export var titresim_yardim := Vector3(0.3, 0.5, 0.2)
@export var titresim_hamle := Vector3(0.15, 0.0, 0.06)
@export var titresim_kil_payi := Vector3(0.35, 0.0, 0.08)
@export var titresim_yari := Vector3(0.1, 0.0, 0.05)
@export var titresim_kenar := Vector3(0.05, 0.0, 0.04)
@export var titresim_kandirma := Vector3(0.18, 0.12, 0.1)   # 13 Aralik (Emre karari): kosucu kolu, hafif

# Ziplamanin yercekimi ve kalkis hizi (sabit yukseklik ve mesafeden)
func ucus_suresi() -> float:
	return ziplama_mesafesi / maxf(0.1, kosu_hizi)

func yercekimi() -> float:
	var t := ucus_suresi()
	return 8.0 * ziplama_yuksekligi / (t * t)

func kalkis_hizi() -> float:
	return 4.0 * ziplama_yuksekligi / ucus_suresi()

func atilma_hizi() -> float:
	return atilma_mesafesi / maxf(0.01, atilma_suresi)

func hamle_hizi() -> float:
	return hamle_mesafesi / maxf(0.01, hamle_suresi)

# Tur adi -> uyari / etki suresi
func uyari(tur: int) -> float:
	match tur:
		KosuTuzak.Tur.DUSEN:
			return dusen_uyari
		KosuTuzak.Tur.KUTUK:
			return kutuk_uyari
		KosuTuzak.Tur.ALEV:
			return alev_uyari
	return ruzgar_uyari

func etki(tur: int) -> float:
	match tur:
		KosuTuzak.Tur.DUSEN:
			return dusen_etki
		KosuTuzak.Tur.KUTUK:
			return kutuk_etki
		KosuTuzak.Tur.ALEV:
			return alev_etki
	return ruzgar_etki
