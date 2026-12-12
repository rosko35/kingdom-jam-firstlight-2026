extends SceneTree

# Yaris olcumu (kolsuz). Calistirma:
#   Godot --headless --path . --script res://betikler/yaris_olcumu.gd
#   (istege bagli) -- --egri        : 5 sn'lik egri tablosunu da yazdir
#   (istege bagli) -- --set=ad:deger: denge degerini bu olcum icin gecici degistir (dosyaya yazmaz)
# Otopilot profilleri:
#   kacin  : 3 m ilerideki en serin noktaya kayan sovalye; yoksa "dumduz" kosar
#   ruh    : "yok" (ruh hic basmaz), "kurtar" (yalniz tutusan oduna basar), "tam" (surekli Carpi)
#            Ruh sabit serit merkezinde degil, sovalyeyi (s.u, s.v + 1,5) izler.
#   atil   : onunde isi varken atilir; spam: isi bu degerin altindayken surekli atilir
# Dongu iki takim da bitirene ya da yanana kadar surer (ikinci sira ve lavin sicramasi olculur).

class Sahte extends Girdi:
	var _yon := Vector2.ZERO
	var _yeni := {}
	var _bas := {}
	func _init() -> void: super(0, -1)
	func guncelle() -> void: pass
	func yon() -> Vector2: return _yon
	func basili(x: String) -> bool: return _bas.get(x, false)
	func yeni_basildi(x: String) -> bool: return _yeni.get(x, false)
	func titret(_z: float, _g: float, _s: float) -> void: pass
	func bagli() -> bool: return true

const DT := 1.0 / 60.0

func _kacin(p: Parkur, s: Sovalye, d: Denge) -> Vector2:
	var en_iyi: float = s.u
	var en_az := INF
	for k in 15:
		var cu: float = p.serit_u[s.takim] + lerpf(-3.5, 3.5, float(k) / 14.0)
		var top := 0.0
		for e in p.engeller:
			top += e.isi_orani(s.takim, p.serit_u[s.takim], cu, s.v + 3.0, 0.0, d)
		top += absf(cu - s.u) * 0.5
		if top < en_az:
			en_az = top
			en_iyi = cu
	return Vector2(clampf((en_iyi - s.u) * 1.5, -1.0, 1.0), -1.0).normalized()

# Ruhu (tu, tv) noktasina surer; Ruh.guncelle hareketi Vector2(x, -y) okur.
func _sur(r: Ruh, tu: float, tv: float) -> Vector2:
	var dd := Vector2(tu - r.u, tv - r.v)
	if dd.length() < 0.05:
		return Vector2.ZERO
	var c := dd.normalized() * clampf(dd.length() * 1.5, 0.0, 1.0)
	return Vector2(c.x, -c.y)

func _yeni_olcum() -> Dictionary:
	return {"bitis": -1.0, "yanik": 0, "max_isi": 0.0, "lav_fark": 0.0, "enerji": 0.0, "kurtarma": 0,
			"sunak_isi": [], "kurtarilamaz": [], "isisiz": 0.0, "isisiz_max": 0.0, "isisiz_v": 0.0,
			"son_v": 0.0, "yandi": false, "min_fark": INF, "min3": INF, "alt12": 0.0, "alt6": 0.0,
			"onceki_diz": false, "onceki_tut": false, "isi_kizgin": 0.0, "isi_toplam": 0.0}

