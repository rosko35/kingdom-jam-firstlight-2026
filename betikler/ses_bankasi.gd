class_name SesBankasi
extends RefCounted
## Projedeki sesleri adiyla caldirir; dosya yollarini bilmeye gerek birakmaz.
## Calma kurallari (rastgele cesit, perde, serit kaydirma) SesCalar'dadir.
##
## Kullanim:
##   SesBankasi.cal(self, &"adim", SesCalar.Serit.SOL)
##   var sayac := SesBankasi.cal(self, &"odun_yanma_sayaci", SesCalar.Serit.SAG)  # dongulu
##   sayac.queue_free()  # dongulu sesi durdurmak icin
##
## Yeni ses eklemek: dosyayi sesler/ icine koy, asagidaki listeye bir satir ekle.
## Ayni ada birden fazla dosya yazilirsa her calista rastgele biri secilir (cesit).

const SESLER := {
	# Sovalye
	&"adim": [  # zirhli sovalye adimlari (8 cesit)
		preload("res://sesler/adim_zirh_1.mp3"),
		preload("res://sesler/adim_zirh_2.mp3"),
		preload("res://sesler/adim_zirh_3.mp3"),
		preload("res://sesler/adim_zirh_4.mp3"),
		preload("res://sesler/adim_zirh_5.mp3"),
		preload("res://sesler/adim_zirh_6.mp3"),
		preload("res://sesler/adim_zirh_7.mp3"),
		preload("res://sesler/adim_zirh_8.mp3"),
	],
	# Ruh
	&"sondurme": [preload("res://sesler/sondurme_1.mp3")],
	# Kutsal odun
	&"tutusma": [preload("res://sesler/tutusma_1.mp3")],
	&"odun_yanma_sayaci": [preload("res://sesler/odun_yanma_sayaci.ogg")],  # dongu
	&"odun_kurtarildi": [preload("res://sesler/odun_kurtarildi.mp3")],
	&"odun_yandi": [preload("res://sesler/odun_yandi.mp3")],
	# Lav ve sunak
	&"lav_gurleme": [preload("res://sesler/lav_gurleme.ogg")],  # dongu
	&"sunak_yandi": [preload("res://sesler/sunak_yandi.mp3")],
	&"lav_kabarcigi": [preload("res://sesler/lav_kabarcigi.mp3")],
	&"lav_alarmi": [preload("res://sesler/lav_alarmi.ogg")],  # dongu
	# Engeller
	&"alev_duvari": [preload("res://sesler/alev_duvari.ogg")],  # dongu
	&"alev_sondu": [preload("res://sesler/sondurme_1.mp3")],  # sondurme ile ayni ses
	&"alev_yeniden_yandi": [preload("res://sesler/alev_yeniden_yandi.mp3")],
	&"gayzer_uyari": [preload("res://sesler/gayzer_uyari.mp3")],
	&"gayzer_puskurme": [preload("res://sesler/gayzer_puskurme.mp3")],
	&"ates_topu": [preload("res://sesler/ates_topu.ogg")],  # dongu
	&"kopru_catirtisi": [preload("res://sesler/kopru_catirtisi.mp3")],
	&"kopru_cokusu": [preload("res://sesler/kopru_cokusu.mp3")],
	&"kor_dususu": [preload("res://sesler/kor_dususu.mp3")],
	&"kor_carpmasi": [preload("res://sesler/kor_carpmasi.mp3")],
	&"kizgin_zemin": [preload("res://sesler/kizgin_zemin.ogg")],  # dongu
	# Sovalye (ek)
	&"sicrama": [preload("res://sesler/sicrama.mp3")],
	&"inis": [preload("res://sesler/inis.mp3")],
	&"atilma": [preload("res://sesler/atilma.mp3")],
	&"odunu_sarma": [preload("res://sesler/odunu_sarma.mp3")],
	&"odunu_acma": [preload("res://sesler/odunu_acma.mp3")],
	&"aci": [
		preload("res://sesler/aci_1.mp3"),
		preload("res://sesler/aci_2.mp3"),
	],
	&"lavda_olum": [preload("res://sesler/lavda_olum.mp3")],
	&"adim_tahta": [
		preload("res://sesler/adim_tahta_1.mp3"),
		preload("res://sesler/adim_tahta_2.mp3"),
		preload("res://sesler/adim_tahta_3.mp3"),
	],
	# Odun ve ruh (ek)
	&"odun_tutme": [preload("res://sesler/odun_tutme.ogg")],  # dongu
	&"yeni_odun": [preload("res://sesler/yeni_odun.mp3")],
	&"ruh_suzulme": [preload("res://sesler/ruh_suzulme.ogg")],  # dongu
	&"enerji_yetersiz": [preload("res://sesler/enerji_yetersiz.mp3")],
	&"enerji_doldu": [preload("res://sesler/enerji_doldu.mp3")],
	# Muzik (Muzik bus'i)
	&"muzik_ana": [preload("res://sesler/muzik_ana.ogg")],  # dongu, tur boyu
	&"zafer_ezgisi": [preload("res://sesler/zafer_galibiyet.mp3")],  # 13 Aralik Emirhan: butun minigame'lerin galibiyet sesi (eski: zafer_ezgisi.ogg)
	&"yenilgi_ezgisi": [preload("res://sesler/yenilgi_ezgisi.ogg")],
	# Tur akisi
	&"puan_verme": [preload("res://sesler/puan_verme.mp3")],
	&"duraklat": [preload("res://sesler/duraklat.mp3")],
	&"geri_sayim": [preload("res://sesler/geri_sayim.mp3")],
	&"basla": [preload("res://sesler/basla.mp3")],
	&"bitise_varis": [preload("res://sesler/bitise_varis.mp3")],
	# Golge Mahzeni
	&"muhur_vurus": [preload("res://sesler/muhur_vurus.mp3")],
	&"muhur_kirilma": [preload("res://sesler/muhur_kirilma.mp3")],
	&"muhur_kapanma": [preload("res://sesler/muhur_kapanma.mp3")],
	&"muhur_gorundu": [preload("res://sesler/muhur_gorundu.mp3")],
	&"kilic_savurma": [preload("res://sesler/kilic_savurma.mp3")],
	&"kalkan_isabet": [preload("res://sesler/kalkan_isabet.mp3")],
	&"golem_adim": [preload("res://sesler/golem_adim.ogg")],  # dongu
	&"golem_fark_etti": [preload("res://sesler/golem_fark_etti.mp3")],
	&"golem_kukreme": [preload("res://sesler/golem_kukreme.mp3")],
	&"isik_buyume": [preload("res://sesler/isik_buyume.mp3")],
	&"kivilcim_birakma": [preload("res://sesler/kivilcim_birakma.mp3")],
	&"kivilcim_dongu": [preload("res://sesler/kivilcim_dongu.ogg")],  # dongu
	&"perde_gecis": [preload("res://sesler/perde_gecis.mp3")],
	&"sersem": [preload("res://sesler/sersem.mp3")],
	# Son Savas
	&"savas_hafif_isabet": [preload("res://sesler/savas_hafif_isabet.mp3")],
	&"savas_agir_isabet": [preload("res://sesler/savas_agir_isabet.mp3")],
	&"savas_yukleniyor": [preload("res://sesler/savas_yukleniyor.mp3")],
	&"savas_mukemmel_parry": [preload("res://sesler/savas_mukemmel_parry.mp3")],
	&"savas_parry_kirildi": [preload("res://sesler/savas_parry_kirildi.mp3")],
	&"savas_dusus": [preload("res://sesler/savas_dusus.mp3")],
	&"savas_geri_getirme": [preload("res://sesler/savas_geri_getirme.mp3")],
	&"savas_son_vurus": [preload("res://sesler/savas_son_vurus.mp3")],
	&"savas_duello_basladi": [preload("res://sesler/savas_duello_basladi.mp3")],
	&"savas_ruzgar_borusu": [preload("res://sesler/savas_ruzgar_borusu.mp3")],
	&"savas_can_tokmagi": [preload("res://sesler/savas_can_tokmagi.mp3")],
	&"savas_buz_dikeni": [preload("res://sesler/savas_buz_dikeni.mp3")],
	&"savas_olay_uyari": [preload("res://sesler/savas_olay_uyari.mp3")],
	&"savas_ruzgar": [preload("res://sesler/savas_ruzgar.mp3")],
	&"savas_yildirim": [preload("res://sesler/savas_yildirim.mp3")],
	&"savas_kaya": [preload("res://sesler/savas_kaya.mp3")],
	&"savas_buzlanma": [preload("res://sesler/savas_buzlanma.mp3")],
	&"savas_bag_hamlesi": [preload("res://sesler/savas_bag_hamlesi.mp3")],
	# Olum Dansi
	&"dans_mukemmel": [preload("res://sesler/dans_mukemmel.mp3")],
	&"dans_iyi": [preload("res://sesler/dans_iyi.mp3")],
	&"dans_kacti": [preload("res://sesler/dans_kacti.mp3")],
	&"dans_yanlis": [preload("res://sesler/dans_yanlis.mp3")],
	&"dans_tutma": [preload("res://sesler/dans_tutma.mp3")],
	&"dans_carpan": [preload("res://sesler/dans_carpan.mp3")],
	&"dans_bag_basladi": [preload("res://sesler/dans_bag_basladi.mp3")],
	&"dans_figur": [preload("res://sesler/dans_figur.mp3")],
	&"dans_asama": [preload("res://sesler/dans_asama.mp3")],
	&"dans_figur_bozuldu": [preload("res://sesler/dans_figur_bozuldu.mp3")],
	&"dans_final_bozuldu": [preload("res://sesler/dans_final_bozuldu.mp3")],
	&"dans_muzik": [preload("res://sesler/dans_muzik.mp3")],  # dongu degil: tur_basladi'nda 0. sn'den, oyunun tempo egrisine gore hizlandirilmis
	&"kosu_adim": [preload("res://sesler/kosu_adim.mp3")],
	&"kosu_ziplama": [preload("res://sesler/kosu_ziplama.mp3")],
	&"kosu_atilma": [preload("res://sesler/kosu_atilma.mp3")],
	&"kosu_uyari": [preload("res://sesler/kosu_uyari.mp3")],
	&"kosu_kaya": [preload("res://sesler/kosu_kaya.mp3")],
	&"kosu_kutuk": [preload("res://sesler/kosu_kutuk.mp3")],
	&"kosu_alev": [preload("res://sesler/kosu_alev.mp3")],
	&"kosu_ruzgar": [preload("res://sesler/kosu_ruzgar.mp3")],
	&"kosu_isabet": [preload("res://sesler/kosu_isabet.mp3")],
	&"kosu_olum": [preload("res://sesler/kosu_olum.mp3")],
	&"kosu_dogma": [preload("res://sesler/kosu_dogma.mp3")],
	&"kosu_checkpoint": [preload("res://sesler/kosu_checkpoint.mp3")],
	&"kosu_hamle": [preload("res://sesler/kosu_hamle.mp3")],
	&"kosu_yardim": [preload("res://sesler/kosu_yardim.mp3")],
	&"kosu_kapi": [preload("res://sesler/kosu_kapi.mp3")],
	&"kosu_muzik": [preload("res://sesler/kosu_muzik.mp3")],  # dongu: yoneticide stream.loop acilir
	# Duello
	&"duello_top_at": [preload("res://sesler/duello_top_at.mp3")],
	&"duello_top_isabet": [preload("res://sesler/duello_top_isabet.mp3")],
	&"duello_patlama": [preload("res://sesler/duello_patlama.mp3")],
	&"duello_deflect": [preload("res://sesler/duello_deflect.mp3")],
	&"duello_kalkan": [preload("res://sesler/duello_kalkan.mp3")],
	&"duello_kalkan_kirildi": [preload("res://sesler/duello_kalkan_kirildi.mp3")],
	&"duello_tekme": [preload("res://sesler/duello_tekme.mp3")],
	&"duello_duvar": [preload("res://sesler/duello_duvar.mp3")],
	&"duello_nakavt": [preload("res://sesler/duello_nakavt.mp3")],
	&"duello_ulti_hazir": [preload("res://sesler/duello_ulti_hazir.mp3")],
	&"duello_heal": [preload("res://sesler/duello_heal.mp3")],
	# ulti: simdilik alev topu dosyalari, ayri ad ve daha gur (sirada ayri dosya gelirse yalniz burasi degisir)
	&"duello_ulti_at": [preload("res://sesler/duello_top_at.mp3")],
	&"duello_ulti_isabet": [preload("res://sesler/duello_top_isabet.mp3")],
	&"duello_ulti_patlama": [preload("res://sesler/duello_patlama.mp3")],  # simdilik buyuk patlama dosyasi; bomba sesi gelince degisir
	&"duello_muzik": [preload("res://sesler/duello_muzik.mp3")],  # dongu: yoneticide stream.loop acilir (~124 sn)
	# Vice City Tatili
	&"tatil_altin": [preload("res://sesler/tatil_altin.mp3")],
	&"tatil_altin_ver": [preload("res://sesler/tatil_altin_ver.mp3")],
	&"tatil_satis": [preload("res://sesler/tatil_satis.mp3")],
	&"tatil_yetmedi": [preload("res://sesler/tatil_yetmedi.mp3")],
	&"tatil_hediye": [preload("res://sesler/tatil_hediye.mp3")],
	&"tatil_muzik": [preload("res://sesler/tatil_muzik.mp3")],  # dongu (~187 sn)
	&"tatil_dalga": [preload("res://sesler/tatil_dalga.mp3")],  # deniz ortami, 40 sn kesintisiz dongu
	&"menu_lobi_muzik": [preload("res://sesler/menu_lobi_muzik.mp3")],      # lobi / ana menu muzigi, dongu (~313 sn)
	&"menu_yukleme_muzik": [preload("res://sesler/menu_yukleme_muzik.mp3")], # yukleme / ogretici ekrani muzigi, dongu (~128 sn)
	&"menu_gezinme": [preload("res://sesler/menu_gezinme.mp3")],
	&"menu_onay": [preload("res://sesler/menu_onay.mp3")],
	&"menu_geri": [preload("res://sesler/menu_geri.mp3")],
}

