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
@export var atilma_beklemesi := 2.0        # 12 Aralik: 1,2'de atilma spami en hizli stratejiydi
@export var atilma_isisi := 20.0
@export var sicrama_yuksekligi := 1.2
@export var sicrama_mesafesi := 3.0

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
@export var lav_bitis_hizi := 6.0      # 12 Aralik: 5,1'de lav yalnizca 24 m kuraliyla ilerliyordu
@export var lav_en_cok_geride := 24.0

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
@export var kamera_lav_gorus := 8.0             # PLANDA YOK: lav arkadaki sovalyeye bu kadar yakinsa (m) kadraja alinir (Emre'nin degeri, Denetim #01 karar 10)
@export var kamera_yumusatma := 6.0             # PLANDA YOK: merkez takibi
@export var kamera_uzaklasma_hizi := 4.0        # PLANDA YOK: olcek yumusatmasi; uzaklasma hizli (kimse kadrajdan kacmasin)
@export var kamera_yakinlasma_hizi := 1.5       # PLANDA YOK: yakinlasma yavas (nefes alip vermesin)
@export var kamera_olu_bolge := 0.03            # PLANDA YOK: gereken olcek bu orandan az degisirse olcek oynamaz (titremesin)

@export_group("Titresim (plan 9.7) - sayilar PLANDA YOK")
@export var titresim_tutusma_araligi := 0.15    # kesik kesik: acik / kapali (sn)
@export var titresim_tutusma_zayif := 0.8
@export var titresim_tutusma_guclu := 1.0
@export var titresim_lav_mesafesi := 12.0       # lav bundan yakinsa sovalye kolu titrer (m)
@export var titresim_lav_zayif_az := 0.08
@export var titresim_lav_zayif_cok := 0.45
@export var titresim_lav_guclu_cok := 0.2
@export var titresim_yenileme := 0.25           # surekli titresim bu araliklarla yeniden istenir (sn)

@export_group("Tetik efektleri - sayilar PLANDA YOK")
@export var duraksama_tutusma := 0.10           # odun tutusunca simulasyon durur (sn)
@export var duraksama_yanma := 0.12             # odun yaninca
@export var duraksama_kurtarma := 0.08          # ruh odunu kurtarinca
@export var duraksama_bitis := 0.15             # takim bitise varinca
@export var duraksama_lav := 0.10               # takim lavda yaninca
@export var sarsinti_tutusma := 6.0             # kamera sarsintisi (kopru ve gayzer mesafeyle olceklenir)
@export var sarsinti_yanma := 9.0
@export var sarsinti_kurtarma := 3.0
@export var sarsinti_sondurme := 2.0
@export var sarsinti_lav := 12.0
@export var sarsinti_kopru := 8.0
@export var sarsinti_gayzer := 5.0
@export var tetik_olay_menzili := 14.0          # gayzer / kopru olayi sovalyeye bu yakinsa (m) tetiklenir
# Titresim desenleri: (zayif, guclu, sure); (0, 0, sure) adimi aradir.
@export var titresim_yanma_deseni: Array[Vector3] = [Vector3(0.7, 1.0, 0.4)]
@export var titresim_kurtarma_deseni: Array[Vector3] = [Vector3(0.5, 0.8, 0.09), Vector3(0.0, 0.0, 0.07), Vector3(0.5, 0.8, 0.09)]
@export var titresim_sunak_deseni: Array[Vector3] = [Vector3(0.08, 0.0, 0.12), Vector3(0.2, 0.05, 0.12), Vector3(0.35, 0.12, 0.16)]
@export var titresim_bitis_deseni: Array[Vector3] = [Vector3(0.3, 0.0, 0.8)]
@export var titresim_olum_deseni: Array[Vector3] = [Vector3(1.0, 1.0, 0.3)]

@export_group("His eklemeleri (13 Aralik, Emre karari) - sayilar VARSAYIM")
# Hiz bonuslari (ruh ruzgari, buhar, kil payi) UST USTE BINMEZ: en yuksek carpan gecerli (Sovalye.hiz_carpani).
@export var buhar_suresi := 0.5                 # sondurulen alevin yerinde buhar bu kadar kalir (sn)
@export var buhar_hiz_suresi := 0.6             # kendi sovalyesi buhardan gecince hiz patlamasi suresi (sn)
@export var buhar_hizi := 0.6                   # +%60 kosu hizi
@export var tam_zamaninda_penceresi := 0.4      # sovalye alana en cok bu kadar sn sonra girecekse (sn)
@export var tam_zamaninda_iade := 0.5           # harcanan sondurme enerjisinin geri verilen orani
@export var kil_payi_duvar_mesafesi := 0.45     # yanan duvarin kenarina degmeden bu kadar yakindan gecis (m)
@export var kil_payi_gayzer_penceresi := 0.3    # gayzer puskurmeden en cok bu kadar once alandan cikis (sn)
@export var kil_payi_suresi := 0.8              # kil payi hiz bonusu suresi (sn)
@export var kil_payi_hizi := 0.25               # +%25 kosu hizi
@export var kil_payi_tekrar := 2.0              # ayni engelden bu sure icinde ikinci odul yok (sn)
@export var titresim_buhar_deseni: Array[Vector3] = [Vector3(0.25, 0.55, 0.12), Vector3(0.1, 0.2, 0.12)]
@export var titresim_tam_zamaninda_deseni: Array[Vector3] = [Vector3(0.3, 0.3, 0.06), Vector3(0.0, 0.0, 0.05), Vector3(0.45, 0.45, 0.06)]
@export var titresim_kil_payi_deseni: Array[Vector3] = [Vector3(0.15, 0.0, 0.08), Vector3(0.4, 0.3, 0.1)]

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
