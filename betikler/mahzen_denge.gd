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
@export var golem_kukreme_sonrasi_sakin := 2.5   # K3 eki, Ali onayi bekliyor: kukremeden sonra kendi takim isigini yok sayma (sn)
@export var yol_hucresi := 0.5              # VARSAYIM: golem yol bulma izgarasi (m)
@export var yol_izgara_payi := 0.05         # VARSAYIM: yol izgarasinda golem yaricapina eklenen pay (m)

@export_group("Isik (ruh)")
@export var isik_en_kucuk := 1.2            # 12 Aralik Ali karari K1, gecici: Ali oynayinca kesinlesir (tarif 1,8)
@export var isik_en_buyuk := 7.0            # tarif
@export var isik_buyume := 4.0              # VARSAYIM (tarif: ~4 m/sn)
@export var isik_kuculme := 6.0             # VARSAYIM (tarif: ~6 m/sn)
@export var isik_bant_sayisi := 6           # VARSAYIM: isik merkezden kenara bu kadar kademede kararir
@export var sovalye_karanlik := 0.8         # VARSAYIM: karanlikta sovalye silueti bu oranda kararir (1 = gorunmez)
@export var perde_parlakligi := 0.22        # VARSAYIM: ortak perde duvari karanlikta da bu kadar seziliyor
@export var isik_rengi: Array[Color] = [Color("#a8ccff"), Color("#ffb4a0")]   # takim isik renkleri (mevcut sabit)
@export var kivilcim_rengi := Color("#ffe08a")   # mevcut sabit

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
@export var golem_arama_varis := 0.35       # VARSAYIM: arama hedefine bu kadar yaklasinca vardi sayilir (m)
@export var golem_devriye_varis := 0.3      # VARSAYIM: devriye noktasina varis esigi (m)
@export var golem_yol_hedef_esigi := 0.4    # VARSAYIM: hedef bu kadar kayarsa yol yenilenir (m)
@export var golem_donus_hizi := 8.0         # VARSAYIM (cizim): bakis yonunun donus hizi
@export var golem_adim_katsayisi := 2.2     # VARSAYIM (cizim, Kaan alani): yurunen metre basina adim fazi
@export var golem_adim_oturma := 6.0        # VARSAYIM (cizim, Kaan alani): durunca adimin yerine oturma hizi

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
@export var yakalanma_korumasi := 2.0       # 12 Aralik Ali karari K3 (eski 1,0): sersemleme bitince bu kadar sure yeniden yakalanmaz
@export var sovalye_donus_hizi := 12.0      # VARSAYIM (cizim, Kaan alani)
@export var sovalye_bekleme_temposu := 1.2  # VARSAYIM (cizim, Kaan alani)
@export var sovalye_kosu_temposu := 8.0     # VARSAYIM (cizim, Kaan alani)
@export var sovalye_kosu_tempo_carpani := 1.2   # VARSAYIM (cizim, Kaan alani)
@export var muhur_parlama_vurus := 0.25     # VARSAYIM (cizim): vurusta muhur parlamasi (sn)
@export var muhur_parlama_kirilma := 0.5    # VARSAYIM (cizim): kirilmada muhur parlamasi (sn)

@export_group("Ruh")
@export var ruh_hizi := 9.0                 # tarif
@export var ruh_yuksekligi := 1.1           # VARSAYIM (Alev Diyari ile ayni)
@export var kivilcim_omru := 4.0            # tarif (varsayim)
@export var kivilcim_yaricapi := 7.0        # tarif (varsayim): en buyuk isik gibi
@export var kivilcim_beklemesi := 9.0       # tarif (varsayim)
@export var kivilcim_sonum_suresi := 0.6    # VARSAYIM: kivilcimin son bu kadar saniyesinde isik kuculur
@export var kivilcim_sonum_oran := 0.6      # VARSAYIM: sonum sirasinda isik yaricapinin inecegi oran
@export var ruh_suzulme_hizi := 1.8         # VARSAYIM (cizim, Kaan alani)
@export var ruh_suzulme_genligi := 0.12     # VARSAYIM (cizim, Kaan alani)
@export var ruh_donus_hizi := 10.0          # VARSAYIM (cizim, Kaan alani)
@export var kivilcim_pozu := 0.4            # VARSAYIM (cizim, Kaan alani): kivilcim birakma pozunun suresi

