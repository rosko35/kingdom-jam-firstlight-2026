class_name DansFigur
extends RefCounted

# Olum Dansi figurleri ve dans pozlari (YER TUTUCU; Kaan yeniden cizer).
# Ortak Figur'un uzuv bicimi kullanilir ({a, b, r, tur, parlak}; metre, ayak altina gore: x yan, y ileri,
# z yukari) ve ortak karakter katmani (_figur) ayni sekilde cizer. figur.gd degismedi.
# Sovalye bu oyunda SILAHSIZ: kilic, kalkan ve odun yok (takim karari); gogsunde takim renginde kusak.
# Poz = eklem konumlari sozlugu. Akis: ham poz (poz kutuphanesi) -> coz (dirsek ve dizler hesaplanir,
# her poz ayni anahtarlari tasir) -> katman iki cozulmus poz arasinda yumusak gecer -> uzuvlar.
# x: -x figurun ekranda SOL tarafi (bu yuzlerde), es_yonu: esin bulundugu taraf (+1 sag, -1 sol).

const T := Figur.Tur

static func _s(a: Vector3, b: Vector3, r: float, tur: int, parlak := 0.0) -> Dictionary:
	return {"a": a, "b": b, "r": r, "tur": tur, "parlak": parlak}

static func _ayna(p: Dictionary) -> Dictionary:
	var q := {}
	for k in p:
		var v = p[k]
		var k2: String = k
		if k2.begins_with("sol_"):
			k2 = "sag_" + k2.substr(4)
		elif k2.begins_with("sag_"):
			k2 = "sol_" + k2.substr(4)
		if v is Vector3:
			q[k2] = Vector3(-v.x, v.y, v.z)
		elif k == "govde" or k == "bas":
			q[k2] = v
		else:
			q[k2] = v
	return q

# Uzvun ucu kok noktasindan en fazla 'boy' uzakta (el ya da ayak uzvu uzatmasin)
static func _eris(kok: Vector3, uc: Vector3, boy: float) -> Vector3:
	var d := uc - kok
	if d.length() > boy:
		return kok + d.normalized() * boy
	return uc

# Iki eklemli uzvun orta eklemi (dirsek / diz): a'dan c'ye l1 + l2; ipucu bukulme yonu.
static func _eklem(a: Vector3, c: Vector3, l1: float, l2: float, ipucu: Vector3) -> Vector3:
	var d := a.distance_to(c)
	if d < 0.0001:
		return a + ipucu.normalized() * l1
	var yon := (c - a) / d
	if d >= l1 + l2:
		return a + yon * (l1 * d / (l1 + l2))
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var dik := ipucu - yon * ipucu.dot(yon)
	if dik.length() < 0.0001:
		dik = Vector3(0.0, 1.0, 0.0) - yon * yon.y
	return a + yon * x + dik.normalized() * h

# ---------------------------------------------------------------------------
# Sovalye
# ---------------------------------------------------------------------------

const _SOV_VARSAYILAN := {
	"kalca": 0.95, "govde": Vector3(0.0, 0.04, 0.0), "bas": Vector3.ZERO,
	"sol_el": Vector3(-0.29, 0.06, 0.93), "sag_el": Vector3(0.29, 0.06, 0.93),
	"sol_ayak": Vector3(-0.14, 0.0, 0.1), "sag_ayak": Vector3(0.14, 0.0, 0.1),
	"z": 0.0, "don": 0.0, "pelerin": 0.0}

