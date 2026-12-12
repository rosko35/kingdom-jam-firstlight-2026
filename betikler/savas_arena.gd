class_name SavasArena
extends RefCounted

# Son Savas arenasi: dag zirvesindeki eski tapinak terasi (merkez 0,0). Takim karari (12 Aralik):
# lav yok, daralma yok; terasin kenari ucurum. Kenar duzensiz (kirik tas dilimleri + yumusak
# dalgalar) ama karsilikli esit; gorunen kenar ile dusme cizgisi ayni fonksiyondur (sinir()).
# Sunaklar sol (mavi) ve sag (kirmizi), kenarda dort ruzgar borusu, ortadan gecen can sarkaci,
# uc buz dikeni plakasi, terasta dort kirik sutun (carpismali). Ucurumda kaya sivrileri (cizim).

const EKRAN_SOL := Vector2(-0.70710678, -0.70710678)   # dunyada ekranin solu (mavi taraf)
const DILIM := 48                                       # kenar dilimi sayisi (7,5 derece)

var d: SavasDenge
var kazanlar: Array = []          # Kazan x2 (ekranda: tas sunak)
var otlar: Array = []             # Ot
var nesneler: Array = []          # ArenaNesnesi
var kenar_ofs := PackedFloat32Array()   # 48 dilim (golgelendiriciye de gider)
var kaya_sivrileri: Array = []    # Vector4 (u, v, yaricap, tepe z) - cizim
var rng: RandomNumberGenerator

func _init(p_d: SavasDenge, p_rng: RandomNumberGenerator) -> void:
	d = p_d
	rng = p_rng
	kenar_ofs.resize(DILIM)
	var yari := DILIM / 2
	for i in DILIM:
		var k := i % yari
		kenar_ofs[i] = d.kenar_ofsetleri[k] if k < d.kenar_ofsetleri.size() else 0.0
	for t in 2:
		kazanlar.append(Kazan.new(t, kazan_yeri(t)))
	for k in d.kovan_konumlari:
		nesneler.append(ArenaNesnesi.kovan(k))
	nesneler.append(ArenaNesnesi.sarkac(d.sarkac_uclari[0], d.sarkac_uclari[1]))
	for p in d.diken_konumlari:
		nesneler.append(ArenaNesnesi.diken(p))
	for s in d.kaya_sivrileri:
		var a := deg_to_rad(s.x)
		var yon := Vector2(cos(a), sin(a))
		var r := sinir(a) + s.y
		kaya_sivrileri.append(Vector4(yon.x * r, yon.y * r, s.z, s.w))
	for c in 6:
		for i in d.ot_cesit_basina:
			otlar.append(Ot.new(c, ot_yeri(), rng.randf() * TAU))

# --- teras siniri ---

# a acisinda (radyan, dunya u-v duzleminde) terasin kenar yaricapi.
func sinir(a: float) -> float:
	var r := d.arena_yaricapi
	for h in d.kenar_harmonikleri:
		r += h.y * cos(h.x * a + h.z)
	var i := int(floor(fposmod(a, TAU) / TAU * DILIM)) % DILIM
	return r + kenar_ofs[i]

func sinir_p(p: Vector2) -> float:
	return sinir(atan2(p.y, p.x))

# p noktasi terasin disinda mi (ayak merkezi kenari gecti: duser)
func ucurumda(p: Vector2) -> bool:
	return p.length() > sinir_p(p)

# Kenara uzaklik (iceride pozitif, m; radyal yaklasim)
func kenara_uzaklik(p: Vector2) -> float:
	return sinir_p(p) - p.length()

# En kucuk ve en buyuk kenar yaricapi (test ve kamera icin; 720 ornek)
func sinir_araligi() -> Vector2:
	var en_az := INF
	var en_cok := -INF
	for i in 720:
		var r := sinir(TAU * (float(i) + 0.5) / 720.0)
		en_az = minf(en_az, r)
		en_cok = maxf(en_cok, r)
	return Vector2(en_az, en_cok)

# Noktayi terasin icine ceker (pay kadar iceride). Duello disindaki fazlarda kullanilir.
func sinira_kis(p: Vector2, pay: float) -> Vector2:
	var s := sinir_p(p) - pay
	if p.length() > s:
		return p.normalized() * s
	return p

# --- yerler ---

func kazan_yeri(t: int) -> Vector2:
	return EKRAN_SOL * d.kazan_uzakligi * (1.0 if t == 0 else -1.0)

