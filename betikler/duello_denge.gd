class_name DuelloDenge
extends Resource

# Duello (yerel 2v2 arena dovusu) - tum sayisal degerler. Hicbiri koda gomulmez.
# "tarif" = Emre'nin tarifindeki deger (sayilarin hepsi VARSAYIM, takim oynayip ayarlar).
# "EK VARSAYIM" = tarifte hic olmayan, taslak icin secilmis deger.
# Konumlar arenanin merkezine gore metre: u (yanal), v (derinlik), z (yukseklik).
# Ekranda sol = (-u, -v) yonu (mavi), sag = (+u, +v) yonu (kirmizi), yukari = (-u, +v).

@export_group("Arena")
@export var arena_yari := Vector2(11.0, 7.0)           # 22 x 14 m (13 Aralik: 26 x 16 ekranda fazla buyuktu)
# Kolonlar (u, v, yaricap). Nokta simetrik (her kolonun -u, -v esi var): iki taraf esit.
# Ortada dovus icin acik alan; kolonlar birbirine ve duvara en az 3 m.
@export var kolonlar: Array[Vector3] = [
	Vector3(-4.5, 3.3, 0.7), Vector3(4.5, -3.3, 0.7),
	Vector3(-4.5, -3.3, 0.7), Vector3(4.5, 3.3, 0.7)]
@export var kolon_boyu := 3.3                         # m (cizim ve "kolonun arkasinda baslama" testi)
# Baslangic yerleri: mavi; kirmizi bunlarin (-u, -v) aynasi. EK VARSAYIM.
# Hicbir baslangic ekranda bir kolonun arkasina dusmez (test dogrular).
@export var sovalye_baslangic := Vector2(-8.0, -2.0)
@export var ruh_baslangic := Vector2(-9.5, 0.5)

@export_group("Tur akisi")
@export var geri_sayim := 3.0
@export var raunt_suresi := 60.0
@export var raunt_arasi := 2.5
@export var raunt_arasi_sifirlama := 1.2              # EK VARSAYIM: aranin bu aninda konumlar sifirlanir, raunt_no artar
@export var kazanma_raunt := 2                        # ilk 2 raundu alan kazanir (en cok 3 raunt)
@export var ani_olum_cani := 1.0
@export var can_esitlik_payi := 0.001                 # EK VARSAYIM: sure dolunca can yuzdesi farki bundan kucukse esit
@export var puan_kazanan := 5
@export var puan_kaybeden := 2
@export var yeniden_bekleme := 0.8
@export var son_vurus_suresi := 0.7                   # gercek zaman
@export var son_vurus_olcek := 0.3
@export var girdi_tamponu := 0.12
@export var itme_suresi := 0.18                       # her itme bu surede kayarak biter
@export var azami_sendeleme := 0.6

@export_group("Sovalye")
@export var sovalye_can := 140.0                       # tarif 100; 1. tur 130; 13 Aralik olcum 140 (ilk dusen sovalye %45-65 hedefi)
@export var sovalye_hizi := 7.5
@export var sovalye_yaricapi := 0.5                   # EK VARSAYIM
@export var stamina_ust := 100.0
@export var stamina_gecikme := 0.6
@export var stamina_dolum := 30.0
@export var savururken_hiz := 0.35                    # EK VARSAYIM: hazirlik / toparlanmada kosu carpani

@export_group("Kombo (Kare)")
@export var kombo_hasar: Array[float] = [8.0, 8.0, 15.0]
@export var kombo_stamina: Array[float] = [10.0, 10.0, 16.0]
@export var kombo_hazirlik: Array[float] = [0.06, 0.06, 0.10]
@export var kombo_etkin: Array[float] = [0.08, 0.08, 0.10]
@export var kombo_toparlanma: Array[float] = [0.14, 0.14, 0.24]
@export var kombo_itme: Array[float] = [0.4, 0.4, 3.5]        # ilk ikisi EK VARSAYIM
@export var kombo_sendeleme: Array[float] = [0.15, 0.15, 0.3] # ilk ikisi EK VARSAYIM
@export var kombo_adim_mesafe := 0.7
@export var kombo_adim_durma := 1.0                   # EK VARSAYIM: ileri adim hedefe bundan fazla yaklasmaz
@export var kombo_menzili := 1.9
@export var kombo_acisi := 65.0
@export var kombo_penceresi := 0.35
@export var yonelme_menzili := 2.8
@export var yonelme_acisi := 75.0
@export var sektirme_hiz_carpani := 1.2
@export var top_hiz_ust := 34.0                       # EK VARSAYIM: sektirilen topun hiz tavani
@export var yakin_ust_z := 0.5                        # EK VARSAYIM: hedef bundan yuksekteyse kilic / tekme / dalis iskalar
@export var ruh_yakin_sendeleme := 0.2                 # EK VARSAYIM: ruha kilic isabetinde en az bu kadar sendeleme

