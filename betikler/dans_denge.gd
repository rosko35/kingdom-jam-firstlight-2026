class_name DansDenge
extends Resource

# Olum Dansi (5. minigame) - tum sayisal degerler. Hicbiri koda gomulmez.
# "tarif" = Emre'nin tarifindeki deger ("takim karari" yazanlar Emre onayli).
# "VARSAYIM" = tarifte "varsayim" diye gecen ya da hic olmayan, taslak icin secilmis deger.
# Konumlar dans pistinin merkezine gore metre: u, v (izometrik zemin), z yukseklik.
# Ekranda yatay eksen a = (u + v) / kok2 (sag +), derinlik b = (u - v) / kok2 (kameraya dogru +).

# Ortak karakter katmani (karakter_katmani.gd) bu alanlara bakar; Olum Dansi'nda odun yok, yalniz uyum icin.
@export var duman_esigi := 60.0
@export var figur_olcegi := 1.1                # VARSAYIM: Son Savas 1.4; burada kamera yakin (118 px/m), 1.1 ile figur cizimi FPS butcesine sigar
# 12 Aralik (karakterler buyudu): figur hucresi bu kat buyuk cizilir (1,2 -> 3,84 x 6,48 px; 1,125 = 3,6 x 6,
# plandaki karakter hucresi); hucre sayisi azalir, FPS korunur. 1 = ortak 3,2 x 5,4 hucre. VARSAYIM: 1,125'te
# en kotu sahne ~60 FPS, 1,2'de ~62-67 FPS (Iris Xe).
@export var figur_hucre_olcegi := 1.2
@export_range(0, 2) var karakter_belirginlik := 2

@export_group("Tur ve asamalar")
@export var geri_sayim := 3.0                  # tarif (diger oyunlar gibi)
@export var tur_suresi := 60.0                 # VARSAYIM (tarif: en az 45 sn): final notasinin zamani
@export var asama_sinirlari: Array[float] = [20.0, 40.0]   # VARSAYIM (tarif: 0-20 / 20-40 / 40-60)
# 12 Aralik Emre karari (oyun testi: "cok zor"): zorluk %10 azaldi. Eski degerler yanlarinda.
@export var bpm_bas := 90.0                    # VARSAYIM (eski 100; tarif 100 -> 140 kademeli, %10 yavas)
@export var bpm_son := 126.0                   # VARSAYIM (eski 140); tempo zamanla dogrusal artar
@export var ilk_nota_vurusu := 4               # VARSAYIM: ilk 4 vurus bos (oyuncu tempoyu gorur)
@export var nota_dusme_suresi := 1.76          # VARSAYIM (eski 1,6): notanin seridin tepesinden vurus cizgisine inisi (sn)
@export var ipucu_suresi := 5.0                # tarif: ilk 5 sn tus ipucu
@export var final_poz_suresi := 3.0            # VARSAYIM: final notasindan sonra kapanis pozu (sn)

@export_group("Notalar ve dizi (tohumlu uretim)")
# Takim karari (12 Aralik, Emre): oyun yalniz DORT tusla oynanir: Carpi, Kare, Daire, Ucgen (omuz tuslari yok).
# Asama basina tus havuzu: 1 = Carpi/Kare/Daire; 2 = + Ucgen; 3 = ayni dort tus, en hizli + kombolar.
# Girdi adlari: a = Carpi, b = Kare, daire, ucgen.
@export var asama1_tuslari: Array[String] = ["a", "b", "daire"]
@export var asama2_tuslari: Array[String] = ["a", "b", "daire", "ucgen"]
@export var asama3_tuslari: Array[String] = ["a", "b", "daire", "ucgen"]
# Asama basina yuva adimi (vurus) ve yuvanin doluluk olasiligi. VARSAYIM.
# 1. asama ~2 vurusta bir, 2. asama ~vurus basina, 3. asama yarim vurus yuvalari (en kisa araliga takilir).
@export var yuva_adimi: Array[float] = [1.0, 1.0, 0.5]
@export var yuva_doluluk: Array[float] = [0.405, 0.648, 0.558]   # VARSAYIM (eski 0,45 / 0,72 / 0,62; x0,9)
@export var tutma_olasiligi: Array[float] = [0.0, 0.16, 0.14]     # tarif: tutma 2. asamada gelir. VARSAYIM oran
@export var tutma_vurus: Array[float] = [2.0, 3.0]                # VARSAYIM: tutma uzunlugu (vurus, en az / en cok)
@export var tutarken_nota_olasiligi := 0.3     # VARSAYIM (eski 0,5): 3. asamada tutarken baska tus gelme olasiligi
@export var kombo_olasiligi := 0.12            # VARSAYIM (eski 0,3): 3. asamada iki tuslu kombolar, seyrek
# Kombolar yalniz tek basparmakla basilabilen KOMSU ciftler (takim karari): Carpi+Kare, Carpi+Daire,
# Ucgen+Kare, Ucgen+Daire. Karsilikli Carpi+Ucgen ve Kare+Daire YOK.
@export var kombo_ciftleri: Array = [["a", "b"], ["a", "daire"], ["ucgen", "b"], ["ucgen", "daire"]]
# Calinabilirlik (VARSAYIM): ayni oyuncuya ardisik iki nota arasi en az bu kadar; ayni tus tekrari daha uzun.
@export var en_kisa_aralik := 0.286            # VARSAYIM (eski 0,26; +%10)
@export var ayni_tus_araligi := 0.374          # VARSAYIM (eski 0,34; +%10)
@export var tutma_sonrasi_aralik := 0.33       # VARSAYIM (eski 0,3; +%10): tutma bittikten sonra yeni nota icin en az (sn)
# VARSAYIM: 3. asamada yarim vurustaki (vurus arasi) nota yalniz onceki notanin tusunu tekrarlar ya da
# komsu tusa gecer (parmak karistiran karsilikli ziplama yok).
@export var yarim_vurus_komsu := true

