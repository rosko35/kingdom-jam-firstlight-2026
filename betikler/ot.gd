class_name Ot
extends RefCounted

# Son Savas: arenaya dagilmis buyulu ot. Ortak havuz: iki ruh da ayni otlar icin yarisir.
# Alinan ot gorunmez olur, denge.ot_yeniden_cikma sn sonra baska bir yerde yeniden cikar.
# Adlar, renkler ve harfler yer tutucu (Kaan yeniden cizer); sira = cesit kimligi.

const ADLAR := ["kan cicegi", "altin kok", "ruzgar otu", "simsek yapragi", "buz dikeni", "ay mantari"]
const RENKLER := [Color("#ff4a6a"), Color("#ffb030"), Color("#6aff7a"), Color("#fff04a"),
		Color("#9af0ff"), Color("#c890ff")]
const SIMGE := ["*", "&", "~", "Z", "^", "n"]     # gostergede otun tek harflik simgesi

var cesit := 0
var u := 0.0
var v := 0.0
var aktif := true
var kalan := 0.0                  # alinmissa yeniden cikmaya kalan sure
var faz := 0.0                    # salinma animasyonu

func _init(p_cesit: int, p: Vector2, p_faz := 0.0) -> void:
	cesit = p_cesit
	u = p.x
	v = p.y
	faz = p_faz

func al(d: SavasDenge) -> void:
	aktif = false
	kalan = d.ot_yeniden_cikma
