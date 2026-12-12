class_name TatilBot
extends Girdi

# Vice City Tatili icin sahte oyuncu (yalnizca test ve ekran goruntusu araci; oyunda kullanilmaz).
# Ruh: en yakin altina gider, doluyken (ya da gereken kadar topladiysa) sovalyesine doner; sovalye hediye
# tasiyorsa ona gider. Sovalye: altini yetiyorsa siradaki urunun tezgahina gidip Carpi'ya basar, yetmiyorsa
# tezgahin onunde bekler; hediye tasiyorsa esine yurur ve yakininda Carpi'ya basar.
# zorla_bas: hemen Carpi'ya basar (ekran araci: "altin yetmedi" goruntusu).

var oyun: Node = null
var oyuncu_i := 0
var acik := true
var zorla_bas := false
var _yon := Vector2.ZERO
var _bas_bekle := 0.0
var _rng := RandomNumberGenerator.new()

func _init(p_oyun: Node, p_oyuncu: int, tohum := 1) -> void:
	super(p_oyuncu, -1)
	oyun = p_oyun
	oyuncu_i = p_oyuncu
	_rng.seed = tohum * 613 + p_oyuncu

func yon() -> Vector2:
	return _yon

func guncelle() -> void:
	_onceki = _basili.duplicate()
	_basili = {}
	_yon = Vector2.ZERO
	if not acik or oyun == null or not oyun.hareket_serbest():
		return
	var t := oyuncu_i / 2
	var s: TatilSovalye = oyun.sovalyeler[t]
	var r: TatilRuh = oyun.ruhlar[t]
	var d: TatilDenge = oyun.denge
	_bas_bekle = maxf(0.0, _bas_bekle - 1.0 / 60.0)
	if zorla_bas:
		zorla_bas = false
		_basili["a"] = true
		return
	if oyuncu_i % 2 == 0:
		_sovalye(s, r, d)
	else:
		_ruh(s, r, d)

func _git(nereden: Vector2, nereye: Vector2, olu := 0.15) -> float:
	var f := nereye - nereden
	var l := f.length()
	if l > olu:
		_yon = f / l if l > 0.6 else f / l * maxf(0.35, l / 0.6)
	return l

func _bas() -> void:
	if _bas_bekle > 0.0 or _onceki.get("a", false):
		return
	_basili["a"] = true
	_bas_bekle = 0.2

func _sovalye(s: TatilSovalye, r: TatilRuh, d: TatilDenge) -> void:
	var p := Vector2(s.a, s.b)
	if s.bitti():
		return
	if s.hediye != "":
		var l := _git(p, Vector2(r.a, r.b), d.verme_menzili * 0.6)
		if l <= d.verme_menzili * 0.85:
			_bas()
		return
	var dk: int = ViceCityTatili.URUN_DUKKANI[s.urun()]
	var on: Vector2 = oyun.dukkan_onu(dk)
	var l2 := _git(p, on, 0.2)
	if s.altin >= d.fiyat(s.urun()) and l2 <= d.satin_alma_menzili * 0.7:
		_bas()

func _ruh(s: TatilSovalye, r: TatilRuh, d: TatilDenge) -> void:
	var p := Vector2(r.a, r.b)
	var sp := Vector2(s.a, s.b)
	if s.bitti() or s.hediye != "":
		_git(p, sp + Vector2(0.0, 0.6), 0.5)
		return
	var gereken: int = d.fiyat(s.urun()) - s.altin
	if r.tasinan >= d.ruh_tasima or (r.tasinan > 0 and r.tasinan >= gereken):
		_git(p, sp, 0.4)
		return
	var en_iyi := Vector2.INF
	var en_l := INF
	for k in oyun.altinlar:
		if not k["aktif"]:
			continue
		var q := Vector2(k["a"], k["b"])
		var l := p.distance_to(q)
		if l < en_l:
			en_l = l
			en_iyi = q
	if en_iyi != Vector2.INF:
		_git(p, en_iyi, 0.05)
	elif r.tasinan > 0:
		_git(p, sp, 0.4)

func titret(_z: float, _g: float, _s: float) -> void:
	pass

func titresimi_durdur() -> void:
	pass

func bagli() -> bool:
	return true
