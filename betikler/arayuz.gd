extends Control

# Plan 10: ilerleme cubugu, takim etiketleri, geri sayim, sonuc. Ilk 5 sn tus ipuclari karakter_katmani.gd icinde (karakterlerin ustunde).

const Stil = preload("res://betikler/arayuz_stil.gd")

var oyun: Node = null
var yazi: SystemFont
var _taban := 0.0

const HUCRE := Vector2(6.0, 10.0)
const BOY := 10

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	_taban = (HUCRE.y - yazi.get_height(BOY)) / 2.0 + yazi.get_ascent(BOY)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if oyun == null or oyun.parkur == null:
		return
	queue_redraw()

func _yaz(metin: String, yer: Vector2, c: Color, boy := BOY) -> void:
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

func _orta_x(metin: String, x: float, y: float, c: Color, boy := 10) -> void:
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	_yaz(metin, Vector2(x - en * 0.5, y), c, boy)

# Dugme adi bagli kol tiplerine gore (PS "Carpi", Xbox "A"; karisiksa "Carpi / A"). Herhangi bir kol basabilir.
func _tus_adlari(ad: String) -> String:
	var adlar: Array = []
	for y in 4:
		var m := KolAyari.tus_yazisi(y, ad)
		if not adlar.has(m):
			adlar.append(m)
	return " / ".join(adlar)

func _orta(metin: String, y: float, c: Color, boy := 10) -> void:
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	_yaz(metin, Vector2(960.0 - en * 0.5, y), c, boy)

func _draw() -> void:
	if oyun == null or oyun.parkur == null:
		return
	if oyun == null or oyun.parkur == null:
		return
	_ilerleme()
	_etiketler()
	if oyun.durum == "geri_sayim":
		var n := int(ceil(oyun.geri_sayim))
		Stil.gotik_orta(self, str(n) if n > 0 else "BASLA", 960.0, 480.0, Color("#ffd27a"), 120, 12)
		Stil.susleme(self, 960.0, 520.0, Color(Stil.ALTIN, 0.85), 6, 18)
	elif oyun.durum == "sonuc":
		_sonuc()
	if oyun.duraklatildi:
		Stil.panel(self, Rect2(660.0, 440.0, 600.0, 145.0), Stil.ALTIN.darkened(0.2), 18, Color(0, 0, 0, 0.85))
		Stil.gotik_orta(self, "DURAKLATILDI", 960.0, 515.0, Color("#ffd27a"), 56, 0)
		_orta("%s ile devam" % _tus_adlari("options"), 560.0, Color("#9a8f8a"), 18)

func _ilerleme() -> void:
	# ekranin ust ortasinda: iki sovalye ve lav tek cizgide
	var g := 150
	var x0 := 960.0 - g * HUCRE.x * 0.5
	var y := 34.0
	var ir := Rect2(x0 - 16.0, 8.0, g * HUCRE.x + 32.0, 46.0)
	Stil.panel(self, ir, Color("#9a7a5a"), 14, Color(0, 0, 0, 0.55))
	Stil.ust_susleme(self, ir, Color("#ff9a2a"), 14, "♦")
	for i in g:
		_yaz("-", Vector2(x0 + i * HUCRE.x, y), Color("#6a5a60"))
	var uz: float = oyun.denge.parkur_uzunlugu
	for b in oyun.parkur.sunaklar:
		var i := int(clampf(b / uz, 0.0, 1.0) * (g - 1))
		_yaz("+", Vector2(x0 + i * HUCRE.x, y), Color("#b49ad0"))
	var li := int(clampf(oyun.lav_v / uz, 0.0, 1.0) * (g - 1))
	for i in maxi(li, 0):
		_yaz("#", Vector2(x0 + i * HUCRE.x, y), Color("#8c2a0c"))
	_yaz("#", Vector2(x0 + li * HUCRE.x, y), Color("#ff9a2a"))
	for t in 2:
		var s = oyun.sovalyeler[t]
		var i2 := int(clampf(s.v / uz, 0.0, 1.0) * (g - 1))
		var c: Color = Figur.TAKIM_RENGI[t]
		if s.yandi:
			c = Color("#5a4a4a")
		_yaz("@", Vector2(x0 + i2 * HUCRE.x, y + (0.0 if t == 0 else 12.0)), c)