# Ham sovalye pozu. ad: "bekle", tus adi ("a", "b", "daire", "ucgen"),
# kombo ("a+daire"), "tutma", "tekle", "bag", "dondurme", "kaldirma", "egilme", "final", "basarisiz",
# "zafer", "yenilgi". t: pozda gecen sure, vurus: kesirli vurus konumu, e: es yonu.
static func sovalye_ham(ad: String, t: float, vurus: float, e: float) -> Dictionary:
	if ad.contains("+"):
		var parca := ad.split("+")
		var p1 := _sov_tam(sovalye_ham(parca[0], t, vurus, e))
		var p2 := _sov_tam(sovalye_ham(parca[1], t, vurus, e))
		var k := {}
		for anahtar in p1:
			if anahtar.ends_with("_dirsek") or anahtar.ends_with("_diz"):
				continue
			k[anahtar] = lerp(p1[anahtar], p2.get(anahtar, p1[anahtar]), 0.5)
		return k
	var sal := sin(vurus * PI)
	var dip := pow(1.0 - fposmod(vurus, 1.0), 3.0)
	match ad:
		"a":
			return {"kalca": 0.88, "govde": Vector3(0.0, 0.0, 0.03), "bas": Vector3(0.0, -0.04, 0.02),
				"sol_el": Vector3(-0.66, 0.08, 2.0), "sag_el": Vector3(0.66, 0.08, 2.0),
				"sol_ayak": Vector3(-0.42, 0.02, 0.1), "sag_ayak": Vector3(0.42, 0.02, 0.1)}
		"b":
			return {"kalca": 0.72, "govde": Vector3(0.0, 0.06, 0.0),
				"sol_dirsek": Vector3(-0.50, 0.06, 1.17), "sag_dirsek": Vector3(0.50, 0.06, 1.17),
				"sol_el": Vector3(-0.50, 0.12, 1.50), "sag_el": Vector3(0.50, 0.12, 1.50),
				"sol_ayak": Vector3(-0.40, 0.06, 0.1), "sag_ayak": Vector3(0.40, 0.06, 0.1)}
		"daire":
			return {"kalca": 0.92, "govde": Vector3(0.02, 0.02, 0.02), "bas": Vector3(0.0, -0.03, 0.0),
				"sol_dirsek": Vector3(-0.42, 0.04, 1.78), "sag_dirsek": Vector3(0.42, 0.04, 1.78),
				"sol_el": Vector3(-0.07, 0.10, 2.06), "sag_el": Vector3(0.07, 0.10, 2.06),
				"sol_ayak": Vector3(0.08, -0.16, 0.28), "sag_ayak": Vector3(0.14, 0.02, 0.1), "don": 0.5}
		"ucgen":
			return {"kalca": 0.92, "govde": Vector3(0.12, 0.03, 0.0),
				"sag_el": Vector3(0.22, 0.06, 2.28),
				"sol_dirsek": Vector3(-0.46, -0.02, 1.16), "sol_el": Vector3(-0.22, 0.02, 0.98),
				"sol_ayak": Vector3(-0.64, 0.06, 0.46), "sag_ayak": Vector3(0.14, 0.0, 0.1)}
		"tutma":
			# uzun donus: kollar yana acik, parmak ucunda doner
			return {"kalca": 1.0, "govde": Vector3(0.0, 0.0, 0.03), "bas": Vector3(0.0, -0.03, 0.02),
				"sol_el": Vector3(-0.86, 0.0, 1.46), "sag_el": Vector3(0.86, 0.0, 1.46),
				"sol_ayak": Vector3(-0.07, 0.0, 0.2), "sag_ayak": Vector3(0.07, 0.0, 0.2),
				"don": t * TAU * 1.4, "pelerin": 1.0}
		"tekle":
			# sendeleme: geriye yalpalar, kollar savrulur, bir ayak havada
			var yal := sin(t * 26.0) * 0.05
			return {"kalca": 0.88, "govde": Vector3(0.10 + yal, -0.24, -0.03), "bas": Vector3(0.14 + yal, -0.06, 0.0),
				"sol_el": Vector3(-0.64, -0.06, 1.80), "sag_el": Vector3(0.60, 0.20, 1.12),
				"sol_ayak": Vector3(-0.08, 0.40, 0.44), "sag_ayak": Vector3(0.18, -0.06, 0.1)}
		"bag":
			var p := sovalye_ham("bekle", t, vurus, e)
			p["sag_el" if e > 0.0 else "sol_el"] = Vector3(e * 0.78, 0.26, 1.46 + 0.04 * sal)
			p["govde"] = Vector3(e * 0.06, 0.06, 0.0)
			return p
		"dondurme":
			# sovalye elini esinin ustune kaldirir; ruh altinda doner
			return {"kalca": 0.92, "govde": Vector3(e * 0.10, 0.04, 0.0),
				"sag_el" if e > 0.0 else "sol_el": Vector3(e * 0.58, 0.22, 2.14),
				"sol_el" if e > 0.0 else "sag_el": Vector3(-e * 0.24, 0.04, 0.98),
				"sol_ayak": Vector3(-0.18, 0.0, 0.1), "sag_ayak": Vector3(0.20, 0.06, 0.1)}
		"kaldirma":
			return {"kalca": 0.84, "govde": Vector3(e * 0.06, 0.08, 0.0), "bas": Vector3(0.0, -0.06, 0.02),
				"sol_el": Vector3(e * 0.30 - 0.18, 0.36, 2.10), "sag_el": Vector3(e * 0.30 + 0.18, 0.36, 2.10),
				"sol_ayak": Vector3(-0.30, 0.04, 0.1), "sag_ayak": Vector3(0.30, 0.04, 0.1)}
		"egilme":
			return {"kalca": 0.80, "govde": Vector3(e * 0.26, 0.12, -0.05),
				"sag_el" if e > 0.0 else "sol_el": Vector3(e * 0.88, 0.24, 1.12),
				"sol_el" if e > 0.0 else "sag_el": Vector3(-e * 0.74, 0.0, 1.66),
				"sol_ayak": Vector3(e * 0.30 - 0.10, 0.10, 0.1), "sag_ayak": Vector3(e * 0.30 + 0.30, -0.12, 0.1)}
		"final":
			# kapanis: tek dizine coker, bir elini esine uzatir
			return {"kalca": 0.56, "govde": Vector3(e * 0.06, 0.10, 0.0), "bas": Vector3(e * 0.04, -0.04, 0.03),
				"sag_el" if e > 0.0 else "sol_el": Vector3(e * 0.44, 0.30, 1.86),
				"sol_el" if e > 0.0 else "sag_el": Vector3(-e * 0.16, 0.30, 0.60),
				"sol_ayak": Vector3(-0.16, 0.34, 0.1), "sag_ayak": Vector3(0.16, -0.52, 0.1),
				"sag_diz": Vector3(0.16, -0.04, 0.12), "pelerin": 0.6}
		"basarisiz", "yenilgi":
			var yavas := sin(vurus * PI * 0.5) * 0.02
			return {"kalca": 0.86, "govde": Vector3(yavas, 0.22, -0.10), "bas": Vector3(0.0, 0.12, -0.06),
				"sol_el": Vector3(-0.20, 0.28, 0.76), "sag_el": Vector3(0.20, 0.28, 0.76),
				"sol_ayak": Vector3(-0.14, 0.0, 0.1), "sag_ayak": Vector3(0.14, 0.0, 0.1)}
		"zafer":
			var zip := absf(sin(vurus * PI))
			return {"kalca": 0.95, "z": zip * 0.12, "govde": Vector3(0.0, 0.0, 0.02), "bas": Vector3(0.0, -0.05, 0.02),
				"sol_el": Vector3(-0.56, 0.06, 2.05), "sag_el": Vector3(0.56, 0.06, 2.05),
				"sol_ayak": Vector3(-0.18, 0.0, 0.1 + zip * 0.05), "sag_ayak": Vector3(0.18, 0.0, 0.1 + zip * 0.05)}
	# bekle: tempoya gore salinim; vurusta dizler kisa bir an kirilir
	var ayak_kalk := maxf(0.0, sal) * 0.07
	return {"kalca": 0.95 - 0.05 * dip, "govde": Vector3(0.05 * sal, 0.05, -0.02 * dip),
		"bas": Vector3(0.03 * sal, 0.0, 0.0),
		"sol_el": Vector3(-0.31, 0.08 + 0.07 * sal, 0.95 + 0.04 * dip),
		"sag_el": Vector3(0.31, 0.08 - 0.07 * sal, 0.95 + 0.04 * dip),
		"sol_ayak": Vector3(-0.16, 0.0, 0.1 + ayak_kalk), "sag_ayak": Vector3(0.16, 0.0, 0.1 + maxf(0.0, -sal) * 0.07)}

