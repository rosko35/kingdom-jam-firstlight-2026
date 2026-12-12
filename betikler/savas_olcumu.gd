extends SceneTree
# Son Savas olcum betigi (Denetim #01): bot maclariyla denge olcer. Oyun kurallari burada KOPYALANMAZ;
# gercek son_savas.tscn dugumu surulur, yalnizca bot girdisi ve sinyal dinleme vardir.
#   Godot --headless --path . --script res://betikler/savas_olcumu.gd -- --senaryo <ad> --n <adet> [--bas N] [--hasar_k X] [--can X] [--guclu_k X]
#   --guclu_k X: denge.guclu_kilic_carpani = X (Ali karari 7). Ruh botu kendi sovalyesi duserken (kurtarma penceresi acikken)
#   dusus_bas'a ucar, <= 2,8 m ve 0,12 sn tepkiden sonra Carpi'ya basar (VARSAYIM insan tepkisi); cfg "ruh_kurtarmaz" kapatir.
# Senaryolar: temel, temel_kenar, olaysiz, iksir_10, iksir_13, kalite_13v10, iksir_simetrik, guclu, guclu_tam,
#   tam, tek_can, tek_hiz, tek_dondurma, iki_v_uc, bag_yok. Asimetrik senaryolarda taraf degistirilir
#   (cikti "mavi" = ilgilenilen taraf). Not: makine yukluyse sureler guvenilmez; kazanma oranlari etkilenmez.
const DT := 1.0 / 60.0

class KG extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return _yon
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

