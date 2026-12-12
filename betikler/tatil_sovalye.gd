class_name TatilSovalye
extends RefCounted

# Vice City Tatili: sovalyenin durumu (yurur, altin tutar, hediye alir ve esine verir). Kurallar vice_city_tatili.gd'de.

var takim := 0
var girdi_i := 0
var a := 0.0                     # ekran eksenli metre (bkz. TatilDenge)
var b := 0.0
var yon := 0.0                   # (u, v) duzleminde bakis acisi (karakter katmani)
var hiz := Vector2.ZERO          # (a, b) m/sn
var adim_faz := 0.0              # yuruyus salinimi
var altin := 0
var hediye := ""                 # "", "cicek", "kolye"
var gorev := 1                   # 1 cicek, 2 kolye, 3 = ikisi de bitti
var ver_kalan := 0.0             # hediye verme pozu (sn)
var bitis_t := -1.0              # iki gorevi bitirdigi oyun zamani
# ortak karakter katmani uyumu (Alev Diyari odunu; burada yok)
var isi := 0.0
var tutustu := false

func bitti() -> bool:
	return gorev > 2

# Siradaki gorevin urunu
func urun() -> String:
	return "cicek" if gorev == 1 else ("kolye" if gorev == 2 else "")
