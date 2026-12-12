class_name Figur
extends RefCounted

# Karakterler ASCII hucresine serpilen bir iskeletten cizilir.
# Uzuv noktalari metre, karakterin ayak altina gore: (yan, ileri, yukseklik).
# GORSEL_YON 8: koyu kutle + dar, cok parlak kenar isigi.
# Alev Diyari: sovalyede kilic ve kalkan YOK; kutsal odun sirtinda bagli (takim karari).
# Golge Mahzeni: sovalye(s, true) = odun yok, sag elde kilic, sol kolda kalkan; golem(g) bu oyunun.

enum Tur { PELERIN, ZIRH, ODUN, RUH, TAKIM, KAYIS, SIPER, RUN, CELIK, KALKAN, TAS, GOZ }

const RAMPA := {
	Tur.CELIK: ["#0a0c10", "#2a3038", "#5a6470", "#a0acb8", "#f2f6ff"],
	Tur.KALKAN: ["#0a0a0f", "#1c1f2e", "#34405e", "#5a74a8", "#c8dcff"],
	Tur.TAS: ["#0a0908", "#2c2722", "#544c42", "#857a6a", "#bcae96"],
	Tur.GOZ: ["#1a2a04", "#4a7a08", "#8ccc1a", "#c6ff4a", "#f4ffd0"],
	Tur.PELERIN: ["#070709", "#17161f", "#2e2b3c", "#514a68", "#8c84ab"],
	Tur.ZIRH: ["#0c0804", "#3c2b11", "#7d5c1c", "#c2953a", "#ffe9a6"],
	Tur.ODUN: ["#120b06", "#33200f", "#5e3b1e", "#90602c", "#c8914a"],
	Tur.RUH: ["#070d18", "#15284a", "#6fa8e0", "#86b8e2", "#ffffff"],
	Tur.TAKIM: ["#09090f", "#1a2038", "#36456e", "#6a82bc", "#cfe0ff"],
	Tur.KAYIS: ["#070503", "#1a120b", "#2f2015", "#4a3322", "#6b4a31"],
	Tur.SIPER: ["#030304", "#0a0a0d", "#141418", "#202026", "#3a3a44"],
	Tur.RUN: ["#2a0a02", "#7a2206", "#d8520e", "#ff9a2a", "#ffe9a0"],
}

const HARF := {
	Tur.CELIK: [".", ":", "-", "=", "|", "#"],
	Tur.KALKAN: [".", ":", "o", "O", "0", "@"],
	Tur.TAS: [".", ",", ":", ";", "o", "O", "&", "#", "M"],
	Tur.GOZ: ["*", "o", "@", "@"],
	Tur.PELERIN: [".", ",", ":", ";", "i", "|", "!", "l"],
	Tur.ZIRH: [".", ":", "-", "=", "+", "*", "#", "%", "@"],
	Tur.ODUN: [".", ",", ":", ";", "=", "#"],
	Tur.RUH: [".", ":", ";", "~", "*", "%", "@"],
	Tur.TAKIM: [".", ":", "*", "#", "@"],
	Tur.KAYIS: [".", ",", ":", ";", "=", "#"],
	Tur.SIPER: [".", ":", "-", "="],
	Tur.RUN: [".", "+", "*", "#", "@"],
}

const TAKIM_RENGI := [Color("#4aa8ff"), Color("#ff5a4a")]

# RAMPA'nin Color karsiligi bir kez hesaplanir (her hucrede metin ayristirmak yavas).
static var _rampa_renk := {}

static func _rampa(tur: int) -> Array:
	if _rampa_renk.is_empty():
		for k in RAMPA:
			var l := []
			for h in RAMPA[k]:
				l.append(Color(h))
			_rampa_renk[k] = l
	return _rampa_renk[tur]