var o: Node
var hasar_k := 1.0
var can_iks := -1.0
var guclu_k := -1.0
var kurtarma_say := 0
const KURTAR_MENZIL := 2.8
const KURTAR_TEPKI := 0.12
var kayit := {}          # bu mac
var son_itme := [{}, {}] # takim -> {kaynak, t}
var kare_olay := [[], []]
var bekleyen_dusus: Array = []   # {"kayit": dusus sozlugu, "s": sovalye}; yakin/uzak bilgisi kare sonunda okunur

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _arg(ad: String, v: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(ad)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else v

func _cubuk(h: Vector2) -> Vector2:
	# dunya -> cubuk (savas_testi._cubuk ile ayni)
	if h.length() < 0.001:
		return Vector2.ZERO
	var IX := 0.70710678
	var IY := 0.35355339
	return Vector2((h.x + h.y) * IX, (h.x - h.y) * IY).normalized()

func _oyun(tohum: int, olay: bool, puan: Array) -> void:
	o = load("res://sahneler/son_savas.tscn").instantiate()
	o.denge = load("res://betikler/savas_denge.tres").duplicate()
	if not olay:
		o.denge.olay_baslangici = 99999.0
	o.denge.kilic_hasari *= hasar_k
	if can_iks >= 0.0:
		o.denge.can_iksiri = can_iks
	if guclu_k > 0.0:
		o.denge.guclu_kilic_carpani = guclu_k
	o.onceki_puanlar.assign(puan)
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	o.get_node("Karakterler").set_process(false)
	for i in 4:
		o.girdiler[i] = KG.new(i)
	o.tur_sifirla()
	o.kilic_isabet.connect(func(v, h): _itme(1 - v, "kilic_" + o.sovalyeler[v].saldiri_tur, h))
	o.nesne_isabet.connect(func(t, tur): _itme(t, "nesne_" + tur, 0.0))
	o.dag_olayi_isabet.connect(func(t, tur): _itme(t, "olay_" + tur, 0.0))
	o.ucurumdan_dustu.connect(_dustu)
	if o.has_signal("ruh_yetisti"):
		o.connect("ruh_yetisti", _kurtarildi)
	if o.has_signal("kilic_sekti"):
		o.connect("kilic_sekti", func(): kayit["sekme"] += 1)
	o.geri_getirildi.connect(func(t): kayit["inis_t"][t] = o.duello_t)
	o.bag_hamlesi.connect(func(t, isabet): kayit["bag"][t] += 1; kayit["bag_isabet"][t] += int(isabet))
	o.bag_doldu.connect(func(t): kayit["bag_dolu"][t] += 1)
	o.iksir_kullanildi.connect(func(t, tur): kayit["iksir"][t] += 1)
	o.iksir_bos.connect(func(t): kayit["iksir_bos"][t] += 1)
	o.nesne_tetiklendi.connect(func(t, tur): kayit["nesne"][t] += 1)

# Rev2: kurtarma dususten SONRA (pencere icinde) olur; "yakin" kare sonunda okununca hep false'du ve
# "olumcul-aday kurtarmayla kalan" sayaci 0 cikiyordu. Simdi kurtarma sinyali o takimin son dusus kaydina islenir.
func _kurtarildi(t: int) -> void:
	kayit["kurtarma"] += 1
	for j in range(kayit["dusus"].size() - 1, -1, -1):
		var kd: Dictionary = kayit["dusus"][j]
		if kd["t"] == t:
			kd["yakin"] = true
			kd["kurtarildi"] = true
			break

func _itme(t: int, kaynak: String, h: float) -> void:
	son_itme[t] = {"k": kaynak, "t": o.duello_t}
	if kaynak.begins_with("kilic"):
		kayit["kilic_hasar"][1 - t] += h
	if kayit["inis_t"][t] >= 0.0 and h > 0.0 or (kayit["inis_t"][t] >= 0.0 and not kaynak.begins_with("kilic")):
		kayit["inis_bosluk"].append(o.duello_t - kayit["inis_t"][t])
		kayit["inis_t"][t] = -1.0
	kare_olay[t].append(kaynak)
	if kaynak.begins_with("olay_"):
		kayit["olay_hasar"][t] += 0.0

func _dustu(t: int) -> void:
	var s = o.sovalyeler[t]
	var neden := "yurume"
	if kayit["atiliyordu"][t]:
		neden = "atilma"
	if not son_itme[t].is_empty() and o.duello_t - son_itme[t]["t"] < 0.6:
		neden = son_itme[t]["k"]
	elif o.olaylar.ruzgar().length() > 0.0 and neden == "yurume":
		neden = "olay_ruzgar_surukleme"
	var kd := {"t": t, "neden": neden, "ruh_mesafe": o.ruhlar[t].p().distance_to(s.dusus_bas), "can_once": kayit["once_can"][t],
			"can_sonra": s.can, "rakip_uzak": o.sovalyeler[1 - t].p().distance_to(o.arena.geri_getirme_yeri(t)), "yakin": null}
	kayit["dusus"].append(kd)
	bekleyen_dusus.append({"kayit": kd, "s": s})
	kare_olay[t].append("ucurum:" + neden)

# --- botlar ---
# sov: test 25 botu (+ istege bagli kenar bilinci). ruh: sovalyesinin yaninda; iksir ve nesne politikasi.
func _bot(i: int, rng: RandomNumberGenerator, st: Dictionary, cfg: Dictionary) -> void:
	var s = o.sovalyeler[i]
	var r = o.sovalyeler[1 - i]
	var g: KG = o.girdiler[i * 2]
	var gr: KG = o.girdiler[i * 2 + 1]
	var ruh = o.ruhlar[i]
	var f: Vector2 = r.p() - s.p()
	g._yon = _cubuk(f.normalized()) if f.length() > 1.6 else Vector2.ZERO
	if cfg.get("kenar", false) and o.arena.kenara_uzaklik(s.p()) < 1.4:
		g._yon = _cubuk((-s.p()).normalized())
	if st["tut"] > 0.0:
		st["tut"] -= DT
		if st["tut"] <= 0.0:
			g._bas["a"] = false
	if r.saldiri == "hazirlik" and st["tepki"] < 0.0:
		st["tepki"] = 0.25
	if st["tepki"] >= 0.0:
		st["tepki"] -= DT
		if st["tepki"] < 0.0 and rng.randf() < 0.35:
			g._yeni["b" if rng.randf() < 0.7 else "r2"] = true
	st["karar"] -= DT
	if st["karar"] <= 0.0 and f.length() < 2.2:
		st["karar"] = rng.randf_range(0.25, 0.7)
		var x := rng.randf()
		if s.bag_dolu(o.denge) and x < 0.5 and cfg.get("bag", true):
			g._yeni["a"] = true
			g._yeni["b"] = true
		elif x < 0.55:
			g._yeni["a"] = true
		elif x < 0.70:
			g._yeni["a"] = true
			g._bas["a"] = true
			st["tut"] = 0.5
		elif x < 0.78:
			g._yon = _cubuk(Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)))
			g._yeni["r2"] = true
	# --- ruh ---
	var hedef: Vector2 = s.p() + Vector2(-1.5, 1.5 * (1 - 2 * i))
	var istek := -1
	if cfg.get("iksir", false):
		var var_ := func(k): return ruh.iksirler.has(k)
		if var_.call(2) and r.donma_kalan <= 0.0:
			hedef = r.p() + (s.p() - r.p()).normalized() * 1.2
			if ruh.p().distance_to(r.p()) <= 2.9:
				istek = 2
		if istek < 0 and var_.call(0) and s.can <= 70.0 and ruh.p().distance_to(s.p()) <= 2.9:
			istek = 0
		if istek < 0 and var_.call(1) and f.length() < 3.0 and s.hiz_kalan <= 0.0 and ruh.p().distance_to(s.p()) <= 2.9:
			istek = 1
	if cfg.get("nesne", false) and istek < 0:
		for n in o.arena.nesneler:
			if n.tetiklenebilir() and _kapsar_olur(n, r.p()) and n.tetik_uzakligi(ruh.p()) < 6.0:
				hedef = n.tetik_noktalari()[0] if n.tetik_noktalari().size() > 0 else Vector2(n.u, n.v)
				var en := INF
				for q in n.tetik_noktalari():
					if q.distance_to(ruh.p()) < en:
						en = q.distance_to(ruh.p())
						hedef = q
				if n.tetik_uzakligi(ruh.p()) <= o.denge.nesne_menzili * 0.9:
					gr._yeni["a"] = true
				break
	# Ali karari 8: ruh tusuyla kurtarma (oyunda yoksa sessizce atlanir)
	if not cfg.get("ruh_kurtarmaz", false) and s.dusuyor() and s.has_method("kurtarma_durumu"):
		var kd: Dictionary = s.kurtarma_durumu(s.dusus_t)
		if kd.get("acik", false):
			hedef = s.dusus_bas
			if ruh.p().distance_to(s.dusus_bas) <= KURTAR_MENZIL:
				st["kurtar"] = st.get("kurtar", 0.0) + DT
				if st["kurtar"] >= KURTAR_TEPKI:
					gr._yeni["a"] = true
					kayit["basis_m"].append(ruh.p().distance_to(s.dusus_bas))
					st["kurtar"] = -99.0
		else:
			st["kurtar"] = 0.0
	elif not s.dusuyor():
		st["kurtar"] = 0.0
	if cfg.has("ruh_uzak"):
		hedef = Vector2(-7.0, 4.0) if i == 0 else Vector2(7.0, -4.0)
	var fr: Vector2 = hedef - ruh.p()
	gr._yon = _cubuk(fr.normalized()) if fr.length() > 0.3 else Vector2.ZERO
	if istek >= 0:
		ruh.secili = ruh.iksirler.find(istek)
		gr._yeni["b"] = true