static func _sov_tam(ham: Dictionary) -> Dictionary:
	var p := _SOV_VARSAYILAN.duplicate()
	for k in ham:
		p[k] = ham[k]
	return p

# Ham pozdan butun eklemler (her poz ayni anahtarlar: katman yumusak gecebilsin)
static func sovalye_coz(ham: Dictionary) -> Dictionary:
	var p := _sov_tam(ham)
	var kalca: float = p["kalca"]
	var g: Vector3 = p["govde"]
	var km := Vector3(g.x * 0.25, 0.0, kalca)
	var om := Vector3(g.x, g.y, kalca + 0.47 + g.z)
	var c := {"kalca_m": km, "omuz_m": om, "bas": p["bas"], "z": p["z"], "don": p["don"], "pelerin": p["pelerin"]}
	for i in 2:
		var on := "sol_" if i == 0 else "sag_"
		var ya := -1.0 if i == 0 else 1.0
		var omz := om + Vector3(0.20 * ya, 0.0, -0.06)
		var el: Vector3 = _eris(omz, p[on + "el"], 0.58)
		var dirsek: Vector3 = p.get(on + "dirsek", _eklem(omz, el, 0.30, 0.29, Vector3(ya, -0.35, -0.55)))
		var kj := km + Vector3(0.11 * ya, 0.0, 0.0)
		var ayak: Vector3 = _eris(kj, p[on + "ayak"], 0.89)
		var diz: Vector3 = p.get(on + "diz", _eklem(kj, ayak, 0.45, 0.45, Vector3(0.15 * ya, 1.0, 0.1)))
		c[on + "omuz"] = omz
		c[on + "el"] = el
		c[on + "dirsek"] = dirsek
		c[on + "kalca"] = kj
		c[on + "diz"] = diz
		c[on + "ayak"] = ayak
	return c