func _etiketler() -> void:
	for t in 2:
		var s = oyun.sovalyeler[t]
		var r = oyun.ruhlar[t]
		var sol := t == 0
		var x := 40.0 if sol else 1560.0
		var c: Color = Figur.TAKIM_RENGI[t]
		var pr := Rect2(x - 16.0, 36.0, 336.0, 136.0)
		Stil.panel(self, pr, c.darkened(0.15), 16, Color(0, 0, 0, 0.58))
		Stil.ust_susleme(self, pr, c, 16, "†")
		Stil.gotik_yaz(self, "%s TAKIM" % oyun._ad(t), Vector2(x, 66.0), c.lerp(Color.WHITE, 0.1), 30, 3)
		# odun isisi ve ruh enerjisi: harf hucreli cubuklar (▓ ▒ ░), etiket soluk
		var ust := Stil.mono().get_ascent(14)
		var bx := x + yazi.get_string_size("odun  ", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		_yaz("odun", Vector2(x, 92.0), Color("#c8bcb4"), 14)
		Stil.cubuk(self, Vector2(bx, 92.0 - ust), 16, s.isi / oyun.denge.isi_ust_siniri,
				Color("#ff3a16") if s.tutustu else c, 14)
		_yaz("ruh", Vector2(x, 112.0), Color("#c8bcb4"), 14)
		Stil.cubuk(self, Vector2(bx, 112.0 - ust), 16, r.enerji / oyun.denge.enerji_ust_siniri, c, 14)
		var kalan: float = s.v - oyun.lav_v
		_yaz("lav   %4.0f m" % maxf(kalan, 0.0), Vector2(x, 132.0),
				Color("#ff6a16") if kalan < 10.0 else Color("#8a7a74"), 14)
		if oyun.puan[t] > 0 or oyun.durum == "sonuc":
			_yaz("puan  %d" % oyun.puan[t], Vector2(x, 152.0), Color("#ffd27a"), 14)

func _cubuk(oran: float, n: int, _c: Color) -> String:
	var dolu := int(round(clampf(oran, 0.0, 1.0) * n))
	return "[" + "#".repeat(dolu) + "-".repeat(n - dolu) + "]"

func _sonuc() -> void:
	var sr := Rect2(360, 360, 1200, 360)
	# baslik puandan (oyun mantigi degismez): fazla puanli takim kazanir, esitse berabere
	var baslik := "BERABERE"
	var bc := Color("#ffd27a")
	if oyun.puan[0] != oyun.puan[1]:
		var k := 0 if oyun.puan[0] > oyun.puan[1] else 1
		baslik = "%s TAKIM KAZANDI" % oyun._ad(k)
		bc = Figur.TAKIM_RENGI[k]
	Stil.panel(self, sr, bc.darkened(0.15), 18, Color(0, 0, 0, 0.8))
	Stil.ust_susleme(self, sr, bc, 18, "†")
	Stil.gotik_orta(self, baslik, 960.0, 428.0, bc.lerp(Color.WHITE, 0.1), 56, 0)
	Stil.susleme(self, 960.0, 454.0, Color(Stil.ALTIN, 0.7), 10, 14)
	_orta(oyun.sonuc_metni, 494.0, Color("#ffd27a"), 26)
	for t in 2:
		var s = oyun.sovalyeler[t]
		var satir := "%s  %s   %s" % [
			oyun._ad(t).rpad(8),
			("bitirdi %5.1f sn" % s.bitis_suresi) if s.bitirdi else ("yandi  %5.0f m" % s.v),
			"cadinin puani: %d" % oyun.puan[t]]
		_orta(satir, 546.0 + t * 42.0, Figur.TAKIM_RENGI[t], 24)
	_orta("puanlar bir sonraki minigame'e aktarilir", 646.0, Color("#8a7a74"), 18)
	# test kolayligi, planda yok
	var p := 0.5 + 0.5 * sin(oyun.zaman * 4.0)
	_orta("%s  ya da  Ü   ->   tekrar oyna" % _tus_adlari("carpi"), 690.0,
			Color("#ffd27a").lerp(Color("#fff6d8"), p), 22)