func _kapsar_olur(n, p: Vector2) -> bool:
	var d = o.denge
	match n.tur:
		ArenaNesnesi.Tur.KOVAN:
			return n.serit_kutusu(d).grow(d.sovalye_yaricapi * 0.5).has_point(p)
		ArenaNesnesi.Tur.SARKAC:
			var a: Vector2 = n.uclar[0]
			var b: Vector2 = n.uclar[1]
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			return p.distance_to(q) <= d.sarkac_eni + d.sovalye_yaricapi
		ArenaNesnesi.Tur.DIKEN:
			return p.distance_to(Vector2(n.u, n.v)) <= d.diken_yaricapi
	return false

func _mac(tohum: int, cfg0: Dictionary, cfg1: Dictionary, iksir: Array, kalite: Array, puan: Array, olay: bool) -> Dictionary:
	_oyun(tohum, olay, puan)
	o.duelloya_atla(iksir, kalite)
	kayit = {"bag": [0, 0], "bag_isabet": [0, 0], "bag_dolu": [0, 0], "iksir": [0, 0], "iksir_bos": [0, 0],
		"nesne": [0, 0], "dusus": [], "atiliyordu": [false, false], "olay_hasar": [0.0, 0.0], "son": "",
		"kilic_hasar": [0.0, 0.0], "inis_t": [-1.0, -1.0], "inis_bosluk": [], "kurtarma": 0, "sekme": 0, "basis_m": [],
		"once_can": [100.0, 100.0]}
	son_itme = [{}, {}]
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum * 7919 + 13
	var st := [{"karar": 0.0, "tut": 0.0, "tepki": -1.0}, {"karar": 0.0, "tut": 0.0, "tepki": -1.0}]
	var cfg := [cfg0, cfg1]
	var kare := 0
	var guard := 0
	while o.faz == "duello" and o.duello_t < 180.0 and guard < 60 * 400:
		guard += 1
		kare_olay = [[], []]
		var once := [o.sovalyeler[0].can, o.sovalyeler[1].can]
		kayit["once_can"] = once
		for i in 2:
			kayit["atiliyordu"][i] = o.sovalyeler[i].atiliyor()
			_bot(i, rng, st[i], cfg[i])
		o._process(DT)
		for b in bekleyen_dusus:
			if b["kayit"]["yakin"] == null:
				b["kayit"]["yakin"] = false   # kurtarma sonradan _kurtarildi ile true yapilir
		bekleyen_dusus.clear()
		for i in 2:
			var d: float = once[i] - o.sovalyeler[i].can
			if d > 0.0 and kare_olay[i].is_empty():
				kare_olay[i].append("diken")
			for k in kare_olay[i]:
				if k.begins_with("olay_"):
					kayit["olay_hasar"][i] += d
		if o.faz != "duello":
			var olen := []
			for i in 2:
				if o.sovalyeler[i].olu:
					olen.append(i)
			var nedenler := []
			for i in olen:
				nedenler.append(",".join(kare_olay[i]) if not kare_olay[i].is_empty() else "?")
			kayit["son"] = "|".join(nedenler)
	var sonuc := {"ani_olum": bool(o.get("ani_olum")) if "ani_olum" in o else false, "kazanan": o.kazanan if o.faz != "duello" else -1, "sure": o.duello_t, "can": [o.sovalyeler[0].can, o.sovalyeler[1].can]}
	sonuc.merge(kayit)
	o.titresim.hepsini_durdur(o)
	o.free()
	return sonuc

