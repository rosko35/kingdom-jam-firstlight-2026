class_name DuelloDenge
extends Resource

# Duello (yerel 2v2 arena dovusu) - tum sayisal degerler. Hicbiri koda gomulmez.
# "tarif" = Emre'nin tarifindeki deger (sayilarin hepsi VARSAYIM, takim oynayip ayarlar).
# "EK VARSAYIM" = tarifte hic olmayan, taslak icin secilmis deger.
# Konumlar arenanin merkezine gore metre: u (yanal), v (derinlik), z (yukseklik).
# Ekranda sol = (-u, -v) yonu (mavi), sag = (+u, +v) yonu (kirmizi), yukari = (-u, +v).

@export_group("Arena")
@export var arena_yari := Vector2(12.0, 7.5)           # 24 x 15 m (13 Aralik Emre: 22 x 14 biraz buyusun; 26 x 16 ekranda fazla buyuktu)
# Kolonlar (u, v, yaricap). Nokta simetrik (her kolonun -u, -v esi var): iki taraf esit.
# Ortada dovus icin acik alan; kolonlar birbirine ve duvara en az 3 m.
@export var kolonlar: Array[Vector3] = [
	Vector3(-5.0, 3.6, 0.7), Vector3(5.0, -3.6, 0.7),
	Vector3(-5.0, -3.6, 0.7), Vector3(5.0, 3.6, 0.7)]
@export var kolon_boyu := 3.3                         # m (cizim ve "kolonun arkasinda baslama" testi)
# Baslangic yerleri: mavi; kirmizi bunlarin (-u, -v) aynasi. EK VARSAYIM.
# Hicbir baslangic ekranda bir kolonun arkasina dusmez (test dogrular).
@export var sovalye_baslangic := Vector2(-8.7, -2.2)
@export var ruh_baslangic := Vector2(-10.4, 0.5)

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
@export var sovalye_can := 260.0   # 3. tur (Emre): 180 -> 260 //                      # 13 Aralik 2. tur (Emre): 140 -> 180
# eski not:                      # tarif 100; 1. tur 130; 13 Aralik olcum 140 (ilk dusen sovalye %45-65 hedefi)
@export var sovalye_hizi := 7.5
@export var sovalye_yaricapi := 0.5                   # EK VARSAYIM
@export var stamina_ust := 150.0                       # 13 Aralik 2. tur (Emre): 120 -> 150, dolum 38 -> 45
# eski not:                      # 13 Aralik Emre: stamina guclendi (eski 100 / 0,6 / 30)
@export var stamina_gecikme := 0.45
@export var stamina_dolum := 45.0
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
# --- agir vurus (13 Aralik, Emre karari: KARE basili; sayilar varsayim) ---
@export var agir_tutma_esigi := 0.15                  # Kare bu kadar basili kalinca yuklemeye girer (kisa basis = kombo)
@export var agir_yuk_suresi := 0.4                    # dolunca kendiliginden vurur
@export var agir_asgari_yuk := 0.1                    # bundan once birakilirsa yuk iptal (kombo zinciri surer)
@export var agir_erken_carpani := 0.6                 # dolmadan birakilan vurusun hasar carpani (dolu = 1)
@export var agir_yuruyus := 0.4                       # yuklerken yuruyus carpani
@export var agir_hasar := 26.0
@export var agir_stamina := 30.0
@export var agir_menzili := 2.3
@export var agir_acisi := 45.0
@export var agir_itme := 3.0
@export var agir_sendeleme := 0.4
@export var agir_hazirlik := 0.07
@export var agir_etkin := 0.1
@export var agir_toparlanma := 0.35
@export var agir_adim_mesafe := 0.8
@export var agir_blok_carpani := 0.5                  # normal blok kirilir: yari hasar + sendeleme
@export var duraksama_agir := 0.12
@export var sarsinti_agir := 13.0
@export var titresim_agir_yuk := Vector3(0.15, 0.1, 0.1)
@export var titresim_agir_veren := Vector3(0.7, 0.5, 0.16)
@export var titresim_agir_alan := Vector3(0.7, 1.0, 0.25)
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

# --- 13 Aralik (takim karari, Emre): sovalyenin yeni hamleleri. Sayilarin HEPSI VARSAYIM. ---
@export_group("Blok / parry (R1)")
@export var blok_penceresi := 0.28                    # R1'den sonra bu sure boyunca gelen saldiri karsilanir
@export var parry_penceresi := 0.10                   # pencerenin ilk kismi: mukemmel parry
@export var blok_toparlanma := 0.14                   # pencere bosa gecerse acik kalinan sure
@export var blok_stamina := 12.0
@export var blok_bekleme := 0.55                      # R1'e basildigi andan (mukemmel parry sifirlar)
@export var blok_yuruyus := 0.3                       # blokta kosu carpani
@export var blok_geri_itme := 0.5                     # normal blokta savunan bu kadar geri kayar (m)
@export var blok_top_hiz_carpani := 1.0               # normal blok: top ayni hizla geri doner
@export var parry_top_hiz_carpani := 1.5              # mukemmel parry: top hizlanir ve atana doner
@export var parry_top_hasar_carpani := 1.25
@export var parry_stamina_iade := 24.0
@export var parry_sendeleme := 0.5                    # mukemmel parry: saldiran sovalye sendeler
@export var parry_itme := 1.2
@export var duraksama_blok := 0.05
@export var duraksama_parry := 0.12
@export var sarsinti_blok := 5.0
@export var sarsinti_parry := 11.0