@export_group("Muhur")
@export var muhur_sayisi := 3               # tarif
@export var muhur_arasi := 5.0              # tarif: birbirine en az bu kadar uzak
@export var muhur_kenar_payi := 2.0         # VARSAYIM: duvara en az bu kadar uzak
@export var muhur_sutun_payi := 1.0         # VARSAYIM: sutun kenarina en az bu kadar uzak
@export var muhur_golem_payi := 3.0         # VARSAYIM: golem baslangicina en az bu kadar uzak
@export var muhur_sovalye_payi := 3.0       # VARSAYIM: sovalye baslangicina en az bu kadar uzak
@export var muhur_yaricapi := 0.8           # VARSAYIM: yerdeki runlu dairenin cizim yaricapi
@export var muhur_parlama_kapanma := 0.6    # VARSAYIM (cizim): golem yakalayinca muhur kapanma parlamasi (sn)

@export_group("Odak isigi (13 Aralik, Emre karari; sayilar VARSAYIM)")
# Ruh DAR isikla (R2 basili degil, yaricap en kucuge odak_isik_payi kadar yakin) KENDI odasinda kendi
# kirilmamis muhrune odak_mesafesi icinde durursa muhur odak_isinma_suresi'nde isinir; kosul bozulunca
# odak_soguma_suresi'nde soguyup normale doner. Isinmis muhur odak_vurus_sayisi vurusta kirilir.
@export var odak_mesafesi := 1.0            # VARSAYIM: ruh - muhur yatay uzaklik (m)
@export var odak_isik_payi := 0.1           # VARSAYIM: "en kucuk yaricapa cok yakin" payi (m)
@export var odak_isinma_suresi := 1.0       # VARSAYIM (sn)
@export var odak_soguma_suresi := 0.5       # VARSAYIM (sn)
@export var odak_vurus_sayisi := 2          # VARSAYIM: isinmis muhurun kirilma esigi (normal muhur_vurus_sayisi)
@export var odak_halka_hucre := 12          # VARSAYIM (cizim, yer tutucu): isinma halkasinin harf sayisi

@export_group("Tur ve puan")
@export var geri_sayim := 3.0               # tarif
@export var tur_suresi := 75.0              # Ali karari K6, gecici (tarif 120)
@export var puan_kazanan := 5               # tarif (varsayim)
@export var puan_kaybeden := 2              # tarif (varsayim)
@export var puan_berabere := 2              # tarif (varsayim): sure dolunca esitlik
@export var puan_ayni_kare := 5             # 12 Aralik Ali karari K4: ayni karede 3. muhur, Alev Diyari gibi
@export var sonuc_tekrar_beklemesi := 0.8   # VARSAYIM: sonuc ekraninda tekrar icin bekleme (sn)

@export_group("Kamera (yari basina)")
@export var kamera_yakin := 72.0            # VARSAYIM (tarif: ~72): px / izdusum birimi
@export var kamera_uzak := 48.0             # VARSAYIM (en genis kadraj; oda 37 px/birimde sigar, 48'de ~%77'si)
@export var kamera_golem_gorus := 7.0       # VARSAYIM: golem sovalyeye bundan yakinsa kadraja alinir (m)
@export var kamera_yumusatma := 6.0         # VARSAYIM
@export var kamera_olcek_hizi := 3.0        # VARSAYIM
@export var sarsinti_yakalanma := 9.0       # VARSAYIM: yakalanma sarsintisi (px)
@export var duraksama_suresi := 0.1         # tarif: yakalanmada kisa duraksama
@export var yari_alan := Rect2(30, 150, 900, 900)   # yari ekran cizim alani (px)
@export var kadraj_sovalye_boyu := 1.9      # kadraja alinan sovalye boyu (m)
@export var kadraj_ruh_payi := 0.8          # ruh icin kadraj payi (m)
@export var kadraj_golem_boyu := 2.3        # golem boyu (m)
@export var kadraj_payi := 0.8              # kadraj genel payi (m)
@export var sarsinti_sonumu := 30.0         # sarsinti sonum hizi
@export var sarsinti_frekansi := Vector2(97, 113)   # sarsinti gurultu frekanslari