func _ozet(ad: String, sonuclar: Array, takim0_ilgi := true) -> void:
	var k := [0, 0, 0]
	var zaman := 0
	var sureler := []
	var nedenler := {}
	var dusus_neden := {}
	var dusus_say := 0
	var bag := [0, 0]
	var bag_is := [0, 0]
	var bag_dolu := [0, 0]
	var iksir := [0, 0]
	var olay_son := 0
	var olay_hasar := 0.0
	var ruh_m := []
	var oldurucu_dusus := 0
	var dus_yakin := 0
	var dus_uzak := 0
	var dus_bilinmiyor := 0
	var kh := 0.0
	var top_sure := 0.0
	var bosluk := []
	var nesne := [0, 0]
	var kurtarma := 0
	var basis_m := []
	var sekme := 0
	var ani := 0
	var ani_kazanan := [0, 0]
	var aday := 0
	var aday_kurtuldu := 0
	var dus_hasar := 0.0
	var dus_hasar_n := 0
	for s in sonuclar:
		kurtarma += s["kurtarma"]
		basis_m.append_array(s["basis_m"])
		sekme += s["sekme"]
		if s["ani_olum"]:
			ani += 1
			if s["kazanan"] in [0, 1]:
				ani_kazanan[s["kazanan"]] += 1
		if s["kazanan"] < 0:
			zaman += 1
		else:
			k[s["kazanan"]] += 1
		sureler.append(s["sure"])
		var n: String = s["son"]
		var cat := "?"
		if n.find("ucurum") >= 0:
			cat = "ucurum(" + n + ")"
			oldurucu_dusus += 1
		elif n.find("kilic") >= 0:
			cat = n
		else:
			cat = n
		if n.find("olay_") >= 0:
			olay_son += 1
		var kisa := n.split(",")[0]
		if n.find("ucurum") >= 0:
			for part in n.split(","):
				if part.begins_with("ucurum"):
					kisa = part
		nedenler[kisa] = nedenler.get(kisa, 0) + 1
		for dd in s["dusus"]:
			dusus_say += 1
			dusus_neden[dd["neden"]] = dusus_neden.get(dd["neden"], 0) + 1
			ruh_m.append(dd["ruh_mesafe"])
			var co: float = dd["can_once"]
			if dd["can_sonra"] > 0.0:
				dus_hasar += co - dd["can_sonra"]
				dus_hasar_n += 1
			if co > 15.0 and co <= 25.0:
				aday += 1
				if dd["can_sonra"] > 0.0 and dd.get("kurtarildi", false):
					aday_kurtuldu += 1
			if dd["yakin"] == null:
				dus_bilinmiyor += 1
			elif dd["yakin"]:
				dus_yakin += 1
			else:
				dus_uzak += 1
		top_sure += s["sure"]
		bosluk.append_array(s["inis_bosluk"])
		for i in 2:
			kh += s["kilic_hasar"][i]
			nesne[i] += s["nesne"][i]
			bag[i] += s["bag"][i]
			bag_is[i] += s["bag_isabet"][i]
			bag_dolu[i] += s["bag_dolu"][i]
			iksir[i] += s["iksir"][i]
			olay_hasar += s["olay_hasar"][i]
	sureler.sort()
	var ort := 0.0
	for x in sureler:
		ort += x
	ort /= maxf(1, sureler.size())
	var N := sonuclar.size()
	print("== ", ad, "  (N=%d)" % N)
	print("  kazanan mavi/kirmizi/berabere: %d / %d / %d ; zaman asimi %d ; mavi orani %.1f%%" % [k[0], k[1], k[2], zaman, 100.0 * (k[0] + 0.5 * k[2]) / maxf(1, N)])
	print("  duello suresi ort %.1f, medyan %.1f, p10 %.1f, p90 %.1f" % [ort, sureler[N / 2], sureler[N / 10], sureler[N * 9 / 10]])
	print("  son darbe: ", nedenler)
	print("  ucurumla biten mac %d (%.1f%%) ; son darbesi olay olan mac %d (%.1f%%; karar 5 sonrasi 0 olmali)" % [oldurucu_dusus, 100.0 * oldurucu_dusus / N, olay_son, 100.0 * olay_son / N])
	if dus_bilinmiyor < dusus_say:
		print("  dusus yakin ruhla %d / uzak ruhla %d (sovalye.son_dusus_yakin)" % [dus_yakin, dus_uzak])
	else:
		print("  dusus yakin/uzak: atlandi (sovalyede son_dusus_yakin yok)")
	print("  RUH KURTARMA (karar 8): kurtarma %d / dusus %d ; hayatta kalan dususte ort hasar %.1f ; olumcul-aday (15<can<=25) %d, kurtarmayla kalan %d" % [kurtarma, dusus_say, dus_hasar / maxf(1, dus_hasar_n), aday, aday_kurtuldu])
	if basis_m.size() > 0:
		var bm := 0.0
		for x in basis_m:
			bm += x
		print("  ruh basis anindaki mesafe ort %.2f m (n=%d)" % [bm / basis_m.size(), basis_m.size()])
	print("  SEKME (karar 9): kilic_sekti toplam %d, mac basina %.2f ; ANI OLUM (karar 10): %d mac (%.1f%%), kazanan mavi/kirmizi %d / %d" % [sekme, float(sekme) / N, ani, 100.0 * ani / N, ani_kazanan[0], ani_kazanan[1]])
	print("  dusus/mac %.2f ; nedenler %s" % [float(dusus_say) / N, dusus_neden])
	var rm := 0.0
	var yakin3 := 0
	for x in ruh_m:
		rm += x
		if x <= 3.0:
			yakin3 += 1
	if ruh_m.size() > 0:
		print("  dusus aninda ruh-sovalye mesafe ort %.2f m, <=3 m: %d/%d" % [rm / ruh_m.size(), yakin3, ruh_m.size()])
	print("  bag doldu/mac m %.2f k %.2f ; bag hamlesi/mac m %.2f k %.2f ; isabet %d/%d" % [float(bag_dolu[0]) / N, float(bag_dolu[1]) / N, float(bag[0]) / N, float(bag[1]) / N, bag_is[0] + bag_is[1], bag[0] + bag[1]])
	bosluk.sort()
	print("  kilic DPS (sovalye basina) %.2f ; nesne tetik/mac %.2f ; inisten sonra ilk hasara kadar medyan %.2f sn (n=%d)" % [kh / maxf(top_sure, 1.0) / 2.0, float(nesne[0] + nesne[1]) / N, bosluk[bosluk.size() / 2] if bosluk.size() > 0 else -1.0, bosluk.size()])
	print("  iksir/mac m %.2f k %.2f ; olay hasari/mac %.1f" % [float(iksir[0]) / N, float(iksir[1]) / N, olay_hasar / N])

