extends Control

# Plan 10: ilerleme cubugu, takim etiketleri, geri sayim, sonuc, ilk 5 sn tus ipuclari.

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

func _orta(metin: String, y: float, c: Color, boy := 10) -> void:
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	_yaz(metin, Vector2(960.0 - en * 0.5, y), c, boy)

func _draw() -> void:
	if oyun == null or oyun.parkur == null:
		return
	if oyun == null or oyun.parkur == null:
		return
	if oyun.bolunmus:
		_ayirici()
	_ilerleme()
	_etiketler()
	if oyun.durum == "geri_sayim":
		var n := int(ceil(oyun.geri_sayim))
		if oyun.bolunmus:
			draw_rect(Rect2(780.0, 380.0, 360.0, 120.0), Color(0, 0, 0, 0.6))   # ayirici rakamin altinda kalsin
		_orta(str(n) if n > 0 else "BASLA", 470.0, Color("#ffd27a"), 92)
	elif oyun.durum == "oyun" and oyun.zaman < 5.0:
		_ipuclari()
	elif oyun.durum == "sonuc":
		_sonuc()
	if oyun.duraklatildi:
		_orta("DURAKLATILDI", 500.0, Color("#ffd27a"), 48)
		_orta("Options ile devam", 560.0, Color("#9a8f8a"), 18)

func _ilerleme() -> void:
	# ekranin ust ortasinda: iki sovalye ve lav tek cizgide
	var g := 150
	var x0 := 960.0 - g * HUCRE.x * 0.5
	var y := 34.0
	draw_rect(Rect2(x0 - 16.0, 8.0, g * HUCRE.x + 32.0, 46.0), Color(0, 0, 0, 0.5))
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
		draw_rect(Rect2(x - 16.0, 36.0, 336.0, 136.0), Color(0, 0, 0, 0.52))
		var c: Color = Figur.TAKIM_RENGI[t]
		_yaz("%s TAKIM" % oyun._ad(t), Vector2(x, 60.0), c, 22)
		_yaz("odun  " + _cubuk(s.isi / oyun.denge.isi_ust_siniri, 14,
				Color("#ff3a16") if s.tutustu else c), Vector2(x, 92.0), Color("#c8bcb4"), 14)
		_yaz("ruh   " + _cubuk(r.enerji / oyun.denge.enerji_ust_siniri, 14, c),
				Vector2(x, 112.0), Color("#c8bcb4"), 14)
		var kalan: float = s.v - oyun.lav_v
		_yaz("lav   %4.0f m" % maxf(kalan, 0.0), Vector2(x, 132.0),
				Color("#ff6a16") if kalan < 10.0 else Color("#8a7a74"), 14)
		if r.tasiyor:
			# plan 12: elinde kor var, R2 ile karsi seride birakabilir
			var yp := 0.5 + 0.5 * sin(oyun.zaman * 7.0)
			_yaz("ALEV TASIYOR  R2 karsi seride birak  (%.0f sn)" % r.tasima_kalan,
					Vector2(x, 152.0), Color("#ff8a20").lerp(Color("#ffe9a0"), yp), 14)
		elif oyun.puan[t] > 0 or oyun.durum == "sonuc":
			_yaz("puan  %d" % oyun.puan[t], Vector2(x, 152.0), Color("#ffd27a"), 14)

func _cubuk(oran: float, n: int, _c: Color) -> String:
	var dolu := int(round(clampf(oran, 0.0, 1.0) * n))
	return "[" + "#".repeat(dolu) + "-".repeat(n - dolu) + "]"

# Bolunmus ekran: iki yari arasinda ince ayirici
func _ayirici() -> void:
	draw_rect(Rect2(957.0, 0.0, 6.0, 1080.0), Color(0, 0, 0, 0.9))
	draw_rect(Rect2(959.5, 0.0, 1.0, 1080.0), Color("#6a5a60"))

func _ipuclari() -> void:
	var a := clampf(5.0 - oyun.zaman, 0.0, 1.0)
	var c := Color("#e8ded4")
	c.a = a
	if oyun.bolunmus:
		# her yarida kendi ortasinda, yariya sigacak boyda
		for x in [480.0, 1440.0]:
			_orta_x("SOVALYE   sol cubuk kos   Carpi sicra   Kare atil   R2 odunu sar", x, 948.0, c, 15)
			_orta_x("RUH   sol cubuk uc   Carpi sondur / kurtar   Kare ruzgar   R2 alevi karsi seride birak", x, 972.0, c, 15)
		return
	# en altta, koyu bant ustunde: kamera karakterleri bu bandin ustunde tutar (alev_diyari.TEK_ALAN)
	var bant := Color(0, 0, 0, 0.6 * a)
	draw_rect(Rect2(500.0, 1018.0, 920.0, 58.0), bant)
	_orta("SOVALYE   sol cubuk kos   Carpi sicra   Kare atil   R2 odunu sar", 1040.0, c, 17)
	_orta("RUH   sol cubuk uc   Carpi sondur / kurtar   Kare ruzgar   R2 alevi karsi seride birak", 1066.0, c, 17)

func _sonuc() -> void:
	draw_rect(Rect2(360, 360, 1200, 360), Color(0, 0, 0, 0.72))
	_orta(oyun.sonuc_metni, 440.0, Color("#ffd27a"), 34)
	for t in 2:
		var s = oyun.sovalyeler[t]
		var satir := "%s  %s   %s" % [
			oyun._ad(t).rpad(8),
			("bitirdi %5.1f sn" % s.bitis_suresi) if s.bitirdi else ("yandi  %5.0f m" % s.v),
			"cadinin puani: %d" % oyun.puan[t]]
		_orta(satir, 520.0 + t * 44.0, Figur.TAKIM_RENGI[t], 24)
	_orta("puanlar bir sonraki minigame'e aktarilir", 636.0, Color("#8a7a74"), 18)
	# test kolayligi, planda yok
	var p := 0.5 + 0.5 * sin(oyun.zaman * 4.0)
	_orta("Carpi  ya da  Ü   ->   tekrar oyna", 684.0,
			Color("#ffd27a").lerp(Color("#fff6d8"), p), 22)
