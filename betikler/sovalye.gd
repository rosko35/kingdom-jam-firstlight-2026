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
# His eklemeleri (13 Aralik, Emre karari): buhar sicramasi ve kil payi hiz bonuslari.
var buhar_kalan := 0.0
var kil_payi_kalan := 0.0
var hiz_vektoru := Vector2.ZERO   # bu karenin (u, v) hizi; ruh tam zamaninda sondurmeyi buna gore tahmin eder
# Bu karenin olaylari (alev_diyari sinyale cevirir); her kare sifirlanir.
var buhar_aldi := false
var kil_payi_tur := ""            # "duvar" / "gayzer" / "top"
var _saat := 0.0                  # sovalyenin kendi oyun saati (kil payi zamanlamasi)
var _kil_son := {}                # engel kimligi -> son odul saati (tekrar suresi)
var _kil_duvar := {}              # engel kimligi -> {"min": en yakin yanal bosluk, "temiz": degmedi ve hep yandi}
var _gayzer_ic := {}              # engel kimligi -> gecen kare gayzer alaninda miydi
var _gayzer_cikis := {}           # engel kimligi -> alandan son cikis saati
var _top_ustunde := {}            # bu sicramada ustunden gecilen ates toplari (kimlik -> true)
var _top_degdi := {}              # inis karesinde icine inilen ates toplari (odul yok)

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
	buhar_aldi = false
	kil_payi_tur = ""
	hiz_vektoru = Vector2.ZERO
	if yandi or not oyun:
		if yandi:
			durum = "olum"
		return
	if bitirdi:
		durum = "zafer"
		return

	onceki_v = v
	_saat += dt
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
		buhar_kalan = 0.0        # diz coken sovalyenin hiz bonusu biter
		kil_payi_kalan = 0.0
		_top_ustunde.clear()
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
	# Hiz bonuslari ust uste binmez: en yuksek carpan gecerli (13 Aralik, Emre karari).
	var carpan := hiz_carpani(d)
	if ruzgar_kalan > 0.0:
		ruzgar_kalan -= dt
	if buhar_kalan > 0.0:
		buhar_kalan -= dt
	if kil_payi_kalan > 0.0:
		kil_payi_kalan -= dt
	var hiz := d.kosu_hizi * carpan

	var surus := hareket * hiz
	if atilma_kalan > 0.0:
		surus = atilma_yonu * d.atilma_hizi
		durum = "atilma"
	hiz_vektoru = surus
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
	var yere_indi := false
	if z > 0.0:
		zh -= yercekimi * dt
		z += zh * dt
		if z <= 0.0:
			z = 0.0
			zh = 0.0
			yere_indi = true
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

	# --- buhar sicramasi (13 Aralik, Emre karari): ruhun sondurdugu alevin buharindan gecis ---
	if p.buhar_al(takim, u, v):
		buhar_kalan = d.buhar_hiz_suresi
		buhar_aldi = true

	# --- kil payi (13 Aralik, Emre karari) ---
	_kil_payi(p, d, yere_indi)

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

# Su an gecerli kosu hizi carpani. Ruh ruzgari, buhar ve kil payi UST USTE BINMEZ; en yuksegi gecerli.
func hiz_carpani(d: Denge) -> float:
	var c := 1.0
	if ruzgar_kalan > 0.0:
		c = maxf(c, 1.0 + d.ruzgar_hizi)
	if buhar_kalan > 0.0:
		c = maxf(c, 1.0 + d.buhar_hizi)
	if kil_payi_kalan > 0.0:
		c = maxf(c, 1.0 + d.kil_payi_hizi)
	return c

func _kil_payi_ver(e: Engel, tur: String, d: Denge) -> void:
	if kil_payi_tur != "":
		return      # ayni karede tek odul
	if _kil_son.has(e.kimlik) and _saat - float(_kil_son[e.kimlik]) < d.kil_payi_tekrar:
		return      # ayni engelden tekrar suresi dolmadan odul yok
	_kil_son[e.kimlik] = _saat
	kil_payi_kalan = d.kil_payi_suresi
	kil_payi_tur = tur

# Kil payi: (a) yanan alev duvarinin kenarindan degmeden siyrilma, (b) gayzer puskurmeden hemen once
# alandan cikis, (c) ates topunun ustunden sicrama. Konum bu karenin hareketinden sonradir.
func _kil_payi(p: Parkur, d: Denge, yere_indi: bool) -> void:
	var su: float = p.serit_u[takim]
	for e: Engel in p.engeller:
		if absf(e.v - v) > 6.0:
			continue
		match e.tur:
			Engel.Tur.ALEV_DUVARI:
				var yaninda := absf(v - e.v) <= e.boy * 0.5
				if yaninda:
					if not _kil_duvar.has(e.kimlik):
						_kil_duvar[e.kimlik] = {"min": INF, "temiz": true}
					var st: Dictionary = _kil_duvar[e.kimlik]
					if e.durum(takim, d) < 1.0 or e.kutuda(su, u, v):
						st["temiz"] = false
					else:
						st["min"] = minf(st["min"], absf(u - (su + e.u)) - e.en * 0.5)
				elif _kil_duvar.has(e.kimlik):
					var st2: Dictionary = _kil_duvar[e.kimlik]
					_kil_duvar.erase(e.kimlik)
					if v > e.v + e.boy * 0.5 and st2["temiz"] and st2["min"] <= d.kil_payi_duvar_mesafesi:
						_kil_payi_ver(e, "duvar", d)
			Engel.Tur.GAYZER:
				var ic := e.kutuda(su, u, v)
				# puskurme bu karede basladi: alandan pencere icinde (onceki bir karede) cikmis olmali
				if e.olay_serit[takim] == "puskurme" and not ic and _gayzer_cikis.has(e.kimlik):
					var once: float = _saat - float(_gayzer_cikis[e.kimlik])
					if once > 0.0 and once <= d.kil_payi_gayzer_penceresi + 0.0001:
						_kil_payi_ver(e, "gayzer", d)
				if _gayzer_ic.get(e.kimlik, false) and not ic:
					_gayzer_cikis[e.kimlik] = _saat
				_gayzer_ic[e.kimlik] = ic
			Engel.Tur.ATES_TOPU:
				if z <= 0.0 and not yere_indi:
					continue
				if e.durum(takim, d) < 1.0:
					continue
				# Ustunden gecis: havadayken topun isi yaricapinda ve isi yuksekliginin ustunde bir an.
				# (Sicramanin alcak kalkis / inis anlarinda topun isisine kisa degmek eskisi gibi isitir,
				# odulu bozmaz; yalnizca topun ustune / icine inmek bozar.)
				var m: Vector2 = e.top_merkezi(su)
				if Vector2(u - m.x, v - m.y).length() < Engel.TOP_YARICAP:
					if yere_indi:
						_top_degdi[e.kimlik] = true
					elif z >= Engel.TOP_YUKSEKLIK:
						_top_ustunde[e.kimlik] = true
	if yere_indi:
		for k in _top_ustunde:
			if not _top_degdi.has(k):
				for e: Engel in p.engeller:
					if e.kimlik == k:
						_kil_payi_ver(e, "top", d)
		_top_ustunde.clear()
		_top_degdi.clear()
