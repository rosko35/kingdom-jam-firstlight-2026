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
## Yeni ses eklemek: dosyayi assets/audio/ icine koy, asagidaki listeye bir satir ekle.
## Ayni ada birden fazla dosya yazilirsa her calista rastgele biri secilir (cesit).

const SESLER := {
	# Sovalye
	&"adim": [
		preload("res://assets/audio/adim_1.ogg"),
		preload("res://assets/audio/adim_2.ogg"),
	],
	# Ruh
	&"sondurme": [preload("res://assets/audio/sondurme_1.mp3")],
	# Kutsal odun
	&"tutusma": [preload("res://assets/audio/tutusma_1.mp3")],
	&"odun_yanma_sayaci": [preload("res://assets/audio/odun_yanma_sayaci.ogg")],  # dongu
	&"odun_kurtarildi": [preload("res://assets/audio/odun_kurtarildi.mp3")],
	&"odun_yandi": [preload("res://assets/audio/odun_yandi.mp3")],
	# Lav ve sunak
	&"lav_gurleme": [preload("res://assets/audio/lav_gurleme.ogg")],  # dongu
	&"sunak_yandi": [preload("res://assets/audio/sunak_yandi.mp3")],
	&"lav_kabarcigi": [preload("res://assets/audio/lav_kabarcigi.mp3")],
	&"lav_alarmi": [preload("res://assets/audio/lav_alarmi.ogg")],  # dongu
	# Engeller
	&"alev_duvari": [preload("res://assets/audio/alev_duvari.ogg")],  # dongu
	&"alev_sondu": [preload("res://assets/audio/sondurme_1.mp3")],  # sondurme ile ayni ses
	&"alev_yeniden_yandi": [preload("res://assets/audio/alev_yeniden_yandi.mp3")],
	&"gayzer_uyari": [preload("res://assets/audio/gayzer_uyari.mp3")],
	&"gayzer_puskurme": [preload("res://assets/audio/gayzer_puskurme.mp3")],
	&"ates_topu": [preload("res://assets/audio/ates_topu.ogg")],  # dongu
	&"kopru_catirtisi": [preload("res://assets/audio/kopru_catirtisi.mp3")],
	&"kopru_cokusu": [preload("res://assets/audio/kopru_cokusu.mp3")],
	&"kor_dususu": [preload("res://assets/audio/kor_dususu.mp3")],
	&"kor_carpmasi": [preload("res://assets/audio/kor_carpmasi.mp3")],
	&"kizgin_zemin": [preload("res://assets/audio/kizgin_zemin.ogg")],  # dongu
	# Sovalye (ek)
	&"sicrama": [preload("res://assets/audio/sicrama.mp3")],
	&"inis": [preload("res://assets/audio/inis.mp3")],
	&"atilma": [preload("res://assets/audio/atilma.mp3")],
	&"odunu_sarma": [preload("res://assets/audio/odunu_sarma.mp3")],
	&"odunu_acma": [preload("res://assets/audio/odunu_acma.mp3")],
	&"aci": [
		preload("res://assets/audio/aci_1.mp3"),
		preload("res://assets/audio/aci_2.mp3"),
	],
	&"lavda_olum": [preload("res://assets/audio/lavda_olum.mp3")],
	&"adim_tahta": [
		preload("res://assets/audio/adim_tahta_1.mp3"),
		preload("res://assets/audio/adim_tahta_2.mp3"),
		preload("res://assets/audio/adim_tahta_3.mp3"),
	],
	# Odun ve ruh (ek)
	&"odun_tutme": [preload("res://assets/audio/odun_tutme.ogg")],  # dongu
	&"yeni_odun": [preload("res://assets/audio/yeni_odun.mp3")],
	&"ruh_suzulme": [preload("res://assets/audio/ruh_suzulme.ogg")],  # dongu
	&"enerji_yetersiz": [preload("res://assets/audio/enerji_yetersiz.mp3")],
	&"enerji_doldu": [preload("res://assets/audio/enerji_doldu.mp3")],
	# Muzik (Muzik bus'i)
	&"muzik_ana": [preload("res://assets/audio/muzik_ana.ogg")],  # dongu, tur boyu
	&"zafer_ezgisi": [preload("res://assets/audio/zafer_ezgisi.ogg")],
	# Tur akisi
	&"puan_verme": [preload("res://assets/audio/puan_verme.mp3")],
	&"duraklat": [preload("res://assets/audio/duraklat.mp3")],
	&"geri_sayim": [preload("res://assets/audio/geri_sayim.mp3")],
	&"basla": [preload("res://assets/audio/basla.mp3")],
	&"bitise_varis": [preload("res://assets/audio/bitise_varis.mp3")],
}

## Ses basina duzey ayari (dB). Dosyalar degistirilmeden sesleri dengelemek icin.
## Olcume gore ilk deneme degerleri (en gur 0,4 sn); takim kulakla ayarlar.
## Plan: tutusma en belirgin uyari olmali, lav gurlemesi arka planda kalmali.
## Artis veren sesler dosyanin tepe payini (0 dBFS'e kadar) asmaz.
const SES_DB := {
	&"adim": -2.5,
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
}

## Efekt bus'u yerine kendi bus'unda calan sesler (seritten bagimsiz).
const SES_BUS := {
	&"muzik_ana": &"Muzik",
	&"zafer_ezgisi": &"Muzik",
}

## Perdesi oynatilmayan seslerin (dongu ve tur akisi sesleri) listesi.
const SABIT_PERDE := [
	&"odun_yanma_sayaci", &"lav_gurleme", &"geri_sayim", &"basla", &"bitise_varis",
	&"lav_alarmi", &"alev_duvari", &"ates_topu", &"kizgin_zemin",
	&"gayzer_uyari", &"gayzer_puskurme",
	&"odun_tutme", &"ruh_suzulme", &"puan_verme", &"duraklat",
	&"muzik_ana", &"zafer_ezgisi",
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