func _calis() -> void:
	var yuk: Array = []
	OS.execute("uptime", [], yuk)
	print("makine: ", "".join(yuk).strip_edges())
	var sen := _arg("--senaryo", "temel")
	hasar_k = float(_arg("--hasar_k", "1.0"))
	can_iks = float(_arg("--can", "-1"))
	guclu_k = float(_arg("--guclu_k", "-1"))
	var n := int(_arg("--n", "40"))
	var bas := int(_arg("--bas", "1"))
	var hepsi := [[0, 1, 2], [0, 1, 2]]
	var yok := [[], []]
	var res := []
	var t0 := Time.get_ticks_msec()
	match sen:
		"temel":     # test 25 botu, iksirsiz, olay acik
			for i in n: res.append(_mac(bas + i, {}, {}, yok, [0.0, 0.0], [0, 0], true))
		"temel_kenar":
			for i in n: res.append(_mac(bas + i, {"kenar": true}, {"kenar": true}, yok, [0.0, 0.0], [0, 0], true))
		"olaysiz":
			for i in n: res.append(_mac(bas + i, {"kenar": true}, {"kenar": true}, yok, [0.0, 0.0], [0, 0], false))
		"iksir_10":   # mavi 3 iksir kalite 0 (1,0), kirmizi yok; yari maclarda taraf degistir
			for i in n:
				var m := i % 2 == 0
				var c := {"kenar": true, "iksir": true}
				var r := _mac(bas + i, c if m else {"kenar": true}, {"kenar": true} if m else c, [[0, 1, 2], []] if m else [[], [0, 1, 2]], [0.0, 0.0], [0, 0], true)
				if not m: r["kazanan"] = 1 - r["kazanan"] if r["kazanan"] in [0, 1] else r["kazanan"]
				res.append(r)
		"iksir_13":
			for i in n:
				var m := i % 2 == 0
				var c := {"kenar": true, "iksir": true}
				var r := _mac(bas + i, c if m else {"kenar": true}, {"kenar": true} if m else c, [[0, 1, 2], []] if m else [[], [0, 1, 2]], [1.0, 1.0], [0, 0], true)
				if not m: r["kazanan"] = 1 - r["kazanan"] if r["kazanan"] in [0, 1] else r["kazanan"]
				res.append(r)
		"kalite_13v10":  # iki tarafin da 3 iksiri, mavi 1,3 kirmizi 1,0 (taraf degistirerek)
			for i in n:
				var m := i % 2 == 0
				var c := {"kenar": true, "iksir": true}
				var r := _mac(bas + i, c, c, hepsi, [1.0, 0.0] if m else [0.0, 1.0], [0, 0], true)
				if not m: r["kazanan"] = 1 - r["kazanan"] if r["kazanan"] in [0, 1] else r["kazanan"]
				res.append(r)
		"iksir_simetrik":
			for i in n: res.append(_mac(bas + i, {"kenar": true, "iksir": true}, {"kenar": true, "iksir": true}, hepsi, [0.5, 0.5], [0, 0], true))
		"guclu":    # mavi guclu (taraf degistirerek), iksirsiz
			for i in n:
				var m := i % 2 == 0
				var r := _mac(bas + i, {"kenar": true}, {"kenar": true}, yok, [0.0, 0.0], [5, 0] if m else [0, 5], true)
				if not m: r["kazanan"] = 1 - r["kazanan"] if r["kazanan"] in [0, 1] else r["kazanan"]
				res.append(r)
		"guclu_tam":  # iki taraf iksir+nesne kullanir, mavi guclu
			for i in n:
				var m := i % 2 == 0
				var c := {"kenar": true, "iksir": true, "nesne": true}
				var r := _mac(bas + i, c, c, hepsi, [0.5, 0.5], [5, 0] if m else [0, 5], true)
				if not m: r["kazanan"] = 1 - r["kazanan"] if r["kazanan"] in [0, 1] else r["kazanan"]
				res.append(r)
		"tam":   # iki taraf iksir + nesne + kenar bilinci
			for i in n: res.append(_mac(bas + i, {"kenar": true, "iksir": true, "nesne": true}, {"kenar": true, "iksir": true, "nesne": true}, hepsi, [0.5, 0.5], [0, 0], true))
		"tek_can", "tek_hiz", "tek_dondurma", "iki_v_uc":
			var tek: Array = {"tek_can": [0], "tek_hiz": [1], "tek_dondurma": [2], "iki_v_uc": [0, 1, 2]}[sen]
			var karsi: Array = [1, 2] if sen == "iki_v_uc" else []
			for i in n:
				var m := i % 2 == 0
				var c := {"kenar": true, "iksir": true}
				var r := _mac(bas + i, c, c, [tek, karsi] if m else [karsi, tek], [0.5, 0.5], [0, 0], true)
				if not m: r["kazanan"] = 1 - r["kazanan"] if r["kazanan"] in [0, 1] else r["kazanan"]
				res.append(r)
		"bag_yok":  # mavi bag hamlesi kullanmaz
			for i in n:
				var m := i % 2 == 0
				var c := {"kenar": true, "bag": false}
				var r := _mac(bas + i, c if m else {"kenar": true}, {"kenar": true} if m else c, yok, [0.0, 0.0], [0, 0], true)
				if not m: r["kazanan"] = 1 - r["kazanan"] if r["kazanan"] in [0, 1] else r["kazanan"]
				res.append(r)
	_ozet(sen, res)
	print("  (sure %.1f sn gercek)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)
