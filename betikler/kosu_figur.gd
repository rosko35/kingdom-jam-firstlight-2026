class_name KosuFigur
extends RefCounted

# Hayat Kosusu figurleri (YER TUTUCU; Kaan yeniden cizer). Ortak Figur'un uzuv bicimi
# ({a, b, r, tur, parlak}; metre, ayak altina / kok noktasina gore: x yan, y ileri, z yukari) ve ortak
# karakter katmani (_figur) ayni sekilde cizer. figur.gd degismedi.
# Takim karari (roller ters): ruh kadin artik AYAKLI kosar (ruhani, soluk-parlak, takim renginde parlar);
# sovalye ise RUHTUR: ucan, yari saydam zirhli siluet, belden asagisi duman.

const T := Figur.Tur

static func _s(a: Vector3, b: Vector3, r: float, tur: int, parlak := 0.0) -> Dictionary:
	return {"a": a, "b": b, "r": r, "tur": tur, "parlak": parlak}

# Iki eklemli uzvun orta eklemi (diz / dirsek): a'dan c'ye l1 + l2; ipucu bukulme yonu.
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
		dik = Vector3(0.0, 1.0, 0.0)
	return a + yon * x + dik.normalized() * h

static func olcekle(u: Array, k: float) -> Array:
	if k == 1.0:
		return u
	for uz in u:
		uz["a"] = uz["a"] * k
		uz["b"] = uz["b"] * k
		uz["r"] = uz["r"] * k
	return u