@export_group("Isabet ve puan")
@export var pencere_mukemmel := 0.055          # VARSAYIM (eski 0,05; +%10)
@export var pencere_iyi := 0.12                # VARSAYIM (eski 0,11; +%10); disi KACTI
@export var pencere_bos := 0.24                # VARSAYIM (eski 0,22): notaya bu kadar yakin basis KACTI, daha uzak = bos basis (hata)
@export var puan_mukemmel := 100               # VARSAYIM (tarif)
@export var puan_iyi := 60                     # VARSAYIM (tarif)
# 12 Aralik Ali karari 1 (skor kartopu), olcum K7: taban carpan en cok x3 (eski tarif 8/16/24 -> x2/x3/x4).
@export var carpan_esikleri: Array[int] = [6, 12]
@export var carpan_tavani := 5                 # 12 Aralik Ali karari 1: bag dahil etkin carpanin ust siniri (olcum: kusursuz/%20 orani 3,67)
# 12 Aralik Ali karari 4: elle ses gecikmesi (kalibrasyon ekrani YOK). + = oyuncu gec basar (ses/ekran geriden gelir);
# nota karar zamani = muzik_t - ses_gecikmesi. Varsayilan 0.
@export_range(-0.2, 0.3) var ses_gecikmesi := 0.0
@export var tutma_puani_sn := 40.0             # VARSAYIM: basili tutarken saniyede akan puan (x carpan)
@export var tekleme_suresi := 0.45             # VARSAYIM: hata sonrasi sendeleme pozu (sn)
@export var poz_suresi := 0.34                 # VARSAYIM: dogru basista adim pozunun kalma suresi (en cok)

@export_group("Bag bonusu, esli figur, final")
# 12 Aralik Ali karari 2: bag "ayni anda" vuruslarla dolar: bir takimin sovalye ve ruh akisinda AYNI vurusa
# dusen (n["ortak"]) notalari ikisi de isabetle (MUKEMMEL/IYI) vurursa ortak isabet sayilir. VARSAYIM sayilar.
@export var bag_ortak_isabet := 2              # VARSAYIM: bagin acilmasi icin ardisik ortak isabet
@export var bag_x2_sarti := false              # true: ortak isabet yalniz iki es de x2+ iken sayilir
@export var bag_katsayi := 2                   # tarif: carpanlar 2 katina cikar
# Esli figur notalari (tarif: "arada"); zamanlar en yakin vurusa oturur. VARSAYIM.
@export var esli_zamanlari: Array[float] = [12.0, 25.0, 36.0, 49.0]
@export var esli_bosluk := 0.55                # VARSAYIM: esli notanin cevresinde baska nota yok (sn)
@export var esli_bonus := 300                  # VARSAYIM (tarif ornegi): +300 x ortalama carpan
@export var figur_suresi := 1.1                # VARSAYIM: esli figur pozunun suresi (sn)
@export var final_bonus := 1500                # VARSAYIM (tarif ornegi)
@export var final_tus := "a"                   # VARSAYIM: final notasi Carpi
@export var final_bosluk := 1.6                # VARSAYIM: final notasindan once bos sure (hazirlik)

