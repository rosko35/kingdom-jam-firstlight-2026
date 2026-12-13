extends Control
## Akis ekranlari (Emirhan'in alani, 13 Aralik; YER TUTUCU gorunum, Kaan yeniden cizebilir).
## tur "gizli": Duello'dan sonra "GIZLI BOLUM ACILDI" karti (Vice City easter egg'i). ~4 sn ya da Carpi.
## tur "final": tesekkur + oyunlarin kazananlari + toplam puan; Carpi lobiye doner.
## Akis (autoload) olusturur: `EKRAN.new()`, `tur`, `sonuclar` verilir, `bitti` sinyalini dinler.
## Toplam puan = oyunlarin kendi turnuva puanlarinin (`sonuc["puanlar"]`) toplami: VARSAYIM, takim karari bekliyor.
## Gorunum: Vice City paleti (koyu mor, macenta, mercan, turuncu) + oyunun gotik basligi; harita ASCII degil.

signal bitti

const Stil := preload("res://betikler/arayuz_stil.gd")
const EN := 1920.0
const BOY := 1080.0
const MOR := Color("#3B146B")
const MACENTA := Color("#C9349B")
const MERCAN := Color("#F36A78")
const TURUNCU := Color("#FF9B55")
const SARI := Color("#FFB458")
const MAVI := Color("#4f8dff")
const KIRMIZI := Color("#ff4f5e")
const GIZLI_SURE := 4.0
const ILK_BEKLEME := 1.0

const ADLAR := {
	"hayat_kosusu": "Hayat Koşusu", "olum_dansi": "Ölüm Dansı", "duello": "Düello",
	"vice_city_tatili": "Vice City Tatili", "alev_diyari": "Alev Diyarı", "golge_mahzeni": "Gölge Mahzeni",
	"son_savas": "Son Savaş",
}

var tur := "gizli"
var sonuclar: Array = []
var otomatik := false

var _t := 0.0
var _girdiler: Array = []
var _bitti := false


func _ready() -> void:
	size = Vector2(EN, BOY)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for i in 4:
		_girdiler.append(Girdi.new(i, i))

func _process(dt: float) -> void:
	_t += dt
	var carpi := false
	for g in _girdiler:
		g.guncelle()
		if g.yeni_basildi("a"):
			carpi = true
	if not _bitti:
		var bitir := false
		if tur == "gizli":
			bitir = _t >= GIZLI_SURE or (carpi and _t >= ILK_BEKLEME)
		else:
			bitir = (carpi and _t >= ILK_BEKLEME) or (otomatik and _t >= 2.0)
		if bitir:
			_bitti = true
			bitti.emit()
	queue_redraw()

func _draw() -> void:
	if tur == "gizli":
		_ciz_gizli()
	else:
		_ciz_final()


# ---------------------------------------------------------------- yardimcilar

func _gradyan(ust: Color, alt: Color) -> void:
	var p := PackedVector2Array([Vector2(0, 0), Vector2(EN, 0), Vector2(EN, BOY), Vector2(0, BOY)])
	draw_polygon(p, PackedColorArray([ust, ust, alt, alt]))

func _orta(metin: String, y: float, renk: Color, boy: int, kontur := 8) -> void:
	Stil.gotik_orta(self, metin, EN * 0.5, y, renk, boy, kontur)

func _mono_orta(metin: String, x: float, y: float, boy: int, renk: Color) -> void:
	var f := Stil.mono()
	var en := f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	draw_string(f, Vector2(roundf(x - en * 0.5), y), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)

func _gerilen(k: float) -> float:
	return clampf(k, 0.0, 1.0)


# ---------------------------------------------------------------- GIZLI BOLUM