# Cozulmus pozdan uzuvlar. faz: pelerin dalgasi icin saat.
static func sovalye_uzuvlar(c: Dictionary, faz: float) -> Array:
	var u := []
	var km: Vector3 = c["kalca_m"]
	var om: Vector3 = c["omuz_m"]
	var gogus := km.lerp(om, 0.55)
	for i in 2:
		var on := "sol_" if i == 0 else "sag_"
		var ayak: Vector3 = c[on + "ayak"]
		var diz: Vector3 = c[on + "diz"]
		u.append(_s(c[on + "kalca"], diz, 0.088, T.ZIRH))
		u.append(_s(diz, ayak, 0.066, T.ZIRH))
		u.append(_s(ayak, ayak + Vector3(0.0, 0.11, -0.08), 0.085, T.KAYIS))
	u.append(_s(km, gogus, 0.150, T.ZIRH))
	u.append(_s(km + Vector3(-0.17, 0.0, 0.02), km + Vector3(0.17, 0.0, 0.02), 0.072, T.KAYIS))
	u.append(_s(gogus, om, 0.182, T.ZIRH))
	# takim renginde capraz kusak (silahsiz sovalyenin takimi uzaktan okunsun)
	u.append(_s(om + Vector3(-0.15, 0.13, -0.02), km + Vector3(0.14, 0.15, 0.08), 0.046, T.TAKIM, 0.6))
	for i in 2:
		var on := "sol_" if i == 0 else "sag_"
		var ya := -1.0 if i == 0 else 1.0
		var omz: Vector3 = c[on + "omuz"]
		var dirsek: Vector3 = c[on + "dirsek"]
		var el: Vector3 = c[on + "el"]
		u.append(_s(om + Vector3(0.15 * ya, 0.0, -0.02), om + Vector3(0.238 * ya, 0.0, 0.03), 0.106, T.ZIRH))
		u.append(_s(omz, dirsek, 0.060, T.ZIRH))
		u.append(_s(dirsek, el, 0.053, T.ZIRH))
		var yon := (el - dirsek).normalized()
		u.append(_s(el, el + yon * 0.08, 0.068, T.KAYIS))
	var b: Vector3 = c["bas"]
	var boyun := om + Vector3(b.x * 0.5, b.y * 0.5, 0.10)
	var tepe := boyun + Vector3(b.x * 0.5, b.y * 0.5, 0.17 + b.z)
	u.append(_s(om, boyun, 0.068, T.KAYIS))
	u.append(_s(boyun, tepe, 0.108, T.ZIRH))
	u.append(_s(boyun + Vector3(0.0, 0.085, 0.04), boyun + Vector3(0.0, 0.09, 0.11), 0.052, T.SIPER))
	var tuy := tepe + Vector3(0.0, -0.02, 0.02)
	u.append(_s(tuy, tuy + Vector3(0.0, -0.10, 0.10), 0.046, T.TAKIM))
	u.append(_s(tuy + Vector3(0.0, -0.10, 0.10), tuy + Vector3(0.0, -0.24, 0.04), 0.034, T.TAKIM))
	# pelerin: uc serit; donuste ve kapanista acilir
	var pel: float = c["pelerin"]
	for i in 3:
		var ya3 := (i - 1) * 0.16
		var dalga := sin(faz * 1.6 + i * 1.1) * 0.05
		u.append(_s(om + Vector3(ya3, -0.09, 0.02),
				Vector3(ya3 * (1.45 + 0.5 * pel) + km.x, -0.36 - 0.16 * pel + dalga, km.z - 0.40 + 0.16 * pel + dalga * 0.5),
				0.100, T.PELERIN))
	var z: float = c["z"]
	if z != 0.0:
		for uz in u:
			uz["a"] += Vector3(0.0, 0.0, z)
			uz["b"] += Vector3(0.0, 0.0, z)
	return u

