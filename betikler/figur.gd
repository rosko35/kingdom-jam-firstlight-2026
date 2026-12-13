class_name Figur
extends RefCounted

# Karakterler ASCII hucresine serpilen bir iskeletten cizilir.
# Uzuv noktalari metre, karakterin ayak altina gore: (yan, ileri, yukseklik).
# GORSEL_YON 8: koyu kutle + dar, cok parlak kenar isigi.
# Alev Diyari: sovalyede kilic ve kalkan YOK; kutsal odun sirtinda bagli (takim karari).
# Golge Mahzeni: sovalye(s, true) = odun yok, sag elde kilic, sol kolda kalkan; golem(g) bu oyunun.

enum Tur { PELERIN, ZIRH, ODUN, RUH, TAKIM, KAYIS, SIPER, RUN, CELIK, KALKAN, TAS, GOZ, ALTIN, CUPPE, KEMIK, RUHATESI, YEMRUH, ZINCIR, TEN, KIZIL }

const RAMPA := {
	# Hayat Kosusu kadin es (Kaan'in tasarimi, 13 Aralik): ten ve kizil sac (enum sonunda; diger figurler degismez)
	Tur.TEN: ["#2a1810", "#6a4230", "#a87050", "#d8a07c", "#f6d2b4"],
	Tur.KIZIL: ["#1c0804", "#4e160a", "#8e3212", "#c8581e", "#f09848"],
	# Ruh yiyen buyucu (Kaan'in tarifi, 13 Aralik)
	Tur.CUPPE: ["#140e1c", "#2f2241", "#503a6a", "#7a5e9e", "#b69fd8"],
	Tur.KEMIK: ["#2d2720", "#675a4a", "#a6977e", "#d9ceb5", "#fbf6ea"],
	Tur.RUHATESI: ["#03140f", "#0b4a38", "#1fa67a", "#6affc8", "#e8fff6"],
	Tur.YEMRUH: ["#0a1418", "#24505c", "#5aa8b8", "#bff4fa", "#ffffff"],
	Tur.ZINCIR: ["#060607", "#1c1d22", "#3c3e46", "#6e717c", "#b4b8c4"],
	Tur.ALTIN: ["#1a0e02", "#5a3a08", "#c08a1a", "#ffd23a", "#fff8d0"],   # Son Savas: guclu kilic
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
	Tur.TEN: [".", ":", ";", "o", "O"],
	Tur.KIZIL: [":", ";", "=", "|", "#", "@"],
	Tur.CUPPE: [".", ",", ":", ";", "i", "|", "!", "l"],
	Tur.KEMIK: [".", ":", "-", "=", "+", "#", "%"],
	Tur.RUHATESI: [".", "+", "*", "#", "@"],
	Tur.YEMRUH: [".", ":", ";", "~", "*", "%", "@"],
	Tur.ZINCIR: [".", "o", "O", "0", "8"],
	Tur.CELIK: [".", ":", "-", "=", "|", "#"],
	Tur.ALTIN: [":", "=", "|", "#", "@"],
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
# savas = true: yalniz Son Savas (savas_katmani): takim renginde omuzluk / gogus plakasi / buyuk migfer tuyu
# (ust uste binen iki sovalye pelerine bakmadan ayirt edilsin; yer tutucu - Kaan'a haber), son pozlar
# (zafer, olum: savas_son_pozu). Varsayilan false: Alev Diyari ve Golge Mahzeni figurleri degismez.
static func sovalye(s, silahli := false, savas := false) -> Array:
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
	# Son Savas ek poz ayarlari (varsayilanlari eski sabitler: diger oyunlarin figuru degismez)
	var ayak_yan := 0.11
	var diz_ileri := 0.0
	var adim_boyu := 0.56
	var burulma := 0.0       # ust govdenin dikey eksende donusu (rad, + sag omuz one)
	var ezil := 1.0          # dikey olcek (squash < 1 < stretch)
	var uzat := 1.0          # ileri olcek
	var yan_egim := 0.0      # yana yatma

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
		"sendeleme":
			# Son Savas: darbe yiyip geriye sendeleme
			egim = -0.16
			sol_ayak = -0.28
			sag_ayak = 0.18
			kalca = 0.90
			omuz = 1.38
		"karistirma":
			# Son Savas: sunagin basinda one egik, kilicla runu muhurler
			egim = 0.24
			sol_ayak = 0.18
			sag_ayak = -0.12
			kalca = 0.92
			bob = sin(s.adim * 0.9) * 0.02
		"zafer":
			sol_kol = -0.12
			sag_kol = -0.12
			bob = absf(sin(s.adim * 0.8)) * 0.05
		_:
			bob = sin(s.adim * 0.9) * 0.02
			sol_ayak = 0.05
			sag_ayak = -0.05

	# Son Savas duello pozlari (hizli tempo taslagi): yalnizca silahli figurde ve bu durum adlarinda
	var sv: Dictionary = savas_pozu(s) if silahli else {}
	if savas and sv.is_empty():
		sv = savas_son_pozu(s)
	if not sv.is_empty():
		egim = sv["egim"]
		sol_ayak = sv["sol"]
		sag_ayak = sv["sag"]
		sol_kol = sv.get("sol_kol", 0.0)
		sag_kol = sv.get("sag_kol", 0.0)
		kalca = sv["kalca"]
		omuz = sv["omuz"]
		bob = sv.get("bob", 0.0)
		kosu = sv.get("kosu", false)
		ayak_yan = sv.get("ayak_yan", 0.11)
		diz_ileri = sv.get("diz_ileri", 0.0)
		adim_boyu = sv.get("adim_boyu", 0.56)
		burulma = sv.get("burulma", 0.0)
		ezil = sv.get("ezil", 1.0)
		uzat = sv.get("uzat", 1.0)
		yan_egim = sv.get("yan_egim", 0.0)
		bas_egim = sv.get("bas_egim", bas_egim)
	kalca += bob
	omuz += bob
	var gogus := kalca + 0.26
	var bas := omuz + 0.10

	# --- bacaklar: uyluk, sivri dizlik, asagi genisleyen baldir zirhi, sivri burunlu cizme ---
	for i in 2:
		var ya := -ayak_yan if i == 0 else ayak_yan
		var ay := sol_ayak if i == 0 else sag_ayak
		var diz := Vector3(ya - 0.01 * signf(ya), ay * 0.5 + diz_ileri, kalca - 0.42)
		var ayak := Vector3(ya, ay, 0.11)
		if kosu:
			# faz: sin = ayagin onde/arkada olusu, cos > 0 = salinim (ayak yerden kalkik, one gelir)
			var faz: float = s.adim + (0.0 if i == 0 else PI)
			var ileri_ayak := sin(faz) * adim_boyu
			var kalk := maxf(0.0, cos(faz))
			# salinimda diz one ve yukari surulur, topuk kalcaya dogru katlanir
			diz = Vector3(ya - 0.01 * signf(ya), ileri_ayak * 0.5 + 0.30 * kalk + 0.04, kalca - 0.40 + 0.20 * kalk)
			ayak = Vector3(ya, ileri_ayak - 0.10 * kalk, 0.11 + 0.36 * kalk * kalk)
		u.append(_k(Vector3(ya, 0.0, kalca), diz, 0.096, 0.068, Tur.ZIRH))
		u.append(_k(diz + Vector3(0.0, -0.01, 0.0), diz + Vector3(0.0, 0.085, 0.035), 0.076, 0.020, Tur.ZIRH))
		u.append(_k(diz, ayak, 0.058, 0.078, Tur.ZIRH))
		u.append(_k(ayak + Vector3(0.0, -0.05, -0.01), ayak + Vector3(0.0, 0.13, -0.09), 0.086, 0.030, Tur.KAYIS))
	# --- govde: asagi acilan etek plakalari, dar bel, V gogus ---
	u.append(_k(Vector3(0.0, egim * 0.10, kalca - 0.13), Vector3(0.0, egim * 0.20, kalca + 0.08), 0.155, 0.110, Tur.ZIRH))
	u.append(_s(Vector3(-0.15, egim * 0.18, kalca + 0.06), Vector3(0.15, egim * 0.18, kalca + 0.06), 0.052, Tur.KAYIS))
	u.append(_k(Vector3(0.0, egim * 0.20, kalca + 0.06), Vector3(0.0, egim * 0.55, omuz - 0.04), 0.104, 0.200, Tur.ZIRH))
	if savas:
		# takim renginde gogus plakasi (Son Savas: ust uste binen iki sovalye pelerine bakmadan ayirt edilsin)
		u.append(_s(Vector3(-0.13, egim * 0.3 + 0.11, gogus + 0.05), Vector3(0.13, egim * 0.3 + 0.11, gogus + 0.05),
				0.085, Tur.TAKIM, 0.35))
	# --- omuzluklar (asagi sarkan plaka + kisa sivri ust kenar) ve kollar ---
	for i in 2:
		var ya2 := -1.0 if i == 0 else 1.0
		var kl := sol_kol if i == 0 else sag_kol
		u.append(_k(Vector3(0.13 * ya2, egim * 0.42, omuz + 0.02), Vector3(0.265 * ya2, egim * 0.30, omuz - 0.12), 0.112, 0.066,
				Tur.TAKIM if savas else Tur.ZIRH, 0.3 if savas else 0.0))
		u.append(_k(Vector3(0.19 * ya2, egim * 0.38, omuz + 0.03), Vector3(0.245 * ya2, egim * 0.34, omuz + 0.10), 0.040, 0.008, Tur.ZIRH))
		if silahli:
			_silahli_kol(u, i, s, egim, omuz, kl, kosu, sv)
			continue
		var dirsek := Vector3(0.228 * ya2, kl * 0.55, omuz - 0.27)
		var el := Vector3(0.222 * ya2, kl, omuz - 0.47)
		if kosu:
			# dirsekten ~90 derece bukuk: kol geride dirsek kalkar, onde el gogus hizasina cikar
			var ky := egim * 0.4
			dirsek = Vector3(0.24 * ya2, ky + kl * 0.42, omuz - 0.30 + 0.10 * maxf(0.0, -kl))
			el = Vector3(0.21 * ya2, dirsek.y + 0.24, omuz - 0.30 + 0.06 + 0.24 * maxf(0.0, kl))
		u.append(_k(Vector3(0.20 * ya2, egim * 0.4, omuz - 0.06), dirsek, 0.062, 0.050, Tur.ZIRH))
		u.append(_k(dirsek, el, 0.048, 0.066, Tur.ZIRH))
		u.append(_k(el, el + Vector3(0.0, 0.07, -0.08 if not kosu else 0.0), 0.058, 0.038, Tur.KAYIS))
	# --- yaka zirhi ve sivri vizorlu migfer ---
	# sersemlemede (yalnizca 'diz'): bas yana yalpalar (sallanma) ve one duser (bas_egim)
	var bs := sallanma
	var be := bas_egim
	var hy := egim * 0.60 + be
	var pr := _pelerin_ruzgar(s)
	var rz: Vector3 = pr["w"]
	u.append(_k(Vector3(0.0, egim * 0.55, omuz - 0.03), Vector3(bs * 0.5, egim * 0.58 + be * 0.5, bas), 0.112, 0.084, Tur.ZIRH))
	u.append(_k(Vector3(bs * 0.5, egim * 0.58 + be * 0.5, bas + 0.03), Vector3(bs, hy - 0.07, bas + 0.21), 0.128, 0.100, Tur.ZIRH))
	u.append(_k(Vector3(bs, hy + 0.02, bas + 0.10), Vector3(bs, hy + 0.29, bas + 0.05), 0.106, 0.020, Tur.ZIRH))
	# vizorun ust sirti altin: sivri burun her acidan okunur
	var sirt_c := _k(Vector3(bs, hy + 0.05, bas + 0.17), Vector3(bs, hy + 0.28, bas + 0.07), 0.024, 0.010, Tur.ZIRH, 0.6)
	sirt_c["on"] = 0.03
	u.append(sirt_c)
	var yarik := _s(Vector3(bs - 0.075, hy + 0.16, bas + 0.12), Vector3(bs + 0.075, hy + 0.16, bas + 0.12), 0.020, Tur.SIPER)
	yarik["on"] = 0.08
	u.append(yarik)
	# tepede kisa takim rengi sorguc: geriye yatik, pelerinle ayni ruzgarla savrulur
	var tepe := Vector3(bs, hy - 0.04, bas + 0.29)
	var tuy_k := 1.45 if savas else 1.0     # Son Savas: sorguc daha kalin, parlak (takim rengi)
	u.append(_k(tepe, tepe + Vector3(rz.x * 0.10, -0.17 + rz.y * 0.10, -0.03 + rz.z * 0.08), 0.050 * tuy_k, 0.012 * tuy_k,
			Tur.TAKIM, 0.5 if savas else 0.3))
	# --- pelerin: yirtik uclu dort dil; sovalyenin hareketini geriden izler ---
	# kosuda sirt (pelerin ve odun baglantisi) one egilen govdeyle gider; diger pozlar eskisi gibi
	var sirt := egim * 0.5 if kosu else 0.0
	_pelerin(u, pr, sirt, omuz)
	if silahli:
		if burulma != 0.0 or ezil != 1.0 or uzat != 1.0 or yan_egim != 0.0:
			_govde_donustur(u, kalca, burulma, ezil, uzat, yan_egim)
		return u
	# --- kutsal odun: sirtta yatay, runlu, iki kayisla bagli ---
	var oz := omuz - 0.19
	u.append(_s(Vector3(-0.34, sirt - 0.33, oz), Vector3(0.34, sirt - 0.33, oz + 0.03), 0.090, Tur.ODUN))
	u.append(_s(Vector3(-0.15, sirt - 0.36, oz + 0.01), Vector3(-0.04, sirt - 0.36, oz + 0.015), 0.048, Tur.RUN, 1.0))
	u.append(_s(Vector3(0.11, sirt - 0.36, oz + 0.02), Vector3(0.21, sirt - 0.36, oz + 0.025), 0.044, Tur.RUN, 1.0))
	u.append(_s(Vector3(-0.19, sirt - 0.30, oz + 0.02), Vector3(0.14, 0.10, kalca + 0.12), 0.040, Tur.KAYIS))
	u.append(_s(Vector3(0.19, sirt - 0.30, oz + 0.02), Vector3(-0.14, 0.10, kalca + 0.12), 0.040, Tur.KAYIS))
	return u

# Sivrilen uzuv: a ucunda yaricap r, b ucunda rb (karakter katmani aradaki yaricapi dogrusal gecirir).
static func _k(a: Vector3, b: Vector3, r: float, rb: float, tur: int, parlak := 0.0) -> Dictionary:
	return {"a": a, "b": b, "r": r, "rb": rb, "tur": tur, "parlak": parlak}

# --- Pelerin ---------------------------------------------------------------
# Yirtik uclu dort dil. Her sovalyede bir "ruzgar" vektoru (yerel: x yan, y ileri, z yukari) yay-sonumleyici
# ile hedefine gider: kosuda geriye savrulup kalkar, yana kayista ve donuste (dans, savurma) disa acilir,
# durunca hafifce asip oturur. Durum sovalyenin meta verisinde (_pelerin) durur; pozlar ve sureler degismez.
static var pelerin_dt := -1.0        # >= 0: sabit zaman adimi (dokum/test); < 0: gercek saat
# [ust x, boy (m), dalga fazi]; boylar farkli: uc yirtik gorunur
const _PEL_DIL := [[-0.165, 0.80, 0.0], [-0.055, 0.96, 1.7], [0.055, 0.72, 3.1], [0.165, 0.88, 4.6]]
const _PEL_YAY := 38.0               # yay sertligi
const _PEL_SONUM := 7.5              # sonum (biraz az: durunca bir kez asar)

static func _pelerin_ruzgar(s) -> Dictionary:
	var simdi := Time.get_ticks_usec() * 0.000001
	var gu = s.get("u")
	var gv = s.get("v")
	var gy = s.get("yon")
	var u0: float = gu if gu != null else 0.0
	var v0: float = gv if gv != null else 0.0
	var y0: float = gy if gy != null else 0.0
	if not s.has_meta("_pelerin"):
		s.set_meta("_pelerin", {"t": simdi, "u": u0, "v": v0, "yon": y0, "w": Vector3.ZERO,
				"wh": Vector3.ZERO, "faz": 0.0, "hiz": 0.0})
	var d: Dictionary = s.get_meta("_pelerin")
	var dt: float = pelerin_dt if pelerin_dt >= 0.0 else simdi - float(d["t"])
	d["t"] = simdi
	dt = clampf(dt, 0.0, 0.1)
	if dt > 0.0001:
		var du: float = u0 - float(d["u"])
		var dv: float = v0 - float(d["v"])
		if du * du + dv * dv > 4.0:
			du = 0.0      # isinlanma (yeniden dogma): pelerin savrulmasin
			dv = 0.0
		var don: float = wrapf(y0 - float(d["yon"]), -PI, PI) / dt
		var f := Vector2(cos(y0), sin(y0))
		var p := Vector2(-f.y, f.x)
		var ileri := (du * f.x + dv * f.y) / dt
		var yan := (du * p.x + dv * p.y) / dt
		var hiz := clampf(Vector2(ileri, yan).length(), 0.0, 8.0)
		var hedef := Vector3(clampf(-yan * 0.10 - don * 0.07, -0.7, 0.7),
				-clampf(ileri, -2.0, 8.0) * 0.14 - absf(don) * 0.04,
				hiz * 0.08 + absf(don) * 0.03)
		var w: Vector3 = d["w"]
		var wh: Vector3 = d["wh"]
		wh += ((hedef - w) * _PEL_YAY - wh * _PEL_SONUM) * dt
		w += wh * dt
		d["w"] = w
		d["wh"] = wh
		d["hiz"] = lerpf(float(d["hiz"]), hiz, 1.0 - exp(-dt * 6.0))
		d["faz"] = float(d["faz"]) + dt * (2.2 + float(d["hiz"]) * 1.6)
	d["u"] = u0
	d["v"] = v0
	d["yon"] = y0
	return d

static func _pelerin(u: Array, d: Dictionary, sirt: float, omuz: float) -> void:
	var w: Vector3 = d["w"]
	var faz: float = d["faz"]
	var dalga := 0.05 + 0.09 * clampf(float(d["hiz"]) / 5.0, 0.0, 1.0)
	# omuzlarin arkasinda yaka: dillerin ust kismini tek kumas gibi baglar
	u.append(_k(Vector3(-0.19, sirt - 0.12, omuz + 0.01), Vector3(0.19, sirt - 0.12, omuz + 0.01), 0.072, 0.072, Tur.PELERIN))
	var yar := [0.095, 0.082, 0.056, 0.012]
	for dil in _PEL_DIL:
		var x0: float = dil[0]
		var parca: float = float(dil[1]) / 3.0
		var nokta := Vector3(x0, sirt - 0.13, omuz - 0.02)
		for j in 3:
			var k := float(j + 1) / 3.0
			var dal: float = sin(faz * 2.0 - j * 1.25 + float(dil[2])) * dalga * k
			var yon := Vector3(x0 * 0.55 + dal, -0.20, -1.0) + w * (0.35 + 0.65 * k)
			yon.z += cos(faz * 2.0 - j * 1.25 + float(dil[2])) * dalga * 0.5 * k
			yon.y = minf(yon.y, -0.08)       # pelerin daima sirtta: govdenin icine girmez
			var sonraki := nokta + yon.normalized() * parca
			u.append(_k(nokta, sonraki, yar[j], yar[j + 1], Tur.PELERIN))
			nokta = sonraki

# Golge Mahzeni: i = 0 sol kol + kalkan, i = 1 sag kol + kilic.
# s.vurus_faz: 0 = savurma yok, 0..1 kalkis -> vurus -> toparlanma. s.kalkan_faz: 0..1 itis.
static func _silahli_kol(u: Array, i: int, s, egim: float, omuz: float, kl: float, kosu: bool,
		sv: Dictionary = {}) -> void:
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
		# Son Savas pozlari (s.durum; Golge Mahzeni bu durumlari kullanmaz)
		match s.durum:
			"karistirma":
				# Son Savas muhurleme (12 Aralik): kilic iki elle tutulmus gibi yukarida, ucu asagi;
				# Carpi'da sunaktaki rune saplanir (karistirma_faz 1 -> 0 geri kalkar)
				var kf = s.get("karistirma_faz")
				var vur: float = clampf(kf if kf != null else 0.0, 0.0, 1.0)
				var dur := vur * vur
				el = Vector3(0.10, 0.36 + 0.10 * dur, omuz + 0.12 - 0.46 * dur + 0.02 * sin(s.adim))
				kd = Vector3(0.0, 0.22 + 0.25 * dur, -1.0).normalized()
			"zafer":
				# kilic basin ustunde
				el = Vector3(0.20, 0.06, omuz + 0.50 + absf(sin(s.adim * 0.8)) * 0.04)
				kd = Vector3(0.0, 0.12, 1.0).normalized()
			"sendeleme":
				el = Vector3(0.36, -0.10, omuz - 0.25)
				kd = Vector3(0.4, 0.3, 0.7).normalized()
			"olum":
				el = Vector3(0.38, 0.20, 0.12)
				kd = Vector3(0.3, 0.95, -0.05).normalized()
		if sv.has("el"):
			# Son Savas duello pozu (savas_pozu): el omuza gore, titreme yuk hazirken
			el = (sv["el"] as Vector3) + Vector3(0.0, 0.0, omuz)
			kd = (sv["kd"] as Vector3).normalized()
			var tr = s.get("titre")
			if tr != null:
				el.x += tr
				el.z += tr * 0.6
		var dirsek := (omuz_n + el) * 0.5 + Vector3(0.07, -0.06, -0.04)
		u.append(_k(omuz_n, dirsek, 0.062, 0.050, Tur.ZIRH))
		u.append(_k(dirsek, el, 0.048, 0.066, Tur.ZIRH))
		u.append(_s(el - kd * 0.06, el + kd * 0.06, 0.062, Tur.KAYIS))
		# kabza, siper (yan yana), namlu
		var yan := Vector3(kd.y, -kd.x, 0.0).normalized() if absf(kd.z) < 0.95 else Vector3(1.0, 0.0, 0.0)
		var siper := el + kd * 0.12
		u.append(_s(siper - yan * 0.13, siper + yan * 0.13, 0.034, Tur.CELIK))
		# Son Savas guclu kilici: altin, parlak namlu (s.guclu yoksa normal celik)
		# Son Savas: kilic_isik 1 = yuklu (kor gibi parlar), 2 = bag hamlesi (takim renginde, uzun)
		var isik = s.get("kilic_isik")
		var namlu: Dictionary
		if isik == 2:
			namlu = _k(el + kd * 0.14, el + kd * 1.16, 0.052, 0.014, Tur.TAKIM, 1.0)
		elif isik == 1:
			namlu = _k(el + kd * 0.14, el + kd * 1.04, 0.050, 0.012, Tur.RUN, 1.0)
		elif s.get("guclu") == true:
			namlu = _k(el + kd * 0.14, el + kd * 1.04, 0.048, 0.012, Tur.ALTIN, 0.8)
		else:
			namlu = _k(el + kd * 0.14, el + kd * 0.98, 0.042, 0.010, Tur.CELIK, 0.35)
		namlu["kilic"] = true      # kilic izi icin (karakter katmani namlunun ucunu izler)
		u.append(namlu)
	else:
		# kalkan: sol kolda, yuzu one bakan basik bir oval
		var kf: float = s.kalkan_faz
		if kf > 0.0:
			var itis := Vector3(-0.08, 0.58, omuz - 0.22)
			var k4 := sin(clampf(kf, 0.0, 1.0) * PI)
			el = el.lerp(itis, k4)
		if sersem:
			el = Vector3(-0.32, 0.06, 0.24)
		if sv.has("kalkan"):
			el = (sv["kalkan"] as Vector3) + Vector3(0.0, 0.0, omuz)
		var dirsek2 := (omuz_n + el) * 0.5 + Vector3(-0.07, -0.05, -0.04)
		u.append(_k(omuz_n, dirsek2, 0.062, 0.050, Tur.ZIRH))
		u.append(_k(dirsek2, el, 0.048, 0.066, Tur.ZIRH))
		var m := el + Vector3(-0.04, 0.10, 0.02)
		# kalkan: ust kenari genis, alti sivri (heater). Son Savas parry: kalkan yuzu parlar
		u.append(_k(m + Vector3(0.0, 0.0, 0.17), m - Vector3(0.0, 0.0, 0.24), 0.205, 0.030, Tur.KALKAN,
				0.7 if s.durum == "parry" else 0.0))
		u.append(_s(m + Vector3(0.0, 0.05, -0.02), m + Vector3(0.0, 0.07, 0.02), 0.070, Tur.CELIK, 0.6))

# ---------------------------------------------------------------------------
# Son Savas duello pozlari (12 Aralik hizli tempo taslagi; yer tutucu, Kaan yeniden cizer).
# Bos sozluk = bu durum Son Savas'in degil (Alev Diyari / Golge Mahzeni figurleri degismez).
# Anahtarlar: govde (egim, sol, sag, kalca, omuz, ayak_yan, diz_ileri, burulma, ezil, uzat, yan_egim,
# kosu, adim_boyu, bob, sol_kol, sag_kol) ve kollar (el = kilic eli, kd = namlu yonu, kalkan = kalkan eli;
# z'ler omuza gore). Burulma ve ezilme govde_donustur ile kollara ve kilica da uygulanir.
# ---------------------------------------------------------------------------

const _DURUS := {"egim": 0.16, "sol": 0.26, "sag": -0.22, "kalca": 0.84, "omuz": 1.36, "ayak_yan": 0.17,
	"diz_ileri": 0.10, "burulma": -0.22, "ezil": 1.0, "uzat": 1.0, "yan_egim": 0.0,
	"el": Vector3(0.22, 0.32, -0.28), "kd": Vector3(-0.25, 0.80, 0.45), "kalkan": Vector3(-0.24, 0.30, -0.26)}
# hafif vurus: gerilme -> savurma -> takip -> durus
const _HAFIF := [
	[0.0, _DURUS],
	[0.30, {"egim": 0.04, "sol": 0.30, "sag": -0.26, "kalca": 0.80, "omuz": 1.34, "ayak_yan": 0.18,
		"diz_ileri": 0.12, "burulma": -0.85, "ezil": 0.95, "uzat": 1.0, "yan_egim": -0.06,
		"el": Vector3(0.30, -0.06, 0.12), "kd": Vector3(0.30, -0.40, 0.85), "kalkan": Vector3(-0.18, 0.42, -0.20)}],
	[0.46, {"egim": 0.46, "sol": 0.54, "sag": -0.38, "kalca": 0.74, "omuz": 1.30, "ayak_yan": 0.18,
		"diz_ileri": 0.16, "burulma": 0.55, "ezil": 0.93, "uzat": 1.16, "yan_egim": 0.03,
		"el": Vector3(0.36, 0.58, -0.10), "kd": Vector3(-0.20, 0.95, -0.10), "kalkan": Vector3(-0.30, 0.02, -0.36)}],
	[0.75, {"egim": 0.30, "sol": 0.46, "sag": -0.32, "kalca": 0.77, "omuz": 1.32, "ayak_yan": 0.18,
		"diz_ileri": 0.14, "burulma": 0.90, "ezil": 0.97, "uzat": 1.05, "yan_egim": 0.02,
		"el": Vector3(-0.10, 0.40, -0.30), "kd": Vector3(-0.60, -0.20, -0.60), "kalkan": Vector3(-0.32, -0.08, -0.38)}],
	[1.0, _DURUS]]
const _YUK := {"egim": 0.02, "sol": 0.38, "sag": -0.36, "kalca": 0.74, "omuz": 1.28, "ayak_yan": 0.21,
	"diz_ileri": 0.16, "burulma": -1.0, "ezil": 0.92, "uzat": 1.0, "yan_egim": -0.06,
	"el": Vector3(0.26, -0.24, 0.42), "kd": Vector3(0.05, -0.50, 0.86), "kalkan": Vector3(-0.20, 0.40, -0.18)}
# agir vurus: yuk -> tepe -> buyuk yayla inis (ezilme) -> alcakta kalis -> durus
const _AGIR := [
	[0.0, _YUK],
	[0.25, {"egim": 0.12, "sol": 0.40, "sag": -0.34, "kalca": 0.84, "omuz": 1.40, "ayak_yan": 0.20,
		"diz_ileri": 0.10, "burulma": -0.35, "ezil": 1.08, "uzat": 0.96, "yan_egim": -0.02,
		"el": Vector3(0.14, 0.04, 0.38), "kd": Vector3(0.0, -0.30, 0.95), "kalkan": Vector3(-0.26, 0.25, -0.25)}],
	[0.48, {"egim": 0.66, "sol": 0.62, "sag": -0.42, "kalca": 0.68, "omuz": 1.22, "ayak_yan": 0.22,
		"diz_ileri": 0.20, "burulma": 0.35, "ezil": 0.84, "uzat": 1.20, "yan_egim": 0.0,
		"el": Vector3(0.08, 0.78, -0.52), "kd": Vector3(-0.05, 0.72, -0.69), "kalkan": Vector3(-0.32, 0.0, -0.40)}],
	[0.75, {"egim": 0.52, "sol": 0.58, "sag": -0.40, "kalca": 0.71, "omuz": 1.25, "ayak_yan": 0.21,
		"diz_ileri": 0.18, "burulma": 0.30, "ezil": 0.90, "uzat": 1.10, "yan_egim": 0.0,
		"el": Vector3(0.10, 0.74, -0.48), "kd": Vector3(-0.05, 0.75, -0.66), "kalkan": Vector3(-0.32, 0.0, -0.40)}],
	[1.0, _DURUS]]
# bag hamlesi: kilic havada (ruh akar) -> donerek genis savurma -> durus
const _BAG_KALK := {"egim": 0.02, "sol": 0.30, "sag": -0.30, "kalca": 0.76, "omuz": 1.36, "ayak_yan": 0.20,
	"diz_ileri": 0.12, "burulma": 0.0, "ezil": 1.06, "uzat": 1.0, "yan_egim": 0.0,
	"el": Vector3(0.12, 0.06, 0.62), "kd": Vector3(0.0, 0.05, 1.0), "kalkan": Vector3(-0.30, 0.10, -0.10)}
const _BAG_SAVUR := {"egim": 0.30, "sol": 0.34, "sag": -0.34, "kalca": 0.72, "omuz": 1.28, "ayak_yan": 0.22,
	"diz_ileri": 0.14, "burulma": 0.30, "ezil": 0.90, "uzat": 1.0, "yan_egim": 0.0,
	"el": Vector3(0.55, 0.22, -0.16), "kd": Vector3(0.96, 0.20, -0.10), "kalkan": Vector3(-0.40, 0.0, -0.30)}
const _BAG := [[0.0, _DURUS], [0.40, _BAG_KALK], [0.47, _BAG_SAVUR], [0.72, _BAG_SAVUR], [1.0, _DURUS]]
const _ATILMA := {"egim": 0.62, "sol": 0.52, "sag": -0.64, "kalca": 0.68, "omuz": 1.20, "ayak_yan": 0.14,
	"diz_ileri": 0.12, "burulma": 0.12, "ezil": 0.86, "uzat": 1.32, "yan_egim": 0.0,
	"el": Vector3(0.30, -0.32, -0.28), "kd": Vector3(0.15, -0.90, -0.30), "kalkan": Vector3(-0.18, 0.42, -0.18)}
const _PARRY := {"egim": -0.12, "sol": 0.30, "sag": -0.30, "kalca": 0.84, "omuz": 1.38, "ayak_yan": 0.18,
	"diz_ileri": 0.10, "burulma": -0.40, "ezil": 0.97, "uzat": 1.0, "yan_egim": 0.0,
	"el": Vector3(0.28, -0.12, -0.18), "kd": Vector3(0.05, 0.15, 0.98), "kalkan": Vector3(-0.10, 0.64, -0.08)}

static func savas_pozu(s) -> Dictionary:
	match s.durum:
		"dovus":
			var p := _DURUS.duplicate()
			var nefes := sin(s.adim * 1.3)
			var sal := sin(s.adim * 0.5)
			p["kalca"] += nefes * 0.015
			p["omuz"] += nefes * 0.024
			p["yan_egim"] = sal * 0.025
			p["burulma"] += sal * 0.06
			p["el"] += Vector3(0.0, sal * 0.03, nefes * 0.02)
			return p
		"hizli_kosu":
			var sw := sin(s.adim)
			var kl := -sw * 0.6
			# kilic geride ve alcakta surunur, kalkan kolu pompalar; omuzlar bacaklarin tersine doner
			return {"egim": 0.46, "sol": 0.0, "sag": 0.0, "kalca": 0.95, "omuz": 1.42, "kosu": true,
				"adim_boyu": 0.74, "bob": absf(sw) * 0.13 - 0.05, "sol_kol": -sw * 0.6, "sag_kol": sw * 0.6,
				"burulma": sw * 0.14,
				"el": Vector3(0.30, -0.20 + sw * 0.18, -0.36), "kd": Vector3(0.20, -0.85, -0.45),
				"kalkan": Vector3(-0.26, 0.22 + kl * 0.30, -0.30 + 0.12 * maxf(0.0, kl))}
		"hafif":
			return _kf(s.vurus_faz, _HAFIF)
		"agir_yuk":
			var y: float = s.yuk_orani
			var p2 := _kf(0.30, _HAFIF)
			p2 = _karistir(p2, _YUK, 0.55 + 0.45 * y)
			p2["kalca"] -= 0.03 * y
			return p2
		"agir":
			return _kf(s.agir_faz, _AGIR)
		"bag":
			return _kf(s.bag_faz, _BAG)
		"savas_atilma":
			return _ATILMA.duplicate()
		"parry":
			return _PARRY.duplicate()
		"sendeleme":
			var iy = s.get("isabet_yerel")
			var g = s.get("isabet_guc")
			if iy == null or g == null:
				return {}
			var gg: float = clampf(g, 0.0, 1.0)
			# geriye (itme yonune) savrulma: govde darbeden kacar, kollar acilir
			return {"egim": -0.14 + iy.y * 0.50 * gg, "sol": -0.18, "sag": 0.30, "kalca": 0.82 - 0.08 * gg,
				"omuz": 1.32, "ayak_yan": 0.17, "diz_ileri": 0.10, "burulma": iy.x * 0.7 * gg,
				"ezil": 1.0 - 0.08 * gg, "uzat": 1.0, "yan_egim": iy.x * 0.36 * gg,
				"el": Vector3(0.50, -0.30, 0.10), "kd": Vector3(0.55, -0.45, 0.70), "kalkan": Vector3(-0.48, -0.22, 0.02)}
	return {}

# Son Savas bitis pozlari (yalniz savas = true; yer tutucu - Kaan'a haber). Bos = savas_pozu / eski dallar.
# zafer: kilic basin ustunde, iki kol acik (kalkan da yukari-yana), figur ~1 hucre yukarida (bob), bacaklar acik.
# olum: diz cokme + one yigilma (S13), bas dusmus, kilic yere dusmus (el yerde, namlu yatay).
static func savas_son_pozu(s) -> Dictionary:
	match s.durum:
		"zafer":
			var ziplama := absf(sin(s.adim * 0.8)) * 0.05
			return {"egim": -0.05, "sol": 0.10, "sag": -0.10, "kalca": 0.95, "omuz": 1.46, "ayak_yan": 0.25,
				"diz_ileri": 0.0, "burulma": 0.0, "ezil": 1.05, "uzat": 1.0, "yan_egim": 0.0,
				"bob": 0.08 + ziplama,
				"el": Vector3(0.30, 0.02, 0.50 - ziplama * 0.3), "kd": Vector3(0.10, 0.04, 1.0),
				"kalkan": Vector3(-0.50, 0.06, 0.40)}
		"olum":
			return {"egim": 0.80, "sol": -0.34, "sag": -0.34, "kalca": 0.42, "omuz": 0.76, "ayak_yan": 0.14,
				"diz_ileri": 0.30, "burulma": 0.0, "ezil": 0.94, "uzat": 1.0, "yan_egim": 0.0,
				"bas_egim": 0.16,
				"el": Vector3(0.42, 0.40, 0.06 - 0.76), "kd": Vector3(0.85, 0.50, -0.03),
				"kalkan": Vector3(-0.30, 0.32, 0.10 - 0.76)}
	return {}

# Anahtar kareler arasi (ease-in-out) ara deger
static func _kf(f: float, kareler: Array) -> Dictionary:
	f = clampf(f, 0.0, 1.0)
	for i in range(kareler.size() - 1):
		var a: Array = kareler[i]
		var b: Array = kareler[i + 1]
		if f <= b[0]:
			var k := clampf((f - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0)
			return _karistir(a[1], b[1], k * k * (3.0 - 2.0 * k))
	return (kareler[kareler.size() - 1][1] as Dictionary).duplicate()

static func _karistir(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var c := {}
	for anahtar in a:
		var x = a[anahtar]
		var y = b.get(anahtar, x)
		if x is float or x is Vector3:
			c[anahtar] = lerp(x, y, k)
		else:
			c[anahtar] = y if k >= 0.5 else x
	return c

# Ust govde burulmasi (kalcadan yukari artarak), dikey ezilme / ileri uzama, yana yatma.
static func _govde_donustur(u: Array, kalca: float, burulma: float, ezil: float, uzat: float, yan_egim: float) -> void:
	var yan_k := 1.0 / sqrt(maxf(ezil, 0.3))
	for uz in u:
		for anahtar in ["a", "b"]:
			var p: Vector3 = uz[anahtar]
			var w := clampf((p.z - (kalca - 0.05)) / 0.35, 0.0, 1.0)
			if w > 0.0 and burulma != 0.0:
				var n := Vector2(p.x, p.y).rotated(burulma * w)
				p.x = n.x
				p.y = n.y
			p.x = p.x * yan_k + yan_egim * p.z
			p.y *= uzat
			p.z *= ezil
			uz[anahtar] = p

# Golge Mahzeni golemi: tas dev; kutle govdede toplanir (kalin varil govde + tek kalin omuz hatti),
# kollar ve bacaklar kisa ve ince, omuzlarin arasina gomuk kucuk bas, iki parlayan goz, gogusta
# tek ince goz renginde run catlagi. 10 uzuv (performans, Ali K5); boy 2,4 m ve goz noktalari
# (golem_gozleri) ayni. g.durum: "devriye", "kovalama", "arama", "kukreme"; g.adim adim fazi;
# g.yavas_kalan > 0 kambur.
static func golem(g) -> Array:
	var u := []
	var sw := sin(g.adim)
	var kos: bool = g.durum == "kovalama"
	var kukre: bool = g.durum == "kukreme"
	var adim_boy := 0.36 if kos else 0.20
	var egim := _golem_egim(g)
	var bob := absf(sw) * (0.07 if kos else 0.04)
	var kalca := 0.78 + bob
	var gz := 1.60 + bob                 # gogus yuksekligi
	var ey := egim * 0.5                 # govdenin one egilmesi
	# bacaklar: kisa, ince kutuk (kalcadan ayaga); adim fazi ileri-geri ve ayak kalkisiyla okunur
	for i in 2:
		var ya := -0.24 if i == 0 else 0.24
		var faz: float = g.adim + (0.0 if i == 0 else PI)
		var ileri := sin(faz) * adim_boy
		var kalk := maxf(0.0, cos(faz)) * (0.18 if kos else 0.07)
		var ayak := Vector3(ya * 1.2, ileri, 0.12 + kalk * 0.6)
		u.append(_s(Vector3(ya, 0.0, kalca), ayak, 0.10, Tur.TAS))
	# govde: genis kalin varil (kutle burada) ve ustunde tek kalin omuz hatti
	u.append(_s(Vector3(0.0, 0.0, kalca + 0.16), Vector3(0.0, ey, gz - 0.10), 0.40, Tur.TAS))
	u.append(_s(Vector3(-0.30, ey, gz + 0.10), Vector3(0.30, ey, gz + 0.10), 0.30, Tur.TAS))
	# parlayan run catlagi: gogusta tek ince cizgi (goz rengi)
	u.append(_s(Vector3(-0.12, ey + 0.38, gz + 0.14), Vector3(0.10, ey + 0.40, gz - 0.14), 0.03, Tur.GOZ, 1.0))
	# kollar: omuzdan yumruga tek ince uzuv (kisa)
	for i in 2:
		var ya2 := -1.0 if i == 0 else 1.0
		var sal := (-sw if i == 0 else sw) * (0.38 if kos else 0.18)
		var omuz := Vector3(0.50 * ya2, ey, gz + 0.04)
		var yumruk := Vector3(0.56 * ya2, ey + sal + 0.14, 1.00)
		if kukre:
			# kukreme: kollar havada, yumruklar basin ustunde
			yumruk = Vector3(0.62 * ya2, ey + 0.28, gz + 0.92)
		u.append(_s(omuz, yumruk, 0.09, Tur.TAS))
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

# ---- Ruh yiyen buyucu (Kaan'in dosyasi: buyucu_iskeleti.gd, 13 Aralik) ----
# Ruh yiyen buyucu: dagin tepesinde, insanlari olduren ruhlarla beslenir (Kaan'in tarifi).
# Figur sinifina eklenecek (figur_eki.txt). Uzuvlar metre: (yan, ileri, yukseklik), kok = govde alti
# (z = 0,45 m havada). durum: "bekleme" (2,4 sn dongu), "beslenme" (3,2 sn), "buyu" (1,6 sn), "kahkaha" (1,6 sn).
# t: durumun basindan beri gecen sure (sn); bekleme icin toplam zaman da olur.
# Taslak (Claude): Python onizlemesiyle birebir ayni uzuvlari uretir.

static func _yumusak(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func buyucu(durum: String, t: float) -> Array:
	var u := []
	var nefes := sin(t * TAU / 2.4)
	var bob := nefes * 0.05
	var egim := 0.22
	var bas_geri := 0.0
	var cene := 0.0
	var kol_ac := 0.72
	var kol_yuk := 0.38
	var kol_ileri := 0.15
	var cekirdek := 0.11 + 0.012 * nefes
	var sallanti := 0.0
	match durum:
		"beslenme":
			var f := _yumusak(t / 0.6) * (1.0 - _yumusak((t - 2.6) / 0.6))
			kol_ac = 0.72 + 0.25 * f
			kol_yuk = 0.38 + 0.6 * f
			kol_ileri = 0.15 - 0.1 * f
			bas_geri = 0.35 * f
			cene = 0.6 * f
			egim = 0.22 - 0.25 * f
			cekirdek = 0.11 + 0.07 * f * (0.7 + 0.3 * sin(t * 9.0))
		"buyu":
			var f := _yumusak(t / 0.35) * (1.0 - _yumusak((t - 1.1) / 0.5))
			kol_ac = 0.72 - 0.62 * f
			kol_yuk = 0.38 + 0.1 * f
			kol_ileri = 0.15 + 0.55 * f
			egim = 0.22 + 0.15 * f
			cekirdek = 0.11 + 0.05 * f
		"kahkaha":
			var f := _yumusak(t / 0.25) * (1.0 - _yumusak((t - 1.3) / 0.3))
			bas_geri = 0.45 * f
			cene = (0.35 + 0.35 * absf(sin(t * 14.0))) * f
			sallanti = 0.06 * f * sin(t * 28.0)
			kol_ac = 0.72 - 0.35 * f
			kol_yuk = 0.38 - 0.2 * f
			egim = 0.22 - 0.2 * f

	var bel := 1.15 + bob
	var gogus := 1.58 + bob + sallanti
	var omuz := 1.86 + bob + sallanti
	var by := egim * 0.75
	var bas_y := by + 0.12 - bas_geri * 0.12
	var bas_z := omuz + 0.18 + bas_geri * 0.02

	# cuppe etegi: yirtik seritler
	for i in 7:
		var a := float(i) / 7.0 * TAU + 0.2
		var ca := cos(a)
		var sa := sin(a)
		var dal := sin(t * 2.2 + float(i) * 1.7)
		var ust := Vector3(ca * 0.24, sa * 0.2 + by * 0.2, bel)
		var orta := Vector3(ca * 0.40 + dal * 0.03, sa * 0.34 + by * 0.1 + dal * 0.04, bel - 0.55)
		var uzun := 0.95 + 0.25 * float((i * 37) % 5) / 4.0
		var uc := Vector3(ca * 0.52 + dal * 0.08, sa * 0.44 - 0.05 + dal * 0.08, bel - uzun - 0.1 * (1.0 + dal) * 0.5)
		u.append(_s(ust, orta, 0.15, Tur.CUPPE))
		u.append(_s(orta, uc, 0.08, Tur.CUPPE))
	# govde
	u.append(_s(Vector3(0, 0, bel), Vector3(0, by * 0.5, gogus), 0.21, Tur.CUPPE))
	u.append(_s(Vector3(0, by * 0.5, gogus), Vector3(0, by * 0.85, omuz), 0.23, Tur.CUPPE))
	# gogus kafesi ve ruh atesi
	var cz := gogus - 0.04
	var cy := by * 0.6 + 0.2
	u.append(_s(Vector3(0, cy - 0.06, cz), Vector3(0, cy - 0.06, cz + 0.001), cekirdek, Tur.RUHATESI, 1.0))
	var k := 0
	for dz in [-0.11, 0.0, 0.11]:
		var g := 0.16 - 0.02 * float(k)
		u.append(_s(Vector3(-0.03, cy + 0.04, cz + dz), Vector3(-g, cy - 0.06, cz + dz - 0.05), 0.026, Tur.KEMIK))
		u.append(_s(Vector3(0.03, cy + 0.04, cz + dz), Vector3(g, cy - 0.06, cz + dz - 0.05), 0.026, Tur.KEMIK))
		k += 1
	u.append(_s(Vector3(0, cy + 0.05, cz - 0.15), Vector3(0, cy + 0.05, cz + 0.15), 0.022, Tur.KEMIK))
	# omuz pelerini, kemik dikenler
	u.append(_s(Vector3(-0.33, by * 0.8, omuz - 0.03), Vector3(0.33, by * 0.8, omuz - 0.03), 0.13, Tur.CUPPE))
	for sg in [-1.0, 1.0]:
		u.append(_s(Vector3(sg * 0.30, by * 0.75 - 0.04, omuz + 0.04), Vector3(sg * 0.46, by * 0.6 - 0.1, omuz + 0.3), 0.035, Tur.KEMIK))
		u.append(_s(Vector3(sg * 0.20, by * 0.7 - 0.08, omuz + 0.08), Vector3(sg * 0.28, by * 0.5 - 0.16, omuz + 0.34), 0.028, Tur.KEMIK))
	# bas
	u.append(_s(Vector3(0, by * 0.85, omuz), Vector3(0, bas_y - 0.02, bas_z - 0.05), 0.08, Tur.CUPPE))
	u.append(_s(Vector3(0, bas_y - 0.06, bas_z - 0.02), Vector3(0, bas_y - 0.1 - bas_geri * 0.1, bas_z + 0.22), 0.19, Tur.CUPPE))
	var yz := Vector3(0, bas_y + 0.1, bas_z + 0.05)
	u.append(_s(yz, yz + Vector3(0, 0.01, 0.1), 0.115, Tur.KEMIK))
	u.append(_s(Vector3(-0.05, bas_y + 0.21, bas_z + 0.1), Vector3(-0.05, bas_y + 0.21, bas_z + 0.101), 0.036, Tur.RUHATESI, 1.0))
	u.append(_s(Vector3(0.05, bas_y + 0.21, bas_z + 0.1), Vector3(0.05, bas_y + 0.21, bas_z + 0.101), 0.036, Tur.RUHATESI, 1.0))
	var cz2 := bas_z - 0.02 - cene * 0.09
	u.append(_s(Vector3(-0.04, bas_y + 0.13 + cene * 0.02, cz2), Vector3(0.04, bas_y + 0.13 + cene * 0.02, cz2), 0.04, Tur.KEMIK))
	if cene > 0.15:
		u.append(_s(Vector3(0, bas_y + 0.16, bas_z), Vector3(0, bas_y + 0.16, bas_z - 0.02 - cene * 0.05), 0.03, Tur.RUHATESI, 1.0))
	# boynuzlar: dallanan kemik tac
	for sg in [-1.0, 1.0]:
		var k0 := Vector3(sg * 0.12, bas_y - 0.06, bas_z + 0.18)
		var k1 := Vector3(sg * 0.30, bas_y - 0.14, bas_z + 0.42)
		var k2 := Vector3(sg * 0.40, bas_y - 0.20, bas_z + 0.70)
		var k3 := Vector3(sg * 0.34, bas_y - 0.22, bas_z + 0.92)
		u.append(_s(k0, k1, 0.045, Tur.KEMIK))
		u.append(_s(k1, k2, 0.038, Tur.KEMIK))
		u.append(_s(k2, k3, 0.028, Tur.KEMIK))
		u.append(_s(k1 + Vector3(0, 0, 0.05), Vector3(sg * 0.18, bas_y - 0.06, bas_z + 0.62), 0.028, Tur.KEMIK))
		u.append(_s(k2, Vector3(sg * 0.56, bas_y - 0.16, bas_z + 0.86), 0.025, Tur.KEMIK))
		u.append(_s(Vector3(sg * 0.36, bas_y - 0.17, bas_z + 0.56), Vector3(sg * 0.52, bas_y - 0.12, bas_z + 0.6), 0.022, Tur.KEMIK))
	# kollar: genis can kol, kemik on kol, uc pence
	for sg in [-1.0, 1.0]:
		var om := Vector3(sg * 0.32, by * 0.8, omuz - 0.04)
		var el := Vector3(sg * (0.22 + 0.6 * kol_ac), by * 0.8 + 0.1 + kol_ileri, bel + 0.15 + 1.25 * kol_yuk)
		var dirsek := (om + el) * 0.5 + Vector3(sg * 0.18, -0.12, -0.12 + 0.1 * kol_yuk)
		u.append(_s(om, dirsek, 0.10, Tur.CUPPE))
		u.append(_s(dirsek, dirsek + (el - dirsek) * 0.55, 0.13, Tur.CUPPE))
		u.append(_s(dirsek + (el - dirsek) * 0.5, el, 0.035, Tur.KEMIK))
		var yn := (el - dirsek).normalized()
		for ac in [-0.5, 0.0, 0.5]:
			var yan := Vector3(sg * ac * 0.06, ac * 0.03, 0.0)
			var p1 := el + yn * 0.13 + yan * 1.4
			var p2 := p1 + yn * 0.12 + yan * 0.8 + Vector3(0, 0.03, -0.03)
			u.append(_s(el, p1, 0.032, Tur.KEMIK))
			u.append(_s(p1, p2, 0.026, Tur.KEMIK))
	# zincir kemer
	for i in 6:
		var a0 := float(i) / 6.0 * TAU
		var a1 := float(i + 1) / 6.0 * TAU
		u.append(_s(Vector3(cos(a0) * 0.25, sin(a0) * 0.22 + by * 0.2, bel - 0.02),
				Vector3(cos(a1) * 0.25, sin(a1) * 0.22 + by * 0.2, bel - 0.02), 0.03, Tur.ZINCIR))
	# yem ruhlar: etrafinda doner; beslenmede sirayla goguse sarmal cekilir, buyude disa savrulur
	for i in 5:
		var faz := float(i) / 5.0 * TAU
		var donus := t * 0.9 + faz
		var yar := 1.15 + 0.12 * sin(t * 1.3 + float(i))
		var z := gogus + 0.25 * sin(t * 1.1 + float(i) * 2.0) + float(i % 2) * 0.2 - 0.1
		if durum == "beslenme":
			var p := _yumusak((t - (0.25 + float(i) * 0.4)) / 1.2)
			yar = yar * (1.0 - p) + 0.02 * p
			z = z * (1.0 - p) + cz * p
			donus += p * 4.0
			if p > 0.97:
				continue
		elif durum == "buyu":
			var f := _yumusak(t / 0.35) * (1.0 - _yumusak((t - 1.1) / 0.5))
			yar += 0.6 * f
		var bas := Vector3(0, cy - 0.06, 0) + Vector3(cos(donus) * yar, sin(donus) * yar, z)
		var geri := Vector3(sin(donus), -cos(donus), 0.0)
		var k1r := bas + geri * 0.14 * minf(1.0, yar + 0.2) + Vector3(0, 0, -0.08)
		var k2r := k1r + geri * 0.12 * minf(1.0, yar + 0.2) + Vector3(0, 0, -0.1)
		u.append(_s(bas, bas + Vector3(0, 0, 0.001), 0.095, Tur.YEMRUH, 0.6))
		u.append(_s(bas, k1r, 0.07, Tur.YEMRUH))
		u.append(_s(k1r, k2r, 0.042, Tur.YEMRUH))
		u.append(_s(bas + Vector3(-0.025, 0.06, 0.01), bas + Vector3(-0.025, 0.06, 0.011), 0.018, Tur.CUPPE))
		u.append(_s(bas + Vector3(0.025, 0.06, 0.01), bas + Vector3(0.025, 0.06, 0.011), 0.018, Tur.CUPPE))
	return u