static func renk(tur: int, br: float, takim := 0, isi := 0.0, tutustu := false) -> Color:
	if tur == Tur.RUN and tutustu:
		br = maxf(br, 0.7)      # tutusan odunda runlar tam parlak
	var r: Array = _rampa(tur)
	var t := clampf(br, 0.0, 1.0) * (r.size() - 1)
	var k := mini(r.size() - 2, floori(t))
	var c: Color = r[k].lerp(r[k + 1], t - k)
	match tur:
		Tur.TAKIM:
			c = c.lerp(TAKIM_RENGI[takim], 0.62)
		Tur.KALKAN:
			c = c.lerp(TAKIM_RENGI[takim], 0.5)
		Tur.RUH:
			c = c.lerp(TAKIM_RENGI[takim], 0.35)
		Tur.PELERIN:
			# plan 6: pelerin takim renginde; koyu kutlede soluk, kenarda doygun
			c = c.lerp(TAKIM_RENGI[takim], 0.42 + 0.38 * br)
		Tur.ODUN:
			if tutustu:
				c = c.lerp(Color("#ff8a20"), 0.8 + 0.2 * br)
			elif isi > 60.0:
				c = c.lerp(Color("#ff6a16"), (isi - 60.0) / 40.0 * 0.6)
		Tur.RUN:
			# plan 7.3: runlerin isiya gore parlamasi
			var g := clampf(isi / 100.0, 0.0, 1.0)
			if tutustu:
				g = 1.0
			c = r[0].lerp(c, 0.25 + 0.75 * g)
	return c

static func harf(tur: int, br: float) -> String:
	var g: Array = HARF[tur]
	return g[clampi(int(round(clampf(br, 0.0, 1.0) * (g.size() - 1))), 0, g.size() - 1)]

static func _s(a: Vector3, b: Vector3, r: float, tur: int, parlak := 0.0) -> Dictionary:
	return {"a": a, "b": b, "r": r, "tur": tur, "parlak": parlak}

