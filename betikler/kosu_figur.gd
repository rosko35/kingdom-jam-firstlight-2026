class_name KosuFigur
extends RefCounted

# Hayat Kosusu figurleri (YER TUTUCU; Kaan yeniden cizer). Ortak Figur'un uzuv bicimi
# ({a, b, r, tur, parlak}; metre, ayak altina / kok noktasina gore: x yan, y ileri, z yukari) ve ortak
# karakter katmani (_figur) ayni sekilde cizer. figur.gd: yalniz enum sonuna TEN ve KIZIL malzemeleri eklendi.
# Takim karari (roller ters): kadin AYAKLI kosar; sovalye RUHTUR (ucan, yari saydam zirh).
# 13 Aralik (Emre): iskeletler Kaan'in "ruh sovalye ve esi" tasarimina gore guncellendi (PNG yok, yine ASCII):
# kadin = yere degen elbise (takim rengi), altin kusak, krem sal, uzun orgu (mavi: sari, kirmizi: kizil), ten, alin takisi;
# hayalet sovalye = sivri vizorlu migfer, sorguc, yirtik pelerin dilleri, dizden asagi sise donusen bacaklar.

const T := Figur.Tur

static func _s(a: Vector3, b: Vector3, r: float, tur: int, parlak := 0.0) -> Dictionary:
	return {"a": a, "b": b, "r": r, "tur": tur, "parlak": parlak}

# Sivrilen uzuv (a ucunda r, b ucunda rb): etek, sal, orgu, pelerin dili, sis bacak
static func _k(a: Vector3, b: Vector3, r: float, rb: float, tur: int, parlak := 0.0) -> Dictionary:
	return {"a": a, "b": b, "r": r, "rb": rb, "tur": tur, "parlak": parlak}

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
		if uz.has("rb"):
			uz["rb"] = uz["rb"] * k
	return u