func _ciz_gizli() -> void:
	_gradyan(Color("#14061f"), MOR)
	# gun batimi: yari daire + yatay seritler (synthwave), harf degil cizilmis sekil
	var gun := Vector2(EN * 0.5, 700.0)
	for i in 14:
		var r := 300.0 - i * 3.0
		draw_circle(gun, r, Color(MERCAN.lerp(SARI, float(i) / 14.0), 0.045))
	draw_circle(gun, 250.0, Color(MERCAN, 0.85))
	draw_circle(gun, 200.0, Color(TURUNCU, 0.9))
	for i in 9:
		var y := 710.0 + i * 24.0
		draw_rect(Rect2(0, y, EN, 3.0 + i * 1.6), MOR.darkened(0.5))
	draw_rect(Rect2(0, 700.0, EN, BOY - 700.0), Color("#14061f"))
	# perspektif izgara
	for i in 15:
		var x := EN * 0.5 + (i - 7) * 70.0
		draw_line(Vector2(EN * 0.5 + (i - 7) * 8.0, 700.0), Vector2(x * 1.0 + (i - 7) * 140.0, BOY),
				Color(MACENTA, 0.5), 2.0)
	for i in 8:
		var yy := 700.0 + pow(float(i + 1) / 8.0, 2.0) * 380.0
		draw_line(Vector2(0, yy), Vector2(EN, yy), Color(MACENTA, 0.45), 2.0)
	var a := _gerilen(_t / 0.6)
	var nabiz := 0.85 + 0.15 * sin(_t * 6.0)
	_orta("Gizli Bölüm Açıldı", 330.0, Color(SARI, a * nabiz), 120, 14)
	_orta("Vice City Tatili", 450.0, Color(MERCAN, _gerilen((_t - 0.5) / 0.6)), 84, 12)
	var b := _gerilen((_t - 1.2) / 0.6)
	_mono_orta("Puan yok. Kimse kaybetmez. Esine bir hediye al.", EN * 0.5, 540.0, 26, Color(Color.WHITE, b * 0.9))
	if _t >= ILK_BEKLEME:
		_mono_orta("Alt dugme (Carpi / A): gec", EN * 0.5, 1020.0, 20, Color(Color.WHITE, 0.55 + 0.3 * sin(_t * 4.0)))


# ---------------------------------------------------------------- FINAL

func _ciz_final() -> void:
	_gradyan(Color("#0b0810"), Color("#241036"))
	draw_rect(Rect2(0, 0, EN, 6.0), Color(MACENTA, 0.9))
	draw_rect(Rect2(0, BOY - 6.0, EN, 6.0), Color(MERCAN, 0.9))
	var a := _gerilen(_t / 0.7)
	_orta("Teşekkürler", 190.0, Color(SARI, a), 124, 14)
	_orta("Oynadığınız için", 262.0, Color(Stil.KEMIK, a * 0.9), 40, 6)
	# oyun satirlari
	var y := 380.0
	var toplam := [0, 0]
	for k in sonuclar:
		var oyun: String = k["oyun"]
		var s: Dictionary = k["sonuc"]
		var ad: String = ADLAR.get(oyun, oyun)
		var gorunum := _gorunum(k, ad)
		var st: float = a * _gerilen((_t - 0.3 - 0.0) / 0.5)
		Stil.gotik_yaz(self, ad, Vector2(430.0, y), Color(Stil.KEMIK, st), 46, 6)
		var wt: String = gorunum["metin"]
		var w := Stil.gotik_en(wt, 46)
		Stil.gotik_yaz(self, wt, Vector2(1490.0 - w, y), Color(gorunum["renk"], st), 46, 6)
		var p = s.get("puanlar")
		if p is Array and p.size() >= 2:
			toplam[0] += int(p[0])
			toplam[1] += int(p[1])
		y += 88.0
	# toplam puan
	var ty := 380.0 + maxi(sonuclar.size(), 1) * 88.0 + 36.0
	draw_line(Vector2(430.0, ty - 62.0), Vector2(1490.0, ty - 62.0), Color(Stil.ALTIN, 0.5), 2.0)
	if toplam[0] + toplam[1] > 0:
		var tt := _gerilen((_t - 0.8) / 0.6)
		Stil.gotik_yaz(self, "Toplam puan", Vector2(430.0, ty), Color(Stil.ALTIN, tt), 46, 6)
		var m := "Mavi %d" % toplam[0]
		var k := "%d Kırmızı" % toplam[1]
		var kw := Stil.gotik_en(k, 46)
		Stil.gotik_yaz(self, m, Vector2(1090.0 - Stil.gotik_en(m, 46), ty), Color(MAVI, tt), 46, 6)
		Stil.gotik_yaz(self, "-", Vector2(1120.0, ty), Color(Stil.KEMIK, tt), 46, 6)
		Stil.gotik_yaz(self, k, Vector2(1490.0 - kw, ty), Color(KIRMIZI, tt), 46, 6)
	if _t >= ILK_BEKLEME:
		_mono_orta("Alt dugme (Carpi / A): lobiye don", EN * 0.5, 1020.0, 22, Color(Color.WHITE, 0.55 + 0.3 * sin(_t * 4.0)))

func _gorunum(k: Dictionary, _ad: String) -> Dictionary:
	var s: Dictionary = k["sonuc"]
	if k["oyun"] == "vice_city_tatili" or s.get("puan", true) == false:
		return {"metin": "Mola, puan yok", "renk": MERCAN}
	var kz = s.get("kazanan", 2)
	if kz == 0:
		return {"metin": "Mavi Takım", "renk": MAVI}
	if kz == 1:
		return {"metin": "Kırmızı Takım", "renk": KIRMIZI}
	return {"metin": "Berabere", "renk": Stil.KEMIK}