# s: Sovalye (Alev Diyari) ya da MahzenSovalye; ikisinde de durum, adim, sarili, yon var.
# silahli: Golge Mahzeni (kilic + kalkan, sirtta odun yok); s.vurus_faz ve s.kalkan_faz okunur.
static func sovalye(s, silahli := false) -> Array:
	var u := []
	var sw := sin(s.adim)
	var egim := 0.0
	var sol_ayak := 0.0
	var sag_ayak := 0.0
	var sol_kol := 0.0
	var sag_kol := 0.0
	var kalca := 0.95
	var omuz := 1.42
	var bob := 0.0

	var kosu := false
	var sallanma := 0.0
	var bas_egim := 0.0
	match s.durum:
		"kosu":
			# Gercek kosu: one egik govde, genis adim, diz kaldirma, dirsekten bukuk kol sallama.
			# Bacaklar ayri fazda (asagida); govde bacaklar en acikken (ucus ani) en yuksekte.
			kosu = true
			egim = 0.34
			bob = absf(sw) * 0.11 - 0.035
			sol_kol = -sw * 0.5
			sag_kol = sw * 0.5
		"havada":
			egim = 0.07
			sol_ayak = 0.22
			sag_ayak = -0.10
			sol_kol = -0.22
			sag_kol = -0.18
			kalca = 1.02
		"atilma":
			egim = 0.36
			sol_ayak = 0.30
			sag_ayak = -0.30
			sol_kol = 0.28
			sag_kol = 0.28
			kalca = 0.86
			omuz = 1.30
		"vurus", "kalkan":
			# Golge Mahzeni: one adim atmis savas durusu; kollari asagida ayrica kurulur
			egim = 0.20
			sol_ayak = 0.26
			sag_ayak = -0.20
			kalca = 0.90
		"diz":
			# sersemleme (karar 18): ayni cokme, bas yana yalpalar ve one duser
			kalca = 0.50
			omuz = 0.98
			sol_ayak = 0.26
			sag_ayak = -0.10
			sol_kol = 0.18
			sag_kol = 0.18
			sallanma = sin(s.diz_kalan * 12.5) * 0.15
			bas_egim = 0.10
		"olum", "sersem":
			kalca = 0.50
			omuz = 0.98
			sol_ayak = 0.26
			sag_ayak = -0.10
			sol_kol = 0.18
			sag_kol = 0.18
		"zafer":
			sol_kol = -0.12
			sag_kol = -0.12
			bob = absf(sin(s.adim * 0.8)) * 0.05
		_:
			bob = sin(s.adim * 0.9) * 0.02
			sol_ayak = 0.05
			sag_ayak = -0.05

	kalca += bob
	omuz += bob
	var gogus := kalca + 0.26
	var bas := omuz + 0.10

	# --- bacaklar: ust, alt, cizme ---
	for i in 2:
		var ya := -0.11 if i == 0 else 0.11
		var ay := sol_ayak if i == 0 else sag_ayak
		var diz := Vector3(ya - 0.01 * signf(ya), ay * 0.5, kalca - 0.42)
		var ayak := Vector3(ya, ay, 0.11)
		if kosu:
			# faz: sin = ayagin onde/arkada olusu, cos > 0 = salinim (ayak yerden kalkik, one gelir)
			var faz: float = s.adim + (0.0 if i == 0 else PI)
			var ileri_ayak := sin(faz) * 0.56
			var kalk := maxf(0.0, cos(faz))
			# salinimda diz one ve yukari surulur, topuk kalcaya dogru katlanir
			diz = Vector3(ya - 0.01 * signf(ya), ileri_ayak * 0.5 + 0.30 * kalk + 0.04, kalca - 0.40 + 0.20 * kalk)
			ayak = Vector3(ya, ileri_ayak - 0.10 * kalk, 0.11 + 0.36 * kalk * kalk)
		u.append(_s(Vector3(ya, 0.0, kalca), diz, 0.088, Tur.ZIRH))
		u.append(_s(diz, ayak, 0.066, Tur.ZIRH))
		u.append(_s(ayak, ayak + Vector3(0.0, 0.10, -0.09), 0.085, Tur.KAYIS))
	# --- govde ---
	u.append(_s(Vector3(0.0, 0.0, kalca), Vector3(0.0, egim * 0.3, gogus), 0.150, Tur.ZIRH))
	u.append(_s(Vector3(-0.17, 0.0, kalca + 0.02), Vector3(0.17, 0.0, kalca + 0.02), 0.072, Tur.KAYIS))
	u.append(_s(Vector3(0.0, egim * 0.3, gogus), Vector3(0.0, egim * 0.55, omuz), 0.182, Tur.ZIRH))
	# --- omuzluklar ve kollar ---
	for i in 2:
		var ya2 := -1.0 if i == 0 else 1.0
		var kl := sol_kol if i == 0 else sag_kol
		u.append(_s(Vector3(0.15 * ya2, egim * 0.4, omuz - 0.02), Vector3(0.238 * ya2, egim * 0.28, omuz + 0.03), 0.106, Tur.ZIRH))
		if silahli:
			_silahli_kol(u, i, s, egim, omuz, kl, kosu)
			continue
		var dirsek := Vector3(0.228 * ya2, kl * 0.55, omuz - 0.27)
		var el := Vector3(0.222 * ya2, kl, omuz - 0.47)
		if kosu:
			# dirsekten ~90 derece bukuk: kol geride dirsek kalkar, onde el gogus hizasina cikar
			var ky := egim * 0.4
			dirsek = Vector3(0.24 * ya2, ky + kl * 0.42, omuz - 0.30 + 0.10 * maxf(0.0, -kl))
			el = Vector3(0.21 * ya2, dirsek.y + 0.24, omuz - 0.30 + 0.06 + 0.24 * maxf(0.0, kl))
		u.append(_s(Vector3(0.20 * ya2, egim * 0.4, omuz - 0.06), dirsek, 0.060, Tur.ZIRH))
		u.append(_s(dirsek, el, 0.053, Tur.ZIRH))
		u.append(_s(el, el + Vector3(0.0, 0.07, -0.08 if not kosu else 0.0), 0.068, Tur.KAYIS))
	# --- boyun, migfer, siper, tuy ---
	# sersemlemede (yalnizca 'diz'): bas yana yalpalar (sallanma) ve one duser (bas_egim)
	var bs := sallanma
	var be := bas_egim
	u.append(_s(Vector3(0.0, egim * 0.55, omuz), Vector3(bs * 0.5, egim * 0.58 + be * 0.5, bas), 0.068, Tur.KAYIS))
	u.append(_s(Vector3(bs * 0.5, egim * 0.58 + be * 0.5, bas), Vector3(bs, egim * 0.60 + be, bas + 0.17), 0.108, Tur.ZIRH))
	u.append(_s(Vector3(bs, egim * 0.60 + 0.085 + be, bas + 0.04), Vector3(bs, egim * 0.60 + 0.09 + be, bas + 0.11), 0.052, Tur.SIPER))
	u.append(_s(Vector3(bs, egim * 0.60 - 0.02 + be, bas + 0.19), Vector3(bs, egim * 0.60 - 0.12 + be, bas + 0.29), 0.046, Tur.TAKIM))
	u.append(_s(Vector3(bs, egim * 0.60 - 0.12 + be, bas + 0.29), Vector3(bs, egim * 0.60 - 0.26 + be, bas + 0.23), 0.034, Tur.TAKIM))
	# --- pelerin: uc serit, ayri dalgalarla ---
	var pel_arka := -0.36
	# kosuda sirt (pelerin ve odun baglantisi) one egilen govdeyle gider; diger pozlar eskisi gibi
	var sirt := egim * 0.5 if kosu else 0.0
	for i in 3:
		var ya3 := (i - 1) * 0.16
		var dalga := sin(s.adim * 1.6 + i * 1.1) * 0.05
		if kosu:
			# kosuda pelerin geriye savrulur: ucu kalkar, daralir, hizli dalgalanir.
			# Kamera sovalyeyi hep arkadan gordugu icin dar tutulur; bacak ve kollar gorunsun.
			dalga = sin(s.adim * 2.3 + i * 1.3) * 0.08
			u.append(_s(Vector3(ya3 * 0.8, sirt - 0.09, omuz + 0.02),
					Vector3(ya3 * 0.9, -0.70 + dalga, kalca + 0.08 + dalga), 0.080, Tur.PELERIN))
		else:
			u.append(_s(Vector3(ya3, sirt - 0.09, omuz + 0.02),
					Vector3(ya3 * 1.45, pel_arka + dalga, kalca - 0.40), 0.100, Tur.PELERIN))
	if silahli:
		return u
	# --- kutsal odun: sirtta yatay, runlu, iki kayisla bagli ---
	var oz := omuz - 0.19
	u.append(_s(Vector3(-0.34, sirt - 0.33, oz), Vector3(0.34, sirt - 0.33, oz + 0.03), 0.090, Tur.ODUN))
	u.append(_s(Vector3(-0.15, sirt - 0.36, oz + 0.01), Vector3(-0.04, sirt - 0.36, oz + 0.015), 0.048, Tur.RUN, 1.0))
	u.append(_s(Vector3(0.11, sirt - 0.36, oz + 0.02), Vector3(0.21, sirt - 0.36, oz + 0.025), 0.044, Tur.RUN, 1.0))
	u.append(_s(Vector3(-0.19, sirt - 0.30, oz + 0.02), Vector3(0.14, 0.10, kalca + 0.12), 0.040, Tur.KAYIS))
	u.append(_s(Vector3(0.19, sirt - 0.30, oz + 0.02), Vector3(-0.14, 0.10, kalca + 0.12), 0.040, Tur.KAYIS))
	return u

