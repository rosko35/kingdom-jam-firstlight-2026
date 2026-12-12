class_name TatilFigur
extends RefCounted

# Vice City Tatili figur pozlari (YER TUTUCU; Kaan yeniden cizer). Olum Dansi'in silahsiz sovalyesi ve ruhu
# (DansFigur) kullanilir; dans_figur.gd ve figur.gd degismedi. Burada yalniz yuruyus, hediye tasima, hediye
# verme ve tatil pozlari kurulur; cozum (dirsek / diz) ve uzuvlar DansFigur'dan.
# Uzuv bicimi: metre, ayak altina gore (x yan, y ileri, z yukari).

# Sovalye ham pozu. kip: "bekle" / "yuru" / "tasi" (hediye elde, yururken de) / "ver" / "zafer".
# faz: yuruyus salinimi, oran: 0..1 hiz orani, t: animasyon saati.
static func sovalye_ham(kip: String, faz: float, oran: float, t: float) -> Dictionary:
	if kip == "zafer":
		return DansFigur.sovalye_ham("zafer", t, t * 1.6, 1.0)
	if kip == "bekle":
		return DansFigur.sovalye_ham("bekle", t, t * 0.7, 1.0)
	var sal := sin(faz) * oran
	var kalk := absf(cos(faz)) * oran
	var p := {
		"kalca": 0.93 - 0.03 * kalk, "govde": Vector3(0.0, 0.08 * oran, -0.01 * kalk),
		"bas": Vector3(0.0, 0.02, 0.0),
		"sol_ayak": Vector3(-0.15, 0.30 * sal, 0.1 + maxf(0.0, sin(faz + 1.4)) * 0.14 * oran),
		"sag_ayak": Vector3(0.15, -0.30 * sal, 0.1 + maxf(0.0, -sin(faz + 1.4)) * 0.14 * oran),
		"sol_el": Vector3(-0.30, -0.18 * sal + 0.06, 0.94), "sag_el": Vector3(0.30, 0.18 * sal + 0.06, 0.94)}
	match kip:
		"tasi":
			# hediye iki elle gogus onunde
			p["sol_el"] = Vector3(-0.10, 0.36, 1.16)
			p["sag_el"] = Vector3(0.10, 0.36, 1.16)
		"ver":
			# hediyeyi esine uzatir
			p["sol_el"] = Vector3(-0.09, 0.56, 1.30)
			p["sag_el"] = Vector3(0.09, 0.56, 1.30)
			p["govde"] = Vector3(0.0, 0.14, 0.0)
	return p

# Ruh ham pozu: "ucus" (gidis yonune egilir), "bekle", "sevinc" (zafer)
static func ruh_ham(kip: String, oran: float, t: float) -> Dictionary:
	match kip:
		"sevinc":
			return DansFigur.ruh_ham("zafer", t, t * 1.8, 1.0)
	var p := DansFigur.ruh_ham("bekle", t, t * 0.8, 1.0)
	if oran > 0.05:
		p["govde"] = Vector3(0.0, 0.16 * oran, -0.03 * oran)
		p["kuyruk"] = 1.0 + 1.2 * oran
		p["sol_el"] = Vector3(-0.30, -0.16 * oran, 0.22)
		p["sag_el"] = Vector3(0.30, -0.16 * oran, 0.22)
	return p