@export_group("Karakter cizimi")
@export var figur_olcegi := 1.4             # Alev Diyari ile ayni
@export_range(0, 2) var karakter_belirginlik := 2   # Alev Diyari 0.2 ile ayni anlam

@export_group("Efekt")
@export var goz_rengi := Color("#d4ff5a")   # golem gozu (mevcut sabit, mahzen_katmani.gd)
@export var figur_karanlik_golem := 0.7     # karanlikta golem silueti bu oranda kararir (mevcut sabit)
@export var isik_parlama_katsayisi := 1.4   # figur isik carpani: 1 + katsayi * isik seviyesi (mevcut sabit)
@export var karanlik_esigi := 0.3           # isik seviyesi bu degere cikinca figur tam aydinlik (mevcut sabit)
@export var kivilcim_yayim := 30.0          # kivilcim parcacigi yayimi (adet/sn, mevcut sabit)
@export var isaret_rengi_fark := Color("#ff6a3a")   # golem '!' isaret rengi (mevcut sabit)
@export var isaret_omru := 0.8              # isaret suresi (sn, mevcut sabit)
@export var goz_parlama_fark := 0.3         # fark edince goz parlamasi (sn, mevcut sabit)
@export var goz_sonme_donus := 0.4          # goz sonme donusu (sn, mevcut sabit)
@export var kivilcim_cizim_yaricapi := 5.2  # kivilcim cizim yaricapi (m, mevcut sabit)
@export var kivilcim_kademe_esikleri := Vector2(1.2, 2.8)        # kalan omur esikleri (sn, mevcut sabit)
@export var kivilcim_kademe_alfalari := Vector3(1.0, 0.75, 0.45) # kademe alfalari (mevcut sabit)
@export var yavas_simge_hizi := 4.0         # '~' donus hizi (mevcut sabit)
@export var yavas_simge_yaricapi := 0.55    # '~' yaricapi (m, mevcut sabit)
@export var muhur_gorundu_parlama := 0.3    # muhur gorundu parlamasi (sn, mevcut sabit)
@export var muhur_gorundu_run_sayisi := 10  # muhur gorundu run sayisi (mevcut sabit)
@export var muhur_gorundu_hizi := 2.2       # muhur gorundu efekt hizi (mevcut sabit)

@export_group("Ust katman")
@export var ust_kutu_golem := Vector2(2.4, 1.15)       # x = boy m, y = yari en m (mevcut sabit)
@export var ust_kutu_ruh := Vector2(2.1, 0.6)          # (mevcut sabit)
@export var ust_kutu_kivilcim := Vector2(1.2, 0.5)     # (mevcut sabit)
@export var ust_kutu_varsayilan := Vector2(2.0, 0.75)  # (mevcut sabit)
@export var ust_kutu_ust_payi := 12.0                  # px (mevcut sabit)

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
@export var titresim_golem_fark_etti := Vector3(0.0, 0.55, 0.12)   # VARSAYIM: zayif, guclu, sure; sovalye ve ruh kolu
@export var titresim_yakalanma_ruh := Vector3(0.6, 0.4, 0.3)       # VARSAYIM: ruh kolu
@export var titresim_muhur_kapandi := Vector3(0.7, 0.0, 0.2)       # VARSAYIM: sovalye kolu, yavas motor
@export var titresim_muhur_kapandi_gecikme := 0.55                 # VARSAYIM: yakalanma titresiminden sonra (sn)
@export var titresim_kalkan_isabet := Vector3(0.3, 0.6, 0.1)       # VARSAYIM
@export var titresim_kalkan_iska := Vector3(0.12, 0.0, 0.05)       # VARSAYIM
@export var titresim_muhur_isindi := Vector3(0.2, 0.1, 0.1)        # 13 Aralik (odak isigi): ruh kolu, hafif