@export_group("Turnuva")
@export var turnuva_kazanan := 5               # 12 Aralik Ali karari 3
@export var turnuva_kaybeden := 2
@export var turnuva_berabere := 5              # berabere: ikisine de

@export_group("Seyirci (yalniz gorsel)")
@export var seyirci_cosku_carpani := 3         # VARSAYIM: etkin carpan bu ve ustu = tezahurat
@export var seyirci_sessiz_sure := 1.2         # VARSAYIM: hatadan sonra bu kadar sessizlik
@export var seyirci_yuh_hata := 3              # VARSAYIM: son seyirci_yuh_sure icinde bu kadar hata = yuh
@export var seyirci_yuh_sure := 4.0
@export var buyucu_figur := true              # 13 Aralik: Kaan'in buyucusu (false = eski ASCII cadi sablonu)
@export var seyirci_goster := false           # 13 Aralik Emre karari: seyirci figurleri cizilmez (true = eski hal)

@export_group("Yerlesim (cizim)")
# Figur yerleri (a, b) metre. Takim karari: mavi cift solda, kirmizi sagda, esler yuz yuze.
@export var sovalye_yeri := Vector2(-4.3, 0.15)     # mavi; kirmizi aynalanir (a -> -a). VARSAYIM
@export var ruh_yeri := Vector2(-2.05, 0.15)        # VARSAYIM
@export var ruh_yuksekligi := 0.95                  # VARSAYIM: ruhun suzuldugu yukseklik (m)
@export var ruh_olcegi := 1.25                      # VARSAYIM: ruh figuru dans icin buyutuldu
@export var oda_yari := 6.2                         # VARSAYIM: taverna (u, v) icinde +-6,2 m
@export var duvar_boyu := 3.6                       # VARSAYIM
@export var pist_yaricapi := 4.9                    # VARSAYIM: yuvarlak dans pisti
@export var pist_yuksekligi := 0.18                 # VARSAYIM: pist hafif yukseltilmis
# Masalar (a, b, yaricap, boy) ve ficilar (a, b, yaricap, boy). VARSAYIM. Somineye (sol arka duvar) ve
# tezgaha (sag arka duvar) degmeyecek yerlerde; yan masalarin cevresinde seyirci oturur.
@export var masalar: Array[Vector4] = [
	Vector4(-5.3, -1.8, 0.5, 0.78), Vector4(5.3, -1.8, 0.5, 0.78)]
@export var ficilar: Array[Vector4] = [
	Vector4(4.24, -3.82, 0.42, 0.95), Vector4(4.88, -3.18, 0.42, 0.95), Vector4(-4.45, -3.61, 0.42, 0.95)]
# 12 Aralik takim karari (Emre oyun testi: "karakterleri goremiyoruz, ekran kalabalik"): yan nota seritleri
# kalkti, notalar her karakterin ustunden dusuyor; sahne tum ekrani kapliyor, karakterler buyudu ve ekranin
# alt-orta kismina indi, ust kisim nota yolu. Eski degerler: 96 px/m, merkez y 640.
@export var kamera_olcek := 118.0                   # VARSAYIM: sabit kamera (px/m)
@export var kamera_merkez := Vector2(0.0, 872.0)    # VARSAYIM: pist merkezinin ekrandaki (x farki, y) yeri

@export_group("Sunum: dusen notalar (takim karari 12 Aralik; degerler VARSAYIM)")
# Notalar her karakterin tam ustundeki TEK ince hatta, ekranin ustunden karakterin basinin ustundeki hedef
# halkasina duser (dusme suresi nota_dusme_suresi). Halka karakterin durus yerine sabittir, poza gore oynamaz.
@export var hat_ust_y := 34.0                  # VARSAYIM: notalarin belirdigi ekran yuksekligi (px)
@export var hedef_z_sovalye := 2.65            # VARSAYIM: sovalyenin hedef halkasinin pistten yuksekligi (m)
@export var hedef_z_ruh := 2.65                # VARSAYIM: ruhunki (m; ruh suzuldugu icin bas daha yukarida olabilir)
@export_range(0.0, 0.5) var hat_golge := 0.22                  # VARSAYIM: hat seridinin arkasinda zemin karartma orani (0 = kapali)
@export var nota_alfa_uzak := 0.65             # VARSAYIM: hattin tepesinde notanin opakligi
@export var nota_alfa_yakin := 0.9             # VARSAYIM: halkaya varirken opaklik
@export var parlama_suresi := 0.22             # VARSAYIM: dogru basista karakter takim renginde parlar (sn)
@export var mukemmel_yazi_suresi := 0.3        # VARSAYIM: MUKEMMEL yazisi (kucuk, basin ustunde)
@export var hata_halka_suresi := 0.4           # VARSAYIM: kacirinca / yanlis basinca halka kirmizi yanip soner (sn)