# cfg: kacin, ruh ("yok"/"kurtar"/"tam"), atil, spam, yak (zorla yakma zamani, sn)
func _yaris(ad: String, cfgs: Array, d: Denge, egri := false) -> Dictionary:
	var p := Parkur.new(d)
	var n := cfgs.size()
	var s := []
	var r := []
	var gs := []
	var gr := []
	var m := []
	var yakildi := []
	for i in n:
		s.append(Sovalye.new(i, p.serit_u[i]))
		r.append(Ruh.new(i, p.serit_u[i]))
		gs.append(Sahte.new())
		gr.append(Sahte.new())
		m.append(_yeni_olcum())
		yakildi.append(false)
	var t := 0.0
	var lav := -4.0
	var lav_kare := 0
	var cap_kare := 0
	var egri_metni := ""
	var son5 := -1
	while t < 200.0:
		var hepsi := true
		for i in n:
			if not (s[i].bitirdi or s[i].yandi):
				hepsi = false
		if hepsi:
			break
		p.guncelle(DT)
		for i in n:
			var c: Dictionary = cfgs[i]
			var si: Sovalye = s[i]
			var ri: Ruh = r[i]
			var mi: Dictionary = m[i]
			if si.bitirdi or si.yandi:
				continue
			# zorla yakma: odun bu anda tutusur, ruh 3,2 sn hicbir sey yapmaz (kurtarilamaz)
			var yak_t: float = c.get("yak", -1.0)
			if yak_t > 0.0 and t >= yak_t and not yakildi[i]:
				si.isi = 100.0
				si.tutustu = true
				si.tutusma_kalan = d.tutusma_suresi
				yakildi[i] = true
			var ruh_kapali: bool = yak_t > 0.0 and t >= yak_t and t < yak_t + 3.2
			# --- sovalye girdisi ---
			var gi: Sahte = gs[i]
			gi._yeni = {}
			gi._bas = {}
			gi._yon = _kacin(p, si, d) if c.get("kacin", false) else Vector2(0, -1)
			var onde := 0.0
			for k in 4:
				onde = maxf(onde, p.isi_orani(i, si.u, si.v + 0.5 + k * 0.6, 0.0))
			var atilabilir: bool = si.atilma_bekleme <= 0.0 and si.atilma_kalan <= 0.0
			if c.get("atil", false) and onde >= d.alev_isinmasi and atilabilir:
				gi._yeni["b"] = true
			if c.has("spam") and si.isi < c["spam"] and atilabilir:
				gi._yeni["b"] = true
			# --- ruh girdisi ---
			var gri: Sahte = gr[i]
			gri._yeni = {}
			gri._bas = {}
			gri._yon = _sur(ri, si.u, si.v + 1.5)
			var mod: String = c.get("ruh", "yok")
			if not ruh_kapali:
				if mod == "tam":
					gri._yeni["a"] = true
				elif mod == "kurtar" and si.tutustu:
					gri._yeni["a"] = true
			var once_isi := si.isi
			var once_sunak: Array = p.sunak_yandi[i].duplicate()
			si.guncelle(DT, gi, p, d, true, lav)
			ri.guncelle(DT, gri, si, p, d, true)
			for k in once_sunak.size():
				if p.sunak_yandi[i][k] and not once_sunak[k]:
					mi["sunak_isi"].append(snappedf(once_isi, 0.1))
			mi["max_isi"] = maxf(mi["max_isi"], si.isi)
			# isinmanin kizgin zeminden gelen payi (hafifletilemez; yalnizca olcum)
			if not si.tutustu and not si.yandi:
				for e in p.engeller:
					var kat: float = e.isi_orani(i, p.serit_u[i], si.u, si.v, si.z, d) * DT
					mi["isi_toplam"] += kat
					if e.tur == Engel.Tur.KIZGIN_ZEMIN:
						mi["isi_kizgin"] += kat
			if ri.sondurdu:
				mi["enerji"] += d.sondurme_enerjisi
			if ri.ruzgar_verdi:
				mi["enerji"] += d.enerji_ust_siniri
			if ri.kurtardi:
				mi["kurtarma"] += 1
			if si.tutustu and not mi["onceki_tut"] and ri.kurtarma_bekleme > d.tutusma_suresi:
				mi["kurtarilamaz"].append(snappedf(si.v, 0.1))
			mi["onceki_tut"] = si.tutustu
			if si.diz_kalan > 0.0 and not mi["onceki_diz"]:
				mi["yanik"] += 1
			mi["onceki_diz"] = si.diz_kalan > 0.0
			# isisiz aralik (diz cokmus sovalye sayilmaz)
			if p.isi_orani(i, si.u, si.v, si.z) > 0.0 or si.diz_kalan > 0.0:
				mi["isisiz"] = 0.0
			else:
				mi["isisiz"] += DT
				if mi["isisiz"] > mi["isisiz_max"]:
					mi["isisiz_max"] = mi["isisiz"]
					mi["isisiz_v"] = si.v
			# lav farki (lav 8 sn sonra kalkar, o zamana kadar anlamsiz)
			if t > d.lav_gecikmesi:
				var g: float = si.v - lav
				mi["min_fark"] = minf(mi["min_fark"], g)
				if si.v >= d.parkur_uzunlugu * 2.0 / 3.0:
					mi["min3"] = minf(mi["min3"], g)
				if g < 12.0:
					mi["alt12"] += DT
				if g < 6.0:
					mi["alt6"] += DT
			if si.bitirdi and mi["bitis"] < 0.0:
				mi["bitis"] = t + DT
				mi["lav_fark"] = si.v - lav
			if si.yandi:
				mi["yandi"] = true
				mi["lav_fark"] = si.v - lav
			mi["son_v"] = si.v
		if t > d.lav_gecikmesi:
			var ondeki := -1000.0
			for i in n:
				if not s[i].yandi:
					ondeki = maxf(ondeki, s[i].v)
			var oran: float = clampf(maxf(ondeki, 0.0) / d.parkur_uzunlugu, 0.0, 1.0)
			lav += lerpf(d.lav_baslangic_hizi, d.lav_bitis_hizi, oran) * DT
			lav_kare += 1
			if ondeki > -999.0 and ondeki - d.lav_en_cok_geride > lav:
				lav = ondeki - d.lav_en_cok_geride
				cap_kare += 1
		var k5 := int(t / 5.0)
		if egri and k5 != son5:
			son5 = k5
			egri_metni += "      t=%3d lav=%6.1f" % [k5 * 5, lav]
			for i in n:
				egri_metni += "  | %s v=%6.1f fark %5.1f isi %3d" % ["AB"[i], s[i].v, s[i].v - lav, int(s[i].isi)]
			egri_metni += "\n"
		t += DT
	print("== %s  (%.1f sn)  lav: %%kendi hizi %.0f, %%cap %.0f" % [ad, t,
			100.0 * (lav_kare - cap_kare) / maxf(1.0, float(lav_kare)), 100.0 * cap_kare / maxf(1.0, float(lav_kare))])
	for i in n:
		print("   %s: %s" % ["AB"[i], _satir(s[i], m[i])])
	if egri_metni != "":
		print(egri_metni)
	return {"s": s, "m": m, "t": t}

