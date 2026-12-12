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
@export var lav_yetisme_hizi := 8.0  # plan tablosunda yok (varsayim): 32 m'den fazla geride kalinca lavin kapatma hizi

@export_group("Engeller")
# Plan 2.4 metninde var, 2.9 tablosunda yok
@export var gayzer_uyari := 1.0
@export var gayzer_puskurme := 1.5
@export var gayzer_bosluk := 2.0
@export var kopru_cokme_suresi := 1.5
@export var kor_bekleme := 1.0  # halka belirdikten kor dusene kadar
@export var yeniden_yanma_uyarisi := 0.5  # plan bolum 11: sondurulen alev yanmadan once uyarir
# Plan tablosunda yok (varsayim)
@export var gayzer_boyutu := 2.4  # kare taban kenari (m)
@export var gayzer_yuksekligi := 3.0
@export var ates_topu_hizi := 4.0  # m/sn, seridi enine kat eder
@export var ates_topu_yaricapi := 0.4  # sicramayla (1,2 m) asilabilsin diye kucuk
@export var kopru_uzunlugu := 5.0  # 5 m/sn kosuyla 1 sn; 1,5 sn icinde rahat gecilir, 3 m'lik sicramayla asilmaz
@export var kor_araligi := 1.2  # sn, yeni halka araligi
@export var kor_halka_yaricapi := 1.5
@export var kor_isisi := 30.0  # halkanin icindeyken kor carparsa tek seferlik isi
@export var kor_dusme_yuksekligi := 6.0

@export_group("Kamera")
@export var kamera_size_yakin := 14.0
@export var kamera_size_uzak := 24.0
# Sarsinti: plan 7.3'te olaylar var, sayi yok (varsayim). Siddet 0-1; kayma = siddet * azami (m)
@export var sarsinti_azami := 0.6
@export var sarsinti_frekansi := 25.0  # gurultu orneklemesi (Hz)
@export var sarsinti_menzili := 12.0  # gayzer/kopru bu uzaklikta degilse kamera sarsilmaz
@export var sarsinti_tutusma := Vector2(0.5, 0.4)  # (siddet, sure sn)
@export var sarsinti_gayzer := Vector2(0.25, 0.3)
@export var sarsinti_kopru := Vector2(0.7, 0.5)

@export_group("Titresim")
# Plan 9.7 olaylari verir, sayi vermez: asagidakilerin hepsi varsayim. Siddetler 0-1 (zayif, guclu motor)
@export var titresim_odun_esigi := 60.0  # plan: isi 60 ustu
@export var titresim_odun_az := Vector2(0.1, 0.0)  # esikte (zayif, guclu)
@export var titresim_odun_cok := Vector2(0.5, 0.0)  # isi 100'e yakin
@export var titresim_tutusma := Vector2(0.8, 1.0)
@export var titresim_tutusma_aralik := 0.15  # kesik kesik: acik/kapali sn
@export var titresim_sondurme := Vector2(0.0, 0.8)
@export var titresim_sondurme_suresi := 0.12
@export var titresim_lav_mesafesi := 12.0  # lav bu uzakliktan yakinsa uguldar
@export var titresim_lav_az := Vector2(0.0, 0.1)
@export var titresim_lav_cok := Vector2(0.0, 0.6)
@export var titresim_yakin_mesafe := 6.0  # gayzer/kopru "yakinda" sayilir
@export var titresim_orta := Vector2(0.5, 0.5)
@export var titresim_orta_suresi := 0.3  # plan: 0,3 sn
@export var titresim_inis := Vector2(0.2, 0.0)
@export var titresim_inis_suresi := 0.08
@export var titresim_atilma := Vector2(0.3, 0.0)
@export var titresim_atilma_suresi := 0.1
@export var titresim_yenileme := 0.15  # surekli titresimin tek istek suresi
@export var inis_en_az_havada := 0.1  # bundan kisa havada kalma inis sayilmaz

@export_group("Tur")
@export var geri_sayim_suresi := 3.0  # plan: 3, 2, 1
# Vurus aninda duraksama: plan olaylari ve sureyi vermez (varsayim)
@export var duraksama_suresi := 0.1  # gercek sn
@export var duraksama_olcegi := 0.05  # Engine.time_scale (0 degil: oyun donuk kalmaz)