## Ses basina duzey ayari (dB). Dosyalar degistirilmeden sesleri dengelemek icin.
## Olcume gore ilk deneme degerleri (en gur 0,4 sn); takim kulakla ayarlar.
## Plan: tutusma en belirgin uyari olmali, lav gurlemesi arka planda kalmali.
## Artis veren sesler dosyanin tepe payini (0 dBFS'e kadar) asmaz.
const SES_DB := {
	&"adim": 1.5,
	&"sondurme": -1.0,
	&"tutusma": -2.0,
	&"odun_yanma_sayaci": -7.5,
	&"odun_kurtarildi": 3.0,  # dosya cok kisik; daha fazla artirmak icin sesin kendisi guclendirilmeli
	&"odun_yandi": 2.5,
	&"lav_gurleme": -22.0,
	&"sunak_yandi": -4.0,
	&"geri_sayim": -4.5,
	&"basla": -12.0,
	&"bitise_varis": -4.5,
	&"lav_kabarcigi": -4.0,
	&"lav_alarmi": -5.0,
	&"alev_duvari": -14.0,
	&"alev_sondu": -1.0,
	&"alev_yeniden_yandi": -5.5,
	&"gayzer_uyari": -4.5,
	&"gayzer_puskurme": -7.0,
	&"ates_topu": -17.5,
	&"kopru_catirtisi": 8.5,  # dosya cok kisik
	&"kopru_cokusu": -6.5,
	&"kor_dususu": -9.5,
	&"kor_carpmasi": -9.0,
	&"kizgin_zemin": -17.0,
	&"sicrama": 4.0,
	&"inis": -4.0,
	&"atilma": -2.5,
	&"odunu_sarma": -5.0,
	&"odunu_acma": -8.0,
	&"aci": -1.5,
	&"lavda_olum": 4.0,
	&"adim_tahta": -1.5,
	&"odun_tutme": -19.5,
	&"yeni_odun": -9.0,
	&"ruh_suzulme": -28.0,
	&"enerji_yetersiz": -8.0,
	&"enerji_doldu": 3.0,
	&"puan_verme": -3.5,
	&"duraklat": 3.0,
	&"muzik_ana": -19.0,  # muzik efektlerin altinda kalmali
	&"zafer_ezgisi": -6.0,
	&"yenilgi_ezgisi": -9.0,
	# Golge Mahzeni (olcume gore ilk deneme; golem_adim kasten gur)
	&"muhur_vurus": -1.0,
	&"muhur_kirilma": 1.0,
	&"muhur_kapanma": -5.0,
	&"muhur_gorundu": -12.5,
	&"kilic_savurma": -7.5,
	&"kalkan_isabet": -1.0,
	&"golem_adim": -5.0,
	&"golem_fark_etti": -2.0,
	&"golem_kukreme": -2.0,
	&"isik_buyume": -10.0,
	&"kivilcim_birakma": -3.0,
	&"kivilcim_dongu": -17.0,
	&"perde_gecis": -5.5,
	&"sersem": -4.5,
	&"savas_hafif_isabet": -1.0,
	&"savas_agir_isabet": -0.5,
	&"savas_yukleniyor": -10.0,
	&"savas_mukemmel_parry": -2.0,
	&"savas_parry_kirildi": -5.5,
	&"savas_dusus": -4.5,
	&"savas_geri_getirme": -6.0,
	&"savas_son_vurus": -3.0,
	&"savas_duello_basladi": -4.5,
	&"savas_ruzgar_borusu": -6.0,
	&"savas_can_tokmagi": -5.5,
	&"savas_buz_dikeni": 1.0,
	&"savas_olay_uyari": -3.5,
	&"savas_ruzgar": -8.0,
	&"savas_yildirim": -2.0,
	&"savas_kaya": -8.5,
	&"savas_buzlanma": -0.5,
	&"savas_bag_hamlesi": -5.5,
	&"dans_mukemmel": -3.0,
	&"dans_iyi": -1.5,
	&"dans_kacti": -6.0,
	&"dans_yanlis": -4.0,
	&"dans_tutma": -2.0,
	&"dans_carpan": -2.0,
	&"dans_bag_basladi": -0.5,
	&"dans_figur": -2.5,
	&"dans_asama": -3.0,
	&"dans_figur_bozuldu": -4.5,
	&"dans_final_bozuldu": -1.0,
	&"dans_muzik": -10.0,  # en gur 0,4 sn ~ -26 dB: vurus ve efektlerin altinda
	&"kosu_adim": 0.0,
	&"kosu_ziplama": -3.0,
	&"kosu_atilma": -2.0,
	&"kosu_uyari": -2.0,
	&"kosu_kaya": 0.5,
	&"kosu_kutuk": -2.5,
	&"kosu_alev": -2.5,
	&"kosu_ruzgar": -4.5,
	&"kosu_isabet": -7.0,
	&"kosu_olum": -5.5,
	&"kosu_dogma": -8.5,
	&"kosu_checkpoint": -6.0,
	&"kosu_hamle": 0.0,
	&"kosu_yardim": 1.0,
	&"kosu_kapi": -4.0,
	&"kosu_muzik": -9.0,  # en gur ~ -17 dB: efektlerin altinda
	&"duello_top_at": -8.5,
	&"duello_top_isabet": -7.5,
	&"duello_patlama": 6.0,  # 13 Aralik Emirhan: "patlama daha acik" (-3,5 -> 0 -> +3 -> +6)
	&"duello_deflect": -8.0,
	&"duello_kalkan": -8.0,
	&"duello_kalkan_kirildi": -10.5,
	&"duello_tekme": -3.0,
	&"duello_duvar": -4.5,
	&"duello_nakavt": -1.5,
	&"duello_ulti_hazir": 0.0,  # ulti hazir: duyulmasi gereken tek uyari, efektlerin ustunde
	&"duello_heal": -7.0,
	&"duello_ulti_at": 0.0,  # normal top atisindan 8,5 dB gur
	&"duello_ulti_isabet": -3.5,
	&"duello_ulti_patlama": 10.0,  # ultinin son topu: oyunun en gur sesi (Emirhan: +6 -> +10)  # normal isabetten 4 dB gur; son top buyuk patlama calar
	&"duello_muzik": -18.0,  # kosu_muzik'ten ~9 dB gur kaydedilmis: ayni seviyeye cekildi
	&"tatil_altin": -5.0,
	&"tatil_altin_ver": -3.0,
	&"tatil_satis": 1.0,
	&"tatil_yetmedi": -8.0,
	&"tatil_hediye": -7.0,
	&"tatil_muzik": -17.0,  # kosu_muzik ile ayni etkin seviye
	&"tatil_dalga": -12.0,  # muzigin altinda, hafif
	&"menu_lobi_muzik": -7.0,
	&"menu_yukleme_muzik": -7.0,
	&"menu_gezinme": -9.0,      # 13 Aralik (Emre): gezinme sesi fazla geldi, kisildi (0 -> -9 dB)
	&"menu_onay": 0.0,
	&"menu_geri": 0.0,
}

