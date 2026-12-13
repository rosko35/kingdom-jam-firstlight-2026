class_name DuelloFigur
extends RefCounted

# Duello figurleri: DURUM -> POZ. Yer tutucu (Kaan yeniden cizer); gorunum Kaan'in v2 sovalyesi
# (figur.gd: bronz zirh, sivri vizor, yirtik pelerin, sivri kilic, heater kalkan) ve PNG'den orneklenen ruh.
# figur.gd DEGISMEDI: iskelet burada ayni parcalarla (Figur._k / _s / _pelerin / _govde_donustur) ama
# daha zengin bir poz sozluguyle kurulur:
#   - bacaklar ayak hedefinden iki kemikli IK ile (tekme, ziplama, dalis dogru bukulur),
#   - kilic acisal parametrelerle (ka = govde cevresinde yatay aci, ke = yukselis): iki poz arasi
#     ara deger gercek bir YAY cizer (yatay savurma, ters savurma, bas ustunden bitirici),
#   - butun pozlar ayni anahtarlarla: durum degisince 0,06 sn harmanlanir (Anim.gecis),
#   - ikincil hareket yaylarla: ivmeden egilme, donuste yatma, iniste / isabette ezilme-esneme.
# Anim: oyuncu basina animasyon bellegi (katman tutar); sim'e hic dokunmaz.

const T := Figur.Tur
const HARMAN := 0.06

class Anim extends RefCounted:
	# Figur._pelerin_ruzgar bu uc alani okur (u, v, yon)
	var u := 0.0
	var v := 0.0
	var yon := 0.0
	var ilk := true
	var hiz := Vector2.ZERO          # yumusatilmis hiz (dunya)
	var ivme := Vector2.ZERO         # yumusatilmis ivme (dunya)
	var adim := 0.0                  # kosu fazi
	var nefes := 0.0                 # bekleme fazi
	var t := 0.0                     # toplam sure (oyun zamani)
	var egim_y := 0.0                # yaylar: deger, hiz
	var egim_h := 0.0
	var yan_y := 0.0
	var yan_h := 0.0
	var ezil_y := 0.0
	var ezil_h := 0.0
	var son_durum := ""
	var onceki_durum := ""
	var gecis_kaynak := {}
	var gecis_t := 1.0
	var son_poz := {}
	var sarsil := 0.0                # isabet titremesi (kalan)
	var son_z := 0.0
	var son_hasar_t := 999.0

	func darbe(guc: float) -> void:
		ezil_h -= guc

