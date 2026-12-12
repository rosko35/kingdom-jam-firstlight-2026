class_name DansOyuncu
extends RefCounted

# Olum Dansi: bir oyuncunun (sovalye ya da ruh) nota durumu, seri, puan ve dans pozu.
# Karakterler yurumez (takim karari); yalnizca poz degisir. Kurallar olum_dansi.gd'de.

enum D { BEKLIYOR, ISABET, KACTI, TUTULUYOR }

var takim := 0
var rol := 0                     # 0 sovalye, 1 ruh
var girdi_i := 0                 # girdiler dizisindeki yeri (cihaz 0..3)
var notalar: Array = []
var durum := PackedInt32Array()
var kalite := PackedInt32Array() # 2 mukemmel, 1 iyi, 0 yok
var kombo_bas := {}              # nota sirasi -> {tus: fark}
var ilk := 0                     # henuz karara baglanmamis ilk nota
var tutulan := -1                # basili tutulan tutma notasi (-1 yok)

var seri := 0
var en_uzun_seri := 0
var isabet := 0                  # dogru basis sayisi (tutma birakisi dahil)
var mukemmel := 0
var iyi := 0
var kacan := 0                   # kacirilan nota (hic basilmadi ya da pencere disi)
var yanlis := 0                  # yanlis tus ya da bos basis
var erken_birakma := 0
var puan := 0.0
var son_ortak_t := -1.0          # bag bonusu: en son isabetle vurulan ortak notanin zamani (-1 yok)
var esli_sonuc := {}             # esli sira -> true / false
var final_sonuc = null           # null bekliyor, true / false
var hata_zamanlari: Array = []   # seyirci yuhu icin (oyun zamani)

# --- poz (cizim) ---
var poz := "bekle"
var poz_tuslar: Array = []       # son dogru basisin tuslari (kombo = iki tus)
var poz_kalan := 0.0
var tekle_kalan := 0.0
var figur := -1                  # esli figur turu (0 dondurme, 1 kaldirma, 2 egilme)
var figur_kalan := 0.0
var figur_t := 0.0
var final_poz := ""              # "", "final", "basarisiz"
var sonuc_poz := ""              # "", "zafer", "yenilgi"
var tutma_t := 0.0               # tutma suresince gecen (donus pozu)
var son_kalite := -1             # arayuz: son karar (2 mukemmel, 1 iyi, 0 kacti, -1 yok)
var son_karar_t := -99.0         # arayuz: son kararin oyun zamani
var son_karar := ""              # "MUKEMMEL" / "IYI" / "KACTI" / "YANLIS"
var basis_flas := {}             # tus -> kalan sure (arayuz: vurus cizgisindeki alici parlar)
# ortak karakter katmani (karakter_katmani.gd) sovalyede bu iki alani okur
var isi := 0.0
var tutustu := false

func _init(p_takim: int, p_rol: int, p_notalar: Array) -> void:
	takim = p_takim
	rol = p_rol
	girdi_i = p_takim * 2 + p_rol
	notalar = p_notalar
	durum.resize(notalar.size())
	durum.fill(D.BEKLIYOR)
	kalite.resize(notalar.size())
	kalite.fill(0)

# Tutma notasinin dogru birakisi ayrica isabet (seri +1) sayilir; yuzdede nota basina bir kez sayilir.
var birakis := 0

# Karara baglanan nota sayisi (isabet ya da kacti)
func karara_baglanan() -> int:
	return isabet - birakis + kacan + erken_birakma

# Isabet yuzdesi: dogru basilan notalar / (karara baglanan notalar + yanlis ve bos basislar)
func isabet_yuzdesi() -> float:
	var payda := karara_baglanan() + yanlis
	if payda <= 0:
		return 0.0
	return float(isabet - birakis) / float(payda) * 100.0