func _satir(si: Sovalye, mi: Dictionary) -> String:
	var sonuc := ("BITIRDI %5.1f sn" % mi["bitis"]) if mi["bitis"] > 0.0 else (
			"YANDI %6.1f m" % mi["son_v"] if mi["yandi"] else "geride %6.1f m" % si.v)
	var min3 := ("%.1f" % mi["min3"]) if mi["min3"] < 1.0e8 else "-"
	return "%s | odun yandi %d | max isi %5.1f | sunak oncesi isi %s | enerji %4.0f | kurtarma %d | kurtarilamaz tutusma %s | lav farki (son) %5.1f, min %.1f, 3.bolum min %s | <12 m %.1f sn, <6 m %.1f sn | isisiz en uzun %.2f sn (v=%.0f) | kizgin zemin isi payi %.0f%% (%.0f/%.0f)" % [
			sonuc, mi["yanik"], mi["max_isi"], str(mi["sunak_isi"]), mi["enerji"], mi["kurtarma"], str(mi["kurtarilamaz"]),
			mi["lav_fark"], mi["min_fark"] if mi["min_fark"] < 1.0e8 else 0.0, min3, mi["alt12"], mi["alt6"],
			mi["isisiz_max"], mi["isisiz_v"],
			100.0 * mi["isi_kizgin"] / maxf(0.001, mi["isi_toplam"]), mi["isi_kizgin"], mi["isi_toplam"]]

func _initialize() -> void:
	var d := Denge.new()
	var egri := false
	for a in OS.get_cmdline_user_args():
		if a == "--egri":
			egri = true
		elif a.begins_with("--set="):
			var kv := a.substr(6).split(":")
			d.set(kv[0], float(kv[1]))
			print("### ", kv[0], " = ", kv[1])

	print("=== Iki takim (ortak lav, ikisi de bitene ya da yanana kadar) ===")
	_yaris("A kacinir / B dumduz (ruh tam)", [{"kacin": true, "ruh": "tam"}, {"ruh": "tam"}], d, egri)
	_yaris("ikisi de kacinir (ruh tam)", [{"kacin": true, "ruh": "tam"}, {"kacin": true, "ruh": "tam"}], d)
	_yaris("ikisi de dumduz (ruh tam)", [{"ruh": "tam"}, {"ruh": "tam"}], d)
	_yaris("ruhsuz: A kacinir / B dumduz", [{"kacin": true}, {}], d)

	print("\n=== Tek takim profilleri (lav yalniz o takimi izler) ===")
	var prof := [
		["ruhsuz dumduz", {"ruh": "yok"}],
		["ruhsuz dumduz+atilma", {"ruh": "yok", "atil": true}],
		["atilma spami (ruhsuz, isi<40)", {"ruh": "yok", "kacin": true, "spam": 40.0}],
		["atilma spami (ruh tam, dumduz)", {"ruh": "tam", "spam": 101.0}],
		["ruhsuz kacinan", {"ruh": "yok", "kacin": true}],
		["dumduz + ruh yalniz kurtarir", {"ruh": "kurtar"}],
		["kacinan + ruh yalniz kurtarir", {"ruh": "kurtar", "kacin": true}],
		["dumduz + ruh sondurur+kurtarir", {"ruh": "tam"}],
		["kacinan + ruh sondurur+kurtarir", {"ruh": "tam", "kacin": true}],
	]
	for pr in prof:
		_yaris(pr[0], [pr[1]], d)

	print("\n=== Zorla yakma: 20. sn'de odun tutusur, ruh 3,2 sn kapali (kurtarilamaz) ===")
	_yaris("A zorla yakilir, B kacinir (ruh tam)",
			[{"kacin": true, "ruh": "tam", "yak": 20.0}, {"kacin": true, "ruh": "tam"}], d)
	quit()