# Golge Mahzeni: i = 0 sol kol + kalkan, i = 1 sag kol + kilic.
# s.vurus_faz: 0 = savurma yok, 0..1 kalkis -> vurus -> toparlanma. s.kalkan_faz: 0..1 itis.
static func _silahli_kol(u: Array, i: int, s, egim: float, omuz: float, kl: float, kosu: bool) -> void:
	var ya := -1.0 if i == 0 else 1.0
	var omuz_n := Vector3(0.20 * ya, egim * 0.4, omuz - 0.06)
	var el := Vector3(0.25 * ya, 0.16 + kl * 0.35, omuz - 0.42)
	if kosu:
		el = Vector3(0.24 * ya, 0.20 + kl * 0.30, omuz - 0.32)
	var sersem: bool = s.durum == "sersem"
	if i == 1:
		# kilic: el ve namlu yonu
		var kd := Vector3(0.05, 0.62, -0.55).normalized()
		var f: float = s.vurus_faz
		if f > 0.0:
			var kalkis := Vector3(0.30, -0.06, omuz + 0.24)
			var kalkis_y := Vector3(-0.05, -0.30, 1.0).normalized()
			var vurus := Vector3(0.06, 0.52, omuz - 0.20)
			var vurus_y := Vector3(-0.30, 0.90, -0.30).normalized()
			if f < 0.35:
				var k := f / 0.35
				el = el.lerp(kalkis, k)
				kd = kd.lerp(kalkis_y, k).normalized()
			elif f < 0.6:
				var k2 := (f - 0.35) / 0.25
				el = kalkis.lerp(vurus, k2)
				kd = kalkis_y.lerp(vurus_y, k2).normalized()
			else:
				var k3 := (f - 0.6) / 0.4
				el = vurus.lerp(el, k3)
				kd = vurus_y.lerp(kd, k3).normalized()
		if sersem:
			el = Vector3(0.34, 0.12, 0.16)
			kd = Vector3(0.15, 0.98, -0.05).normalized()
		var dirsek := (omuz_n + el) * 0.5 + Vector3(0.07, -0.06, -0.04)
		u.append(_s(omuz_n, dirsek, 0.060, Tur.ZIRH))
		u.append(_s(dirsek, el, 0.053, Tur.ZIRH))
		u.append(_s(el - kd * 0.06, el + kd * 0.06, 0.064, Tur.KAYIS))
		# kabza, siper (yan yana), namlu
		var yan := Vector3(kd.y, -kd.x, 0.0).normalized() if absf(kd.z) < 0.95 else Vector3(1.0, 0.0, 0.0)
		var siper := el + kd * 0.12
		u.append(_s(siper - yan * 0.13, siper + yan * 0.13, 0.034, Tur.CELIK))
		u.append(_s(el + kd * 0.14, el + kd * 0.98, 0.038, Tur.CELIK, 0.35))
	else:
		# kalkan: sol kolda, yuzu one bakan basik bir oval
		var kf: float = s.kalkan_faz
		if kf > 0.0:
			var itis := Vector3(-0.08, 0.58, omuz - 0.22)
			var k4 := sin(clampf(kf, 0.0, 1.0) * PI)
			el = el.lerp(itis, k4)
		if sersem:
			el = Vector3(-0.32, 0.06, 0.24)
		var dirsek2 := (omuz_n + el) * 0.5 + Vector3(-0.07, -0.05, -0.04)
		u.append(_s(omuz_n, dirsek2, 0.060, Tur.ZIRH))
		u.append(_s(dirsek2, el, 0.053, Tur.ZIRH))
		var m := el + Vector3(-0.04, 0.10, 0.02)
		u.append(_s(m - Vector3(0.0, 0.0, 0.20), m + Vector3(0.0, 0.0, 0.20), 0.215, Tur.KALKAN))
		u.append(_s(m + Vector3(0.0, 0.05, -0.02), m + Vector3(0.0, 0.07, 0.02), 0.070, Tur.CELIK, 0.6))

