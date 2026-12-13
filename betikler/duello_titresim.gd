class_name DuelloTitresim
extends RefCounted

# Duello kol titresimi (savas_titresim.gd yaklasimi). Oyunun `kare_olaylari`ni okur; kural bilmez.
# - Tek vurus: kombo isabeti (veren / alan), bitirici, tekme, duvara carpma, dalis, top isabeti
#   (alan / atan takimin ruhu), kilicla sektirme, heal, bond ulti, buyuk patlama (HERKESE), nakavt.
# - Surekli: can %30'un altinda kalp atisi (ciftli kisa vurus).
# Raunt disinda (geri sayim, ara, sonuc) ve duraklatmada hicbir kol titremez. Siddetler dengede (varsayim).

const DengeT := preload("res://betikler/duello_denge.gd")

var tek_kayit: Array = []         # [girdi sirasi, kaynak] (test icin)
var _kalp := [0.0, 0.0, 0.0, 0.0]

func tek(oyun: Node, i: int, deger: Vector3, kaynak: String, zorla := false) -> void:
	if i < 0 or i > 3:
		return
	var g: Girdi = oyun.girdiler[i]
	if zorla:
		g.titret_zorla(deger.x, deger.y, deger.z)
	elif not g.titresim_acik:
		return
	else:
		g.titret(deger.x, deger.y, deger.z)
	if tek_kayit.size() > 256:
		tek_kayit.clear()
	tek_kayit.append([i, kaynak])

static func _sira(takim: int, rol: int) -> int:
	return takim * 2 + rol if takim >= 0 and rol >= 0 else -1

func guncelle(dt: float, oyun: Node) -> void:
	var d: DengeT = oyun.denge
	var acik: bool = (oyun.faz == "raunt" or oyun.faz == "son_vurus") and not oyun.duraklatildi
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		if g.titresim_acik and not acik:
			g.titresimi_durdur()
		g.titresim_acik = acik
	for e in oyun.kare_olaylari:
		var t: int = e["takim"]
		match e["tur"]:
			"kombo_isabet":
				var bitirici: bool = e["adim"] >= d.kombo_hasar.size()
				tek(oyun, _sira(t, 0), d.titresim_bitirici_veren if bitirici else d.titresim_isabet_veren, "isabet_veren")
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]),
						d.titresim_bitirici_alan if bitirici else d.titresim_isabet_alan,
						"bitirici" if bitirici else "isabet")
			"tekme_isabet":
				tek(oyun, _sira(t, 0), d.titresim_tekme_veren, "tekme_veren")
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_tekme_alan, "tekme")
			"blok":
				tek(oyun, _sira(t, 0), d.titresim_blok, "blok")
			"parry":
				tek(oyun, _sira(t, 0), d.titresim_parry if e.get("mukemmel", false) else d.titresim_blok,
						"parry" if e.get("mukemmel", false) else "blok_tuttu")
			"hucum":
				tek(oyun, _sira(t, 0), d.titresim_hucum, "hucum")
			"hucum_isabet":
				tek(oyun, _sira(t, 0), d.titresim_bitirici_veren, "hucum_veren")
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_hucum_alan, "hucum_alan")
			"kaldir_isabet":
				tek(oyun, _sira(t, 0), d.titresim_kaldir_veren, "kaldir_veren")
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_kaldir_alan, "kaldir")
			"agir_yuk":
				tek(oyun, _sira(t, 0), d.titresim_agir_yuk, "agir_yuk")
			"agir_isabet":
				tek(oyun, _sira(t, 0), d.titresim_agir_veren, "agir_veren")
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_agir_alan, "agir_alan")
			"dalga_hazir":
				tek(oyun, _sira(t, 0), d.titresim_dalga_hazir, "dalga_hazir")
			"dalga_savur":
				tek(oyun, _sira(t, 0), d.titresim_dalga, "dalga")
			"dalga_isabet":
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_dalga_alan, "dalga_alan")
			"duvara_carpti":
				tek(oyun, _sira(t, e["rol"]), d.titresim_duvar, "duvar")
			"dalis_inis":
				tek(oyun, _sira(t, 0), d.titresim_dalis, "dalis")
			"top_isabet":
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_top_alan, "top")
				tek(oyun, _sira(t, 1), d.titresim_top_veren, "top_veren")
			"top_sektirildi":
				tek(oyun, _sira(t, 0), d.titresim_sektirme, "sektirme")
			"heal_basladi":
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_heal, "heal")
			"ulti_doldu":
				tek(oyun, _sira(t, 0), d.titresim_ulti_doldu, "ulti_doldu")
				tek(oyun, _sira(t, 1), d.titresim_ulti_doldu, "ulti_doldu")
			"ulti_basladi":
				for i in 4:
					tek(oyun, i, d.titresim_ulti_basladi, "ulti_basladi")
			"ulti_dalga":
				tek(oyun, _sira(t, 0), d.titresim_ulti_dalga, "ulti_dalga")
				tek(oyun, _sira(t, 1), d.titresim_ulti_dalga, "ulti_dalga")
			"ulti_isabet":
				tek(oyun, _sira(e["hedef_takim"], e["hedef_rol"]), d.titresim_ulti_alan, "ulti_alan")
			"toplar_carpisti":
				for i in 4:
					tek(oyun, i, d.titresim_patlama, "patlama")
			"nakavt":
				tek(oyun, _sira(t, e["rol"]), d.titresim_nakavt, "nakavt", true)
	# dusuk can: kalp atisi (0'da ve 0,18'de birer vurus)
	for i in 4:
		var o = oyun.oyuncular[i]
		if acik and oyun.faz == "raunt" and o.ayakta and o.can < o.can_ust * d.dusuk_can_esigi and not oyun.ani_olum:
			var once: float = _kalp[i]
			var simdi := once + dt
			if once <= 0.0 or (once < 0.18 and simdi >= 0.18):
				tek(oyun, i, d.titresim_kalp, "kalp")
			_kalp[i] = simdi if simdi < d.kalp_araligi else 0.0
			if once <= 0.0:
				_kalp[i] = maxf(dt, 0.0001)
		else:
			_kalp[i] = 0.0

func hepsini_durdur(oyun: Node) -> void:
	for i in 4:
		oyun.girdiler[i].titresimi_durdur()
	_kalp = [0.0, 0.0, 0.0, 0.0]
	tek_kayit.clear()
