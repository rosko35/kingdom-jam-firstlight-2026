class_name SonucTablosu
extends RefCounted

# Oyun sonu skor tablosu (13 Aralik, Emre istegi): ana menudeki butonlarla AYNI gorsel dil (koyu zemin, cift
# altin cerceve, yan elmaslar, Grenze Gotisch). Butun oyunlarin sonuc ekrani bunu cizer; yer tutucu, son sanat Kaan'in.
# Kullanim (bir CanvasItem'in _draw'inda):
#   SonucTablosu.ciz(self, {
#     "baslik": "Mavi Takım Kazandı", "baslik_renk": Color (istege bagli; varsayilan altin),
#     "ust": "Raunt 2 - 1" (istege bagli kucuk ust yazi),
#     "sutunlar": ["Mavi", "Kırmızı"], "sutun_renk": [Color, Color],
#     "satirlar": [["Skor", "12 400", "9 800"], ["Puan", "5", "2"]],   # etiket + sutun basina deger
#     "vurgu": 1 (istege bagli: altin vurgulanan satir dizini, or. turnuva puani),
#     "alt": "devam" (istege bagli; alt buton yazisi), "alt_ikon": Texture2D (istege bagli; yazinin solunda),
#     "alfa": 1.0, "merkez": Vector2(960, 540) })
# Donus: cizilen panelin Rect2'si.

const ALTIN := Color("#e8c46e")
const KEMIK := Color("#e6dcc6")
const SOLUK := Color("#8a8076")
const ZEMIN := Color(0.055, 0.058, 0.07, 0.96)
const SATIR_BOY := 62.0
const EN := 860.0

static func _f() -> Font:
	return load("res://betikler/arayuz_stil.gd").gotik_yazi()

static func _orta(ci: CanvasItem, m: String, x: float, y: float, boy: int, renk: Color) -> void:
	var f := _f()
	var w := f.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	ci.draw_string_outline(f, Vector2(roundf(x - w * 0.5), y), m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 6, Color(0, 0, 0, 0.85 * renk.a))
	ci.draw_string(f, Vector2(roundf(x - w * 0.5), y), m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

static func _elmas(ci: CanvasItem, m: Vector2, r: float, renk: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -r), m + Vector2(r, 0), m + Vector2(0, r), m + Vector2(-r, 0)]), renk)

# Menu butonu gorunumlu kutu: koyu zemin, cift altin cerceve, iki yanda elmas.
static func kutu(ci: CanvasItem, r: Rect2, alfa := 1.0, parlak := true) -> void:
	var a := ALTIN if parlak else ALTIN.darkened(0.35)
	ci.draw_rect(r, Color(ZEMIN, ZEMIN.a * alfa))
	ci.draw_rect(r, Color(a, alfa), false, 3.0)
	ci.draw_rect(r.grow(-7.0), Color(a, 0.4 * alfa), false, 1.0)
	_elmas(ci, Vector2(r.position.x, r.get_center().y), 9.0, Color(a, alfa))
	_elmas(ci, Vector2(r.end.x, r.get_center().y), 9.0, Color(a, alfa))

static func ciz(ci: CanvasItem, v: Dictionary) -> Rect2:
	var alfa: float = v.get("alfa", 1.0)
	var merkez: Vector2 = v.get("merkez", Vector2(960, 540))
	var satirlar: Array = v.get("satirlar", [])
	var sutunlar: Array = v.get("sutunlar", [])
	var renkler: Array = v.get("sutun_renk", [])
	var ust: String = v.get("ust", "")
	var alt: String = v.get("alt", "")
	var boy := 150.0 + (34.0 if ust != "" else 0.0) + (56.0 if not sutunlar.is_empty() else 0.0) \
		+ SATIR_BOY * satirlar.size() + (96.0 if alt != "" else 30.0)
	var r := Rect2(merkez.x - EN * 0.5, roundf(merkez.y - boy * 0.5), EN, boy)
	kutu(ci, r, alfa)
	var y := r.position.y + 78.0
	if ust != "":
		_orta(ci, ust, merkez.x, r.position.y + 44.0, 24, Color(SOLUK, alfa))
		y += 34.0
	var br: Color = v.get("baslik_renk", ALTIN)
	_orta(ci, str(v.get("baslik", "")), merkez.x, y, 58, Color(br, alfa))
	y += 26.0
	ci.draw_line(Vector2(r.position.x + 60.0, y), Vector2(r.end.x - 60.0, y), Color(ALTIN, 0.45 * alfa), 1.0)
	_elmas(ci, Vector2(merkez.x, y), 6.0, Color(ALTIN, alfa))
	var n := maxi(sutunlar.size(), 1)
	var etiket_x := r.position.x + 70.0
	var alan_x := r.position.x + 330.0
	var alan_en := r.end.x - 50.0 - alan_x
	if not sutunlar.is_empty():
		y += 46.0
		for i in sutunlar.size():
			var c: Color = renkler[i] if i < renkler.size() else KEMIK
			_orta(ci, str(sutunlar[i]), alan_x + alan_en * (i + 0.5) / n, y, 32, Color(c, alfa))
		y += 10.0
	var f := _f()
	var vurgu: int = v.get("vurgu", -1)
	for s in satirlar.size():
		var sr := Rect2(r.position.x + 40.0, y + 6.0, EN - 80.0, SATIR_BOY - 8.0)
		if s == vurgu:
			ci.draw_rect(sr, Color(ALTIN, 0.14 * alfa))
			ci.draw_rect(sr, Color(ALTIN, 0.55 * alfa), false, 1.0)
		elif s % 2 == 0:
			ci.draw_rect(sr, Color(1, 1, 1, 0.035 * alfa))
		var ty := y + SATIR_BOY * 0.5 + 14.0
		var satir: Array = satirlar[s]
		ci.draw_string(f, Vector2(etiket_x, ty), str(satir[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(ALTIN if s == vurgu else SOLUK.lerp(KEMIK, 0.5), alfa))
		for i in range(1, satir.size()):
			var c2: Color = (renkler[i - 1] if i - 1 < renkler.size() else KEMIK) if s == vurgu else KEMIK
			_orta(ci, str(satir[i]), alan_x + alan_en * (i - 0.5) / maxi(satir.size() - 1, 1), ty, 34 if s == vurgu else 30, Color(c2, alfa))
		y += SATIR_BOY
	if alt != "":
		var b := Rect2(merkez.x - 190.0, r.end.y - 78.0, 380.0, 52.0)
		kutu(ci, b, alfa)
		var ikon: Texture2D = v.get("alt_ikon", null)
		var w := f.get_string_size(alt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + (38.0 if ikon != null else 0.0)
		var x := roundf(merkez.x - w * 0.5)
		if ikon != null:
			ci.draw_texture_rect(ikon, Rect2(x, b.get_center().y - 15.0, 30.0, 30.0), false, Color(1, 1, 1, alfa))
			x += 38.0
		ci.draw_string(f, Vector2(x, b.get_center().y + 10.0), alt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(KEMIK, alfa))
	return r
