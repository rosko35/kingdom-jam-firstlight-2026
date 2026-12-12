class_name Ruh
extends RefCounted

# Plan 2.3. Serbest ucar, sovalyeden en fazla 12 m uzaklasir.

const IX := 0.70710678
const IY := 0.35355339

var takim := 0
var u := 0.0
var v := 0.0
var z := 1.1
var yon := PI * 0.5
var faz := 0.0
var enerji := 100.0
var kurtarma_bekleme := 0.0
var gergin := false
var durum := "suzulme"
var _etki := 0.0          # sondurme animasyonu
var hedef: Engel = null   # o an nisan alinan engel (arayuz isaretler)
var odun_hedefte := false # sovalyenin tutusan odunu menzilde mi
var patlama := false      # bu kare buhar patlamasi oldu mu
var patlama_yeri := Vector2.ZERO
# Plan 12: sondurulen alev "toplanir", R2 ile rakip seride birakilir.
var tasiyor := false
var tasima_kalan := 0.0
var birakti := false
var birakma_yeri := Vector2.ZERO
# Bu karenin olaylari (alev_diyari ses sinyallerine cevirir); her kare sifirlanir.
var kurtardi := false
var sondurdu := false
var enerji_yetmedi := false
var ruzgar_verdi := false

func _init(p_takim: int, p_u: float) -> void:
	takim = p_takim
	u = p_u
	v = -1.5

func guncelle(dt: float, g: Girdi, s: Sovalye, p: Parkur, d: Denge, oyun: bool) -> void:
	faz += dt
	z = d.ruh_yuksekligi + sin(faz * 1.8) * 0.12
	_etki = maxf(0.0, _etki - dt)
	if kurtarma_bekleme > 0.0:
		kurtarma_bekleme -= dt
	enerji = minf(d.enerji_ust_siniri, enerji + d.enerji_dolumu * dt)
	# bayraklar oyun durmus olsa da sifirlanir (yoksa duraklatmada patlama tekrarlanir)
	patlama = false
	birakti = false
	kurtardi = false
	sondurdu = false
	enerji_yetmedi = false
	ruzgar_verdi = false
	if not oyun:
		return

	var c := g.yon()
	var hareket := Vector2(c.x, -c.y)
	if d.ekran_gorece_kontrol:
		hareket = Vector2((c.x / IX + c.y / IY) * 0.5, (c.x / IX - c.y / IY) * 0.5)
		if hareket.length() > 0.0:
			hareket = hareket.normalized() * c.length()

	u += hareket.x * d.ruh_hizi * dt
	v += hareket.y * d.ruh_hizi * dt
	if hareket.length() > 0.1:
		yon = lerp_angle(yon, atan2(hareket.y, hareket.x), minf(1.0, dt * 10.0))
		durum = "ucus"
	else:
		durum = "suzulme"

	# --- bag gerilir ve geri ceker (plan 2.3) ---
	var fark := Vector2(u - s.u, v - s.v)
	gergin = fark.length() > d.bag_siniri * 0.92
	if fark.length() > d.bag_siniri:
		fark = fark.normalized() * d.bag_siniri
		u = s.u + fark.x
		v = s.v + fark.y

	# --- nisan: once tutusan odun, sonra menzildeki en yakin alev ---
	if tasiyor:
		tasima_kalan -= dt
		if tasima_kalan <= 0.0:
			tasiyor = false
	odun_hedefte = s.tutustu and kurtarma_bekleme <= 0.0 and fark.length() <= d.sondurme_menzili
	hedef = null
	if not odun_hedefte:
		hedef = p.en_yakin_sondurulebilir(takim, u, v, d.sondurme_menzili)
		if hedef != null and enerji < d.sondurme_enerjisi:
			hedef = null

	# --- Carpi: sondurme / odunu kurtarma ---
	if g.yeni_basildi("a"):
		if odun_hedefte:
			s.kurtar(d)                      # enerji harcamaz
			kurtardi = true
			kurtarma_bekleme = d.kurtarma_beklemesi
			_etki = 0.4
			patlama = true
			patlama_yeri = Vector2(s.u, s.v)
			g.titret(0.4, 0.7, 0.25)
		else:
			var e: Engel = hedef
			if e != null and enerji >= d.sondurme_enerjisi:
				var yer: Vector2 = e.yakin_nokta(p.serit_u[takim], u, v)
				e.sondur(takim, d)
				sondurdu = true
				enerji -= d.sondurme_enerjisi
				_etki = 0.4
				patlama = true
				patlama_yeri = yer
				hedef = null
				if not tasiyor:              # sonen alevin koru ruhun eline kalir
					tasiyor = true
					tasima_kalan = d.tasima_omru
				g.titret(0.25, 0.4, 0.1)     # kisa, tek vurus
			else:
				enerji_yetmedi = enerji < d.sondurme_enerjisi
				g.titret(0.05, 0.0, 0.06)    # kisik, bos "puf"

	# --- R2: tasinan alevi RAKIP seride birak (plan 12) ---
	if g.yeni_basildi("r2"):
		var karsi := 1 - takim
		if tasiyor and absf(u - p.serit_u[karsi]) <= d.serit_genisligi * 0.5:
			p.alev_birak(karsi, u - p.serit_u[karsi], v)
			tasiyor = false
			tasima_kalan = 0.0
			birakti = true
			birakma_yeri = Vector2(u, v)
			_etki = 0.4
			g.titret(0.5, 0.8, 0.3)
		else:
			g.titret(0.05, 0.0, 0.06)        # tasimiyor ya da kendi seridinde: bos "puf"

	# --- Kare: ruh ruzgari (enerji tam doluyken) ---
	if g.yeni_basildi("b") and enerji >= d.enerji_ust_siniri:
		s.ruzgar_kalan = d.ruzgar_suresi
		ruzgar_verdi = true
		enerji = 0.0
		_etki = 0.5
		g.titret(0.3, 0.5, 0.3)

	if _etki > 0.0:
		durum = "sondurme"

func sondurme_etkisi() -> float:
	return _etki