# ---------------------------------------------------------------------------
# Ruh (Alev Diyari ruhunun bicimi; kollar ve govde poza gore)
# ---------------------------------------------------------------------------

const _RUH_VARSAYILAN := {
	"govde": Vector3.ZERO, "sol_el": Vector3(-0.27, -0.06, 0.18), "sag_el": Vector3(0.27, -0.06, 0.18),
	"z": 0.0, "don": 0.0, "kuyruk": 1.0}

static func ruh_ham(ad: String, t: float, vurus: float, e: float) -> Dictionary:
	if ad.contains("+"):
		var parca := ad.split("+")
		var p1 := _ruh_tam(ruh_ham(parca[0], t, vurus, e))
		var p2 := _ruh_tam(ruh_ham(parca[1], t, vurus, e))
		var k := {}
		for anahtar in p1:
			if anahtar.ends_with("_dirsek"):
				continue
			k[anahtar] = lerp(p1[anahtar], p2.get(anahtar, p1[anahtar]), 0.5)
		return k
	var sal := sin(vurus * PI)
	match ad:
		"a":
			return {"sol_el": Vector3(-0.46, 0.0, 0.84), "sag_el": Vector3(0.46, 0.0, 0.84), "z": 0.08}
		"b":
			return {"sol_dirsek": Vector3(-0.36, 0.04, 0.40), "sag_dirsek": Vector3(0.36, 0.04, 0.40),
				"sol_el": Vector3(-0.36, 0.08, 0.66), "sag_el": Vector3(0.36, 0.08, 0.66), "z": -0.08}
		"daire":
			return {"sol_dirsek": Vector3(-0.32, 0.02, 0.66), "sag_dirsek": Vector3(0.32, 0.02, 0.66),
				"sol_el": Vector3(-0.05, 0.05, 0.84), "sag_el": Vector3(0.05, 0.05, 0.84), "don": 0.6}
		"ucgen":
			return {"govde": Vector3(0.06, 0.0, 0.0), "sag_el": Vector3(0.16, 0.03, 0.95),
				"sol_dirsek": Vector3(-0.32, 0.0, 0.30), "sol_el": Vector3(-0.17, 0.02, 0.20), "kuyruk": 1.8}
		"tutma":
			return {"sol_el": Vector3(-0.58, 0.0, 0.42), "sag_el": Vector3(0.58, 0.0, 0.42),
				"don": t * TAU * 1.4, "kuyruk": 2.2}
		"tekle":
			var yal := sin(t * 26.0) * 0.04
			return {"govde": Vector3(0.06 + yal, -0.12, 0.0), "z": yal,
				"sol_el": Vector3(-0.46, -0.06, 0.72), "sag_el": Vector3(0.42, 0.10, 0.26), "kuyruk": 2.5}
		"bag":
			var p := ruh_ham("bekle", t, vurus, e)
			p["sag_el" if e > 0.0 else "sol_el"] = Vector3(e * 0.58, 0.16, 0.46 + 0.03 * sal)
			return p
		"dondurme":
			return {"sag_el" if e > 0.0 else "sol_el": Vector3(e * 0.12, 0.05, 0.90),
				"sol_el" if e > 0.0 else "sag_el": Vector3(-e * 0.52, 0.0, 0.40),
				"don": t * TAU * 1.8, "kuyruk": 2.4, "z": 0.05}
		"kaldirma":
			return {"z": 0.95, "govde": Vector3(0.0, -0.06, 0.0),
				"sol_el": Vector3(-0.58, 0.0, 0.62), "sag_el": Vector3(0.58, 0.0, 0.62), "kuyruk": 1.6}
		"egilme":
			return {"z": -0.25, "govde": Vector3(-e * 0.04, -0.26, -0.10),
				"sol_el": Vector3(-0.40, -0.26, 0.02), "sag_el": Vector3(0.40, -0.26, 0.02), "kuyruk": 0.6}
		"final":
			return {"z": 0.62, "govde": Vector3(0.0, -0.04, 0.0),
				"sol_el": Vector3(-0.62, 0.05, 0.76), "sag_el": Vector3(0.62, 0.05, 0.76), "kuyruk": 1.4}
		"basarisiz", "yenilgi":
			return {"z": -0.12, "govde": Vector3(0.0, 0.10, -0.05),
				"sol_el": Vector3(-0.06, 0.18, 0.50), "sag_el": Vector3(0.06, 0.18, 0.50), "kuyruk": 0.5}
		"zafer":
			var zip := absf(sin(vurus * PI))
			return {"z": 0.15 + zip * 0.15, "sol_el": Vector3(-0.44, 0.0, 0.86), "sag_el": Vector3(0.44, 0.0, 0.86),
				"kuyruk": 2.0}
	# bekle: tempoyla hafif suzulme ve salinim
	return {"govde": Vector3(0.04 * sal, 0.0, 0.0), "z": 0.05 * sal,
		"sol_el": Vector3(-0.29, 0.02 + 0.05 * sal, 0.20 + 0.04 * sal),
		"sag_el": Vector3(0.29, 0.02 - 0.05 * sal, 0.20 - 0.04 * sal)}