# Iksir fazinda sovalyenin durdugu yer: sunagin merkeze bakan yani
func kazan_basi(t: int) -> Vector2:
	var k := kazan_yeri(t)
	return k - k.normalized() * d.sovalye_kazan_payi

# Duello baslangici: merkezin iki yani
func duello_yeri(t: int) -> Vector2:
	return EKRAN_SOL * d.duello_baslangic_uzakligi * (1.0 if t == 0 else -1.0)

# Ucurumdan dusen sovalyenin ruhuyla indigi yer: merkeze yakin, kendi tarafi (VARSAYIM)
func geri_getirme_yeri(t: int) -> Vector2:
	return EKRAN_SOL * d.geri_getirme_uzakligi * (1.0 if t == 0 else -1.0)

# Yeni ot icin bos bir yer: terasin icinde, kenardan, sunaklardan, diger aktif otlardan,
# nesnelerden ve haric tutulandan uzak.
func ot_yeri(haric := Vector2(INF, INF)) -> Vector2:
	var en_iyi := Vector2.ZERO
	var en_iyi_pay := -INF
	for deneme in 40:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(d.ot_ic_yaricap * d.ot_ic_yaricap, d.ot_dis_yaricap * d.ot_dis_yaricap))
		var p := Vector2(cos(a), sin(a)) * r
		var pay := sinir(a) - r - 1.0
		for k in kazanlar:
			pay = minf(pay, p.distance_to(Vector2(k.u, k.v)) - d.ot_kazan_payi)
		for o in otlar:
			if o.aktif:
				pay = minf(pay, p.distance_to(Vector2(o.u, o.v)) - d.ot_arasi)
		if haric.x < INF:
			pay = minf(pay, p.distance_to(haric) - 3.0)
		for n in nesneler:
			if n.tur == ArenaNesnesi.Tur.KOVAN:
				pay = minf(pay, p.distance_to(Vector2(n.u, n.v)) - 1.2)
		for s in d.dekor_sutunlar:
			pay = minf(pay, p.distance_to(Vector2(s.x, s.y)) - s.z - 0.8)
		if pay >= 0.0:
			return p
		if pay > en_iyi_pay:
			en_iyi_pay = pay
			en_iyi = p
	return en_iyi

# Alinan otlarin yeniden cikmasi. Doner: bu cagrida yeniden cikan otlar.
func otlari_guncelle(dt: float) -> Array:
	var cikan := []
	for o in otlar:
		o.faz += dt
		if o.aktif:
			continue
		o.kalan -= dt
		if o.kalan <= 0.0:
			var p := ot_yeri(Vector2(o.u, o.v))
			o.u = p.x
			o.v = p.y
			o.aktif = true
			cikan.append(o)
	return cikan

func en_yakin_ot(p: Vector2, menzil: float) -> Ot:
	var en: Ot = null
	var en_d := menzil
	for o in otlar:
		if not o.aktif:
			continue
		var dd := p.distance_to(Vector2(o.u, o.v))
		if dd <= en_d:
			en_d = dd
			en = o
	return en

func en_yakin_nesne(p: Vector2, menzil: float) -> ArenaNesnesi:
	var en: ArenaNesnesi = null
	var en_d := menzil
	for n in nesneler:
		var dd: float = n.tetik_uzakligi(p)
		if dd <= en_d:
			en_d = dd
			en = n
	return en

# Sovalye carpismasi: sunaklar, ruzgar borulari, can direkleri, kirik sutunlar.
# Terasin kenari carpisma DEGIL: disari cikan duser (son_savas.gd).
func engelleri_coz(p: Vector2, r: float) -> Vector2:
	var q := p
	for k in kazanlar:
		q = _daireden_it(q, Vector2(k.u, k.v), d.kazan_yaricapi + r)
	for n in nesneler:
		if n.tur == ArenaNesnesi.Tur.KOVAN:
			q = _daireden_it(q, Vector2(n.u, n.v), d.kovan_yaricapi + r)
		elif n.tur == ArenaNesnesi.Tur.SARKAC:
			for c in n.uclar:
				q = _daireden_it(q, c, d.sarkac_direk_yaricapi + r)
	for s in d.dekor_sutunlar:
		q = _daireden_it(q, Vector2(s.x, s.y), s.z + r)
	return q

static func _daireden_it(p: Vector2, c: Vector2, r: float) -> Vector2:
	var f := p - c
	var l := f.length()
	if l >= r:
		return p
	if l < 0.0001:
		f = Vector2(0.0, 1.0)
		l = 1.0
	return c + f / l * r
