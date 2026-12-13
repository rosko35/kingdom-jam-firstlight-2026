extends RefCounted

# Arayuz ipuclari icin dugme IKONU + kisa eylem yazisi (13 Aralik, Emre istegi: "Ucgen" yazmak yerine
# kol_ikon logolari). Kullanim: const IkonIpucu = preload("res://betikler/ikon_ipucu.gd")
#   IkonIpucu.ciz(ci, x, y, [["carpi", "Seç"], ["daire", "Geri"]], IkonIpucu.menu_tipi(), true)
# Parca: [ikon_adi, "Yazı"]; ikon_adi "" ise yalniz yazi. ikon_adi bir dizi de olabilir (["l1", "r1"]).
# y = yazinin taban cizgisi. Ikon yoksa (dosya bulunamazsa) eski tus adi yaziyla cizilir.

const Stil = preload("res://betikler/arayuz_stil.gd")
const PS_RENK := {"carpi": Color("#5aa9ff"), "kare": Color("#ff7ac8"), "daire": Color("#ff5a5a"), "ucgen": Color("#4fd18b")}

# Menulerde belirli bir oyuncu yok: ilk bagli kolun tipi, kol yoksa "ps".
static func menu_tipi() -> String:
	var kollar := Input.get_connected_joypads()
	if kollar.is_empty():
		return "ps"
	return KolAyari.cihaz_tipi(kollar[0])

static func ikon_rengi(tip: String, ad: String) -> Color:
	if tip == "xbox":
		return KolAyari.XBOX_RENK.get(ad, Color(0.95, 0.93, 0.88))
	return PS_RENK.get(ad, Color(0.95, 0.93, 0.88))

static func _adlar(a) -> Array:
	if a is Array:
		return a
	return [] if str(a) == "" else [str(a)]

static func genislik(parcalar: Array, boy := 24, ik := 40.0, ara := 30.0, f: Font = null) -> float:
	if f == null:
		f = Stil.gotik_yazi()
	var t := 0.0
	for p in parcalar:
		var n := _adlar(p[0]).size()
		t += n * ik + (2.0 if n > 0 else 0.0)
		t += f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + ara
	return maxf(0.0, t - ara)

# Cizer ve toplam genisligi dondurur. ortala = true ise x merkezdir.
static func ciz(ci: CanvasItem, x: float, y: float, parcalar: Array, tip: String, ortala := false,
		boy := 24, yazi_renk := Color(0.92, 0.89, 0.82, 0.75), ik := 40.0, ara := 30.0, f: Font = null) -> float:
	if f == null:
		f = Stil.gotik_yazi()
	var toplam := genislik(parcalar, boy, ik, ara, f)
	var cx := roundf(x - toplam * 0.5) if ortala else roundf(x)
	for p in parcalar:
		var adlar := _adlar(p[0])
		for ad in adlar:
			var doku: Texture2D = KolAyari.ikon_tip(tip, ad)
			var renk := ikon_rengi(tip, ad)
			renk.a = minf(1.0, yazi_renk.a * 1.35)
			if doku != null:
				ci.draw_texture_rect(doku, Rect2(cx, roundf(y - boy * 0.36 - ik * 0.5), ik, ik), false, renk)
			else:
				ci.draw_string(f, Vector2(cx, y), KolAyari.tus_yazisi_tip(tip, ad).left(2), HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)
			cx += ik
		if not adlar.is_empty():
			cx += 2.0
		ci.draw_string(f, Vector2(cx, y), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy, yazi_renk)
		cx += f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + ara
	return toplam
