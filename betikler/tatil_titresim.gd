class_name TatilTitresim
extends RefCounted

# Vice City Tatili kol titresimi (tek vuruslar; surekli titresim yok). Siddetler denge kaynaginda (VARSAYIM).
# Ruh: altin aldi. Ruh + sovalye: altin akti, hediye verildi. Sovalye: satin aldi, altin yetmedi.
# Bolum tamam: dort kol. Oyun disinda (giris, sonuc) ve duraklatmada hicbir kol titremez.

var tek_kayit: Array = []         # [girdi, kaynak] (test icin)

func tek(oyun: Node, i: int, deger: Vector3, kaynak: String) -> void:
	var g: Girdi = oyun.girdiler[i]
	if not g.titresim_acik:
		return
	g.titret(deger.x, deger.y, deger.z)
	tek_kayit.append([i, kaynak])

func guncelle(oyun: Node) -> void:
	var acik: bool = oyun.oyunda() and not oyun.duraklatildi
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		if g.titresim_acik and not acik:
			g.titresimi_durdur()
		g.titresim_acik = acik

func hepsini_durdur(oyun: Node) -> void:
	for i in 4:
		oyun.girdiler[i].titresimi_durdur()
	tek_kayit.clear()
