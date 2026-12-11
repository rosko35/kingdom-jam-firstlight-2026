class_name Denge extends Resource
# Tum denge degerleri (CLAUDE.md 2.9). Koda gomulmez; denge.tres'ten okunur.

@export_group("Parkur")
@export var parkur_uzunlugu := 240.0
@export var serit_genisligi := 8.0

@export_group("Sovalye")
@export var sovalye_kosu_hizi := 5.0
@export var atilma_hizi := 12.0
@export var atilma_suresi := 0.25
@export var atilma_bekleme := 1.2
@export var atilma_isi := 20.0
@export var sicrama_yuksekligi := 1.2
@export var sicrama_mesafesi := 3.0

@export_group("Odun")
@export var odun_isinma_alev := 60.0
@export var odun_isinma_kizgin_zemin := 15.0
@export var odun_sogumasi := 15.0
@export var tutusma_suresi := 3.0
@export var yeni_odun_bekleme := 2.5
@export var odun_sarma_isinma_orani := 0.5
@export var odun_sarma_hiz_kaybi := 0.4

@export_group("Ruh")
@export var ruh_ucus_hizi := 9.0
@export var ruh_bag_siniri := 12.0
@export var ruh_yuksekligi := 1.5  # plan tablosunda yok; gri kutu icin sabit ucus yuksekligi
@export var sondurme_menzili := 2.5
@export var sondurme_suresi := 3.0
@export var sondurme_enerjisi := 25.0
@export var odun_kurtarma_isi := 50.0
@export var odun_kurtarma_enerjisi := 0.0
@export var odun_kurtarma_bekleme := 4.0
@export var ruh_ruzgari_suresi := 2.0
@export var ruh_ruzgari_hiz_orani := 0.3
@export var ruh_enerji_ust := 100.0
@export var ruh_enerji_dolum := 12.0

@export_group("Lav")
@export var lav_gecikme := 8.0
@export var lav_baslangic_hizi := 3.0
@export var lav_bitis_hizi := 4.6
@export var lav_azami_uzaklik := 32.0

@export_group("Kamera")
@export var kamera_size_yakin := 14.0
@export var kamera_size_uzak := 24.0
