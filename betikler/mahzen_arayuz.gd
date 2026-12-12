extends Control

# Golge Mahzeni gostergeleri (YER TUTUCU; son hali Emirhan'in): yari ayirici, her yarinin
# ustunde takim adi + muhur sayaci + bekleme sureleri, ustte ortada kalan sure, ortada geri
# sayim / sonuc / duraklatma, ilk 5 sn her yarida tus ipuclari.

var oyun: Node = null
var yazi: SystemFont

const YARI_EN := 960.0

func _ready() -> void:
	yazi = Dokular.yazi_tipi(700)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if oyun == null or oyun.mahzen == null:
		return
	queue_redraw()

func _yaz(metin: String, yer: Vector2, c: Color, boy := 16) -> void:
	draw_string(yazi, yer, metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, c)

func _orta_x(metin: String, x: float, y: float, c: Color, boy := 16) -> void:
	var en := yazi.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	_yaz(metin, Vector2(x - en * 0.5, y), c, boy)

func _draw() -> void:
	if oyun == null or oyun.mahzen == null:
		return
	# yari ayirici
	draw_rect(Rect2(956.0, 0.0, 8.0, 1080.0), Color(0, 0, 0, 1))
	draw_rect(Rect2(959.0, 0.0, 2.0, 1080.0), Color("#5a4a72"))
	for t in 2:
		_panel(t)
	_sure()
	if oyun.durum == "geri_sayim":
		var n := int(ceil(oyun.geri_sayim))
		draw_rect(Rect2(760.0, 380.0, 400.0, 130.0), Color(0, 0, 0, 0.7))
		_orta_x(str(n) if n > 0 else "BASLA", 960.0, 480.0, Color("#d8c4ff"), 92)
	elif oyun.durum == "oyun" and oyun.oyun_zamani < 5.0:
		_ipuclari()
	elif oyun.durum == "sonuc":
		_sonuc()
	if oyun.duraklatildi:
		draw_rect(Rect2(660.0, 450.0, 600.0, 130.0), Color(0, 0, 0, 0.8))
		_orta_x("DURAKLATILDI", 960.0, 510.0, Color("#d8c4ff"), 48)
		_orta_x("Options ile devam", 960.0, 560.0, Color("#9a8fa8"), 18)

func _panel(t: int) -> void:
	var x0 := YARI_EN * t
	var c: Color = Figur.TAKIM_RENGI[t]
	var s = oyun.sovalyeler[t]
	var r = oyun.ruhlar[t]
	var d: MahzenDenge = oyun.denge
	var sol := x0 + 24.0
	draw_rect(Rect2(x0 + 8.0, 8.0, 944.0, 92.0), Color(0, 0, 0, 0.6))
	_yaz("%s TAKIM" % oyun._ad(t), Vector2(sol, 40.0), c, 26)
	# muhur sayaci: [x] kirik, [ ] saglam
	var sayac := ""
	for m in oyun.mahzen.muhurler[t]:
		sayac += "[x]" if m.kirik else "[ ]"
	_yaz("muhur " + sayac, Vector2(sol + 220.0, 40.0), Color("#c49aff"), 24)
	var kalkan: String = "hazir" if s.kalkan_bekleme <= 0.0 else "%.1f sn" % s.kalkan_bekleme
	var kiv: String = "hazir" if r.kivilcim_bekleme <= 0.0 else "%.1f sn" % r.kivilcim_bekleme
	_yaz("kalkan %s" % kalkan, Vector2(sol, 76.0),
			Color("#e8ded4") if s.kalkan_bekleme <= 0.0 else Color("#8a8090"), 17)
	_yaz("kivilcim %s" % kiv, Vector2(sol + 190.0, 76.0),
			Color("#ffe08a") if r.kivilcim_bekleme <= 0.0 else Color("#8a8090"), 17)
	_yaz("isik %.1f m" % r.yaricap, Vector2(sol + 400.0, 76.0), Color("#a8b4c8"), 17)
	# ruh nerede / rakip ruh burada
	var uyari := ""
	var uc := Color("#ffb4a0")
	if r.oda != t:
		uyari = "RUHUN RAKIP ODADA - odan karanlik"
		uc = Color("#c49aff")
	elif oyun.ruhlar[1 - t].oda == t:
		uyari = "RAKIP RUH ODANDA!"
	if s.sersem_kalan > 0.0:
		uyari = "SERSEM %.1f" % s.sersem_kalan
		uc = Color("#ffe27a")
	if uyari != "":
		var yp := 0.6 + 0.4 * sin(oyun.zaman * 6.0)
		_yaz(uyari, Vector2(sol + 560.0, 76.0), uc.lerp(Color.WHITE, 0.3 * yp), 17)
	if oyun.durum == "sonuc" or oyun.puan[t] > 0:
		_yaz("puan %d" % oyun.puan[t], Vector2(sol + 600.0, 40.0), Color("#ffd27a"), 20)

func _sure() -> void:
	var k: float = oyun.kalan_sure()
	var metin := "%d:%02d" % [int(k) / 60, int(k) % 60]
	draw_rect(Rect2(900.0, 104.0, 120.0, 40.0), Color(0, 0, 0, 0.85))
	draw_rect(Rect2(900.0, 104.0, 120.0, 40.0), Color("#5a4a72"), false, 2.0)
	_orta_x(metin, 960.0, 134.0, Color("#ff8a6a") if k < 15.0 else Color("#e8ded4"), 26)

func _ipuclari() -> void:
	var a := clampf(5.0 - oyun.oyun_zamani, 0.0, 1.0)
	var c := Color("#e8ded4")
	c.a = a
	for t in 2:
		var x := YARI_EN * t + 480.0
		draw_rect(Rect2(YARI_EN * t + 20.0, 1000.0, 920.0, 70.0), Color(0, 0, 0, 0.65 * a))
		_orta_x("SOVALYE  sol cubuk kos   Carpi kilic (aydinlik muhur)   Kare kalkan", x, 1026.0, c, 16)
		_orta_x("RUH  sol cubuk uc   R2 basili isik   Carpi sahte kivilcim (rakip odada)", x, 1054.0, c, 16)

func _sonuc() -> void:
	draw_rect(Rect2(360.0, 330.0, 1200.0, 400.0), Color(0, 0, 0, 0.85))
	draw_rect(Rect2(360.0, 330.0, 1200.0, 400.0), Color("#5a4a72"), false, 2.0)
	var baslik := "BERABERE"
	var bc := Color("#d8c4ff")
	if oyun.kazanan == 0 or oyun.kazanan == 1:
		baslik = "%s TAKIM KAZANDI" % oyun._ad(oyun.kazanan)
		bc = Figur.TAKIM_RENGI[oyun.kazanan]
	_orta_x(baslik, 960.0, 410.0, bc, 48)
	_orta_x(oyun.sonuc_metni, 960.0, 460.0, Color("#c8bcb4"), 20)
	for t in 2:
		var satir := "%s   muhur %d/%d   puan %d" % [oyun._ad(t).rpad(8), oyun.mahzen.kirik_sayisi(t),
				oyun.denge.muhur_sayisi, oyun.puan[t]]
		_orta_x(satir, 960.0, 530.0 + t * 44.0, Figur.TAKIM_RENGI[t], 26)
	var p := 0.5 + 0.5 * sin(oyun.zaman * 4.0)
	_orta_x("Carpi  ->  tekrar oyna", 960.0, 690.0, Color("#d8c4ff").lerp(Color.WHITE, p), 22)