# Golge Mahzeni golemi: iri, kambur tas govde (goril gibi), genis omuzlar, yere uzanan kalin
# kollar, omuzlarin arasina gomuk kucuk bas, iki parlayan goz ve govdede parlayan run catlaklari.
# g.durum: "devriye", "kovalama", "arama", "kukreme"; g.adim adim fazi; g.yavas_kalan > 0 kambur.
static func golem(g) -> Array:
	var u := []
	var sw := sin(g.adim)
	var kos: bool = g.durum == "kovalama"
	var kukre: bool = g.durum == "kukreme"
	var adim_boy := 0.40 if kos else 0.22
	var egim := _golem_egim(g)
	var bob := absf(sw) * (0.07 if kos else 0.04)
	var kalca := 0.78 + bob
	var gz := 1.60 + bob                 # gogus yuksekligi
	var ey := egim * 0.5                 # govdenin one egilmesi
	# bacaklar: kisa, kalin kutukler
	for i in 2:
		var ya := -0.26 if i == 0 else 0.26
		var faz: float = g.adim + (0.0 if i == 0 else PI)
		var ileri := sin(faz) * adim_boy
		var kalk := maxf(0.0, cos(faz)) * (0.20 if kos else 0.08)
		var diz := Vector3(ya * 1.15, ileri * 0.5 + 0.08, 0.42 + kalk)
		var ayak := Vector3(ya * 1.2, ileri, 0.14 + kalk * 0.6)
		u.append(_s(Vector3(ya, 0.0, kalca), diz, 0.21, Tur.TAS))
		u.append(_s(diz, ayak, 0.19, Tur.TAS))
		u.append(_s(ayak + Vector3(0.0, -0.08, -0.02), ayak + Vector3(0.0, 0.18, -0.04), 0.17, Tur.TAS))
	# govde: legen, karin, genis gogus, sirt kamburu
	u.append(_s(Vector3(-0.28, 0.0, kalca + 0.07), Vector3(0.28, 0.0, kalca + 0.07), 0.24, Tur.TAS))
	u.append(_s(Vector3(0.0, 0.0, kalca + 0.12), Vector3(0.0, ey * 0.8, 1.30 + bob), 0.38, Tur.TAS))
	u.append(_s(Vector3(-0.30, ey, gz), Vector3(0.30, ey, gz), 0.44, Tur.TAS))
	u.append(_s(Vector3(0.0, ey * 0.6 - 0.12, gz + 0.12), Vector3(0.0, ey * 0.8 - 0.04, gz + 0.26), 0.34, Tur.TAS))
	# parlayan run catlaklari: gogus capraz, karin
	u.append(_s(Vector3(-0.22, ey + 0.42, gz + 0.12), Vector3(0.06, ey + 0.44, gz - 0.10), 0.032, Tur.GOZ, 1.0))
	u.append(_s(Vector3(0.06, ey + 0.44, gz - 0.10), Vector3(0.20, ey + 0.42, gz - 0.02), 0.03, Tur.GOZ, 1.0))
	u.append(_s(Vector3(-0.05, ey * 0.8 + 0.37, 1.18 + bob), Vector3(0.07, ey * 0.8 + 0.37, 1.05 + bob), 0.028, Tur.GOZ, 1.0))
	for i in 2:
		var ya2 := -1.0 if i == 0 else 1.0
		var sal := (-sw if i == 0 else sw) * (0.42 if kos else 0.2)
		var omuz := Vector3(0.62 * ya2, ey, gz + 0.12)
		# omuz kayasi
		u.append(_s(Vector3(0.40 * ya2, ey, gz + 0.16), omuz + Vector3(0.06 * ya2, 0.0, 0.04), 0.30, Tur.TAS))
		var dirsek := Vector3(0.80 * ya2, ey + sal * 0.5, gz - 0.50)
		var yumruk := Vector3(0.76 * ya2, ey + sal + 0.16, 0.50)
		if kukre:
			# kukreme: kollar havada, yumruklar basin ustunde
			dirsek = Vector3(0.86 * ya2, ey + 0.12, gz + 0.38)
			yumruk = Vector3(0.62 * ya2, ey + 0.28, gz + 0.92)
		u.append(_s(omuz, dirsek, 0.21, Tur.TAS))
		u.append(_s(dirsek, yumruk, 0.22, Tur.TAS))
		u.append(_s(yumruk, yumruk + Vector3(0.0, 0.08, -0.08), 0.27, Tur.TAS))
		# omuz ve on kol catlagi
		u.append(_s(omuz + Vector3(-0.08 * ya2, 0.26, 0.10), omuz + Vector3(0.10 * ya2, 0.27, -0.06), 0.026, Tur.GOZ, 1.0))
	# bas: omuzlarin arasina gomuk, kucuk; iki parlayan goz
	var bas := Vector3(0.0, ey * 1.4 + 0.24, gz + 0.16 + (0.10 if kukre else 0.0))
	u.append(_s(bas, bas + Vector3(0.0, 0.02, 0.13), 0.18, Tur.TAS))
	for e in golem_gozleri(g):
		u.append(_s(e, e + Vector3(0.0, 0.01, 0.0), 0.055, Tur.GOZ, 1.0))
	return u

