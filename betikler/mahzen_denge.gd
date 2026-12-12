class_name MahzenDenge
extends Resource

# Golge Mahzeni (2. minigame) - tum sayisal degerler. Hicbiri koda gomulmez.
# "VARSAYIM" yazanlar Emre'nin tarifinde "varsayim" diye gecen ya da tarifte hic olmayan,
# taslak icin secilmis degerlerdir; Ali test edip karar verince degisir.
# Konumlar odanin yerel koordinatinda (metre): u = sol-ust -> sag-alt, v = sol-alt -> sag-ust.

@export_group("Oda")
@export var oda_eni := 16.0                 # VARSAYIM (tarif: ~16-18 m kare), u ekseni
@export var oda_boyu := 16.0                # VARSAYIM, v ekseni
@export var ara_duvar := 1.0                # VARSAYIM: iki oda arasindaki ortak (perde) duvarin kalinligi
@export var duvar_kalinligi := 0.6          # VARSAYIM: dis duvarlarin cizim kalinligi
@export var arka_duvar_boyu := 2.6          # VARSAYIM: ekranda ustte kalan iki duvar
@export var on_duvar_boyu := 0.5            # VARSAYIM: ekranda altta kalan iki duvar alcak (odayi ortmesin)
@export var perde_on_boyu := 1.0            # VARSAYIM: ortak perde duvari mavi odada on tarafta; okunsun diye biraz yuksek
@export var sutun_boyu := 2.8               # VARSAYIM
# Sutunlar (yerel; konum + boyut). Iki odada birebir ayni.
@export var sutunlar: Array[Rect2] = [      # VARSAYIM: 2x2 dizilim, 1,2 m kare
	Rect2(4.4, 4.4, 1.2, 1.2), Rect2(10.4, 4.4, 1.2, 1.2),
	Rect2(4.4, 10.4, 1.2, 1.2), Rect2(10.4, 10.4, 1.2, 1.2)]
@export var sovalye_baslangic := Vector2(13.8, 2.2)   # VARSAYIM: ekranin altindaki kose
@export var ruh_baslangic := Vector2(12.8, 2.0)       # VARSAYIM
@export var golem_baslangic := Vector2(8.0, 13.0)     # VARSAYIM: ekranin ustundeki kose tarafi
# Golem devriyesi (yerel, dongu). Yol bulma (AStarGrid2D) sutunlarin cevresinden dolastirir.
@export var devriye: Array[Vector2] = [     # VARSAYIM: odanin arka yarisinda sekiz cizen bir dongu
	Vector2(8.0, 13.0), Vector2(3.0, 13.0), Vector2(3.0, 8.0), Vector2(8.0, 8.0),
	Vector2(13.0, 8.0), Vector2(13.0, 13.0)]
@export var yol_hucresi := 0.5              # VARSAYIM: golem yol bulma izgarasi (m)

@export_group("Isik (ruh)")
@export var isik_en_kucuk := 1.8            # tarif
@export var isik_en_buyuk := 7.0            # tarif
@export var isik_buyume := 4.0              # VARSAYIM (tarif: ~4 m/sn)
@export var isik_kuculme := 6.0             # VARSAYIM (tarif: ~6 m/sn)
@export var isik_bant_sayisi := 6           # VARSAYIM: isik merkezden kenara bu kadar kademede kararir
@export var sovalye_karanlik := 0.8         # VARSAYIM: karanlikta sovalye silueti bu oranda kararir (1 = gorunmez)
@export var perde_parlakligi := 0.22        # VARSAYIM: ortak perde duvari karanlikta da bu kadar seziliyor

@export_group("Golem")
@export var golem_yaricapi := 0.6           # VARSAYIM
@export var golem_devriye_hizi := 1.4       # tarif (varsayim)
@export var golem_fark_esigi := 2.4         # tarif (varsayim): isik yaricapi bunu asinca fark eder
@export var golem_esik_hizi := 2.0          # tarif (varsayim): esikteki kosu hizi
@export var golem_en_yuksek_hiz := 6.2      # tarif (varsayim): en buyuk isikta / kivilcimda
@export var golem_arama_hizi := 2.0         # VARSAYIM: isik kisilinca son gordugu yere bu hizla gider
@export var golem_arama_beklemesi := 1.5    # tarif (varsayim)
@export var golem_kukreme := 2.0            # tarif (varsayim): yakaladiktan sonra yerinde bekler
@export var golem_yol_yenileme := 0.25      # VARSAYIM: yol bu araliklarla yeniden hesaplanir (sn)