@export_group("Sunum: piksel efektler (13 Aralik, Emre karari; degerler VARSAYIM)")
# Yalniz gorunus (betikler/dans_efekt.gd): CC0 piksel sprite efektler ASCII ustune basilir. Kurallar degismez.
@export var piksel_efekt := true               # false: piksel efekt katmani tamamen kapali (eski gorunum)
@export var piksel_efekt_alfa := 0.92          # VARSAYIM: tek seferlik efektlerin opakligi
@export var piksel_ates := true                # somine ve mesalelerde dongulu kucuk piksel alev
@export var piksel_mesale_z := 2.12            # VARSAYIM: mesale alevinin yuksekligi (m; shader MESALE_Z 1,95)
@export var piksel_ocak := Vector3(0.45, 1.8, 0.25)   # VARSAYIM: ocak atesi (duvardan iceri, v, z; m)
@export var piksel_ocak_aralik := 0.5          # VARSAYIM: iki ocak alevinin v araligi (m)
@export var piksel_seyirci_parilti := 2.5      # VARSAYIM: tezahuratta taraf basina saniyedeki parilti (0 = yok)

@export_group("Sunum: ortak notalar (13 Aralik, Emre karari; degerler VARSAYIM)")
# Yalniz gorunus: iki esin ortak notalari arasinda takim renginde ince duz cizgi + notada ince dis halka;
# ciftin arasinda bag ilerlemesi noktalari (bag_ortak_isabet kadar). Kurallar degismez.
@export var ortak_isaret := true               # false: ortak notalar eskisi gibi isaretsiz
@export var ortak_cizgi_kalinlik := 2.0        # VARSAYIM: bag cizgisi (px; esli figurun altin bagi 3 px ve kesik)
@export var ortak_cizgi_alfa := 0.8            # VARSAYIM: cizgi ve halka opakligi (nota opakligiyla carpilir)
@export var ortak_halka_payi := 4.0            # VARSAYIM: dis halkanin nota seklinin disina payi (px)
@export var ortak_halka_kalinlik := 2.0        # VARSAYIM: dis halka kalinligi (px)
@export var bag_nokta_yaricap := 6.0           # VARSAYIM: bag ilerlemesi noktasi (px)
@export var bag_nokta_ara := 18.0              # VARSAYIM: iki nokta merkezleri arasi (px)
@export var bag_nokta_alfa := 0.9              # VARSAYIM: nokta opakligi

@export_group("Titresim (zayif, guclu, sure)")
@export var titresim_isabet := Vector3(0.12, 0.0, 0.05)    # VARSAYIM (tarif: hafif)
@export var titresim_hata := Vector3(0.0, 0.55, 0.14)
@export var titresim_kademe := Vector3(0.3, 0.25, 0.12)
@export var titresim_bag := Vector3(0.5, 0.45, 0.35)
@export var titresim_figur := Vector3(0.4, 0.55, 0.28)
@export var titresim_final := Vector3(0.8, 0.8, 0.6)

func asama_tuslari(asama: int) -> Array[String]:
	match asama:
		1:
			return asama1_tuslari
		2:
			return asama2_tuslari
	return asama3_tuslari

# Iki tus kolda komsu mu (tek basparmakla birlikte basilabilir): kombo_ciftleri'nden biri
func komsu(t1: String, t2: String) -> bool:
	for c in kombo_ciftleri:
		if (c[0] == t1 and c[1] == t2) or (c[0] == t2 and c[1] == t1):
			return true
	return false

# Zamanin asamasi (1, 2, 3)
func asama(t: float) -> int:
	if t < asama_sinirlari[0]:
		return 1
	if t < asama_sinirlari[1]:
		return 2
	return 3

# O andaki tempo: bpm_bas'tan bpm_son'a dogrusal
func bpm(t: float) -> float:
	return lerpf(bpm_bas, bpm_son, clampf(t / maxf(tur_suresi, 0.001), 0.0, 1.0))

# Taban carpan (bag bonusu haric): seriye gore 1..4
func taban_carpan(seri: int) -> int:
	var c := 1
	for e in carpan_esikleri:
		if seri >= e:
			c += 1
	return c
