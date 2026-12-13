extends RefCounted

# arayuz/menu/*_sheet.png oynatici (13 Aralik). Kare bilgisi yanlarindaki .json dosyalarindan AKTARILDI ve
# buraya gomuldu (disa aktarimda .json'a bagimli kalmasin diye). Kullanim:
#   const Sheet = preload("res://betikler/menu_sheet.gd")
#   Sheet.ciz(self, "buton_geri", Sheet.kare("buton_geri", "parilti_giris", t, false), yer)

const KOK := "res://arayuz/menu/"
const _SEKME := {"normal": [0, 0], "secili": [1, 1], "parilti_giris": [2, 13], "parilti_cikis": [14, 17]}
const _BUTON := {"normal": [0, 0], "parilti_giris": [1, 12], "parilti_dongu": [13, 32], "basilma": [33, 37],
	"parilti_cikis": [38, 41]}
const BILGI := {
	"menu_buton_oyuna_basla": {"en": 506, "boy": 115, "sutun": 8, "ms": 50, "etiket": _BUTON},
	"menu_buton_ayarlar": {"en": 506, "boy": 115, "sutun": 8, "ms": 50, "etiket": _BUTON},
	"menu_buton_cikis": {"en": 506, "boy": 115, "sutun": 8, "ms": 50, "etiket": _BUTON},
	"sekme_ses": {"en": 270, "boy": 84, "sutun": 8, "ms": 50, "etiket": _SEKME},
	"sekme_goruntu": {"en": 270, "boy": 84, "sutun": 8, "ms": 50, "etiket": _SEKME},
	"sekme_kontroller": {"en": 270, "boy": 84, "sutun": 8, "ms": 50, "etiket": _SEKME},
	"buton_geri": {"en": 250, "boy": 82, "sutun": 8, "ms": 50, "etiket": _SEKME},
	"kaydirici_ses": {"en": 518, "boy": 46, "sutun": 8, "ms": 50,
		"etiket": {"normal": [0, 0], "dolum": [1, 21], "odak_giris": [22, 25]}},
	"secici_ekran": {"en": 365, "boy": 57, "sutun": 6, "ms": 50,
		"etiket": {"tam_ekran": [0, 0], "pencere": [1, 1], "odak_giris": [2, 5]}},
	"secici_titresim": {"en": 235, "boy": 49, "sutun": 6, "ms": 50,
		"etiket": {"acik": [0, 0], "kapali": [1, 1], "odak_giris": [2, 5]}},
	"oyun_adi": {"en": 869, "boy": 116, "sutun": 8, "ms": 167, "etiket": {"nabiz": [0, 23]}},
	"first_light_logo": {"en": 211, "boy": 219, "sutun": 8, "ms": 110, "etiket": {"titreme": [0, 7]}},
}

static var _doku := {}

static func doku(ad: String) -> Texture2D:
	if not _doku.has(ad):
		var yol := KOK + ad + "_sheet.png"
		_doku[ad] = load(yol) if ResourceLoader.exists(yol) else null
	return _doku[ad]

static func boyut(ad: String) -> Vector2:
	var b: Dictionary = BILGI[ad]
	return Vector2(b["en"], b["boy"])

static func kare_sayisi(ad: String, etiket: String) -> int:
	var e: Array = BILGI[ad]["etiket"][etiket]
	return int(e[1]) - int(e[0]) + 1

static func sure(ad: String, etiket: String) -> float:
	return kare_sayisi(ad, etiket) * float(BILGI[ad]["ms"]) / 1000.0

# Etiketin t. saniyesindeki kare numarasi (dongu = false: son karede kalir).
static func kare(ad: String, etiket: String, t: float, dongu := true) -> int:
	var b: Dictionary = BILGI[ad]
	var e: Array = b["etiket"][etiket]
	var n := int(e[1]) - int(e[0]) + 1
	var i := int(floor(maxf(t, 0.0) * 1000.0 / float(b["ms"])))
	i = (i % n) if dongu else mini(i, n - 1)
	return int(e[0]) + i

static func ciz(ci: CanvasItem, ad: String, k: int, yer: Vector2, renk := Color.WHITE) -> void:
	var b: Dictionary = BILGI[ad]
	var d := doku(ad)
	var boy := Vector2(b["en"], b["boy"])
	if d == null:
		ci.draw_rect(Rect2(yer, boy), Color(0.91, 0.77, 0.43, 0.8), false, 2.0)
		return
	var s := int(b["sutun"])
	ci.draw_texture_rect_region(d, Rect2(yer, boy), Rect2(Vector2(k % s, k / s) * boy, boy), renk)