static func _ruh_tam(ham: Dictionary) -> Dictionary:
	var p := _RUH_VARSAYILAN.duplicate()
	for k in ham:
		p[k] = ham[k]
	return p

static func ruh_coz(ham: Dictionary) -> Dictionary:
	var p := _ruh_tam(ham)
	var g: Vector3 = p["govde"]
	var c := {"govde": g, "z": p["z"], "don": p["don"], "kuyruk": p["kuyruk"]}
	for i in 2:
		var on := "sol_" if i == 0 else "sag_"
		var ya := -1.0 if i == 0 else 1.0
		var omz := Vector3(0.12 * ya, 0.0, 0.38) + g * 0.8
		var el: Vector3 = _eris(omz, p[on + "el"], 0.45)
		c[on + "omuz"] = omz
		c[on + "el"] = el
		c[on + "dirsek"] = p.get(on + "dirsek", _eklem(omz, el, 0.23, 0.23, Vector3(ya, -0.25, -0.6)))
	return c

static func ruh_uzuvlar(c: Dictionary, faz: float, olcek: float) -> Array:
	var u := []
	var g: Vector3 = c["govde"]
	var ky: float = c["kuyruk"]
	var d1 := sin(faz * 2.2) * ky
	var d2 := sin(faz * 2.2 + 1.0) * ky
	var d3 := sin(faz * 2.2 + 2.0) * ky
	# bas ve sac
	var bas := Vector3(0.0, 0.0, 0.52) + g
	u.append(_s(bas - Vector3(0.0, 0.0, 0.06), bas + Vector3(0.0, 0.0, 0.06), 0.094, T.RUH))
	u.append(_s(bas + Vector3(0.0, -0.05, 0.05), bas + Vector3(0.0, -0.12 + d1 * 0.03, -0.26), 0.072, T.RUH))
	u.append(_s(bas + Vector3(-0.08, 0.01, 0.03), bas + Vector3(-0.15, -0.03, -0.22), 0.046, T.RUH))
	u.append(_s(bas + Vector3(0.08, 0.01, 0.03), bas + Vector3(0.15, -0.03, -0.22), 0.046, T.RUH))
	# govde: ust kisim poza gore egilir
	u.append(_s(Vector3(0.0, 0.0, 0.40) + g * 0.85, bas - Vector3(0.0, 0.0, 0.06), 0.074, T.RUH))
	u.append(_s(Vector3(0.0, 0.0, 0.26) + g * 0.5, Vector3(0.0, 0.0, 0.42) + g * 0.85, 0.134, T.RUH))
	u.append(_s(Vector3(0.0, 0.0, 0.12) + g * 0.2, Vector3(0.0, 0.0, 0.26) + g * 0.5, 0.104, T.RUH))
	for i in 2:
		var on := "sol_" if i == 0 else "sag_"
		var omz: Vector3 = c[on + "omuz"]
		var dirsek: Vector3 = c[on + "dirsek"]
		var el: Vector3 = c[on + "el"]
		u.append(_s(omz, dirsek, 0.046, T.RUH))
		u.append(_s(dirsek, el, 0.038, T.RUH))
		u.append(_s(el, el + (el - dirsek).normalized() * 0.06, 0.050, T.RUH))
	# belden asagisi duman gibi incelen kuyruk + iki serit
	u.append(_s(Vector3(0.0, 0.0, 0.12) + g * 0.2, Vector3(d1 * 0.10, 0.0, -0.15), 0.112, T.RUH))
	u.append(_s(Vector3(d1 * 0.10, 0.0, -0.15), Vector3(d2 * 0.20, 0.0, -0.43), 0.082, T.RUH))
	u.append(_s(Vector3(d2 * 0.20, 0.0, -0.43), Vector3(d3 * 0.28, 0.0, -0.70), 0.048, T.RUH))
	u.append(_s(Vector3(-0.10, 0.0, 0.06), Vector3(-0.20 + d2 * 0.14, -0.04, -0.38), 0.034, T.RUH))
	u.append(_s(Vector3(0.10, 0.0, 0.06), Vector3(0.20 + d3 * 0.14, -0.04, -0.34), 0.034, T.RUH))
	for uz in u:
		uz["a"] = uz["a"] * olcek
		uz["b"] = uz["b"] * olcek
		uz["r"] = uz["r"] * olcek
	return u

# Iki cozulmus poz arasi (k: 0 -> a, 1 -> b). "don" acisi en kisa yoldan.
static func karistir(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var c := {}
	for anahtar in b:
		var y = b[anahtar]
		var x = a.get(anahtar, y)
		if anahtar == "don":
			var xd: float = y + wrapf(float(x) - float(y), -PI, PI)
			c[anahtar] = lerpf(xd, y, k)
		elif y is float or y is Vector3:
			c[anahtar] = lerp(x, y, k)
		else:
			c[anahtar] = y
	return c