@export_group("Sovalye")
@export var sovalye_hizi := 5.0             # tarif
@export var sovalye_yaricapi := 0.5         # VARSAYIM (yakalama: yaricap toplami ~1,1 m)
@export var kilic_menzili := 1.3            # tarif (varsayim)
@export var muhur_vurus_sayisi := 3         # tarif (varsayim)
@export var kilic_beklemesi := 0.35         # tarif (varsayim): vuruslar arasi
@export var kilic_animasyonu := 0.3         # VARSAYIM: savurma pozunun suresi
@export var kalkan_menzili := 2.6           # tarif (varsayim)
@export var kalkan_acisi := 70.0            # VARSAYIM: "onundeki" = bakis yonunden bu kadar derece icinde
@export var kalkan_yavaslatma := 2.5        # tarif (varsayim): sure (sn)
@export var kalkan_hiz_carpani := 0.35      # tarif (varsayim): golem %35 hiza duser
@export var kalkan_beklemesi := 5.0         # tarif (varsayim)
@export var kalkan_animasyonu := 0.35       # VARSAYIM
@export var sersem_suresi := 2.5            # tarif (varsayim)
@export var yakalanma_korumasi := 1.0       # VARSAYIM: sersemleme bitince bu kadar sure yeniden yakalanmaz

@export_group("Ruh")
@export var ruh_hizi := 9.0                 # tarif
@export var ruh_yuksekligi := 1.1           # VARSAYIM (Alev Diyari ile ayni)
@export var kivilcim_omru := 4.0            # tarif (varsayim)
@export var kivilcim_yaricapi := 7.0        # tarif (varsayim): en buyuk isik gibi
@export var kivilcim_beklemesi := 9.0       # tarif (varsayim)

@export_group("Muhur")
@export var muhur_sayisi := 3               # tarif
@export var muhur_arasi := 5.0              # tarif: birbirine en az bu kadar uzak
@export var muhur_kenar_payi := 2.0         # VARSAYIM: duvara en az bu kadar uzak
@export var muhur_sutun_payi := 1.0         # VARSAYIM: sutun kenarina en az bu kadar uzak
@export var muhur_golem_payi := 3.0         # VARSAYIM: golem baslangicina en az bu kadar uzak
@export var muhur_sovalye_payi := 3.0       # VARSAYIM: sovalye baslangicina en az bu kadar uzak
@export var muhur_yaricapi := 0.8           # VARSAYIM: yerdeki runlu dairenin cizim yaricapi

@export_group("Tur ve puan")
@export var geri_sayim := 3.0               # tarif
@export var tur_suresi := 120.0             # tarif (varsayim)
@export var puan_kazanan := 5               # tarif (varsayim)
@export var puan_kaybeden := 2              # tarif (varsayim)
@export var puan_berabere := 2              # tarif (varsayim)

@export_group("Kamera (yari basina)")
@export var kamera_yakin := 72.0            # VARSAYIM (tarif: ~72): px / izdusum birimi
@export var kamera_uzak := 48.0             # VARSAYIM (tarif: ~48, tum oda)
@export var kamera_golem_gorus := 7.0       # VARSAYIM: golem sovalyeye bundan yakinsa kadraja alinir (m)
@export var kamera_yumusatma := 6.0         # VARSAYIM
@export var kamera_olcek_hizi := 3.0        # VARSAYIM
@export var sarsinti_yakalanma := 9.0       # VARSAYIM: yakalanma sarsintisi (px)
@export var duraksama_suresi := 0.1         # tarif: yakalanmada kisa duraksama

@export_group("Karakter cizimi")
@export var figur_olcegi := 1.4             # Alev Diyari ile ayni
@export_range(0, 2) var karakter_belirginlik := 2   # Alev Diyari 0.2 ile ayni anlam

@export_group("Titresim - VARSAYIM")
@export var titresim_golem_mesafesi := 8.0  # tarif: golem bundan yakinsa sovalye kolu titrer
@export var titresim_golem_zayif_az := 0.05
@export var titresim_golem_zayif_cok := 0.45
@export var titresim_golem_guclu_cok := 0.2
@export var titresim_yakalanma := Vector3(1.0, 1.0, 0.5)    # zayif, guclu, sure
@export var titresim_muhur_vurus := Vector3(0.2, 0.35, 0.08)
@export var titresim_muhur_kirildi := Vector3(0.45, 0.6, 0.25)
@export var titresim_kivilcim := Vector3(0.25, 0.4, 0.12)
@export var titresim_yenileme := 0.25