## Efekt bus'u yerine kendi bus'unda calan sesler (seritten bagimsiz).
const SES_BUS := {
	&"muzik_ana": &"Muzik",
	&"zafer_ezgisi": &"Muzik",
	&"yenilgi_ezgisi": &"Muzik",
	&"dans_muzik": &"Muzik",
	&"kosu_muzik": &"Muzik",
	&"duello_muzik": &"Muzik",
	&"tatil_muzik": &"Muzik",
	&"menu_lobi_muzik": &"Muzik",
	&"menu_yukleme_muzik": &"Muzik",
}

## Perdesi oynatilmayan seslerin (dongu ve tur akisi sesleri) listesi.
const SABIT_PERDE := [
	&"odun_yanma_sayaci", &"lav_gurleme", &"geri_sayim", &"basla", &"bitise_varis",
	&"lav_alarmi", &"alev_duvari", &"ates_topu", &"kizgin_zemin",
	&"gayzer_uyari", &"gayzer_puskurme",
	&"odun_tutme", &"ruh_suzulme", &"puan_verme", &"duraklat",
	&"muzik_ana", &"zafer_ezgisi", &"yenilgi_ezgisi",
	&"golem_adim", &"isik_buyume", &"kivilcim_dongu", &"sersem", &"golem_kukreme",
	&"savas_yukleniyor", &"savas_duello_basladi", &"savas_son_vurus", &"savas_olay_uyari",
	&"dans_mukemmel", &"dans_iyi", &"dans_kacti", &"dans_yanlis", &"dans_tutma", &"dans_carpan", &"dans_bag_basladi", &"dans_figur", &"dans_asama", &"dans_figur_bozuldu", &"dans_final_bozuldu", &"dans_muzik",
	&"kosu_muzik", &"kosu_kapi", &"duello_muzik", &"tatil_muzik", &"tatil_dalga",
	&"menu_lobi_muzik", &"menu_yukleme_muzik", &"menu_gezinme", &"menu_onay", &"menu_geri",
]


## Verilen adli sesi calar. Bilinmeyen ad icin uyari verir ve null doner.
## Dongulu sesler (odun_yanma_sayaci, lav_gurleme) donen oynaticiyi queue_free()
## edene kadar calar.
static func cal(sahip: Node, ad: StringName, serit := SesCalar.Serit.ORTA,
		ses_db := 0.0) -> AudioStreamPlayer:
	if not SESLER.has(ad):
		push_warning("SesBankasi: bilinmeyen ses '%s'" % ad)
		return null
	var oynatici := SesCalar.cal(sahip, SESLER[ad], serit, ses_db + SES_DB.get(ad, 0.0),
			SES_BUS.get(ad, &""))
	if oynatici != null and ad in SABIT_PERDE:
		oynatici.pitch_scale = 1.0
	return oynatici


## Tanimli ses adlarini dondurur (hata ayiklama icin).
static func adlar() -> Array:
	return SESLER.keys()