# ---------------------------------------------------------------------------
# Ayakli ruh kadin (kosucu)
# durum: bekle, kosu, havada, atilma, itildi, dusus, dogma, yakalandi, zafer, yenilgi
# adim: kosu fazi, t: durumda gecen sure (dogma), vz: dikey hiz (havada poz)
# ---------------------------------------------------------------------------
static func kadin(durum: String, adim: float, t := 0.0, vz := 0.0, takim := 0) -> Array:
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
	var sac_tur: int = T.ALTIN if takim == 0 else T.KIZIL
	var hareket := clampf(absf(etek) * 4.0 + absf(sac_geri - 0.10) * 1.5, 0.0, 1.0)
	var ay0: Vector3 = ayak[0]
	var ay1: Vector3 = ayak[1]
	# --- ayaklar (Emre, 13 Aralik: her pozda gorunur): etek bilekte biter, altindan bilek ve pabuc cikar ---
	for i in 2:
		var ay: Vector3 = ayak[i]
		# bacak: kalcadan dize, dizden bilege (etek altindan baldir gorunur; govde ayaklara baglanir)
		var kl := km + Vector3(-0.09 if i == 0 else 0.09, 0.0, -0.04)
		var bilek := ay + Vector3(0.0, -0.02, 0.05)
		var diz := _eklem(kl, bilek, 0.42, 0.42, diz_ipucu)
		u.append(_s(kl, diz, 0.075, T.TAKIM, -0.15))
		u.append(_s(diz, bilek, 0.055, T.TEN))
		u.append(_s(ay + Vector3(0.0, -0.05, 0.0), ay + Vector3(0.0, 0.15, -0.01), 0.068, T.KAYIS, 0.45))
	# --- yere degen etek: belden asagi genisleyen uc dilim; ayaklari izler, kosuda geriye savrulur ve dalgalanir ---
	var bel := km.lerp(om, 0.22)
	var etek_z := maxf(0.33, minf(ay0.z, ay1.z) + 0.27)
	var etek_y := (ay0.y + ay1.y) * 0.3 - etek * 1.1
	for i in 3:
		var ya3 := (i - 1) * 0.125
		var dalga3 := sin(adim * 2.0 + i * 1.4) * 0.07 * hareket
		var ust := bel + Vector3(ya3 * 0.55, 0.0, -0.04)
		var uc := Vector3(ya3 * 1.9 + dalga3 * 0.4, etek_y - 0.05 * absf(ya3) * 8.0 + dalga3, etek_z)
		# one atilan ayak etegi iter
		if i != 1:
			var ayk: Vector3 = ayak[0 if i == 0 else 1]
			uc.y += maxf(0.0, ayk.y) * 0.45
		u.append(_k(ust, uc, 0.105, 0.165, T.TAKIM, 0.25 if i == 1 else 0.0))
	# --- govde: elbisenin ustu (takim renginde) ---
	var gogus := km.lerp(om, 0.62)
	u.append(_s(bel, gogus, 0.115, T.TAKIM, 0.3))
	u.append(_s(gogus, om, 0.100, T.TAKIM))
	# --- altin kusak ve onde sarkan iki ucu ---
	u.append(_s(bel + Vector3(-0.09, 0.05, 0.0), bel + Vector3(0.09, 0.05, 0.0), 0.052, T.ALTIN, 0.4))
	var sark := sin(adim * 2.0) * 0.05 * hareket
	u.append(_k(bel + Vector3(0.04, 0.11, -0.02), bel + Vector3(0.05 + sark, 0.13 - etek * 0.6, -0.40), 0.026, 0.018, T.ALTIN, 0.5))
	# --- omuzlarda krem sal: omuz boyunca, sirtta iki sacakli uc (ruzgarla savrulur), onde iki yaka ---
	u.append(_s(om + Vector3(-0.19, -0.03, -0.01), om + Vector3(0.19, -0.03, -0.01), 0.088, T.KEMIK, 0.2))
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		var dalga := sin(adim * 2.0 + i * 2.1) * 0.05 * hareket
		u.append(_k(om + Vector3(0.11 * ya, -0.07, -0.04),
				om + Vector3(0.15 * ya + dalga, -0.13 - sac_geri * 0.35, -0.31 + sac_geri * 0.12), 0.092, 0.045, T.KEMIK))
		u.append(_k(om + Vector3(0.10 * ya, 0.07, -0.04), om + Vector3(0.09 * ya, 0.10, -0.24), 0.060, 0.035, T.KEMIK))
	# --- kollar: elbise kolu, ten rengi el ---
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		var omz := om + Vector3(0.16 * ya, -0.02, -0.04)
		var e: Vector3 = el[i]
		var dirsek := _eklem(omz, e, 0.28, 0.27, Vector3(ya * 0.6, -0.4, -0.5))
		u.append(_s(omz, dirsek, 0.048, T.TAKIM))
		u.append(_k(dirsek, e, 0.046, 0.036, T.TAKIM))
		u.append(_s(e, e + (e - dirsek).normalized() * 0.05, 0.036, T.TEN, 0.6))
	# --- bas: ten rengi yuz, alinda ince altin taki, uzun orgu sac (sirtta; kosuda geriye savrulur) ---
	var boyun := om + Vector3(0.0, egim * 0.15 + bas_egim * 0.5, 0.08)
	var bas := boyun + Vector3(0.0, egim * 0.12 + bas_egim, 0.15)
	u.append(_s(om, boyun, 0.040, T.TEN))
	u.append(_s(bas + Vector3(0.0, 0.02, -0.05), bas + Vector3(0.0, 0.02, 0.03), 0.095, T.TEN, 0.3))
	u.append(_s(bas + Vector3(0.0, -0.035, -0.01), bas + Vector3(0.0, -0.03, 0.07), 0.105, sac_tur, 0.5))
	var alin := _s(bas + Vector3(-0.07, 0.085, 0.05), bas + Vector3(0.07, 0.085, 0.05), 0.024, T.ALTIN, 0.9)
	alin["on"] = 0.15
	u.append(alin)
	var dal := sin(adim * 2.0) * 0.05 * (0.4 + hareket)
	var orgu1 := om + Vector3(dal * 0.5, -0.13 - sac_geri * 0.45, -0.10 + sac_geri * 0.12)
	var orgu2 := om + Vector3(dal * 1.6, -0.15 - sac_geri * 1.10, -0.52 + sac_geri * 0.62)
	u.append(_k(bas + Vector3(0.0, -0.09, -0.02), orgu1, 0.070, 0.055, sac_tur, 0.4))
	u.append(_k(orgu1, orgu2, 0.055, 0.028, sac_tur, 0.6))
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		u.append(_k(bas + Vector3(0.075 * ya, -0.01, 0.02), bas + Vector3(0.10 * ya + dal, -0.05 - sac_geri * 0.4, -0.20), 0.045, 0.028, sac_tur, 0.3))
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
# pelerin dilleri: [omuzdaki x, boy (m), dalga fazi]; boylar farkli: uc yirtik gorunur
const PELERIN_DIL := [[-0.20, 1.05, 0.0], [-0.07, 1.25, 1.7], [0.07, 0.95, 3.1], [0.20, 1.15, 4.6]]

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
	var bel := Vector3(0.0, 0.0, 0.0)
	var om := Vector3(0.0, egim, 0.55)
	var geri := kuyruk - 1.0                 # 0 = suzulme; ucusta / hamlede bacaklar ve pelerin geriye uzar
	# bacaklar: uyluk zirhli, dizden asagisi incelip sise donusur (kat "sis": katman asagi dogru seyreltir)
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		var dd := d1 if i == 0 else d2
		var kalca := bel + Vector3(0.10 * ya, 0.0, -0.06)
		var diz := Vector3(0.12 * ya, 0.05 - 0.22 * geri, -0.46 + 0.10 * geri)
		var uc := Vector3(0.11 * ya + dd * 0.06, -0.10 - 0.55 * geri + dd * 0.04, -1.02 + 0.22 * geri)
		u.append(_k(kalca, diz, 0.095, 0.075, T.CELIK))
		var sis := _k(diz, uc, 0.070, 0.014, T.RUH)
		sis["kat"] = "sis"
		u.append(sis)
	# zirhli govde (yari saydam: katman kenarlari parlak, ici soluk cizer)
	u.append(_s(bel + Vector3(0.0, 0.0, 0.02), om.lerp(bel, 0.45), 0.170, T.CELIK))
	u.append(_s(om.lerp(bel, 0.45), om, 0.190, T.CELIK))
	u.append(_s(bel + Vector3(-0.16, 0.02, 0.04), bel + Vector3(0.16, 0.02, 0.04), 0.060, T.TAKIM, 0.5))
	# omuzluklar ve kollar
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		var omz := om + Vector3(0.22 * ya, 0.0, -0.02)
		u.append(_s(om + Vector3(0.14 * ya, 0.0, 0.0), omz + Vector3(0.05 * ya, 0.0, 0.04), 0.115, T.CELIK))
		var e: Vector3 = sag_el if i == 1 else sol_el
		var dirsek := _eklem(omz, e, 0.30, 0.28, Vector3(ya * 0.5, -0.4, -0.4))
		u.append(_s(omz, dirsek, 0.058, T.CELIK))
		u.append(_s(dirsek, e, 0.050, T.CELIK))
		u.append(_s(e, e + (e - dirsek).normalized() * 0.07, 0.066 if parlak_el > 0.0 else 0.058,
				T.TAKIM if parlak_el > 0.0 else T.CELIK, parlak_el))
	# migfer: one uzanan SIVRI vizor, yariginda parlayan bant; tepede takim renginde sorguc
	var boyun := om + Vector3(0.0, egim * 0.10 + bas_egim * 0.3, 0.10 - bas_egim * 0.3)
	var tepe := boyun + Vector3(0.0, egim * 0.08 + bas_egim, 0.18 - bas_egim * 0.4)
	u.append(_s(boyun, tepe, 0.118, T.CELIK))
	var goz_z := boyun.lerp(tepe, 0.55)
	u.append(_k(goz_z + Vector3(0.0, 0.05, -0.03), goz_z + Vector3(0.0, 0.44, -0.09 - bas_egim * 0.5), 0.110, 0.020, T.CELIK, 1.0))
	u.append(_s(goz_z + Vector3(-0.07, 0.115, 0.025), goz_z + Vector3(0.07, 0.115, 0.025), 0.030, T.GOZ, 1.0))
	var dal := sin(faz * 3.0) * 0.03
	u.append(_k(tepe + Vector3(0.0, 0.04, 0.03), tepe + Vector3(dal, -0.12, 0.16), 0.045, 0.065, T.TAKIM, 0.8))
	u.append(_k(tepe + Vector3(dal, -0.12, 0.16), tepe + Vector3(dal * 2.0, -0.26 - 0.10 * kuyruk, 0.02), 0.060, 0.022, T.TAKIM, 0.8))
	# yirtik pelerin: omuzlardan inen, boylari farkli dort sivri dil (kat "pelerin"); ucusta geriye savrulur
	for i in 4:
		var dil: Array = PELERIN_DIL[i]
		var x: float = dil[0]
		var boy: float = dil[1]
		var dalga := sin(faz * 2.0 + float(dil[2])) * 0.06 * kuyruk
		var pel := _k(om + Vector3(x, -0.13, 0.02),
				om + Vector3(x * 1.35 + dalga, -0.24 - boy * (0.10 + 0.62 * geri), -boy * (1.0 - 0.30 * geri) + dalga * 0.5), 0.092, 0.016, T.RUH)
		pel["kat"] = "pelerin"
		u.append(pel)
	return u
