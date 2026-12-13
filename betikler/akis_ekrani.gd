extends Control
## Akis ekranlari (Emirhan'in alani, 13 Aralik; YER TUTUCU gorunum, Kaan yeniden cizebilir).
## tur "gizli": Duello'dan sonra "GIZLI BOLUM ACILDI" karti (Vice City easter egg'i). ~4 sn ya da Carpi.
## tur "final": tesekkur + oyunlarin kazananlari + toplam puan; Carpi lobiye doner.
## Akis (autoload) olusturur: `EKRAN.new()`, `tur`, `sonuclar` verilir, `bitti` sinyalini dinler.
## Toplam puan = oyunlarin kendi turnuva puanlarinin (`sonuc["puanlar"]`) toplami: VARSAYIM, takim karari bekliyor.
## Gorunum: Vice City paleti (koyu mor, macenta, mercan, turuncu) + oyunun gotik basligi; harita ASCII degil.

signal bitti

const Stil := preload("res://betikler/arayuz_stil.gd")
const IkonIpucu := preload("res://betikler/ikon_ipucu.gd")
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

# Alt dugme: menu butonu gorunumlu kutu + gotik yazi (Carpi / A)
func _alt_dugme(metin: String, alfa: float) -> void:
	var r := Rect2(EN * 0.5 - 210.0, 990.0, 420.0, 56.0)
	SonucTablosu.kutu(self, r, alfa)
	IkonIpucu.ciz(self, EN * 0.5, r.get_center().y + 10.0, [["carpi", metin]], IkonIpucu.menu_tipi(), true, 28,
			Color(SonucTablosu.KEMIK, alfa), 44.0)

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
	# 13 Aralik (Emre): kart ana menu butonlariyla ayni dilde (SonucTablosu.kutu + Grenze Gotisch)
	SonucTablosu.kutu(self, Rect2(EN * 0.5 - 560.0, 200.0, 1120.0, 400.0), a)
	_orta("Gizli Bölüm Açıldı", 340.0, Color(SARI, a * nabiz), 110, 14)
	_orta("Vice City Tatili", 450.0, Color(MERCAN, _gerilen((_t - 0.5) / 0.6)), 80, 12)
	var b := _gerilen((_t - 1.2) / 0.6)
	_orta("Puan yok. Kimse kaybetmez. Eşine bir hediye al.", 540.0, Color(SonucTablosu.KEMIK, b * 0.95), 34, 6)
	if _t >= ILK_BEKLEME:
		_alt_dugme("Geç", 0.6 + 0.4 * absf(sin(_t * 2.0)))


# ---------------------------------------------------------------- FINAL

func _ciz_final() -> void:
	_gradyan(Color("#0b0810"), Color("#241036"))
	draw_rect(Rect2(0, 0, EN, 6.0), Color(MACENTA, 0.9))
	draw_rect(Rect2(0, BOY - 6.0, EN, 6.0), Color(MERCAN, 0.9))
	var a := _gerilen(_t / 0.7)
	# 13 Aralik (Emre): ortak skor tablosu (SonucTablosu), ana menu butonlariyla ayni gorsel dil.
	# Satirlar: oyun basina kazanan ve turnuva puanlari; son satir toplam (vurgu).
	var satirlar: Array = []
	var toplam := [0, 0]
	for k in sonuclar:
		var oyun: String = k["oyun"]
		var s: Dictionary = k["sonuc"]
		var ad: String = ADLAR.get(oyun, oyun)
		var gorunum := _gorunum(k, ad)
		var p = s.get("puanlar")
		var satir := [ad, gorunum["kisa"], "-", "-"]
		if p is Array and p.size() >= 2:
			toplam[0] += int(p[0])
			toplam[1] += int(p[1])
			satir[2] = str(int(p[0]))
			satir[3] = str(int(p[1]))
		satirlar.append(satir)
	var vurgu := -1
	if toplam[0] + toplam[1] > 0:
		vurgu = satirlar.size()
		satirlar.append(["Toplam", "Mavi" if toplam[0] > toplam[1] else ("Kırmızı" if toplam[1] > toplam[0] else "Berabere"),
			str(toplam[0]), str(toplam[1])])
	var v := {"baslik": "Teşekkürler", "ust": "Oynadığınız için", "baslik_renk": SonucTablosu.ALTIN,
		"sutunlar": ["Kazanan", "Mavi", "Kırmızı"], "sutun_renk": [SonucTablosu.KEMIK, MAVI, KIRMIZI],
		"satirlar": satirlar, "vurgu": vurgu, "alfa": a, "merkez": Vector2(EN * 0.5, BOY * 0.5)}
	if _t >= ILK_BEKLEME:
		v["alt"] = "Lobiye Dön"
	SonucTablosu.ciz(self, v)

func _gorunum(k: Dictionary, _ad: String) -> Dictionary:
	var s: Dictionary = k["sonuc"]
	if k["oyun"] == "vice_city_tatili" or s.get("puan", true) == false:
		return {"metin": "Mola, puan yok", "kisa": "Mola", "renk": MERCAN}
	var kz = s.get("kazanan", 2)
	if kz == 0:
		return {"metin": "Mavi Takım", "kisa": "Mavi", "renk": MAVI}
	if kz == 1:
		return {"metin": "Kırmızı Takım", "kisa": "Kırmızı", "renk": KIRMIZI}
	return {"metin": "Berabere", "kisa": "Berabere", "renk": Stil.KEMIK}
