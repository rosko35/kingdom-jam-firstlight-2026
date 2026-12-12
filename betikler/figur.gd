class_name Figur
extends RefCounted

# Karakterler ASCII hucresine serpilen bir iskeletten cizilir.
# Uzuv noktalari metre, karakterin ayak altina gore: (yan, ileri, yukseklik).
# GORSEL_YON 8: koyu kutle + dar, cok parlak kenar isigi.
# Sovalyede kilic ve kalkan YOK; kutsal odun sirtinda bagli (takim karari).

enum Tur { PELERIN, ZIRH, ODUN, RUH, TAKIM, KAYIS, SIPER, RUN }

const RAMPA := {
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

static func sovalye(s: Sovalye) -> Array:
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
		"olum":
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
			var faz := s.adim + (0.0 if i == 0 else PI)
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
	# --- kutsal odun: sirtta yatay, runlu, iki kayisla bagli ---
	var oz := omuz - 0.19
	u.append(_s(Vector3(-0.34, sirt - 0.33, oz), Vector3(0.34, sirt - 0.33, oz + 0.03), 0.090, Tur.ODUN))
	u.append(_s(Vector3(-0.15, sirt - 0.36, oz + 0.01), Vector3(-0.04, sirt - 0.36, oz + 0.015), 0.048, Tur.RUN, 1.0))
	u.append(_s(Vector3(0.11, sirt - 0.36, oz + 0.02), Vector3(0.21, sirt - 0.36, oz + 0.025), 0.044, Tur.RUN, 1.0))
	u.append(_s(Vector3(-0.19, sirt - 0.30, oz + 0.02), Vector3(0.14, 0.10, kalca + 0.12), 0.040, Tur.KAYIS))
	u.append(_s(Vector3(0.19, sirt - 0.30, oz + 0.02), Vector3(-0.14, 0.10, kalca + 0.12), 0.040, Tur.KAYIS))
	return u

static func ruh(r: Ruh) -> Array:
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
