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
@export var kamera_yakin := 48.0                # px / izdusum birimi (plandaki ortografik 14)
@export var kamera_uzak := 29.0                 # (plandaki ortografik 24)
@export var kamera_ileri := 11.0                 # PLANDA YOK: kadraji ileri kaydirma (m)
@export var kamera_yumusatma := 6.0             # PLANDA YOK

@export_group("PLANDA YOK - takim karari bekliyor")
@export var kor_carpma_isisi := 30.0            # korun sovalyeye carpmasinin bedeli
@export var kor_bosluk := 1.2                   # kor dongusundeki bekleme
@export var kor_dusme_suresi := 0.35
@export var ates_topu_hizi := 6.0
@export var yeniden_yanma_uyarisi := 0.5        # kontrol listesi: yanmadan once 0,5 sn uyari
@export var sovalye_yaricapi := 0.5
@export var ruh_yuksekligi := 1.1
@export var figur_olcegi := 1.4          # karakterler okunsun diye buyutme

@export_group("Kontrol")
# false: cubuk yukari = parkur boyunca ileri (serit gorece, varsayilan)
# true : cubuk yukari = ekranda yukari (izometrik ekran gorece)
@export var ekran_gorece_kontrol := false