@export_group("Dash (Daire)")
@export var dash_suresi := 0.15
@export var dash_mesafe := 5.0
@export var dash_dokunulmaz := 0.12
@export var dash_stamina := 22.0
@export var dash_bekleme := 0.4                         # 0,5 -> 0,4 (koordinator onerisi)
@export var dash_vurus_penceresi := 0.2

@export_group("Ziplama (Carpi) ve dalis")
@export var ziplama_suresi := 0.5
@export var ziplama_tepe := 1.6
@export var ziplama_stamina := 8.0
@export var hava_kontrol := 0.85                      # EK VARSAYIM: havada kosu hizi carpani
@export var top_alt_gecis_z := 1.2                    # sovalye bundan yuksekteyken top altindan gecer
@export var inis_suresi := 0.06                       # EK VARSAYIM
@export var dalis_stamina := 18.0
@export var dalis_inis_hizi := 16.0                   # EK VARSAYIM (m/sn asagi)
@export var dalis_ileri_hizi := 6.0                   # EK VARSAYIM
@export var dalis_yaricap := 2.2
@export var dalis_hasar := 12.0
@export var dalis_itme := 2.0
@export var dalis_sendeleme := 0.25                   # EK VARSAYIM
@export var dalis_toparlanma := 0.22                  # EK VARSAYIM

@export_group("Tekme (Ucgen)")
@export var tekme_hazirlik := 0.08
@export var tekme_etkin := 0.06                       # EK VARSAYIM
@export var tekme_toparlanma := 0.2                   # EK VARSAYIM
@export var tekme_menzili := 2.1
@export var tekme_acisi := 50.0
@export var tekme_hasar := 5.0
@export var tekme_itme := 5.5
@export var tekme_sendeleme := 0.35
@export var tekme_stamina := 18.0
@export var tekme_bekleme := 1.0
@export var duvar_hasari := 8.0
@export var duvar_sersem := 0.6
@export var duvar_carpma_esigi := 0.5                 # EK VARSAYIM: engelin itmeyi kesme orani bunu asarsa "carpma"

@export_group("Ruh")
@export var ruh_can := 85.0                            # tarif 75; bot olcumuyle 85
@export var ruh_hizi := 8.0
@export var ruh_yaricapi := 0.45                      # EK VARSAYIM
@export var mana_ust := 100.0
@export var mana_dolum := 17.0                         # 13 Aralik olcum: 22 -> 17 (surekli ates ~0,94 top/sn; dolu manayla 5 topluk seri)

@export_group("Alev topu (Kare)")
@export var top_hizi := 19.0
@export var top_yaricapi := 0.35
@export var top_hasari := 14.0                         # tarif 12; 1. tur 10; 13 Aralik: top seyrekleince 14
@export var top_sendeleme := 0.25
@export var top_itme := 1.0
@export var top_menzili := 22.0
@export var top_mana := 18.0                           # 13 Aralik olcum: 14 -> 18 (raunt basina ~75 top -> ~42)
@export var atis_araligi := 0.32
@export var atis_pozu := 0.12
@export var atis_hiz_carpani := 0.6                   # EK VARSAYIM: atis pozunda ucus carpani
@export var top_yuksekligi := 1.0
@export var top_cikis := 0.7                          # EK VARSAYIM: top ruhun bu kadar onunde dogar
@export var nisan_acisi := 20.0
@export var nisan_gucu := 0.6                         # EK VARSAYIM: "hafif" nisan yardimi (0 yok, 1 tam)
@export var top_alt_adim := 0.12                      # EK VARSAYIM: carpisma alt adimi (m)

@export_group("Isinlanma (Carpi)")
@export var isinlanma_mesafe := 6.5
@export var isinlanma_kaybolma := 0.08
@export var isinlanma_gelis := 0.12                   # EK VARSAYIM: cikis pozu
@export var isinlanma_dokunulmaz := 0.15
@export var isinlanma_bekleme := 3.0
@export var isinlanma_mana := 20.0