static func _golem_egim(g) -> float:
	var egim := 0.28 if g.durum == "kovalama" else 0.16
	if g.yavas_kalan > 0.0:
		egim += 0.16
	return egim

# Golem gozlerinin yerel konumlari (karanlikta yalnizca bunlar cizilir). golem() ile ayni bas.
static func golem_gozleri(g) -> Array:
	var sw := sin(g.adim)
	var kos: bool = g.durum == "kovalama"
	var ey := _golem_egim(g) * 0.5
	var bob := absf(sw) * (0.07 if kos else 0.04)
	var gz := 1.60 + bob + (0.10 if g.durum == "kukreme" else 0.0)
	var y := ey * 1.4 + 0.24 + 0.16
	return [Vector3(-0.085, y, gz + 0.24), Vector3(0.085, y, gz + 0.24)]

# r: Ruh (Alev Diyari) ya da MahzenRuh; ikisinde de faz, durum, tasiyor var.
static func ruh(r) -> Array:
	var u := []
	var d1 := sin(r.faz * 2.2)
	var d2 := sin(r.faz * 2.2 + 1.0)
	var d3 := sin(r.faz * 2.2 + 2.0)
	var kol := -0.08
	var el_ic := 0.26      # elin yan konumu
	var el_z := 0.17       # elin yuksekligi
	var one := 0.0         # bas ve ust govde one egikligi
	if r.durum == "sondurme":
		kol = 0.32
	elif r.durum == "kurtarma":
		# odunu avuclarina alir: kol sondurmeden alcak, eller ice ve asagi, bas one
		# sondurmeden ayri okunsun (Rev2): eller ortada, alcakta, avuc avuca; govde belirgin one egik
		kol = 0.22
		el_ic = 0.08
		el_z = 0.04
		one = 0.22
	elif r.durum == "ucus":
		kol = -0.2
	# bas, sac
	u.append(_s(Vector3(0.0, one * 0.5, 0.46), Vector3(0.0, one, 0.58), 0.094, Tur.RUH))
	u.append(_s(Vector3(0.0, -0.05 + one, 0.57), Vector3(0.0, -0.12 + d1 * 0.03 + one, 0.26), 0.072, Tur.RUH))
	u.append(_s(Vector3(-0.08, 0.01 + one, 0.55), Vector3(-0.15, -0.03 + one, 0.30), 0.046, Tur.RUH))
	u.append(_s(Vector3(0.08, 0.01 + one, 0.55), Vector3(0.15, -0.03 + one, 0.30), 0.046, Tur.RUH))
	# govde
	u.append(_s(Vector3(0.0, 0.0, 0.40), Vector3(0.0, one * 0.5, 0.47), 0.074, Tur.RUH))
	u.append(_s(Vector3(0.0, 0.0, 0.26), Vector3(0.0, 0.0, 0.42), 0.134, Tur.RUH))
	u.append(_s(Vector3(0.0, 0.0, 0.12), Vector3(0.0, 0.0, 0.26), 0.104, Tur.RUH))
	# kollar ve eller
	for i in 2:
		var ya := -1.0 if i == 0 else 1.0
		u.append(_s(Vector3(0.12 * ya, 0.0, 0.38), Vector3(0.21 * ya, kol * 0.6, 0.27), 0.046, Tur.RUH))
		u.append(_s(Vector3(0.21 * ya, kol * 0.6, 0.27), Vector3(el_ic * ya, kol, el_z), 0.038, Tur.RUH))
		u.append(_s(Vector3(el_ic * ya, kol, el_z), Vector3((el_ic + 0.01) * ya, kol + 0.05, el_z - 0.05), 0.050, Tur.RUH))
	# belden asagisi duman gibi incelen kuyruk + iki serit
	u.append(_s(Vector3(0.0, 0.0, 0.12), Vector3(d1 * 0.10, 0.0, -0.15), 0.112, Tur.RUH))
	u.append(_s(Vector3(d1 * 0.10, 0.0, -0.15), Vector3(d2 * 0.20, 0.0, -0.43), 0.082, Tur.RUH))
	u.append(_s(Vector3(d2 * 0.20, 0.0, -0.43), Vector3(d3 * 0.28, 0.0, -0.70), 0.048, Tur.RUH))
	u.append(_s(Vector3(-0.10, 0.0, 0.06), Vector3(-0.20 + d2 * 0.14, -0.04, -0.38), 0.034, Tur.RUH))
	u.append(_s(Vector3(0.10, 0.0, 0.06), Vector3(0.20 + d3 * 0.14, -0.04, -0.34), 0.034, Tur.RUH))
	return u
