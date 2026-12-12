class_name Denge
extends Resource

# Plan bolum 2.9 - baslangic denge degerleri. Hicbiri koda gomulmez.
# "PLANDA YOK" yazanlar plandan gelmiyor; takim oynayip karar verince duzeltilir.

@export_group("Parkur")
@export var parkur_uzunlugu := 240.0
@export var bolum_sayisi := 3
@export var serit_genisligi := 8.0
@export var serit_ayirici_genisligi := 4.0      # PLANDA YOK

@export_group("Sovalye")
@export var kosu_hizi := 5.0
@export var atilma_hizi := 12.0
@export var atilma_suresi := 0.25
@export var atilma_beklemesi := 1.2
@export var atilma_isisi := 20.0
@export var sicrama_yuksekligi := 1.2
@export var sicrama_mesafesi := 3.0
@export var sarma_isi_carpani := 0.5            # isinma yariya iner
@export var sarma_hiz_carpani := 0.6            # kosu hizi %40 duser

@export_group("Kutsal odun")
@export var isi_ust_siniri := 100.0
@export var alev_isinmasi := 85.0
@export var kizgin_zemin_isinmasi := 26.0
@export var odun_sogumasi := 9.0
@export var tutusma_suresi := 3.0
@export var yeni_odun_beklemesi := 2.5
@export var kurtarma_isisi := 50.0
@export var duman_esigi := 60.0

@export_group("Ruh")
@export var ruh_hizi := 9.0
@export var bag_siniri := 12.0
@export var sondurme_menzili := 2.5
@export var sondurme_suresi := 3.0
@export var sondurme_enerjisi := 30.0
@export var kurtarma_beklemesi := 6.0
@export var ruzgar_suresi := 2.0
@export var ruzgar_hizi := 0.3
@export var enerji_ust_siniri := 100.0
@export var enerji_dolumu := 7.0

@export_group("Lav")
@export var lav_gecikmesi := 8.0
@export var lav_baslangic_hizi := 3.0
@export var lav_bitis_hizi := 5.1      # kosu hizinin ustunde: son bolumde onceden pay biriktirmis olmak gerekir
@export var lav_en_cok_geride := 24.0

@export_group("Karsi seride mudahale (plan 12)")
@export var tasima_omru := 10.0                 # toplanan kor bu sure sonunda soner
@export var birakilan_alev_omru := 6.0
@export var birakilan_alev_eni := 3.0
@export var birakilan_alev_boyu := 2.5

@export_group("Puan (plan 2.7)")
@export var puan_birinci := 5
@export var puan_ikinci := 2
@export var puan_daha_uzak := 1

@export_group("Engeller")
@export var gayzer_uyari := 1.0
@export var gayzer_puskurme := 1.5
@export var gayzer_bosluk := 2.0
@export var kopru_cokme_suresi := 1.5
@export var kor_uyari_suresi := 1.0

@export_group("Kamera")
# Tek ekran: kadraj, asagidaki noktalari kapsayan kutuya gore olceklenir (alev_diyari._kamera).
# Plandaki ortografik 14 / 24 oraninin (1,7) karsiligi: yan yana en yakin, en acik durumda en uzak.
@export var kamera_yakin := 80.0                # px / izdusum birimi, en yakin (eskisi 48)
@export var kamera_uzak := 34.0                 # en uzak (eskisi 29); 24 m farkta ~44 kullanilir
@export var kamera_ileri := 12.0                # PLANDA YOK: ondeki sovalyenin onunde kadrajda tutulan yol (m), ~2 engel
@export var kamera_geri := 2.0                  # PLANDA YOK: arkadaki sovalyenin arkasinda tutulan yol (m)
@export var kamera_lav_gorus := 8.0             # PLANDA YOK: lav arkadaki sovalyeye bu kadar yakinsa (m) kadraja alinir
@export var kamera_yumusatma := 6.0             # PLANDA YOK: merkez takibi
@export var kamera_uzaklasma_hizi := 4.0        # PLANDA YOK: olcek yumusatmasi; uzaklasma hizli (kimse kadrajdan kacmasin)
@export var kamera_yakinlasma_hizi := 1.5       # PLANDA YOK: yakinlasma yavas (nefes alip vermesin)
@export var kamera_olu_bolge := 0.03            # PLANDA YOK: gereken olcek bu orandan az degisirse olcek oynamaz (titremesin)

@export_group("Bolunmus ekran - PLANDA YOK (deneme)")
# true: ekran dikey ikiye bolunur (sol mavi, sag kirmizi), her yarinin kendi kamerasi var.
# false: tek ekran kamerasi (yukaridaki Kamera grubu) aynen calisir.
# 12 Aralik: bolunmus ekrandan vazgecildi, kod duruyor ama kapali.
@export var bolunmus_ekran := false
@export var bolunmus_yakin := 74.0              # PLANDA YOK: px / izdusum birimi, en yakin
@export var bolunmus_uzak := 54.0               # PLANDA YOK: ruh ya da lav kadraja girsin diye en cok bu kadar uzaklasir
@export var bolunmus_ileri_gorus := 13.0        # PLANDA YOK: sovalyenin onunde kadrajda tutulan mesafe (m), ~2 engel
@export var bolunmus_geri_gorus := 3.0          # PLANDA YOK: sovalyenin arkasinda kadrajda tutulan mesafe (m)
@export var bolunmus_lav_gorus := 10.0          # PLANDA YOK: lav bu kadar yakinsa (m) kadraja alinir

@export_group("Titresim (plan 9.7) - sayilar PLANDA YOK")
@export var titresim_tutusma_araligi := 0.15    # kesik kesik: acik / kapali (sn)
@export var titresim_tutusma_zayif := 0.8
@export var titresim_tutusma_guclu := 1.0
@export var titresim_lav_mesafesi := 12.0       # lav bundan yakinsa sovalye kolu titrer (m)
@export var titresim_lav_zayif_az := 0.08
@export var titresim_lav_zayif_cok := 0.45
@export var titresim_lav_guclu_cok := 0.2
@export var titresim_yenileme := 0.25           # surekli titresim bu araliklarla yeniden istenir (sn)

@export_group("Kisa duraksama - PLANDA YOK")
@export var duraksama_suresi := 0.1             # odun tutusunca / takim lavda yaninca simulasyon durur (sn)

@export_group("PLANDA YOK - takim karari bekliyor")
@export var kor_carpma_isisi := 30.0            # korun sovalyeye carpmasinin bedeli
@export var kor_bosluk := 1.2                   # kor dongusundeki bekleme
@export var kor_dusme_suresi := 0.35
@export var ates_topu_hizi := 6.0
@export var yeniden_yanma_uyarisi := 0.5        # kontrol listesi: yanmadan once 0,5 sn uyari
@export var sovalye_yaricapi := 0.5
@export var ruh_yuksekligi := 1.1
@export var figur_olcegi := 1.4          # karakterler okunsun diye buyutme
# Karakterin zeminden ayrismasi (deneme, takim secer):
#   0 = eski hal (yari saydam dolgu + soluk koyu hale)
#   1 = A: dis hat takim renginde keskin "neon" kenar
#   2 = B: opak koyu ic dolgu + 1 hucrelik koyu kontur + ayak altinda takim halkasi (plan 8)
@export_range(0, 2) var karakter_belirginlik := 2

@export_group("Kontrol")
# false: cubuk yukari = parkur boyunca ileri (serit gorece, varsayilan)
# true : cubuk yukari = ekranda yukari (izometrik ekran gorece)
@export var ekran_gorece_kontrol := false