# ---------------------------------------------------------------------------
# Ayakli ruh kadin (kosucu)
# durum: bekle, kosu, havada, atilma, itildi, dusus, dogma, yakalandi, zafer, yenilgi
# adim: kosu fazi, t: durumda gecen sure (dogma), vz: dikey hiz (havada poz)
# ---------------------------------------------------------------------------
static func kadin(durum: String, adim: float, t := 0.0, vz := 0.0) -> Array:
	var u := []
	var sw := sin(adim)
	var kalca := 0.86
	var egim := 0.0            # govdenin one egilmesi (m, omuzun kalcaya gore ilerisi)
	var omuz_z := 1.34
	var ayak := [Vector3(-0.10, 0.02, 0.06), Vector3(0.10, -0.02, 0.06)]
	var el := [Vector3(-0.24, 0.02, 0.82), Vector3(0.24, 0.02, 0.82)]
	var sac_geri := 0.10       # sac ne kadar geriye savrulur
	var etek := 0.0            # etegin geriye savrulmasi
	var bas_egim := 0.0
	var diz_ipucu := Vector3(0.0, 1.0, 0.1)
	match durum:
		"kosu":
			egim = 0.26
			kalca = 0.84 + absf(sw) * 0.06 - 0.03
			omuz_z = kalca + 0.47
			for i in 2:
				var faz: float = adim + (0.0 if i == 0 else PI)
				var ileri := sin(faz) * 0.50
				var kalk := maxf(0.0, cos(faz))
				ayak[i] = Vector3(-0.10 if i == 0 else 0.10, ileri - 0.08 * kalk, 0.06 + 0.34 * kalk * kalk)
				# kollar bacaklarin tersine, dirsekten bukuk
				var kol := -sin(faz) * 0.36
				el[i] = Vector3(-0.22 if i == 0 else 0.22, egim + kol, omuz_z - 0.42 + 0.18 * maxf(0.0, kol))
			sac_geri = 0.42
			etek = 0.22
		"havada":
			var yuk := clampf(vz / 9.0, -1.0, 1.0)
			egim = 0.14
			kalca = 0.92
			omuz_z = kalca + 0.48
			ayak = [Vector3(-0.12, 0.30, 0.42 + 0.10 * yuk), Vector3(0.12, -0.18, 0.30)]
			el = [Vector3(-0.42, -0.04, omuz_z + 0.10 + 0.15 * yuk), Vector3(0.42, 0.10, omuz_z + 0.05 + 0.15 * yuk)]
			sac_geri = 0.30 - 0.2 * yuk
			etek = 0.15
		"atilma":
			egim = 0.62
			kalca = 0.70
			omuz_z = kalca + 0.36
			ayak = [Vector3(-0.10, 0.36, 0.08), Vector3(0.10, -0.72, 0.22)]
			el = [Vector3(-0.30, -0.20, omuz_z - 0.10), Vector3(0.30, -0.24, omuz_z - 0.12)]
			sac_geri = 0.62
			etek = 0.45
		"itildi":
			egim = -0.18
			kalca = 0.86
			omuz_z = kalca + 0.46
			ayak = [Vector3(-0.30, 0.20, 0.36), Vector3(0.18, -0.10, 0.12)]
			el = [Vector3(-0.56, 0.0, omuz_z + 0.22), Vector3(0.52, 0.12, omuz_z + 0.30)]
			sac_geri = -0.10
			bas_egim = -0.06
		"dusus", "yakalandi":
			# kollar yukarida, bacaklar bukuk: asagi duser / yakalanip kaldirilir
			kalca = 0.86
			omuz_z = kalca + 0.48
			ayak = [Vector3(-0.16, 0.12, 0.34), Vector3(0.16, -0.06, 0.22)]
			el = [Vector3(-0.30, 0.04, omuz_z + 0.50), Vector3(0.30, 0.06, omuz_z + 0.46)]
			sac_geri = -0.20
			etek = -0.10
		"dogma":
			# yeniden belirme: comelmis halden dogrulur
			var k := clampf(t / 0.45, 0.0, 1.0)
			kalca = lerpf(0.42, 0.86, k)
			omuz_z = kalca + 0.48
			egim = lerpf(0.30, 0.0, k)
			ayak = [Vector3(-0.16, 0.10, 0.06), Vector3(0.16, -0.10, 0.06)]
			el = [Vector3(-0.30, 0.10, lerpf(0.40, 0.82, k)), Vector3(0.30, 0.10, lerpf(0.40, 0.82, k))]
			bas_egim = lerpf(0.10, 0.0, k)
		"denge":
			# kaya kenarinda denge toplama: kollar iki yana acik, govde geriye, bir ayak havada
			var sal := sin(adim * 6.0)
			egim = -0.16 + sal * 0.05
			kalca = 0.84
			omuz_z = kalca + 0.47
			ayak = [Vector3(-0.08, -0.02, 0.06), Vector3(0.12, 0.22, 0.22 + 0.06 * sal)]
			el = [Vector3(-0.62, -0.02, omuz_z + 0.10 + 0.16 * sal), Vector3(0.62, -0.02, omuz_z + 0.10 - 0.16 * sal)]
			sac_geri = -0.12
			bas_egim = 0.06
		"zafer":
			var zip := absf(sin(adim * 1.6))
			kalca = 0.86 + zip * 0.06
			omuz_z = kalca + 0.48
			ayak = [Vector3(-0.14, 0.0, 0.06 + zip * 0.06), Vector3(0.14, 0.0, 0.06 + zip * 0.06)]
			el = [Vector3(-0.40, 0.02, omuz_z + 0.55), Vector3(0.40, 0.02, omuz_z + 0.55)]
			sac_geri = 0.05
		"yenilgi":
			kalca = 0.50
			omuz_z = kalca + 0.44
			egim = 0.22
			ayak = [Vector3(-0.14, 0.34, 0.06), Vector3(0.14, -0.30, 0.10)]
			el = [Vector3(-0.16, 0.30, 0.55), Vector3(0.16, 0.30, 0.55)]
			bas_egim = 0.14
		_:
			var nefes := sin(adim * 1.5) * 0.012
			omuz_z = kalca + 0.48 + nefes
	var km := Vector3(0.0, 0.0, kalca)
	var om := Vector3(0.0, egim, omuz_z)
	# --- bacaklar (ruhani, soluk; ayaklar parlak) ---
	for i in 2:
		var ya := -0.09 if i == 0 else 0.09
		var kj := km + Vector3(ya, 0.0, -0.02)
		var ay: Vector3 = ayak[i]
		var diz := _eklem(kj, ay, 0.42, 0.42, diz_ipucu + Vector3(ya, 0.0, 0.0))
		u.append(_s(kj, diz, 0.070, T.RUH))
		u.append(_s(diz, ay, 0.054, T.RUH))
		u.append(_s(ay, ay + Vector3(0.0, 0.11, -0.03), 0.050, T.RUH, 0.8))
	# --- etek: takim renginde, kosuda geriye savrulur ---
	var bel := km.lerp(om, 0.22)
	for i in 3:
		var ya3 := (i - 1) * 0.11
		u.append(_s(bel + Vector3(ya3 * 0.6, 0.0, 0.0),
				km + Vector3(ya3 * 1.6, -0.05 - etek - 0.06 * absf(ya3) * 5.0, -0.26 + etek * 0.4), 0.085, T.TAKIM, 0.3))
	# --- govde: takim renginde korse, ustte soluk ---
	var gogus := km.lerp(om, 0.62)
	u.append(_s(bel, gogus, 0.120, T.TAKIM, 0.4))
	u.append(_s(gogus, om, 0.108, T.RUH))
	# --- kollar ---
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		var omz := om + Vector3(0.16 * ya, -0.02, -0.04)
		var e: Vector3 = el[i]
		var dirsek := _eklem(omz, e, 0.28, 0.27, Vector3(ya * 0.6, -0.4, -0.5))
		u.append(_s(omz, dirsek, 0.044, T.RUH))
		u.append(_s(dirsek, e, 0.038, T.RUH))
		u.append(_s(e, e + (e - dirsek).normalized() * 0.06, 0.044, T.RUH, 0.9))
	# --- bas ve uzun sac (takim renginde parlar) ---
	var boyun := om + Vector3(0.0, egim * 0.15 + bas_egim * 0.5, 0.08)
	var bas := boyun + Vector3(0.0, egim * 0.12 + bas_egim, 0.15)
	u.append(_s(om, boyun, 0.045, T.RUH))
	u.append(_s(bas - Vector3(0.0, 0.0, 0.05), bas + Vector3(0.0, 0.0, 0.05), 0.105, T.RUH, 0.5))
	var dal := sin(adim * 2.0) * 0.04
	u.append(_s(bas + Vector3(0.0, -0.06, 0.06), bas + Vector3(dal, -0.16 - sac_geri, -0.26 + sac_geri * 0.25), 0.075, T.TAKIM, 0.7))
	u.append(_s(bas + Vector3(-0.07, -0.04, 0.04), bas + Vector3(-0.12 + dal, -0.10 - sac_geri * 0.9, -0.30 + sac_geri * 0.2), 0.045, T.TAKIM, 0.6))
	u.append(_s(bas + Vector3(0.07, -0.04, 0.04), bas + Vector3(0.12 + dal, -0.10 - sac_geri * 0.9, -0.30 + sac_geri * 0.2), 0.045, T.TAKIM, 0.6))
	if durum == "dusus":
		# dusus: govde one devrilir (cizimde yer kaybolur)
		for uz in u:
			for an in ["a", "b"]:
				var p: Vector3 = uz[an]
				uz[an] = Vector3(p.x, p.y * 0.8 - (p.z - 0.8) * 0.25, p.z)
	return u


