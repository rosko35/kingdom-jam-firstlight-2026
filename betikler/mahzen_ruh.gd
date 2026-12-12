class_name MahzenRuh
extends RefCounted

# Golge Mahzeni ruhu: takimin TEK isik kaynagi. Duvarlardan gecer, sovalyeye bagli degil.
# R2 basili = isik buyur, birakinca kuculur. Carpi = sahte kivilcim (yalnizca RAKIP odada).

var takim := 0
var u := 0.0
var v := 0.0
var z := 1.1
var yon := PI * 0.75
var faz := 0.0
var durum := "suzulme"          # suzulme, ucus, sondurme (kivilcim birakma pozu)
var tasiyor := false            # Figur.ruh uyumu (Alev Diyari'nin tasinan koru; burada yok)
var yaricap := 1.8              # isik yaricapi (m)
var oda := 0                    # su an bulundugu oda
var kivilcim_bekleme := 0.0
var _etki := 0.0

# Bu karenin olaylari; her kare sifirlanir.
var kivilcim_birakti := false
var kivilcim_bos := false
var oda_degisti := false

func _init(p_takim: int, p: Vector2, d: MahzenDenge) -> void:
	takim = p_takim
	u = p.x
	v = p.y
	oda = p_takim
	yaricap = d.isik_en_kucuk
	z = d.ruh_yuksekligi

func guncelle(dt: float, g: Girdi, m: Mahzen, d: MahzenDenge, oyun_acik: bool) -> void:
	faz += dt
	z = d.ruh_yuksekligi + sin(faz * d.ruh_suzulme_hizi) * d.ruh_suzulme_genligi
	_etki = maxf(0.0, _etki - dt)
	kivilcim_bekleme = maxf(0.0, kivilcim_bekleme - dt)
	kivilcim_birakti = false
	kivilcim_bos = false
	oda_degisti = false
	if not oyun_acik:
		return

	# --- ucus: ekrana gore, iki odanin toplam alaninda serbest ---
	var h := MahzenSovalye.ekran_yonu(g.yon())
	var alan := m.toplam_rect()
	u = clampf(u + h.x * d.ruh_hizi * dt, alan.position.x, alan.end.x)
	v = clampf(v + h.y * d.ruh_hizi * dt, alan.position.y, alan.end.y)
	if h.length() > 0.1:
		yon = lerp_angle(yon, atan2(h.y, h.x), minf(1.0, dt * d.ruh_donus_hizi))
		durum = "ucus"
	else:
		durum = "suzulme"
	var yeni_oda := m.oda_bul(u)
	if yeni_oda != oda:
		oda = yeni_oda
		oda_degisti = true

	# --- R2: isik ---
	if g.basili("r2"):
		yaricap = minf(d.isik_en_buyuk, yaricap + d.isik_buyume * dt)
	else:
		yaricap = maxf(d.isik_en_kucuk, yaricap - d.isik_kuculme * dt)

	# --- Carpi: sahte kivilcim, yalnizca rakip odada ---
	if g.yeni_basildi("a"):
		if oda != takim and kivilcim_bekleme <= 0.0:
			kivilcim_birakti = true
			kivilcim_bekleme = d.kivilcim_beklemesi
			_etki = d.kivilcim_pozu
		else:
			kivilcim_bos = true          # kendi odasinda ya da beklemede: bos "puf"

	if _etki > 0.0:
		durum = "sondurme"
