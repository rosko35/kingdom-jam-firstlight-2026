class_name KosuTitresim
extends RefCounted

# Hayat Kosusu kol titresimi. Siddetler denge kaynaginda (VARSAYIM).
# Kosucu: olum (guclu), tuzak yakini (uyaridaki tuzaga yakinken kisa vuruslar), checkpoint, ziplama.
# Tuzakci: basma, isabet, bosa gitme (bos basis da), yardim.
# Oyun disinda (geri sayim, sonuc) ve duraklatmada hicbir kol titremez.

var tek_kayit: Array = []         # [girdi, kaynak] (test icin)
var _yakin_bekleme := [0.0, 0.0]

func tek(oyun: Node, i: int, deger: Vector3, kaynak: String) -> void:
	var g: Girdi = oyun.girdiler[i]
	if not g.titresim_acik:
		return
	g.titret(deger.x, deger.y, deger.z)
	tek_kayit.append([i, kaynak])

func guncelle(dt: float, oyun: Node) -> void:
	var acik: bool = oyun.oyunda() and not oyun.duraklatildi
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		if g.titresim_acik and not acik:
			g.titresimi_durdur()
		g.titresim_acik = acik
	if not acik:
		return
	var d: KosuDenge = oyun.denge
	var p: KosuParkur = oyun.parkur
	# tuzak yakini: kosucu uyaridaki bir tuzagin kayasina yakinsa kisa vuruslar
	for t in 2:
		_yakin_bekleme[t] = maxf(0.0, _yakin_bekleme[t] - dt)
		var k: KosuKosucu = oyun.kosucular[t]
		if not k.kontrolde() or _yakin_bekleme[t] > 0.0:
			continue
		for tz: KosuTuzak in p.tuzaklar[t]:
			if tz.durum != "uyari":
				continue
			var r := p.kaya_kutu(t, tz.kaya, oyun.zaman)
			var q := Vector2(clampf(k.u, r.position.x, r.end.x), clampf(k.v, r.position.y, r.end.y))
			if q.distance_to(Vector2(k.u, k.v)) <= d.tuzak_yakini:
				tek(oyun, t * 2 + 1, d.titresim_yakin, "yakin")
				_yakin_bekleme[t] = 0.16
				break

func hepsini_durdur(oyun: Node) -> void:
	for i in 4:
		oyun.girdiler[i].titresimi_durdur()
	tek_kayit.clear()
	_yakin_bekleme = [0.0, 0.0]
