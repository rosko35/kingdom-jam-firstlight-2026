class_name SavasTitresim
extends RefCounted

# Son Savas kol titresimi (Golge Mahzeni'ndeki mahzen_titresim.gd yaklasimi):
# - Tek vurus (tek()): isabet alan/veren, parry, mukemmel parry, muhurleme isabeti, iksir, nesne,
#   ucurumdan dusme (sovalye + ruh), inis, dag olayi uyarisi ve isabeti.
# - Surekli: kenara yakin sovalye hafif ugultu; can %30 altinda kalp atisi (ciftli kisa vurus).
# Oyun disinda (geri sayim, sonuc) ve duraklatmada hicbir kol titremez.

var son_istek := {}               # girdi indeksi -> [zayif, guclu, kaynak] (test icin)
var _gonderilen := {}
var _tek_kalan := [0.0, 0.0, 0.0, 0.0]
var _kalp := [0.0, 0.0]           # takim -> bir sonraki kalp vurusuna kalan
var tek_kayit: Array = []         # [girdi, kaynak] (test icin)

func tek(oyun: Node, i: int, deger: Vector3, kaynak: String) -> void:
	var g: Girdi = oyun.girdiler[i]
	if not g.titresim_acik:
		return
	g.titret(deger.x, deger.y, deger.z)
	_tek_kalan[i] = deger.z
	_gonderilen.erase(i)
	tek_kayit.append([i, kaynak])

func guncelle(dt: float, oyun: Node) -> void:
	var d: SavasDenge = oyun.denge
	var acik: bool = oyun.oyunda() and not oyun.duraklatildi
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		if g.titresim_acik and not acik:
			g.titresimi_durdur()
			_gonderilen.erase(i)
			_tek_kalan[i] = 0.0
		g.titresim_acik = acik
		_tek_kalan[i] = maxf(0.0, _tek_kalan[i] - dt)
	var istekler := {}
	if acik and oyun.faz == "duello":
		for t in 2:
			var s: SavasSovalye = oyun.sovalyeler[t]
			if s.olu:
				continue
			if oyun.kenar_yakin[t]:
				istekler[t * 2] = [d.titresim_kenar.x, d.titresim_kenar.y, "kenar"]
			# kalp atisi: ciftli kisa vurus
			if s.can < d.can * d.dusuk_can_esigi:
				# dongu icinde gecen sure: 0'da ve 0,18'de birer vurus ("tuk-tuk")
				var once: float = _kalp[t]
				var simdi := once + dt
				if once <= 0.0 or (once < 0.18 and simdi >= 0.18):
					tek(oyun, t * 2, d.titresim_kalp, "kalp")
				_kalp[t] = simdi if simdi < d.kalp_araligi else 0.0
				if once <= 0.0:
					_kalp[t] = maxf(dt, 0.0001)
			else:
				_kalp[t] = 0.0
	son_istek = istekler
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		if _tek_kalan[i] > 0.0:
			continue
		var eski = _gonderilen.get(i)
		if not istekler.has(i):
			if eski != null:
				g.titresimi_durdur()
				_gonderilen.erase(i)
			continue
		var ist: Array = istekler[i]
		if eski == null or eski[2] <= dt * 2.0:
			g.titret(ist[0], ist[1], d.titresim_yenileme)
			_gonderilen[i] = [ist[0], ist[1], d.titresim_yenileme]
		else:
			eski[2] -= dt

func hepsini_durdur(oyun: Node) -> void:
	for i in 4:
		oyun.girdiler[i].titresimi_durdur()
	_gonderilen.clear()
	_tek_kalan = [0.0, 0.0, 0.0, 0.0]
	_kalp = [0.0, 0.0]
	son_istek = {}
	tek_kayit.clear()