@export_group("Kalkan (Daire)")
@export var kalkan_suresi := 1.6
@export var kalkan_yaricapi := 1.7
@export var kalkan_dayaniklilik := 20.0
@export var kalkan_bekleme := 6.0
@export var kalkan_mana := 30.0
@export var kalkan_sovalye_menzili := 6.0
@export var kalkan_sovalye_acisi := 45.0
@export var kalkan_pozu := 0.2                        # EK VARSAYIM
@export var deflect_hiz_carpani := 1.25
@export var deflect_hasar_carpani := 1.25
@export var top_hasar_carpani_ust := 2.0               # EK VARSAYIM: art arda deflect tavani
@export var sekme_carpismaz := 0.25                    # EK VARSAYIM: sektirilen / deflect edilen top bu sure baska topla carpismaz

@export_group("Buyuk patlama (iki top)")
@export var patlama_yaricap := 4.0                     # 13 Aralik olcum: 3,4 -> 4 (patlama nakavt payi %15-25 hedefi)
@export var patlama_hasar_merkez := 30.0                # 24 -> 30
@export var patlama_hasar_kenar := 12.0                 # 10 -> 12
@export var patlama_itme := 4.5
@export var patlama_sendeleme := 0.4
@export var patlama_kalkan_emme := 20.0

@export_group("His")
@export var duraksama_hafif := 0.04
@export var duraksama_bitirici := 0.08
@export var duraksama_tekme := 0.06
@export var duraksama_top := 0.04
@export var duraksama_patlama := 0.12
@export var duraksama_nakavt := 0.18
@export var sarsinti_hafif := 4.0                     # px; hepsi EK VARSAYIM
@export var sarsinti_bitirici := 9.0
@export var sarsinti_tekme := 7.0
@export var sarsinti_duvar := 10.0
@export var sarsinti_top := 4.0
@export var sarsinti_dalis := 8.0
@export var sarsinti_patlama := 16.0
@export var sarsinti_nakavt := 14.0
@export var sarsinti_sonum := 40.0                    # px/sn

@export_group("Kamera")
@export var kamera_olcek := 73.0                      # taban: arenanin sigdigi en buyuk tam sayi (sigmazsa kod kucultup tam sayiya yuvarlar)
@export var kamera_yakinlasma := 0.0                   # 0 = sabit olcek (harf titremesi riski; Hayat Kosusu H2). 0.15 = en cok %15 yakinlasir
@export var kamera_alan := Rect2(30.0, 10.0, 1860.0, 1060.0)
@export var kamera_kenar_payi := 3.0                  # m: oyuncu kutusunun cevresi
@export var kamera_ust_z := 2.0                       # m: kadraja giren en yuksek nokta
@export var kamera_yumusatma := 3.0
@export var kamera_olcek_hizi := 1.5

@export_group("Titresim (zayif motor, guclu motor, sure) - siddetler EK VARSAYIM")
@export var titresim_isabet_veren := Vector3(0.25, 0.0, 0.06)
@export var titresim_isabet_alan := Vector3(0.3, 0.45, 0.1)
@export var titresim_bitirici_veren := Vector3(0.5, 0.3, 0.12)
@export var titresim_bitirici_alan := Vector3(0.5, 0.8, 0.18)
@export var titresim_tekme_veren := Vector3(0.4, 0.2, 0.1)
@export var titresim_tekme_alan := Vector3(0.4, 0.7, 0.15)
@export var titresim_duvar := Vector3(0.6, 1.0, 0.25)
@export var titresim_dalis := Vector3(0.5, 0.6, 0.15)
@export var titresim_top_alan := Vector3(0.4, 0.6, 0.12)
@export var titresim_top_veren := Vector3(0.2, 0.0, 0.05)
@export var titresim_deflect := Vector3(0.5, 0.2, 0.1)
@export var titresim_sektirme := Vector3(0.6, 0.3, 0.1)
@export var titresim_kalkan_kirildi := Vector3(0.5, 0.5, 0.15)
@export var titresim_patlama := Vector3(0.7, 1.0, 0.3)       # herkese
@export var titresim_nakavt := Vector3(1.0, 1.0, 0.45)
@export var titresim_kalp := Vector3(0.0, 0.35, 0.07)        # dusuk can: ciftli kisa vurus
@export var dusuk_can_esigi := 0.3
@export var kalp_araligi := 0.9