static func cikis(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var q := 1.0 - k
	return 1.0 - q * q * q

static func geri_sek(k: float) -> float:      # ease-out-back: hedefi asip geri oturur
	k = clampf(k, 0.0, 1.0)
	var c1 := 1.9
	var q := k - 1.0
	return 1.0 + (c1 + 1.0) * q * q * q + c1 * q * q

static func yumusak(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

static func aci(y: Vector2) -> float:
	return atan2(y.y, y.x)

# Her cizim karesinde bir kez: hiz / ivme, yaylar, fazlar, gosterilen yon. dt = oyun zamani farki.
static func anim_guncelle(a: Anim, s, dt: float) -> void:
	var hedef_yon := aci(s.yon)
	if s.durum == "yerde" and (s.son_hasar_yon as Vector2).length() > 0.01:
		hedef_yon = aci(-(s.son_hasar_yon as Vector2))       # saldirana bakarak sirt ustu duser
	if a.ilk:
		a.ilk = false
		a.u = s.u
		a.v = s.v
		a.yon = hedef_yon
		a.son_z = s.z
	if dt <= 0.0:
		return
	a.t += dt
	var hz: Vector2 = s.hiz
	if hz.length() > 60.0:
		hz = Vector2.ZERO          # isinlanma / sifirlama
	var onceki := a.hiz
	a.hiz = a.hiz.lerp(hz, 1.0 - exp(-dt * 22.0))
	a.ivme = a.ivme.lerp((a.hiz - onceki) / dt, 1.0 - exp(-dt * 14.0))
	var hizli: bool = s.durum != "bekle" and s.durum != "kos" and s.durum != "uc"
	var don := wrapf(hedef_yon - a.yon, -PI, PI)
	var onceki_yon := a.yon
	a.yon = hedef_yon if hizli else a.yon + don * (1.0 - exp(-dt * 26.0))
	var don_hizi := wrapf(a.yon - onceki_yon, -PI, PI) / dt
	var f := Vector2(cos(a.yon), sin(a.yon))
	var p := Vector2(-f.y, f.x)
	# ivmeden egilme (hizlanirken one, dururken geriye yaylanir), donuste ice yatma
	var h_egim := clampf(a.ivme.dot(f) * 0.0055, -0.22, 0.22)
	var h_yan := clampf(a.ivme.dot(p) * 0.006 + don_hizi * 0.012 * minf(a.hiz.length() / 7.0, 1.0), -0.26, 0.26)
	a.egim_h += ((h_egim - a.egim_y) * 190.0 - a.egim_h * 15.0) * dt
	a.egim_y += a.egim_h * dt
	a.yan_h += ((h_yan - a.yan_y) * 190.0 - a.yan_h * 15.0) * dt
	a.yan_y += a.yan_h * dt
	a.ezil_h += (-a.ezil_y * 340.0 - a.ezil_h * 17.0) * dt
	a.ezil_y = clampf(a.ezil_y + a.ezil_h * dt, -0.32, 0.22)
	a.adim += dt * a.hiz.length() * 2.15
	a.nefes += dt
	a.sarsil = maxf(0.0, a.sarsil - dt)
	if s.durum != a.son_durum:
		# yere basis ve kalkis: ezilme-esneme yayi
		if s.durum == "inis":
			a.darbe(5.2 if a.son_durum == "dalis" else 3.6)
		elif s.durum == "zipla":
			a.darbe(-2.4)
		elif s.durum == "sendele" or s.durum == "sersem":
			a.darbe(2.6)
			a.sarsil = 0.14
		a.onceki_durum = a.son_durum
		a.son_durum = s.durum
		if not a.son_poz.is_empty():
			a.gecis_kaynak = a.son_poz
			a.gecis_t = 0.0
	if s.son_hasar_t < a.son_hasar_t and s.durum != "sendele" and s.durum != "sersem":
		a.darbe(1.8)
		a.sarsil = 0.10
	a.son_hasar_t = s.son_hasar_t
	a.gecis_t += dt / HARMAN
	a.u = s.u
	a.v = s.v
	a.son_z = s.z

# ---------------------------------------------------------------------------
# SOVALYE
# ---------------------------------------------------------------------------

const DURUS := {"egim": 0.16, "yan_egim": 0.0, "burulma": -0.22, "ezil": 1.0, "uzat": 1.0, "kalca": 0.84,
	"omuz": 1.36, "sa": Vector3(-0.17, 0.26, 0.11), "ga": Vector3(0.17, -0.22, 0.11),
	"ka": -0.55, "ke": 1.02, "er": 0.27, "eh": -0.30, "kalkan": Vector3(-0.24, 0.30, -0.26),
	"bas_egim": 0.0, "bas_yan": 0.0, "devir": 0.0, "kz": 0.0, "kuz": 1.0, "kp": 0.0}

# Kombo 1: yatay savurma (sagdan sola)
const GER1 := {"egim": 0.02, "yan_egim": -0.06, "burulma": -0.95, "ezil": 0.95, "kalca": 0.80, "omuz": 1.34,
	"sa": Vector3(-0.18, 0.30, 0.11), "ga": Vector3(0.19, -0.28, 0.11),
	"ka": 2.30, "ke": 0.25, "er": 0.42, "eh": -0.02, "kalkan": Vector3(-0.14, 0.46, -0.20)}
const SAV1 := {"egim": 0.46, "yan_egim": 0.04, "burulma": 0.75, "ezil": 0.92, "uzat": 1.16, "kalca": 0.74, "omuz": 1.30,
	"sa": Vector3(-0.18, 0.62, 0.11), "ga": Vector3(0.19, -0.42, 0.11),
	"ka": -1.70, "ke": -0.05, "er": 0.64, "eh": -0.12, "kalkan": Vector3(-0.32, -0.04, -0.36), "kuz": 1.28, "kp": 1.0}
const TAK1 := {"egim": 0.34, "yan_egim": 0.06, "burulma": 1.08, "ezil": 0.96, "uzat": 1.06, "kalca": 0.77, "omuz": 1.32,
	"sa": Vector3(-0.18, 0.52, 0.11), "ga": Vector3(0.19, -0.36, 0.11),
	"ka": -2.55, "ke": -0.28, "er": 0.46, "eh": -0.24, "kalkan": Vector3(-0.34, -0.10, -0.38), "kuz": 1.05}
# Kombo 2: ters savurma (soldan saga, yukari dogru), obur ayakla adim
const GER2 := {"egim": 0.10, "yan_egim": 0.07, "burulma": 0.98, "ezil": 0.94, "kalca": 0.79, "omuz": 1.33,
	"sa": Vector3(-0.19, -0.20, 0.11), "ga": Vector3(0.18, 0.30, 0.11),
	"ka": -2.45, "ke": -0.38, "er": 0.44, "eh": -0.32, "kalkan": Vector3(-0.36, 0.0, -0.30)}
const SAV2 := {"egim": 0.42, "yan_egim": -0.05, "burulma": -0.82, "ezil": 0.93, "uzat": 1.14, "kalca": 0.75, "omuz": 1.32,
	"sa": Vector3(-0.19, -0.42, 0.11), "ga": Vector3(0.18, 0.64, 0.11),
	"ka": 1.60, "ke": 0.48, "er": 0.66, "eh": 0.06, "kalkan": Vector3(-0.18, 0.42, -0.14), "kuz": 1.28, "kp": 1.0}
const TAK2 := {"egim": 0.28, "yan_egim": -0.07, "burulma": -1.10, "ezil": 0.97, "uzat": 1.05, "kalca": 0.78, "omuz": 1.34,
	"sa": Vector3(-0.19, -0.34, 0.11), "ga": Vector3(0.18, 0.54, 0.11),
	"ka": 2.45, "ke": 0.66, "er": 0.48, "eh": 0.10, "kalkan": Vector3(-0.16, 0.44, -0.12), "kuz": 1.05}
# Kombo 3: bas ustunden bitirici (kucuk sicrama, iki elle)
const GER3 := {"egim": -0.16, "burulma": -0.12, "ezil": 1.10, "kalca": 0.93, "omuz": 1.47, "kz": 0.12,
	"sa": Vector3(-0.14, 0.06, 0.13), "ga": Vector3(0.14, -0.12, 0.13),
	"ka": 0.0, "ke": 2.15, "er": 0.20, "eh": 0.54, "kalkan": Vector3(0.06, 0.16, 0.44), "bas_egim": -0.06}
const SAV3 := {"egim": 0.72, "burulma": 0.10, "ezil": 0.80, "uzat": 1.20, "kalca": 0.66, "omuz": 1.20,
	"sa": Vector3(-0.23, 0.68, 0.11), "ga": Vector3(0.23, -0.48, 0.11),
	"ka": 0.0, "ke": -0.88, "er": 0.72, "eh": -0.50, "kalkan": Vector3(-0.06, 0.52, -0.52), "kuz": 1.34, "kp": 1.0,
	"bas_egim": 0.10}
const TAK3 := {"egim": 0.58, "burulma": 0.10, "ezil": 0.86, "uzat": 1.10, "kalca": 0.69, "omuz": 1.23,
	"sa": Vector3(-0.23, 0.64, 0.11), "ga": Vector3(0.23, -0.46, 0.11),
	"ka": 0.0, "ke": -1.05, "er": 0.66, "eh": -0.52, "kalkan": Vector3(-0.08, 0.48, -0.52), "kuz": 1.08, "bas_egim": 0.12}
const ATIL := {"egim": 0.66, "devir": 0.30, "ezil": 0.84, "uzat": 1.36, "kalca": 0.66, "omuz": 1.18, "burulma": 0.14,
	"sa": Vector3(-0.14, 0.58, 0.11), "ga": Vector3(0.14, -0.72, 0.30),
	"ka": 2.90, "ke": -0.16, "er": 0.42, "eh": -0.25, "kalkan": Vector3(-0.14, 0.50, -0.14), "bas_egim": 0.06}
const DURTME := {"egim": 0.62, "burulma": 0.55, "ezil": 0.88, "uzat": 1.32, "kalca": 0.70, "omuz": 1.24,
	"sa": Vector3(-0.16, 0.74, 0.11), "ga": Vector3(0.16, -0.60, 0.11),
	"ka": 0.0, "ke": 0.02, "er": 0.80, "eh": -0.10, "kalkan": Vector3(-0.34, -0.10, -0.30), "kuz": 1.34, "kp": 1.0}
const DALIS := {"egim": 0.34, "devir": 0.58, "ezil": 1.12, "kalca": 0.86, "omuz": 1.38, "burulma": 0.0,
	"sa": Vector3(-0.14, -0.30, 0.50), "ga": Vector3(0.14, -0.56, 0.62),
	"ka": 0.0, "ke": -1.36, "er": 0.40, "eh": -0.30, "kalkan": Vector3(0.04, 0.38, -0.34), "kuz": 1.22, "kp": 1.0,
	"bas_egim": 0.08}
const TEKME_HAZ := {"egim": -0.18, "burulma": 0.36, "kalca": 0.87, "omuz": 1.38, "ezil": 0.98,
	"sa": Vector3(-0.17, -0.06, 0.11), "ga": Vector3(0.10, 0.22, 0.64),
	"ka": 1.60, "ke": 0.30, "er": 0.46, "eh": -0.12, "kalkan": Vector3(-0.38, 0.06, -0.10)}
const TEKME_ET := {"egim": -0.40, "yan_egim": -0.05, "burulma": 0.62, "kalca": 0.89, "omuz": 1.36, "ezil": 1.0,
	"sa": Vector3(-0.18, -0.10, 0.11), "ga": Vector3(0.05, 1.04, 0.94),
	"ka": 2.10, "ke": 0.10, "er": 0.56, "eh": -0.06, "kalkan": Vector3(-0.46, -0.12, 0.0), "bas_egim": -0.05}
const SERSEM := {"egim": 0.12, "burulma": 0.0, "kalca": 0.77, "omuz": 1.25, "ezil": 0.95,
	"sa": Vector3(-0.21, 0.10, 0.11), "ga": Vector3(0.21, -0.10, 0.11),
	"ka": 0.90, "ke": -0.95, "er": 0.30, "eh": -0.46, "kalkan": Vector3(-0.30, 0.05, -0.52), "bas_egim": 0.12}
const YERDE := {"egim": 0.0, "burulma": 0.0, "kalca": 0.84, "omuz": 1.34, "ezil": 1.0,
	"sa": Vector3(-0.30, 0.10, 0.11), "ga": Vector3(0.30, -0.06, 0.11),
	"ka": 1.80, "ke": 0.0, "er": 0.62, "eh": -0.10, "kalkan": Vector3(-0.56, 0.0, -0.10), "bas_egim": -0.05}
const ZAFER := {"egim": -0.06, "burulma": 0.0, "kalca": 0.95, "omuz": 1.46, "ezil": 1.05,
	"sa": Vector3(-0.25, 0.10, 0.11), "ga": Vector3(0.25, -0.10, 0.11),
	"ka": 0.20, "ke": 1.46, "er": 0.20, "eh": 0.52, "kalkan": Vector3(-0.50, 0.06, 0.40)}

# --- 13 Aralik: blok / parry, hucum, havaya kaldiran tekme, kilic dalgasi (yer tutucu pozlar) ---
# Blok: kalkan onde yukarida, kilic geride, dizler kirik, govde kalkana yaslanir
const BLOK := {"egim": 0.20, "burulma": -0.55, "ezil": 0.90, "kalca": 0.74, "omuz": 1.24,
	"sa": Vector3(-0.22, 0.34, 0.11), "ga": Vector3(0.22, -0.30, 0.11),
	"ka": 2.35, "ke": 0.35, "er": 0.34, "eh": -0.18, "kalkan": Vector3(0.02, 0.58, 0.10), "bas_egim": 0.10}
# Blok tuttu: darbeyle geri yaylanma (kalkan gogse)
const BLOK_TEPKI := {"egim": -0.14, "burulma": -0.40, "ezil": 0.94, "kalca": 0.72, "omuz": 1.22,
	"sa": Vector3(-0.22, 0.10, 0.11), "ga": Vector3(0.22, -0.44, 0.11),
	"ka": 2.10, "ke": 0.50, "er": 0.36, "eh": -0.10, "kalkan": Vector3(0.0, 0.36, 0.06), "bas_egim": -0.06}
# Mukemmel parry: kalkan disari savrulur, kilic karsi vurusa kalkar
const PARRY := {"egim": 0.10, "burulma": 0.70, "ezil": 1.06, "uzat": 1.08, "kalca": 0.86, "omuz": 1.40,
	"sa": Vector3(-0.20, 0.40, 0.11), "ga": Vector3(0.20, -0.30, 0.11),
	"ka": 0.6, "ke": 1.25, "er": 0.50, "eh": 0.30, "kalkan": Vector3(-0.56, 0.34, 0.20), "kuz": 1.15, "kp": 1.0}
# Havaya kaldiran tekme: geriye yaslanip dik yukari tekme
const KALDIR_HAZ := {"egim": 0.30, "burulma": 0.2, "ezil": 0.86, "kalca": 0.70, "omuz": 1.18,
	"sa": Vector3(-0.18, 0.10, 0.11), "ga": Vector3(0.14, -0.20, 0.20),
	"ka": 1.9, "ke": -0.2, "er": 0.44, "eh": -0.30, "kalkan": Vector3(-0.36, 0.10, -0.26)}
const KALDIR_ET := {"egim": -0.52, "burulma": 0.3, "ezil": 1.10, "uzat": 1.06, "kalca": 0.94, "omuz": 1.42, "kz": 0.10,
	"sa": Vector3(-0.16, -0.12, 0.11), "ga": Vector3(0.06, 0.62, 1.52),
	"ka": 2.4, "ke": 0.5, "er": 0.58, "eh": 0.10, "kalkan": Vector3(-0.50, -0.16, 0.10), "bas_egim": -0.12}
# Kilic dalgasi: kilic dik yukarida yuklenir, sonra one dogru yere iner
const DALGA_YUK := {"egim": -0.10, "burulma": -0.1, "ezil": 1.06, "kalca": 0.86, "omuz": 1.42,
	"sa": Vector3(-0.20, 0.10, 0.11), "ga": Vector3(0.20, -0.14, 0.11),
	"ka": 0.0, "ke": 1.57, "er": 0.24, "eh": 0.40, "kalkan": Vector3(0.10, 0.20, 0.30), "kuz": 1.2, "kp": 1.0}
const DALGA_SAV := {"egim": 0.70, "burulma": 0.12, "ezil": 0.80, "uzat": 1.22, "kalca": 0.64, "omuz": 1.18,
	"sa": Vector3(-0.24, 0.72, 0.11), "ga": Vector3(0.24, -0.52, 0.11),
	"ka": 0.0, "ke": -0.55, "er": 0.78, "eh": -0.44, "kalkan": Vector3(-0.10, 0.50, -0.50), "kuz": 1.4, "kp": 1.0,
	"bas_egim": 0.10}

static func _p(ust: Dictionary) -> Dictionary:
	var p := DURUS.duplicate()
	for k in ust:
		p[k] = ust[k]
	return p

static func _ara(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var c := {}
	for anahtar in a:
		c[anahtar] = lerp(a[anahtar], b[anahtar], k)
	return c

# Sovalyenin bu andaki hedef pozu (harmanlama ve yaylar haric).
static func sovalye_hedef(s, a: Anim, d) -> Dictionary:
	match s.durum:
		"kos":
			return _kosu(a)
		"kombo1":
			return _kombo(s, d, 0, _p(GER1), _p(SAV1), _p(TAK1))
		"kombo2":
			return _kombo(s, d, 1, _p(GER2), _p(SAV2), _p(TAK2))
		"kombo3":
			return _kombo(s, d, 2, _p(GER3), _p(SAV3), _p(TAK3))
		"dash_vurus":
			# dash'ten cikan hazirliksiz durtme: alcak govdeden ileri saplama
			var i: int = clampi(s.kombo_adim - 1, 0, 2)
			if s.evre == "etkin":
				return _ara(_p(ATIL), _p(DURTME), cikis(s.evre_t / maxf(d.kombo_etkin[i], 0.001)))
			return _ara(_p(DURTME), _p(DURUS), geri_sek(s.evre_t / maxf(d.kombo_toparlanma[i], 0.001)))
		"dash":
			var k: float = clampf(s.durum_t / maxf(s.durum_sure, 0.001), 0.0, 1.0)
			var p := _p(ATIL)
			p["uzat"] = 1.42 - 0.16 * k
			p["egim"] = 0.70 - 0.14 * k
			p["ga"] = Vector3(0.14, -0.76 + 0.2 * k, 0.34 - 0.2 * k)
			return p
		"blok":
			var bp := _p(BLOK)
			if s.son_parry_t < 0.22 and s.blok_basarili:
				var kk: float = s.son_parry_t / 0.22
				if s.son_parry_mukemmel:
					return _ara(_p(PARRY), bp, yumusak((kk - 0.5) / 0.5))
				return _ara(_p(BLOK_TEPKI), bp, geri_sek(kk))
			# pencere acikken gergin ve titrek; kapaninca kalkan iner
			var bk: float = clampf(s.blok_t / maxf(d.blok_penceresi, 0.01), 0.0, 1.0)
			bp["ezil"] = 0.90 + 0.02 * sin(a.t * 40.0)
			bp["kalkan"] = Vector3(0.02, 0.58 + 0.06 * cikis(s.blok_t / 0.05), 0.10 + 0.03 * sin(a.t * 30.0))
			if s.blok_t > d.blok_penceresi:
				return _ara(bp, _p(DURUS), yumusak((s.blok_t - d.blok_penceresi) / maxf(d.blok_toparlanma, 0.01)))
			bp["egim"] = 0.20 + 0.06 * bk
			return bp
		"hucum":
			if s.evre == "kayma":
				var hp := _p(ATIL)
				hp["uzat"] = 1.5
				hp["egim"] = 0.78
				hp["ka"] = 2.6
				hp["ke"] = 0.1
				hp["ezil"] = 0.80 + 0.02 * sin(a.t * 60.0)
				return hp
			if s.evre == "etkin":
				return _ara(_p(ATIL), _p(DURTME), cikis(s.evre_t / maxf(d.hucum_etkin, 0.001)))
			return _ara(_p(DURTME), _p(DURUS), geri_sek(s.evre_t / maxf(d.hucum_toparlanma, 0.001)))
		"kaldir":
			var khaz := _p(KALDIR_HAZ)
			var ket := _p(KALDIR_ET)
			if s.evre == "hazirlik":
				return khaz
			if s.evre == "etkin":
				return _ara(khaz, ket, cikis(s.evre_t / maxf(d.kaldir_etkin, 0.001)))
			var kk3: float = s.evre_t / maxf(d.kaldir_toparlanma, 0.001)
			if kk3 < 0.4:
				return ket
			return _ara(ket, _p(DURUS), geri_sek((kk3 - 0.4) / 0.6))
		"dal_zipla":
			var dz := _p(GER3)
			dz["kz"] = 0.0
			dz["ezil"] = 1.16
			dz["devir"] = 0.25 * clampf(s.durum_t / maxf(s.durum_sure, 0.01), 0.0, 1.0)
			return dz
		"ulti_bekle":
			# esine doner, topu karsilamaya hazir: kilic geride, hafif nefes
			var ub := _p(DALGA_YUK)
			ub["ezil"] = 1.0 + 0.02 * sin(a.t * 14.0)
			return ub
		"ulti_aura":
			# top geldi: aurayla dikilir, kilic yukselir, titrer
			var ua := _p(DALGA_YUK)
			var uk: float = clampf(s.evre_t / maxf(d.ulti_aura_suresi, 0.01), 0.0, 1.0)
			ua["ezil"] = 1.0 + 0.10 * uk + 0.02 * sin(a.t * 80.0)
			ua["kalca"] = 0.86 + 0.06 * uk
			ua["egim"] = -0.10 - 0.14 * uk
			ua["kuz"] = 1.2 + 0.3 * uk
			return ua
		"ulti_savur":
			var usk: float = s.evre_t / maxf(d.ulti_toparlanma, 0.001)
			if usk < 0.25:
				return _ara(_p(DALGA_YUK), _p(DALGA_SAV), cikis(usk / 0.25))
			return _ara(_p(DALGA_SAV), _p(DALGA_YUK), yumusak(clampf((usk - 0.6) / 0.4, 0.0, 1.0)) * 0.4)
		"agir_yuk":
			var ay := _p(DALGA_YUK)
			var ayk: float = clampf(s.agir_yuk / maxf(d.agir_yuk_suresi, 0.01), 0.0, 1.0)
			ay["ezil"] = 1.04 - 0.12 * ayk + 0.02 * sin(a.t * 80.0) * ayk
			ay["kalca"] = 0.86 - 0.12 * ayk
			ay["egim"] = -0.08 - 0.16 * ayk
			ay["kuz"] = 1.2 + 0.35 * ayk
			return ay
		"agir":
			if s.evre == "hazirlik":
				return _p(DALGA_YUK)
			var agk: float = (s.evre_t + (0.0 if s.evre == "etkin" else d.agir_etkin)) / maxf(d.agir_etkin + d.agir_toparlanma, 0.001)
			if agk < 0.3:
				return _ara(_p(DALGA_YUK), _p(DALGA_SAV), cikis(agk / 0.3))
			return _ara(_p(DALGA_SAV), _p(DALGA_YUK), yumusak(clampf((agk - 0.65) / 0.35, 0.0, 1.0)) * 0.35)
		"dalga":
			var yuk := _p(DALGA_YUK)
			if s.evre == "hazirlik":
				var yk: float = clampf(s.evre_t / maxf(d.dalga_hazirlik, 0.01), 0.0, 1.0)
				yuk["ezil"] = 1.06 - 0.10 * yk + 0.015 * sin(a.t * 70.0)
				yuk["kalca"] = 0.86 - 0.10 * yk
				yuk["egim"] = -0.10 - 0.12 * yk
				yuk["kuz"] = 1.2 + 0.15 * yk
				return yuk
			var sk: float = s.evre_t / maxf(d.dalga_toparlanma, 0.001)
			if sk < 0.22:
				return _ara(yuk, _p(DALGA_SAV), cikis(sk / 0.22))
			if sk < 0.6:
				return _p(DALGA_SAV)
			return _ara(_p(DALGA_SAV), _p(DURUS), geri_sek((sk - 0.6) / 0.4))
		"zipla":
			return _zipla(s)
		"dalis":
			var p2 := _p(DALIS)
			p2["devir"] = 0.58 + 0.10 * sin(a.t * 30.0) * 0.2
			return p2
		"inis":
			var k2: float = clampf(s.durum_t / maxf(s.durum_sure, 0.05), 0.0, 1.0)
			var p3 := _p({"kalca": 0.62, "omuz": 1.12, "egim": 0.30, "ezil": 0.86,
				"sa": Vector3(-0.27, 0.22, 0.11), "ga": Vector3(0.27, -0.20, 0.11),
				"kalkan": Vector3(-0.44, 0.10, -0.30), "ka": 1.2, "ke": -0.3, "er": 0.5, "eh": -0.30})
			if a.onceki_durum == "dalis":
				# kilic yere saplanmis, tek diz yerde
				p3 = _p({"kalca": 0.56, "omuz": 1.04, "egim": 0.46, "ezil": 0.84,
					"sa": Vector3(-0.24, 0.40, 0.11), "ga": Vector3(0.22, -0.40, 0.11),
					"ka": 0.0, "ke": -1.32, "er": 0.52, "eh": -0.42, "kalkan": Vector3(-0.02, 0.44, -0.44),
					"bas_egim": 0.10, "kuz": 1.1})
				return _ara(p3, _p(DURUS), yumusak((k2 - 0.55) / 0.45))
			return p3
		"tekme":
			var haz := _p(TEKME_HAZ)
			var et := _p(TEKME_ET)
			if s.evre == "hazirlik":
				return haz
			if s.evre == "etkin":
				return _ara(haz, et, cikis(s.evre_t / maxf(d.tekme_etkin, 0.001)))
			var k3: float = s.evre_t / maxf(d.tekme_toparlanma, 0.001)
			if k3 < 0.35:
				return _ara(et, haz, yumusak(k3 / 0.35))
			return _ara(haz, _p(DURUS), geri_sek((k3 - 0.35) / 0.65))
		"sendele":
			return _sendele(s, a)
		"sersem":
			var p4 := _p(SERSEM)
			var t: float = s.durum_t
			if s.kaldirma_sure > 0.0:
				# havaya kaldirildi: sirt ustu savrulur, kollar ve bacaklar acik
				var hk: float = clampf(s.kaldirma_t / s.kaldirma_sure, 0.0, 1.0)
				return _p({"egim": -0.30, "devir": -0.9 * sin(hk * PI) - 0.25, "ezil": 1.08, "kalca": 0.86, "omuz": 1.36,
					"sa": Vector3(-0.26, 0.30, 0.36 + 0.1 * sin(t * 20.0)), "ga": Vector3(0.26, 0.12, 0.44),
					"ka": 2.2, "ke": 0.4, "er": 0.62, "eh": 0.20, "kalkan": Vector3(-0.56, 0.0, 0.16), "bas_egim": -0.2})
			p4["yan_egim"] = sin(t * 5.2) * 0.11
			p4["egim"] = 0.12 + sin(t * 3.4) * 0.09
			p4["bas_yan"] = sin(t * 5.2 + 1.1) * 0.09
			p4["ezil"] = 0.95 + sin(t * 10.0) * 0.015
			p4["ka"] = 0.9 + sin(t * 5.2) * 0.2
			return p4
		"yerde":
			var p5 := _p(YERDE)
			var k5 := cikis(s.durum_t / 0.34)
			p5["devir"] = -PI * 0.5 * geri_sek(s.durum_t / 0.40)
			p5["kz"] = -(0.84 - 0.20) * k5 + sin(clampf(s.durum_t / 0.30, 0.0, 1.0) * PI) * 0.34
			return p5
		"zafer":
			var p6 := _p(ZAFER)
			var zp := absf(sin(a.t * 5.0))
			p6["kz"] = zp * 0.12
			p6["ezil"] = 1.02 + 0.06 * zp
			p6["eh"] = 0.50 + 0.05 * sin(a.t * 10.0)
			p6["ka"] = 0.2 + 0.25 * sin(a.t * 5.0)
			return p6
	return _bekle(a)

static func _bekle(a: Anim) -> Dictionary:
	var p := DURUS.duplicate()
	var n := sin(a.nefes * 2.7)                 # nefes
	var w := sin(a.nefes * 0.95)                # agirlik degistirme
	var hop := absf(sin(a.nefes * 4.2))         # parmak ucunda hafif yaylanma (dovuscu durusu)
	p["kalca"] += n * 0.014 + hop * 0.012
	p["omuz"] += n * 0.028 + hop * 0.012
	p["yan_egim"] = w * 0.04
	p["burulma"] += w * 0.08
	p["ka"] += w * 0.07
	p["ke"] += n * 0.06
	p["eh"] += n * 0.02
	p["kalkan"] += Vector3(0.0, w * 0.02, -n * 0.016)
	p["bas_yan"] = w * 0.025
	p["egim"] += n * 0.012
	return p

static func _kosu(a: Anim) -> Dictionary:
	var p := DURUS.duplicate()
	var hk := clampf(a.hiz.length() / 7.5, 0.35, 1.25)
	var sw := sin(a.adim)
	var bob := absf(sw) * 0.12 - 0.05
	p["egim"] = 0.26 + 0.24 * hk
	p["kalca"] = 0.93 + bob
	p["omuz"] = 1.40 + bob
	p["burulma"] = sw * 0.18
	for i in 2:
		var faz := a.adim + (0.0 if i == 0 else PI)
		var ileri := sin(faz) * 0.74 * hk
		var kalk := maxf(0.0, cos(faz))
		p["sa" if i == 0 else "ga"] = Vector3(-0.11 if i == 0 else 0.11, ileri - 0.10 * kalk, 0.11 + 0.40 * kalk * kalk)
	# kilic geride ve alcakta surunur, kalkan kolu pompalar
	p["ka"] = 2.55 + sw * 0.14
	p["ke"] = -0.36 + 0.10 * cos(a.adim * 2.0)
	p["er"] = 0.36
	p["eh"] = -0.36 + 0.05 * absf(sw)
	var kl := -sw * 0.6
	p["kalkan"] = Vector3(-0.26, 0.22 + kl * 0.30, -0.30 + 0.12 * maxf(0.0, kl))
	p["bas_egim"] = 0.04
	return p

static func _kombo(s, d, i: int, ger: Dictionary, sav: Dictionary, tak: Dictionary) -> Dictionary:
	if s.evre == "hazirlik":
		return ger
	if s.evre == "etkin":
		return _ara(ger, sav, cikis(s.evre_t / maxf(d.kombo_etkin[i], 0.001)))
	var k: float = s.evre_t / maxf(d.kombo_toparlanma[i], 0.001)
	var es := 0.30 if i < 2 else 0.45       # bitirici alcakta daha uzun kalir
	if k < es:
		return _ara(sav, tak, cikis(k / es))
	return _ara(tak, _p(DURUS), geri_sek((k - es) / (1.0 - es)))

static func _zipla(s) -> Dictionary:
	var x: float = clampf(s.durum_t / maxf(s.durum_sure, 0.001), 0.0, 1.0)
	var comel := _p({"kalca": 0.66, "omuz": 1.14, "ezil": 0.84, "egim": 0.30,
		"sa": Vector3(-0.19, 0.14, 0.11), "ga": Vector3(0.19, -0.14, 0.11),
		"ka": 2.2, "ke": -0.5, "er": 0.40, "eh": -0.36, "kalkan": Vector3(-0.30, -0.16, -0.34)})
	var uzan := _p({"kalca": 0.95, "omuz": 1.50, "ezil": 1.15, "egim": 0.04,
		"sa": Vector3(-0.13, -0.06, 0.02), "ga": Vector3(0.13, -0.16, 0.0),
		"ka": -0.2, "ke": 1.15, "er": 0.30, "eh": 0.26, "kalkan": Vector3(-0.34, 0.10, 0.16)})
	var toplan := _p({"kalca": 0.92, "omuz": 1.40, "ezil": 0.96, "egim": 0.20, "burulma": -0.4,
		"sa": Vector3(-0.17, 0.26, 0.46), "ga": Vector3(0.17, -0.04, 0.38),
		"ka": 1.4, "ke": 0.9, "er": 0.36, "eh": 0.10, "kalkan": Vector3(-0.36, 0.20, -0.10)})
	var inis := _p({"kalca": 0.93, "omuz": 1.42, "ezil": 1.06, "egim": 0.10,
		"sa": Vector3(-0.17, 0.16, 0.04), "ga": Vector3(0.17, -0.10, 0.06),
		"ka": 1.8, "ke": 0.4, "er": 0.44, "eh": -0.10, "kalkan": Vector3(-0.42, 0.10, -0.14)})
	if x < 0.10:
		return comel
	if x < 0.38:
		return _ara(comel, uzan, cikis((x - 0.10) / 0.20))
	if x < 0.74:
		return _ara(uzan, toplan, yumusak((x - 0.38) / 0.26))
	return _ara(toplan, inis, yumusak((x - 0.74) / 0.26))

static func _sendele(s, a: Anim) -> Dictionary:
	var f := Vector2(cos(a.yon), sin(a.yon))
	var q := Vector2(-f.y, f.x)
	var hy: Vector2 = s.son_hasar_yon
	var ileri := hy.dot(f)
	var yan := hy.dot(q)
	var g: float = clampf(1.0 - s.durum_t / maxf(s.durum_sure, 0.05), 0.0, 1.0)
	var vur := cikis(s.durum_t / 0.05)            # ilk 0,05 sn'de savrulur, sonra toparlar
	var gg := g * vur
	var wob := sin(s.durum_t * 36.0) * g * 0.10
	return _p({"egim": -0.06 + ileri * 0.52 * gg, "yan_egim": yan * 0.42 * gg + wob * 0.3,
		"burulma": yan * 0.85 * gg + wob, "ezil": 1.0 - 0.07 * gg, "kalca": 0.82 - 0.06 * gg, "omuz": 1.33,
		"sa": Vector3(-0.19, -0.20 * gg + 0.1, 0.11), "ga": Vector3(0.21, 0.32 * gg - 0.1, 0.11 + 0.20 * gg),
		"ka": 1.9, "ke": 0.2 + 0.6 * gg, "er": 0.50, "eh": -0.2 + 0.3 * gg,
		"kalkan": Vector3(-0.50, -0.22 * gg, -0.20 + 0.22 * gg), "bas_egim": -ileri * 0.16 * gg, "bas_yan": wob - yan * 0.08 * gg})

# Sovalyenin bu karede cizilecek pozu: hedef + durum gecisi harmani + yaylar.
static func sovalye_pozu(s, a: Anim, d) -> Dictionary:
	var p := sovalye_hedef(s, a, d)
	if a.gecis_t < 1.0 and not a.gecis_kaynak.is_empty():
		p = _ara(a.gecis_kaynak, p, cikis(a.gecis_t))
	a.son_poz = p
	var c := p.duplicate()
	c["egim"] += a.egim_y
	c["yan_egim"] += a.yan_y
	c["ezil"] = clampf(c["ezil"] + a.ezil_y, 0.6, 1.3)
	if a.sarsil > 0.0:
		c["bas_yan"] += sin(a.t * 90.0) * 0.05 * (a.sarsil / 0.14)
	return c

# Poz -> uzuvlar (figur.gd'deki Kaan tasarimi; Son Savas'taki takim renkli omuzluk / gogus / sorguc ile).
static func sovalye_uzuvlar(p: Dictionary, a: Anim) -> Array:
	var u := []
	var kalca: float = p["kalca"]
	var omuz: float = p["omuz"]
	var egim: float = p["egim"]
	var gogus := kalca + 0.26
	var bas := omuz + 0.10
	# --- bacaklar: kalca -> diz (IK) -> ayak ---
	for i in 2:
		var ayak: Vector3 = p["sa"] if i == 0 else p["ga"]
		var ya := -0.11 if i == 0 else 0.11
		var kal := Vector3(ya, 0.0, kalca)
		var fark := ayak - kal
		var boy := fark.length()
		const UYLUK := 0.45
		if boy > UYLUK * 2.0 - 0.02:
			fark = fark / boy * (UYLUK * 2.0 - 0.02)
			boy = UYLUK * 2.0 - 0.02
			ayak = kal + fark
		var yonv := fark / maxf(boy, 0.001)
		var ileri := Vector3(0.0, 1.0, 0.25)
		var bukum := (ileri - yonv * ileri.dot(yonv)).normalized()
		var diz := kal + fark * 0.5 + bukum * sqrt(maxf(UYLUK * UYLUK - boy * boy * 0.25, 0.0))
		u.append(Figur._k(kal, diz, 0.096, 0.068, T.ZIRH))
		u.append(Figur._k(diz + Vector3(0.0, -0.01, 0.0), diz + Vector3(0.0, 0.085, 0.035), 0.076, 0.020, T.ZIRH))
		u.append(Figur._k(diz, ayak, 0.058, 0.078, T.ZIRH))
		var havada := clampf((ayak.z - 0.13) * 3.0, 0.0, 1.0)
		u.append(Figur._k(ayak + Vector3(0.0, -0.05, -0.01), ayak + Vector3(0.0, 0.13, -0.09 - 0.07 * havada), 0.086, 0.030, T.KAYIS))
	# --- govde ---
	u.append(Figur._k(Vector3(0.0, egim * 0.10, kalca - 0.13), Vector3(0.0, egim * 0.20, kalca + 0.08), 0.155, 0.110, T.ZIRH))
	u.append(Figur._s(Vector3(-0.15, egim * 0.18, kalca + 0.06), Vector3(0.15, egim * 0.18, kalca + 0.06), 0.052, T.KAYIS))
	u.append(Figur._k(Vector3(0.0, egim * 0.20, kalca + 0.06), Vector3(0.0, egim * 0.55, omuz - 0.04), 0.104, 0.200, T.ZIRH))
	u.append(Figur._s(Vector3(-0.13, egim * 0.3 + 0.11, gogus + 0.05), Vector3(0.13, egim * 0.3 + 0.11, gogus + 0.05),
			0.085, T.TAKIM, 0.35))
	# --- omuzluklar ve kollar ---
	for i in 2:
		var ya2 := -1.0 if i == 0 else 1.0
		u.append(Figur._k(Vector3(0.13 * ya2, egim * 0.42, omuz + 0.02), Vector3(0.265 * ya2, egim * 0.30, omuz - 0.12),
				0.112, 0.066, T.TAKIM, 0.3))
		u.append(Figur._k(Vector3(0.19 * ya2, egim * 0.38, omuz + 0.03), Vector3(0.245 * ya2, egim * 0.34, omuz + 0.10),
				0.040, 0.008, T.ZIRH))
		var omuz_n := Vector3(0.20 * ya2, egim * 0.4, omuz - 0.06)
		if i == 1:
			var ka: float = p["ka"]
			var ke: float = p["ke"]
			var er: float = p["er"]
			var el := Vector3(0.20 + sin(ka * 0.8) * er * 0.9, egim * 0.3 + cos(ka * 0.8) * er, omuz + float(p["eh"]))
			var kd := Vector3(sin(ka) * cos(ke), cos(ka) * cos(ke), sin(ke)).normalized()
			var dirsek := (omuz_n + el) * 0.5 + Vector3(0.07, -0.06, -0.04)
			u.append(Figur._k(omuz_n, dirsek, 0.062, 0.050, T.ZIRH))
			u.append(Figur._k(dirsek, el, 0.048, 0.066, T.ZIRH))
			u.append(Figur._s(el - kd * 0.06, el + kd * 0.06, 0.062, T.KAYIS))
			var yan := Vector3(kd.y, -kd.x, 0.0).normalized() if absf(kd.z) < 0.95 else Vector3(1.0, 0.0, 0.0)
			var siper := el + kd * 0.12
			u.append(Figur._s(siper - yan * 0.13, siper + yan * 0.13, 0.034, T.CELIK))
			var kuz: float = p["kuz"]
			var kp: float = p["kp"]
			var namlu: Dictionary
			if kp > 0.5:
				# etkin vurus: namlu uzar ve parlar (smear)
				namlu = Figur._k(el + kd * 0.14, el + kd * (0.98 * kuz), 0.050, 0.014, T.CELIK, 1.0)
			else:
				namlu = Figur._k(el + kd * 0.14, el + kd * (0.98 * kuz), 0.042, 0.010, T.CELIK, 0.35)
			namlu["kilic"] = true
			u.append(namlu)
		else:
			var el2: Vector3 = (p["kalkan"] as Vector3) + Vector3(0.0, egim * 0.3, omuz)
			var dirsek2 := (omuz_n + el2) * 0.5 + Vector3(-0.07, -0.05, -0.04)
			u.append(Figur._k(omuz_n, dirsek2, 0.062, 0.050, T.ZIRH))
			u.append(Figur._k(dirsek2, el2, 0.048, 0.066, T.ZIRH))
			var m := el2 + Vector3(-0.04, 0.10, 0.02)
			u.append(Figur._k(m + Vector3(0.0, 0.0, 0.17), m - Vector3(0.0, 0.0, 0.24), 0.205, 0.030, T.KALKAN))
			u.append(Figur._s(m + Vector3(0.0, 0.05, -0.02), m + Vector3(0.0, 0.07, 0.02), 0.070, T.CELIK, 0.6))
	# --- yaka ve migfer ---
	var bs: float = p["bas_yan"]
	var be: float = p["bas_egim"]
	var hy := egim * 0.60 + be
	var pr: Dictionary = Figur._pelerin_ruzgar(a).duplicate()
	# dururken pelerin yatay asili kalmasin: hiz dustukce ruzgar etkisi kisilir (T-poz gorunumu)
	pr["w"] = (pr["w"] as Vector3) * clampf(a.hiz.length() / 3.0, 0.22, 1.0)
	var rz: Vector3 = pr["w"]
	u.append(Figur._k(Vector3(0.0, egim * 0.55, omuz - 0.03), Vector3(bs * 0.5, egim * 0.58 + be * 0.5, bas), 0.112, 0.084, T.ZIRH))
	u.append(Figur._k(Vector3(bs * 0.5, egim * 0.58 + be * 0.5, bas + 0.03), Vector3(bs, hy - 0.07, bas + 0.21), 0.128, 0.100, T.ZIRH))
	u.append(Figur._k(Vector3(bs, hy + 0.02, bas + 0.10), Vector3(bs, hy + 0.29, bas + 0.05), 0.106, 0.020, T.ZIRH))
	var sirt_c := Figur._k(Vector3(bs, hy + 0.05, bas + 0.17), Vector3(bs, hy + 0.28, bas + 0.07), 0.024, 0.010, T.ZIRH, 0.6)
	sirt_c["on"] = 0.03
	u.append(sirt_c)
	var yarik := Figur._s(Vector3(bs - 0.075, hy + 0.16, bas + 0.12), Vector3(bs + 0.075, hy + 0.16, bas + 0.12), 0.020, T.SIPER)
	yarik["on"] = 0.08
	u.append(yarik)
	var tepe := Vector3(bs, hy - 0.04, bas + 0.29)
	u.append(Figur._k(tepe, tepe + Vector3(rz.x * 0.10, -0.17 + rz.y * 0.10, -0.03 + rz.z * 0.08), 0.072, 0.018, T.TAKIM, 0.5))
	# --- pelerin ---
	Figur._pelerin(u, pr, egim * 0.4, omuz)
	Figur._govde_donustur(u, kalca, p["burulma"], p["ezil"], p["uzat"], p["yan_egim"])
	# --- butun govdenin devrilmesi (dalis, yere yigilma) ve kok yuksekligi ---
	var devir: float = p["devir"]
	var kz: float = p["kz"]
	if absf(devir) > 0.001 or absf(kz) > 0.001:
		var pz: float = kalca * float(p["ezil"])
		var cs := cos(devir)
		var sn := sin(devir)
		for uz in u:
			for anahtar in ["a", "b"]:
				var q: Vector3 = uz[anahtar]
				var yy := q.y * cs + (q.z - pz) * sn
				var zz := pz + (q.z - pz) * cs - q.y * sn
				uz[anahtar] = Vector3(q.x, yy, maxf(zz + kz, 0.03))
	return u

# ---------------------------------------------------------------------------
# RUH (PNG'den orneklenen cizim; poz parametresi yok: donusumlerle canlandirilir)
# Donus: satir, kare (atlas), egme (yukari dogru x kaymasi / px), sx, sy (esneme), dalga (etek / sac
# salinimi 0..), dalga_faz, cozul (0 tam, 1 yok: hucre hucre dagilma), alfa, ton (Color, a = oran),
# gri (0..1), yuk (suzulme yuksekligi m), ofs (dunya kaymasi m, u-v), titre (px)
# ---------------------------------------------------------------------------

const RUH_YUK := 0.95

static func ruh_pozu(r, a: Anim, d) -> Dictionary:
	var tr: Color = Figur.TAKIM_RENGI[r.takim]
	var p := {"satir": 0, "kare": int(fposmod(a.nefes / 1.5, 1.0) * 8.0), "egme": 0.0, "sx": 1.0, "sy": 1.0,
		"dalga": 0.7, "dalga_faz": a.nefes * 3.2, "cozul": 0.0, "alfa": 1.0, "ton": Color(1, 1, 1, 0.0), "gri": 0.0,
		"yuk": RUH_YUK + sin(a.nefes * 2.4) * 0.07, "ofs": Vector2.ZERO, "titre": 0.0}
	# hizdan egilme: ekran x hizina gore yatma, ivmeyle gecikmeli etek
	var hx := (a.hiz.x + a.hiz.y) * 0.7071
	var ix := (a.ivme.x + a.ivme.y) * 0.7071
	p["egme"] = clampf(hx * 0.022 + ix * 0.0016, -0.34, 0.34)
	var k: float = clampf(r.durum_t / maxf(r.durum_sure, 0.001), 0.0, 1.0)
	match r.durum:
		"uc":
			p["satir"] = 1
			p["kare"] = int(fposmod(a.nefes / 0.7, 1.0) * 8.0)
			var hk := clampf(a.hiz.length() / 8.0, 0.0, 1.2)
			p["sy"] = 1.0 + 0.05 * hk
			p["sx"] = 1.0 - 0.03 * hk
			p["dalga"] = 0.9 + 0.9 * hk
			p["dalga_faz"] = a.nefes * 7.0
			p["yuk"] = RUH_YUK + sin(a.nefes * 5.0) * 0.04
		"atis":
			# kollar one firlar (sondurme kareleri), govde geri teper ve esner
			p["satir"] = 2
			p["kare"] = clampi(int(k * 4.0), 0, 3)
			var tep := 1.0 - cikis(k)
			p["ofs"] = -(r.yon as Vector2) * 0.24 * sin(k * PI)
			p["sx"] = 1.0 + 0.16 * tep
			p["sy"] = 1.0 - 0.10 * tep
			p["ton"] = Color(1.0, 0.82, 0.5, 0.45 * tep)
			p["dalga"] = 1.6
			p["dalga_faz"] = a.nefes * 12.0
		"isinlan_cik":
			# incelip yukari uzayarak hucre hucre dagilir
			p["cozul"] = cikis(k)
			p["sy"] = 1.0 + 0.7 * k
			p["sx"] = 1.0 - 0.55 * k
			p["ton"] = Color(1, 1, 1, 0.5 + 0.5 * k)
			p["yuk"] = RUH_YUK + 0.4 * k
		"isinlan_gel":
			# ince bir isik sutunundan acilarak belirir, hafif tasip oturur
			var e := geri_sek(k)
			p["cozul"] = 1.0 - cikis(k * 1.6)
			p["sy"] = lerpf(1.6, 1.0, e)
			p["sx"] = lerpf(0.35, 1.0, e)
			p["ton"] = Color(tr.r, tr.g, tr.b, 0.75 * (1.0 - k)).lerp(Color(1, 1, 1, 0.75 * (1.0 - k)), 0.5)
			p["satir"] = 1
		"ulti_birik":
			# buyuk topu biriktirir: gerilir, titrer, yukselir
			p["satir"] = 2
			p["kare"] = 3
			var bk := clampf(r.durum_t / 0.6, 0.0, 1.0)
			p["sx"] = 1.0 + 0.22 * bk + 0.03 * sin(a.t * 60.0)
			p["sy"] = 1.0 - 0.06 * bk
			p["yuk"] = RUH_YUK + 0.35 * bk
			p["titre"] = 0.6 * bk
			p["ton"] = Color(1.0, 0.75, 0.4, 0.45 * bk)
			p["egme"] = 0.0
		"ulti_ver":
			# topu firlatir: one uzanir, sonra geri yaylanir
			var vk := clampf(r.durum_t / 0.25, 0.0, 1.0)
			p["satir"] = 2
			p["kare"] = 3
			p["sx"] = lerpf(1.3, 0.95, geri_sek(vk))
			p["sy"] = lerpf(0.9, 1.04, geri_sek(vk))
			p["egme"] = clampf((r.yon.x + r.yon.y) * 0.3 * (1.0 - vk), -0.4, 0.4)
			p["ton"] = Color(1.0, 0.8, 0.5, 0.4 * (1.0 - vk))
		"heal_bas":
			# kollar acik: genisler, hafif yukselir (yesil isik)
			var e2 := geri_sek(k)
			p["satir"] = 2
			p["kare"] = 3
			p["sx"] = lerpf(0.9, 1.20, e2)
			p["sy"] = lerpf(1.08, 0.96, e2)
			p["yuk"] = RUH_YUK + 0.20 * sin(k * PI)
			p["ton"] = Color(0.45, 1.0, 0.6, 0.6 * (1.0 - k))
			p["egme"] = 0.0
		"sendele":
			var hy: Vector2 = r.son_hasar_yon
			var g := 1.0 - k
			var ex := (hy.x + hy.y) * 0.7071
			p["egme"] = clampf(-ex * 0.46 * g * cikis(r.durum_t / 0.05), -0.5, 0.5)
			p["ofs"] = hy * 0.0
			p["sx"] = 1.0 + 0.10 * g
			p["sy"] = 1.0 - 0.10 * g
			p["titre"] = 2.4 * g
			p["dalga"] = 2.0
			p["dalga_faz"] = a.nefes * 16.0
			p["satir"] = 1
		"sersem":
			p["egme"] = sin(r.durum_t * 5.0) * 0.20
			p["dalga"] = 1.8
			p["gri"] = 0.35
			p["yuk"] = RUH_YUK - 0.25 + sin(r.durum_t * 5.0 + 1.0) * 0.05
			p["sy"] = 0.94
		"yerde":
			# soner: yere coker, grilesir, yari saydam
			var kk := cikis(r.durum_t / 0.4)
			p["yuk"] = lerpf(RUH_YUK, 0.30, kk)
			p["sy"] = lerpf(1.0, 0.50, kk)
			p["sx"] = lerpf(1.0, 1.22, kk)
			p["gri"] = 0.85 * kk
			p["alfa"] = lerpf(1.0, 0.55, kk)
			p["dalga"] = 0.25
			p["egme"] = 0.0
			p["cozul"] = 0.18 * kk
		"zafer":
			p["satir"] = 1
			p["yuk"] = RUH_YUK + 0.35 + absf(sin(a.t * 4.0)) * 0.35
			p["sy"] = 1.06
			p["dalga"] = 1.8
			p["dalga_faz"] = a.nefes * 9.0
			p["egme"] = sin(a.t * 4.0) * 0.14
	# yaylar: isabet / inis ezilmesi
	p["sy"] = float(p["sy"]) * (1.0 + a.ezil_y)
	p["sx"] = float(p["sx"]) * (1.0 - a.ezil_y * 0.6)
	if a.sarsil > 0.0:
		p["titre"] = maxf(p["titre"], 2.0 * a.sarsil / 0.14)
	if a.gecis_t < 1.0 and not a.gecis_kaynak.is_empty() and r.durum != "isinlan_gel" and r.durum != "isinlan_cik":
		var kg := cikis(a.gecis_t)
		for anahtar in ["egme", "sx", "sy", "yuk", "gri", "alfa", "dalga"]:
			p[anahtar] = lerpf(a.gecis_kaynak[anahtar], p[anahtar], kg)
	a.son_poz = p
	return p