@export_group("Hucum (dash bitiminde Kare)")
@export var hucum_menzili := 5.5                      # 0 = kapali (eski dash vurusu)
@export var hucum_acisi := 50.0
@export var hucum_asgari := 1.6                       # hedef bundan yakinsa eski dash vurusu cikar
@export var hucum_hizi := 30.0
@export var hucum_azami_sure := 0.22
@export var hucum_durma := 1.1                        # hedefe bu kadar kala durup vurur
@export var hucum_etkin := 0.08
@export var hucum_toparlanma := 0.16
@export var hucum_stamina := 16.0
@export var hucum_hasar := 8.0
@export var hucum_itme := 0.6
@export var hucum_sendeleme := 0.28

@export_group("Kombo dallari (2. vurustan sonra)")
@export var kaldir_stamina := 16.0                    # Ucgen: havaya kaldiran tekme
@export var kaldir_hazirlik := 0.07
@export var kaldir_etkin := 0.07
@export var kaldir_toparlanma := 0.22
@export var kaldir_iptal_orani := 0.45                # isabet ettiyse toparlanmanin bu oranindan sonra yeni hamle
@export var kaldir_menzili := 2.1
@export var kaldir_hasar := 6.0
@export var kaldir_itme := 0.5
@export var kaldirma_suresi := 0.55                   # hedef bu sure havada / sersem
@export var kaldirma_tepe := 1.0                      # m (alev topu yine isabet eder: < top_alt_gecis_z)
@export var dal_dalis_stamina := 20.0                 # Carpi: sicrayip dalis (dalis_stamina yerine)
@export var dal_yukselis := 0.14
@export var dal_tepe := 1.5
@export var dal_ileri_hizi := 7.0

@export_group("Kilic dalgasi (L1)")
@export var dalga_stamina := 45.0
@export var dalga_bekleme := 6.0
@export var dalga_hazirlik := 0.24
@export var dalga_toparlanma := 0.3
@export var dalga_cikis := 0.6                        # dalga sovalyenin bu kadar onunde dogar
@export var dalga_menzili := 4.6
@export var dalga_hizi := 23.0
@export var dalga_yari_en := 1.1
@export var dalga_hasar := 18.0
@export var dalga_itme := 3.0
@export var dalga_sendeleme := 0.35
@export var sarsinti_dalga := 6.0

@export_group("Ruh")
@export var ruh_can := 160.0   # 3. tur (Emre): 110 -> 160 //                          # 13 Aralik 2. tur (Emre): 85 -> 110
# eski not:                           # tarif 75; bot olcumuyle 85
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

@export_group("Heal (Daire = kendine, Ucgen = esine) - 13 Aralik takim karari; kalkan ve deflect kalkti. Sayilar VARSAYIM")
@export var heal_toplam := 45.0                       # heal_suresi boyunca esit hizla dolar; can ust sinirini gecmez
@export var heal_suresi := 2.5                        # hedef hasar yerse KESILIR (kalan gelmez)
@export var heal_mana := 30.0
@export var heal_bekleme := 7.0
@export var heal_menzili := 8.0                       # esine heal icin
@export var heal_pozu := 0.2

