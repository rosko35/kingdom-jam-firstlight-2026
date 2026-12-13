extends Node2D

# Vice City Tatili piksel efekt katmani (13 Aralik, Emre istegi): Leira PixelFX'ten disa aktarilan birkac
# sprite kagidi karakterlerin USTUNE basilir. YALNIZ SUNUM: oyunun sinyallerini dinler, kurala dokunmaz.
# Olculu tutuldu: altin alma, satin alma, hediye verme, bolum sonu. Suzme NEAREST, tam piksel.
# Kapatma: `acik = false`.

const KOK := "res://efektler/piksel/"
# ad: [dosya, kare_en, kare_boy, kare_sayisi, fps, eksen_x, eksen_y, olcek]   ((c) Leira Studio, CC0 DEGIL; CREDITS.md)
const KAGIT := {
	"altin": ["leira_pickups_collect_burst", 76, 84, 13, 16, 35, 52, 2],     # pickups/collect-burst "Collect burst"
	"yildiz": ["leira_pickups_power_star", 70, 67, 19, 12, 35, 40, 2],       # pickups/power-star "Power star"
	"kalp": ["leira_pickups_heart_pickup", 39, 46, 14, 12, 19, 30, 2],       # pickups/heart-pickup "Heart pickup"
	"konfeti": ["leira_ui_confetti", 190, 93, 32, 12, 95, 80, 3],            # ui/confetti "Confetti"
}
var acik := true
var oyun: Node = null
var _doku := {}
var _liste: Array = []          # {ad, yer, t, kayma}

func _ready() -> void:
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	oyun = get_parent()
	for ad in KAGIT:
		var yol: String = KOK + KAGIT[ad][0] + ".png"
		if ResourceLoader.exists(yol):
			_doku[ad] = load(yol)
	oyun.altin_toplandi.connect(func(t): _oynat("altin", _ruh(t, 0.9)))
	oyun.satin_alindi.connect(func(t, _u): _oynat("yildiz", _sovalye(t, 2.5)))
	oyun.hediye_verildi.connect(func(t, _u): _oynat("kalp", _ruh(t, 2.3), 26.0))
	oyun.bolum_tamam.connect(func():
		for t in 2:
			_oynat("konfeti", _sovalye(t, 2.6)))

func _sovalye(t: int, z: float) -> Vector2:
	var s = oyun.sovalyeler[t]
	return oyun.ekran_ab(s.a, s.b, z)

func _ruh(t: int, z: float) -> Vector2:
	var r = oyun.ruhlar[t]
	return oyun.ekran_ab(r.a, r.b, z)

func _oynat(ad: String, yer: Vector2, kayma := 0.0) -> void:
	if not acik or not _doku.has(ad) or _liste.size() >= 24:
		return
	_liste.append({"ad": ad, "yer": yer.round(), "t": 0.0, "kayma": kayma})

func _process(dt: float) -> void:
	if _liste.is_empty():
		return
	if not bool(oyun.get("duraklatildi")):
		for e in _liste:
			e["t"] += dt
		_liste = _liste.filter(func(e): return e["t"] * KAGIT[e["ad"]][4] < KAGIT[e["ad"]][3])
	queue_redraw()

func _draw() -> void:
	for e in _liste:
		var k: Array = KAGIT[e["ad"]]
		var kare := mini(int(e["t"] * k[4]), k[3] - 1)
		var o := float(k[7])
		var oran: float = e["t"] * k[4] / k[3]
		var yer: Vector2 = e["yer"] - Vector2(k[5], k[6]) * o - Vector2(0.0, roundf(e["kayma"] * oran))
		var alfa := clampf((1.0 - oran) * 4.0, 0.0, 1.0)
		draw_texture_rect_region(_doku[e["ad"]], Rect2(yer, Vector2(k[1], k[2]) * o), Rect2(kare * k[1], 0, k[1], k[2]), Color(1, 1, 1, alfa))
