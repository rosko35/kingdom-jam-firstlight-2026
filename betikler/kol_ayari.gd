class_name KolAyari
extends RefCounted

# Kol ayari (13 Aralik, Emre istegi): hangi oyuncu yuvasi hangi gercek kolu kullaniyor ve o kol
# PlayStation mi Xbox mi. Butun oyunlar kolu `Girdi` uzerinden okur; `Girdi` yuvayi burada gercek
# cihaza cevirir. Taraf secimi yapilmadiysa esleme eskisi gibidir (yuva N = cihaz N).
#
# Yuvalar (butun oyunlarda ayni): 0 = mavi sovalye, 1 = mavi ruh / kadin, 2 = kirmizi sovalye,
# 3 = kirmizi ruh / kadin.
#
# Ikonlar: arayuz/kol_ikon/<ps|xbox>/<ad>.png (beyaz, 128 px; modulate ile boyanir).
# Adlar Girdi'nin tus adlariyla ayni mantikta, konuma gore: carpi (alt), daire (sag), kare (sol),
# ucgen (ust), l1, r1, l2, r2, options, sol_cubuk. Xbox'ta carpi = A, daire = B, kare = X, ucgen = Y.

const YUVA_ADI := ["MAVI SOVALYE", "MAVI RUH", "KIRMIZI SOVALYE", "KIRMIZI RUH"]
const IKON_ADLARI := ["carpi", "kare", "daire", "ucgen", "l1", "r1", "l2", "r2", "options", "sol_cubuk"]
const TUS_YAZISI := {
	"ps": {"carpi": "Carpi", "kare": "Kare", "daire": "Daire", "ucgen": "Ucgen", "l1": "L1", "r1": "R1",
		"l2": "L2", "r2": "R2", "options": "Options", "sol_cubuk": "Sol cubuk"},
	"xbox": {"carpi": "A", "kare": "X", "daire": "B", "ucgen": "Y", "l1": "LB", "r1": "RB",
		"l2": "LT", "r2": "RT", "options": "Menu", "sol_cubuk": "Sol cubuk"},
}
# Xbox dugme renkleri (A yesil, B kirmizi, X mavi, Y sari); PS renkleri oyunlarin kendi paletinde.
const XBOX_RENK := {"carpi": Color("#6cc24a"), "daire": Color("#ff5a5a"), "kare": Color("#5aa9ff"), "ucgen": Color("#ffd23f")}

static var atama: Array = [0, 1, 2, 3]     # yuva -> cihaz numarasi (-1 = kol yok)
static var secim_yapildi := false          # taraf secimi ekranindan gecildi mi
static var _elle := {}                     # cihaz -> "ps" / "xbox" (oyuncunun elle sectigi)
static var _ikon := {}                     # "tip/ad" -> Texture2D

static func cihaz(yuva: int) -> int:
	if yuva < 0 or yuva >= atama.size():
		return yuva
	return int(atama[yuva])

static func ata(yeni: Array) -> void:
	atama = yeni.duplicate()
	secim_yapildi = true

static func sifirla() -> void:
	atama = [0, 1, 2, 3]
	secim_yapildi = false

# Bagli kolun tipi: once elle secim, sonra kolun adi / kimligi. Bilinmiyorsa "ps" (oyun DualSense'e gore
# tasarlandi; taraf secimi ekraninda elle degistirilir).
static func cihaz_tipi(c: int) -> String:
	if _elle.has(c):
		return _elle[c]
	if c < 0 or not Input.get_connected_joypads().has(c):
		return "ps"
	return addan_tip(Input.get_joy_name(c), Input.get_joy_guid(c))

static func addan_tip(ad: String, guid := "") -> String:
	var a := ad.to_lower()
	for k in ["xbox", "x-box", "xinput", "microsoft", "045e"]:
		if a.contains(k):
			return "xbox"
	for k in ["dualsense", "dualshock", "playstation", "ps5", "ps4", "ps3", "sony", "054c", "wireless controller"]:
		if a.contains(k):
			return "ps"
	# SDL kimligi: 8.-12. karakterler uretici (kucuk uc): 4c05 = Sony, 5e04 = Microsoft
	var g := guid.to_lower()
	if g.length() >= 12:
		var uretici := g.substr(8, 4)
		if uretici == "5e04":
			return "xbox"
		if uretici == "4c05":
			return "ps"
	return "ps"

static func tip_degistir(c: int) -> void:
	_elle[c] = "xbox" if cihaz_tipi(c) == "ps" else "ps"

static func tip(yuva: int) -> String:
	return cihaz_tipi(cihaz(yuva))

static func ikon_tip(t: String, ad: String) -> Texture2D:
	var anahtar := t + "/" + ad
	if not _ikon.has(anahtar):
		var yol := "res://arayuz/kol_ikon/%s/%s.png" % [t, ad]
		_ikon[anahtar] = load(yol) if ResourceLoader.exists(yol) else null
	return _ikon[anahtar]

static func ikon(yuva: int, ad: String) -> Texture2D:
	return ikon_tip(tip(yuva), ad)

static func tus_yazisi(yuva: int, ad: String) -> String:
	return TUS_YAZISI[tip(yuva)].get(ad, ad)

static func tus_yazisi_tip(t: String, ad: String) -> String:
	return TUS_YAZISI[t].get(ad, ad)