@export_group("Bond ulti (L2) - 13 Aralik takim karari. Sayilar VARSAYIM")
@export var ulti_bar_ust := 100.0
@export var ulti_hasar_orani := 0.38                   # verilen her 1 hasar bari bu kadar doldurur
@export var ulti_yakin_mesafe := 6.0                  # esler bundan yakinsa
@export var ulti_yakin_carpani := 1.5                 # ... verilen hasardan dolum bu kadar hizli
@export var ulti_yenen_orani := 0.16                  # yenen her 1 hasar (geride kalan da acabilsin)
@export var duraksama_ulti_basla := 0.15              # basinca tam donma (freeze frame)
@export var ulti_sinema_olcek := 0.15                 # sinematikte (birikim / verme / aura) dunyanin zaman olcegi; 4 oyuncu girdi alamaz
@export var ulti_kamera_olcek := 115.0                # sinematikte kamera olcegi (px/m), ciftin ortasina odak
@export var ulti_kamera_hizi := 12.0                  # 1/sn (~0,25 sn'de yakinlasir)
@export var ulti_kamera_donus_hizi := 9.0             # savurmada geri acilma
@export var duraksama_ulti_isabet := 0.06
@export var sarsinti_ulti_isabet := 9.0
@export var ulti_birikim := 0.6                       # ruh buyuk topu biriktirir
@export var ulti_verme := 0.25                        # top ruhtan sovalyeye ucar
@export var ulti_aura_suresi := 0.5                  # sovalye auraya burunur
@export var ulti_toparlanma := 0.35                   # savurustan sonra kilit suresi
@export var ulti_top_sayisi := 5
@export var ulti_zayif_top_sayisi := 3                # yalniz sovalye ayaktaysa
@export var ulti_top_hasar := 18.0                    # 5 top = 90 (sovalye caninin yarisi)
@export var ulti_tek_hasar := 40.0                    # yalniz ruh ayaktaysa tek buyuk top
@export var ulti_buyuk_yaricap := 1.8                 # buyuk topun yaricap carpani
@export var ulti_yelpaze := 55.0                      # derece (+-)
@export var ulti_top_hizi := 13.0
@export var ulti_donus := 5.5                         # rad/sn: gudum donus siniri
@export var ulti_gudum_gecikme := 0.26
@export var ulti_top_menzili := 20.0
@export var ulti_cikis := 0.9
@export var ulti_blok_carpani := 0.5                  # sovalyenin blogu sektirmez, hasari yariya indirir
@export var ulti_itme := 0.5
@export var ulti_sendeleme := 0.2
@export var duraksama_ulti := 0.1
@export var sarsinti_ulti := 14.0
@export var titresim_ulti_doldu := Vector3(0.5, 0.3, 0.25)
@export var titresim_ulti_basladi := Vector3(0.8, 0.8, 0.4)
@export var titresim_ulti_dalga := Vector3(1.0, 0.7, 0.25)
@export var titresim_ulti_alan := Vector3(0.6, 0.9, 0.15)
@export var titresim_heal := Vector3(0.2, 0.0, 0.12)

@export_group("Sunum: hasar / heal sayilari (13 Aralik, Emre)")
@export var sayi_kritik_esik := 15.0                  # bu ve ustu hasar kritik gorunumle (turuncu, yildizli)
@export var sayi_azami := 14                          # ayni anda en cok sayi (havuz siniri)
@export var sayi_olcek := 2.0                         # hasar / heal sayisi cizim olcegi (tam sayi)
@export var sayi_kritik_olcek := 1.0                  # kritik sayi (atlasi zaten iri) olcegi
@export var ulti_aura_giris := 0.22                   # top emilir, aura asagidan yukari buyur (sn)
@export var heal_sayi_adimi := 9.0                    # heal bu kadar can verdikce "+N" cikar

@export_group("Sektirme")
@export var top_hasar_carpani_ust := 2.0               # EK VARSAYIM: art arda sektirme tavani
@export var sekme_carpismaz := 0.25                    # EK VARSAYIM: sektirilen top bu sure baska topla carpismaz

@export_group("Buyuk patlama (iki top)")
@export var patlama_yaricap := 4.0                     # 13 Aralik olcum: 3,4 -> 4 (patlama nakavt payi %15-25 hedefi)
@export var patlama_hasar_merkez := 30.0                # 24 -> 30
@export var patlama_hasar_kenar := 12.0                 # 10 -> 12
@export var patlama_itme := 4.5
@export var patlama_sendeleme := 0.4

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
@export var titresim_sektirme := Vector3(0.6, 0.3, 0.1)
@export var titresim_patlama := Vector3(0.7, 1.0, 0.3)       # herkese
@export var titresim_nakavt := Vector3(1.0, 1.0, 0.45)
@export var titresim_blok := Vector3(0.35, 0.25, 0.08)
@export var titresim_parry := Vector3(0.9, 0.5, 0.14)
@export var titresim_parry_yiyen := Vector3(0.3, 0.7, 0.16)
@export var titresim_hucum := Vector3(0.3, 0.0, 0.08)
@export var titresim_hucum_alan := Vector3(0.45, 0.7, 0.14)
@export var titresim_kaldir_veren := Vector3(0.45, 0.2, 0.1)
@export var titresim_kaldir_alan := Vector3(0.5, 0.8, 0.2)
@export var titresim_dalga_hazir := Vector3(0.2, 0.0, 0.2)
@export var titresim_dalga := Vector3(0.7, 0.5, 0.16)
@export var titresim_dalga_alan := Vector3(0.5, 0.9, 0.2)
@export var titresim_kalp := Vector3(0.0, 0.35, 0.07)        # dusuk can: ciftli kisa vurus
@export var dusuk_can_esigi := 0.3
@export var kalp_araligi := 0.9
