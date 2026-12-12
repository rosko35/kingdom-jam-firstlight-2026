extends SceneTree

# Iki takimli yaris olcumu (kolsuz). Calistirma:
#   Godot --headless --path . --script res://betikler/yaris_olcumu.gd
# "Kacinir" = 3 m ilerideki en serin noktaya kayan otopilot; "dumduz" = hic kacmayan oyuncu.

class Sahte extends Girdi:
	var _yon := Vector2.ZERO
	var _bas_a := false
	func _init() -> void: super(0, -1)
	func guncelle() -> void: pass
	func yon() -> Vector2: return _yon
	func basili(_x: String) -> bool: return false
	func yeni_basildi(x: String) -> bool: return x == "a" and _bas_a
	func titret(_z: float, _g: float, _s: float) -> void: pass
	func bagli() -> bool: return true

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

func _yaris(ad: String, a_kacar: bool, b_kacar: bool) -> void:
	var d := Denge.new()
	var p := Parkur.new(d)
	var s := [Sovalye.new(0, p.serit_u[0]), Sovalye.new(1, p.serit_u[1])]
	var r := [Ruh.new(0, p.serit_u[0]), Ruh.new(1, p.serit_u[1])]
	var gs := [Sahte.new(), Sahte.new()]
	var gr := [Sahte.new(), Sahte.new()]
	for i in 2:
		gr[i]._bas_a = true                 # ruh durmadan kurtarmaya/sondurmeye calisir
	var dt := 1.0 / 60.0
	var t := 0.0
	var lav := -4.0
	var yanik := [0, 0]
	var onceki := [false, false]
	while t < 140.0 and not (s[0].bitirdi or s[0].yandi) and not (s[1].bitirdi or s[1].yandi):
		p.guncelle(dt)
		for i in 2:
			var kacar: bool = a_kacar if i == 0 else b_kacar
			gs[i]._yon = _kacin(p, s[i], d) if kacar else Vector2(0, -1)
			gr[i]._yon = Vector2(0.0, -1.0) if r[i].v < s[i].v + 1.0 else Vector2.ZERO
			s[i].guncelle(dt, gs[i], p, d, true, lav)
			r[i].guncelle(dt, gr[i], s[i], p, d, true)
			if s[i].diz_kalan > 0.0 and not onceki[i]:
				yanik[i] += 1
			onceki[i] = s[i].diz_kalan > 0.0
		if t > d.lav_gecikmesi:
			var onde: float = -1000.0
			for i in 2:
				if not s[i].yandi:
					onde = maxf(onde, s[i].v)
			var oran: float = clampf(maxf(onde, 0.0) / d.parkur_uzunlugu, 0.0, 1.0)
			lav += lerpf(d.lav_baslangic_hizi, d.lav_bitis_hizi, oran) * dt
			lav = maxf(lav, onde - d.lav_en_cok_geride)
		t += dt
	print("%s  (%.1f sn)" % [ad, t])
	for i in 2:
		print("   takim %d: %6.1f m  %s  odun yandi: %d kez  lav farki: %.1f m"
				% [i, s[i].v, ("BITIRDI" if s[i].bitirdi else ("YANDI " if s[i].yandi else "geride")),
				yanik[i], s[i].v - lav])

func _initialize() -> void:
	_yaris("A kacinir / B dumduz", true, false)
	_yaris("ikisi de kacinir", true, true)
	_yaris("ikisi de dumduz", false, false)
	quit()
