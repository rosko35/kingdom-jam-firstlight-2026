class_name SavasRuh
extends RefCounted

# Son Savas ruhu: serbest ucar (bag siniri yok; merkezden en cok denge.ruh_alani).
# Iksir fazi: Carpi = yakindaki otu al / kendi kazaninin yaninda tasidiklarini kazana at.
# Duello: R2 = secili iksiri degistir, Kare = secili iksiri kullan, Carpi = yakindaki arena nesnesini tetikle.
# Eylemlerin sonucu son_savas.gd'de cozulur (otlar, kazan, nesneler, sovalyeler orada).

var takim := 0
var u := 0.0
var v := 0.0
var z := 1.1
var yon := 0.0
var faz := 0.0
var durum := "suzulme"            # suzulme, ucus, sondurme (eylem pozu)
var tasiyor := false              # Figur.ruh uyumu (Alev Diyari koru); burada otlar ayri cizilir
var tasinan: Array = []           # tasinan ot cesitleri
var iksirler: Array = []          # duelloda tasinan hazir iksirler (Kazan.CAN/HIZ/DONDURMA)
var kullanilan: Array = []        # kullanilmis iksirler (gosterge)
var secili := 0                   # iksirler dizisinde secili sira
var _etki := 0.0

func _init(p_takim: int, p: Vector2, d: SavasDenge) -> void:
	takim = p_takim
	u = p.x
	v = p.y
	z = d.ruh_yuksekligi

func p() -> Vector2:
	return Vector2(u, v)

func eylem_pozu() -> void:
	_etki = 0.4

func secili_iksir() -> int:
	if iksirler.is_empty():
		return -1
	secili = clampi(secili, 0, iksirler.size() - 1)
	return iksirler[secili]

func secimi_degistir() -> void:
	if iksirler.size() > 1:
		secili = (secili + 1) % iksirler.size()

func iksiri_harca() -> int:
	var tur := secili_iksir()
	if tur < 0:
		return -1
	iksirler.remove_at(secili)
	kullanilan.append(tur)
	if secili >= iksirler.size():
		secili = 0
	return tur

# Ucus (her fazda ayni). acik = false: yalnizca suzulme animasyonu.
func guncelle(dt: float, g: Girdi, d: SavasDenge, acik: bool) -> void:
	faz += dt
	z = d.ruh_yuksekligi + sin(faz * 1.8) * 0.12
	_etki = maxf(0.0, _etki - dt)
	durum = "suzulme"
	if acik:
		var h := SavasSovalye.ekran_yonu(g.yon())
		var q := p() + h * d.ruh_hizi * dt
		if q.length() > d.ruh_alani:
			q = q.normalized() * d.ruh_alani
		u = q.x
		v = q.y
		if h.length() > 0.1:
			yon = lerp_angle(yon, atan2(h.y, h.x), minf(1.0, dt * 10.0))
			durum = "ucus"
	if _etki > 0.0:
		durum = "sondurme"
