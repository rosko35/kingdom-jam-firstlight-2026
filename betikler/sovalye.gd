class_name Sovalye
extends RefCounted

# Plan 2.1 / 2.2. Kilic ve kalkan YOK; kutsal odun SIRTINDADIR (takim karari).

const IX := 0.70710678
const IY := 0.35355339

var takim := 0
var u := 0.0
var v := 0.0
var z := 0.0
var zh := 0.0
var yon := PI * 0.5
var adim := 0.0
var onceki_v := 0.0

var isi := 0.0
var tutustu := false
var tutusma_kalan := 0.0
var diz_kalan := 0.0

var atilma_kalan := 0.0
var atilma_bekleme := 0.0
var atilma_yonu := Vector2(0.0, 1.0)
var ruzgar_kalan := 0.0

var yandi := false
var bitirdi := false
var bitis_suresi := 0.0
var durum := "bekleme"
var _titresim_bekleme := 0.0

func _init(p_takim: int, p_u: float) -> void:
	takim = p_takim
	u = p_u
	v = 0.0
	onceki_v = 0.0

func kurtar(d: Denge) -> void:
	tutustu = false
	tutusma_kalan = 0.0
	isi = d.kurtarma_isisi

func ileri() -> Vector2:
	return Vector2(cos(yon), sin(yon))

func guncelle(dt: float, g: Girdi, p: Parkur, d: Denge, oyun: bool, lav_v: float) -> void:
	_titresim_bekleme = maxf(0.0, _titresim_bekleme - dt)
	if yandi or not oyun:
		if yandi:
			durum = "olum"
		return
	if bitirdi:
		durum = "zafer"
		return

	onceki_v = v
	var yari := d.serit_genisligi * 0.5 - d.sovalye_yaricapi
	var merkez: float = p.serit_u[takim]

	# --- girdi ---
	var c := g.yon()
	var hareket := Vector2(c.x, -c.y)
	if d.ekran_gorece_kontrol:
		var dx := c.x
		var dy := c.y
		hareket = Vector2((dx / IX + dy / IY) * 0.5, (dx / IX - dy / IY) * 0.5)
		if hareket.length() > 0.0:
			hareket = hareket.normalized() * c.length()

	# --- diz cokme (odun yandi) ---
	if diz_kalan > 0.0:
		diz_kalan -= dt
		durum = "diz"
		adim = 0.0
		if v <= lav_v:
			yandi = true      # sersemleyen sovalye de lavda yanar (plan 2.5: degdigi an)
			durum = "olum"
		return

	# --- atilma (plan 2.1) ---
	if atilma_bekleme > 0.0:
		atilma_bekleme -= dt
	if atilma_kalan > 0.0:
		atilma_kalan -= dt
	elif g.yeni_basildi("b") and atilma_bekleme <= 0.0:
		atilma_kalan = d.atilma_suresi
		atilma_bekleme = d.atilma_beklemesi
		atilma_yonu = hareket.normalized() if hareket.length() > 0.1 else ileri()
		isi = minf(d.isi_ust_siniri, isi + d.atilma_isisi)
		g.titret(0.2, 0.45, 0.12)
	elif atilma_kalan <= 0.0 and atilma_bekleme > 0.0 and g.yeni_basildi("b"):
		g.titret(0.05, 0.0, 0.06)    # bekleme suruyor: kisik, bos "puf" (ruh.gd ile ayni dil)

	# --- hiz ---
	var hiz := d.kosu_hizi
	if ruzgar_kalan > 0.0:
		ruzgar_kalan -= dt
		hiz *= 1.0 + d.ruzgar_hizi

	var surus := hareket * hiz
	if atilma_kalan > 0.0:
		surus = atilma_yonu * d.atilma_hizi
		durum = "atilma"
	u += surus.x * dt
	v += surus.y * dt

	if hareket.length() > 0.1 or atilma_kalan > 0.0:
		var h := atilma_yonu if atilma_kalan > 0.0 else hareket.normalized()
		yon = lerp_angle(yon, atan2(h.y, h.x), minf(1.0, dt * 12.0))

	# --- sicrama (plan 2.1: sabit yukseklik, havada yon kontrolu var) ---
	var ucus := d.sicrama_mesafesi / maxf(0.1, d.kosu_hizi)
	var yercekimi := 8.0 * d.sicrama_yuksekligi / (ucus * ucus)
	var kalkis := 4.0 * d.sicrama_yuksekligi / ucus
	if z <= 0.0 and g.yeni_basildi("a"):
		zh = kalkis
		z = 0.001
		g.titret(0.1, 0.2, 0.08)
	if z > 0.0:
		zh -= yercekimi * dt
		z += zh * dt
		if z <= 0.0:
			z = 0.0
			zh = 0.0
			g.titret(0.15, 0.25, 0.08)

	# --- serit disina cikamaz ---
	u = clampf(u, merkez - yari, merkez + yari)
	v = clampf(v, -2.0, d.parkur_uzunlugu)

	# --- zemin: kopru ve bosluk ---
	if z <= 0.0:
		p.kopruye_bas(takim, u, v)   # havadaki sovalye koprunun cokme sayacini baslatmaz (karar 8)
	if z <= 0.0 and p.bosluk_mu(takim, u, v):
		yandi = true          # altinda lav var (plan 2.4)
		durum = "olum"
		# olum vurusu titresim.gd deseninden gelir
		return

	# --- lav (plan 2.5) ---
	if v <= lav_v:
		yandi = true
		durum = "olum"
		# olum vurusu titresim.gd deseninden gelir
		return

	# --- odun isisi (plan 2.2) ---
	var oran := p.isi_orani(takim, u, v, z)
	if not tutustu:
		if oran > 0.0:
			isi += oran * dt
		else:
			isi -= d.odun_sogumasi * dt
		var vurus := p.vurus_isisi(takim, u, v)
		if vurus > 0.0:
			isi += vurus
			g.titret(0.3, 0.6, 0.2)
		isi = clampf(isi, 0.0, d.isi_ust_siniri)
		if isi >= d.isi_ust_siniri:
			tutustu = true
			tutusma_kalan = d.tutusma_suresi
			# kesik kesik titresimi titresim.gd verir (plan 9.7)
	else:
		isi = d.isi_ust_siniri
		tutusma_kalan -= dt
		if tutusma_kalan <= 0.0:
			tutustu = false
			isi = 0.0
			diz_kalan = d.yeni_odun_beklemesi
			durum = "diz"
			# tutusma titresimi burada kesilir (titresim.gd)
			return

	# --- isinan odun kolu titretir (plan 9.7) ---
	if not tutustu and isi > d.duman_esigi and _titresim_bekleme <= 0.0:
		var guc := (isi - d.duman_esigi) / (d.isi_ust_siniri - d.duman_esigi)
		g.titret(0.08 + 0.25 * guc, 0.0, 0.25)
		_titresim_bekleme = 0.22

	# --- sunak (plan 2.6) ---
	if p.sunak_gecildi(takim, onceki_v, v) >= 0:
		isi = 0.0
		tutustu = false
		tutusma_kalan = 0.0

	# --- bitis ---
	if v >= d.parkur_uzunlugu:
		bitirdi = true
		durum = "zafer"
		return

	# --- animasyon durumu ---
	if atilma_kalan > 0.0:
		durum = "atilma"
	elif z > 0.0:
		durum = "havada"
	elif surus.length() > 0.2:
		durum = "kosu"
		adim += dt * (8.0 + surus.length() * 1.2)   # hizli tempo (5 m/sn'de ~4,4 adim/sn)
	else:
		durum = "bekleme"
		adim += dt * 1.2
