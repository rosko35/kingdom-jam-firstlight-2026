class_name Muhur
extends RefCounted

# Golge Mahzeni: yerdeki gizli runlu muhur. Yalnizca bir isik alanindayken gorunur ve kirilabilir.
# ODAK ISIGI (13 Aralik, Emre karari; sayilar varsayim): kendi ruhu DAR isikla ustunde durursa muhur
# isinir; isinmis muhur daha az vurusla kirilir (denge.odak_vurus_sayisi).

var takim := 0
var sira := 0              # 0, 1, 2 (kacinci muhur)
var u := 0.0               # dunya konumu
var v := 0.0
var vurus := 0             # alinan kilic vurusu
var kirik := false
var aydinlik := false      # bu kare bir isik alaninin icinde mi
var parlama := 0.0         # vurus / kapanma ani parlamasi (cizim icin, sn)
var isinma := 0.0          # odak isigi: 0..1 (1 = isindi)
var isinmis := false       # isinma 1'e ulasti; tamamen soguyana (0) kadar isinmis kalir (VARSAYIM)

func _init(p_takim: int, p_sira: int, p_u: float, p_v: float) -> void:
	takim = p_takim
	sira = p_sira
	u = p_u
	v = p_v

# Kirilmasi icin gereken vurus sayisi (isinmisken azalir).
func kirilma_esigi(d: MahzenDenge) -> int:
	return d.odak_vurus_sayisi if isinmis else d.muhur_vurus_sayisi

# Golem yakalayinca: muhur yeniden kapanir, vuruslar sifirlanir.
func kapat(p_parlama: float = 0.6) -> void:
	kirik = false
	vurus = 0
	parlama = p_parlama
	isinma = 0.0
	isinmis = false