# Kosu hissi: ziplamada uzama, iniste basilma (z ekseninde olcek, yanda ters; ayak altina gore)
static func esnet(u: Array, kz: float) -> Array:
	if kz == 1.0:
		return u
	var kx := 1.0 / sqrt(kz)
	for uz in u:
		for an in ["a", "b"]:
			var p: Vector3 = uz[an]
			uz[an] = Vector3(p.x * kx, p.y * kx, p.z * kz)
	return u

# ---------------------------------------------------------------------------
# Sovalye ruhu (tuzakci): HAYALET sovalye (takim karari: "gercek hayalet"). Kok = suzulme noktasi (bel).
# Ici bos, yari saydam zirh (katman yalniz kenarlarini parlak cizer), migferin yarigindan parlayan iki goz,
# takim renginde tuy, belden asagisi dalgalanan uzun duman kuyrugu (hizli ucusta uzar).
# durum: bekle, ucus, hamle, bas, yardim, bosa
# ---------------------------------------------------------------------------
static func sovalye_ruhu(durum: String, faz: float, poz_orani := 0.0) -> Array:
	var u := []
	var egim := 0.04
	var sag_el := Vector3(0.30, 0.10, -0.18)
	var sol_el := Vector3(-0.30, 0.10, -0.18)
	var parlak_el := 0.0
	var kuyruk := 1.0
	var bas_egim := 0.0
	match durum:
		"ucus":
			egim = 0.30
			sag_el = Vector3(0.30, -0.14, -0.10)
			sol_el = Vector3(-0.30, -0.14, -0.10)
			kuyruk = 1.7
		"hamle":
			# isinlanma: one atilmis, kollar geride, kuyruk cok uzun
			egim = 0.55
			sag_el = Vector3(0.26, -0.40, 0.0)
			sol_el = Vector3(-0.26, -0.40, 0.0)
			kuyruk = 2.4
		"bas":
			# sag kolla asagi-one uzanip dugmeye basar
			var k := sin(clampf(poz_orani, 0.0, 1.0) * PI)
			egim = 0.18 + 0.20 * k
			sag_el = Vector3(0.20, 0.30 + 0.35 * k, -0.30 - 0.45 * k)
			sol_el = Vector3(-0.32, 0.0, -0.10)
			parlak_el = 1.0
		"yardim":
			# iki kol one, avuclarda takim isigi
			egim = 0.16
			sag_el = Vector3(0.16, 0.62, 0.20)
			sol_el = Vector3(-0.16, 0.62, 0.20)
			parlak_el = 1.0
			kuyruk = 1.3
		"bosa":
			# bosa giden tuzak: omuz silker, basi duser
			var s := sin(faz * 9.0) * 0.04
			sag_el = Vector3(0.42, 0.04, 0.16 + s)
			sol_el = Vector3(-0.42, 0.04, 0.16 - s)
			bas_egim = 0.10
	var d1 := sin(faz * 2.4) * kuyruk
	var d2 := sin(faz * 2.4 + 1.1) * kuyruk
	var d3 := sin(faz * 2.4 + 2.2) * kuyruk
	var d4 := sin(faz * 2.4 + 3.3) * kuyruk
	var bel := Vector3(0.0, 0.0, 0.0)
	var om := Vector3(0.0, egim, 0.55)
	# duman kuyrugu: belden asagi incelen, dalgalanan uzun serit (RUH; katman soluk cizer)
	var k1 := Vector3(d1 * 0.10, -0.12 * kuyruk, -0.32)
	var k2 := Vector3(d2 * 0.18, -0.26 * kuyruk, -0.64)
	var k3 := Vector3(d3 * 0.26, -0.42 * kuyruk, -0.92)
	var k4 := Vector3(d4 * 0.32, -0.62 * kuyruk, -1.12)
	u.append(_s(bel, k1, 0.170, T.RUH))
	u.append(_s(k1, k2, 0.120, T.RUH))
	u.append(_s(k2, k3, 0.075, T.RUH))
	u.append(_s(k3, k4, 0.040, T.RUH))
	u.append(_s(Vector3(-0.12, 0.0, -0.05), Vector3(-0.24 + d2 * 0.12, -0.20 * kuyruk, -0.55), 0.045, T.RUH))
	u.append(_s(Vector3(0.12, 0.0, -0.05), Vector3(0.24 + d3 * 0.12, -0.20 * kuyruk, -0.50), 0.045, T.RUH))
	# zirhli govde (ici bos: katman kenarlarini cizer)
	u.append(_s(bel + Vector3(0.0, 0.0, 0.02), om.lerp(bel, 0.45), 0.170, T.CELIK))
	u.append(_s(om.lerp(bel, 0.45), om, 0.190, T.CELIK))
	u.append(_s(bel + Vector3(-0.16, 0.02, 0.04), bel + Vector3(0.16, 0.02, 0.04), 0.060, T.TAKIM, 0.5))
	# omuzluklar ve kollar
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		var omz := om + Vector3(0.22 * ya, 0.0, -0.02)
		u.append(_s(om + Vector3(0.14 * ya, 0.0, 0.0), omz + Vector3(0.04 * ya, 0.0, 0.03), 0.105, T.CELIK))
		var e: Vector3 = sag_el if i == 1 else sol_el
		var dirsek := _eklem(omz, e, 0.30, 0.28, Vector3(ya * 0.5, -0.4, -0.4))
		u.append(_s(omz, dirsek, 0.058, T.CELIK))
		u.append(_s(dirsek, e, 0.050, T.CELIK))
		u.append(_s(e, e + (e - dirsek).normalized() * 0.07, 0.066 if parlak_el > 0.0 else 0.058,
				T.TAKIM if parlak_el > 0.0 else T.CELIK, parlak_el))
	# migfer: yarigindan parlayan iki goz; tepede takim renginde tuy
	var boyun := om + Vector3(0.0, egim * 0.10 + bas_egim * 0.3, 0.10 - bas_egim * 0.3)
	var tepe := boyun + Vector3(0.0, egim * 0.08 + bas_egim, 0.18 - bas_egim * 0.4)
	u.append(_s(boyun, tepe, 0.118, T.CELIK))
	var on := (tepe - boyun).normalized()
	var goz_z := boyun.lerp(tepe, 0.55)
	for i in 2:
		var ya2 := -0.055 if i == 0 else 0.055
		var g := goz_z + Vector3(ya2, 0.105, 0.0) + on * 0.0
		u.append(_s(g, g + Vector3(0.0, 0.012, 0.0), 0.034, T.GOZ, 1.0))
	var dal := sin(faz * 3.0) * 0.03
	u.append(_s(tepe + Vector3(0.0, -0.02, 0.02), tepe + Vector3(dal, -0.14, 0.13), 0.050, T.TAKIM, 0.8))
	u.append(_s(tepe + Vector3(dal, -0.14, 0.13), tepe + Vector3(dal * 2.0, -0.34 - 0.1 * kuyruk, 0.05), 0.036, T.TAKIM, 0.8))
	# pelerin parcalari: yirtik, duman gibi geriye savrulur
	for i in 3:
		var ya3 := (i - 1) * 0.15
		var dalga := sin(faz * 2.0 + i * 1.2) * 0.07
		u.append(_s(om + Vector3(ya3, -0.10, 0.0),
				Vector3(ya3 * 1.6, -0.42 - 0.32 * kuyruk * 0.5 + dalga, -0.30 + dalga), 0.070, T.RUH))
	return u
