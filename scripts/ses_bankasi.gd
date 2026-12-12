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
	# Tur akisi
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
}

## Perdesi oynatilmayan seslerin (dongu ve tur akisi sesleri) listesi.
const SABIT_PERDE := [
	&"odun_yanma_sayaci", &"lav_gurleme", &"geri_sayim", &"basla", &"bitise_varis",
]


## Verilen adli sesi calar. Bilinmeyen ad icin uyari verir ve null doner.
## Dongulu sesler (odun_yanma_sayaci, lav_gurleme) donen oynaticiyi queue_free()
## edene kadar calar.
static func cal(sahip: Node, ad: StringName, serit := SesCalar.Serit.ORTA,
		ses_db := 0.0) -> AudioStreamPlayer:
	if not SESLER.has(ad):
		push_warning("SesBankasi: bilinmeyen ses '%s'" % ad)
		return null
	var oynatici := SesCalar.cal(sahip, SESLER[ad], serit, ses_db + SES_DB.get(ad, 0.0))
	if oynatici != null and ad in SABIT_PERDE:
		oynatici.pitch_scale = 1.0
	return oynatici


## Tanimli ses adlarini dondurur (hata ayiklama icin).
static func adlar() -> Array:
	return SESLER.keys()
