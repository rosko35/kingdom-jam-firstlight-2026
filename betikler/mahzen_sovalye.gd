class_name MahzenSovalye
extends RefCounted

# Golge Mahzeni sovalyesi: kendi odasindan cikamaz, kendi isigi yok.
# Carpi = kilic (aydinlik muhure vurur), Kare = kalkan darbesi (golemi yavaslatir).
# Sol cubuk EKRANA gore: cubuk yukari = ekranda yukari.

const IX := 0.70710678
const IY := 0.35355339

var takim := 0
var u := 0.0
var v := 0.0
var z := 0.0
var yon := PI * 0.75            # dunyada bakis acisi; 3/4 pi = ekranda yukari
var adim := 0.0
var durum := "bekleme"          # bekleme, kosu, vurus, kalkan, sersem
# karakter_katmani / Figur ile uyum (Alev Diyari alanlari; burada kullanilmaz)
var sarili := false
var isi := 0.0
var tutustu := false

var vurus_faz := 0.0            # kilic savurma pozu 0..1 (0 = yok)
var kalkan_faz := 0.0           # kalkan itisi pozu 0..1 (0 = yok)
var kilic_bekleme := 0.0
var kalkan_bekleme := 0.0
var _kilic_anim := 0.0
var _kalkan_anim := 0.0
var sersem_kalan := 0.0
var koruma_kalan := 0.0         # sersemleme bitince kisa sure yeniden yakalanmaz

# Bu karenin olaylari (golge_mahzeni.gd sinyale cevirir); her kare sifirlanir.
var savurdu := false
var vurulan: Muhur = null       # bu kare vurulan muhur (kiran vurus dahil)
var kirilan: Muhur = null       # bu kare kirilan muhur
var kalkan_kullandi := false
var kalkan_isabet := false
var hareket_ediyor := false

func _init(p_takim: int, p: Vector2) -> void:
	takim = p_takim
	u = p.x
	v = p.y

func ileri() -> Vector2:
	return Vector2(cos(yon), sin(yon))

func yakalanabilir() -> bool:
	return sersem_kalan <= 0.0 and koruma_kalan <= 0.0

func sersemlet(d: MahzenDenge) -> void:
	sersem_kalan = d.sersem_suresi
	durum = "sersem"
	vurus_faz = 0.0
	kalkan_faz = 0.0
	_kilic_anim = 0.0
	_kalkan_anim = 0.0

# Cubuk (ekran) -> dunya yonu: ekranda yukari = (-u, +v). Buyukluk cubugunki.
static func ekran_yonu(c: Vector2) -> Vector2:
	if c.length() < 0.001:
		return Vector2.ZERO
	var h := Vector2((c.x / IX + c.y / IY) * 0.5, (c.x / IX - c.y / IY) * 0.5)
	return h.normalized() * minf(c.length(), 1.0)

func guncelle(dt: float, g: Girdi, m: Mahzen, d: MahzenDenge, golem: Golem, oyun_acik: bool) -> void:
	savurdu = false
	vurulan = null
	kirilan = null
	kalkan_kullandi = false
	kalkan_isabet = false
	hareket_ediyor = false
	kilic_bekleme = maxf(0.0, kilic_bekleme - dt)
	kalkan_bekleme = maxf(0.0, kalkan_bekleme - dt)
	koruma_kalan = maxf(0.0, koruma_kalan - dt)
	_kilic_anim = maxf(0.0, _kilic_anim - dt)
	_kalkan_anim = maxf(0.0, _kalkan_anim - dt)
	vurus_faz = 1.0 - _kilic_anim / d.kilic_animasyonu if _kilic_anim > 0.0 else 0.0
	kalkan_faz = 1.0 - _kalkan_anim / d.kalkan_animasyonu if _kalkan_anim > 0.0 else 0.0
	if not oyun_acik:
		if sersem_kalan <= 0.0:
			durum = "bekleme"
			adim += dt * d.sovalye_bekleme_temposu
		return

	# --- sersem: yerde, hareket edemez ---
	if sersem_kalan > 0.0:
		sersem_kalan -= dt
		durum = "sersem"
		if sersem_kalan <= 0.0:
			sersem_kalan = 0.0
			koruma_kalan = d.yakalanma_korumasi
		return

	# --- kosu ---
	var h := ekran_yonu(g.yon())
	var p := m.kaydir(takim, Vector2(u, v), h * d.sovalye_hizi * dt, d.sovalye_yaricapi)
	hareket_ediyor = p.distance_to(Vector2(u, v)) > 0.001
	u = p.x
	v = p.y
	if h.length() > 0.1:
		yon = lerp_angle(yon, atan2(h.y, h.x), minf(1.0, dt * d.sovalye_donus_hizi))

	# --- Carpi: kilic ---
	if g.yeni_basildi("a") and kilic_bekleme <= 0.0:
		savurdu = true
		kilic_bekleme = d.kilic_beklemesi
		_kilic_anim = d.kilic_animasyonu
		var hedef := m.menzildeki_muhur(takim, Vector2(u, v), d.kilic_menzili)
		# Karanlikta Carpi bos savurmadir: yon degismez, vurus olmaz; karanlikta muhur yeri sizintisi kapandi (K1/A1).
		# Mahzen.menzildeki_muhur da yalnizca aydinlik muhuru dondurur; bu ikinci katmandir.
		if hedef != null and hedef.aydinlik:
			yon = atan2(hedef.v - v, hedef.u - u)
			hedef.vurus += 1
			hedef.parlama = d.muhur_parlama_vurus
			vurulan = hedef
			if hedef.vurus >= hedef.kirilma_esigi(d):
				hedef.kirik = true
				hedef.parlama = d.muhur_parlama_kirilma
				m.kirma_sirasi[takim].append(hedef)
				kirilan = hedef

	# --- Kare: kalkan darbesi ---
	if g.yeni_basildi("b") and kalkan_bekleme <= 0.0:
		kalkan_kullandi = true
		kalkan_bekleme = d.kalkan_beklemesi
		_kalkan_anim = d.kalkan_animasyonu
		if golem != null:
			var fark := Vector2(golem.u - u, golem.v - v)
			var aci := absf(rad_to_deg(ileri().angle_to(fark))) if fark.length() > 0.001 else 0.0
			if fark.length() <= d.kalkan_menzili and aci <= d.kalkan_acisi:
				golem.yavaslat(d)
				kalkan_isabet = true

	vurus_faz = 1.0 - _kilic_anim / d.kilic_animasyonu if _kilic_anim > 0.0 else 0.0
	kalkan_faz = 1.0 - _kalkan_anim / d.kalkan_animasyonu if _kalkan_anim > 0.0 else 0.0

	# --- animasyon durumu ---
	if _kilic_anim > 0.0:
		durum = "vurus"
	elif _kalkan_anim > 0.0:
		durum = "kalkan"
	elif hareket_ediyor:
		durum = "kosu"
		adim += dt * (d.sovalye_kosu_temposu + d.sovalye_hizi * d.sovalye_kosu_tempo_carpani)
	else:
		durum = "bekleme"
		adim += dt * d.sovalye_bekleme_temposu
