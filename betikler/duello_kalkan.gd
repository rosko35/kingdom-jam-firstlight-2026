class_name DuelloKalkan
extends RefCounted

# Ruhun bastigi kalkan kubbesi. Sahibiyle birlikte hareket eder. Yalniz veri.

var takim := 0
var sahip = null              # korunan oyuncu (sovalye ya da ruh)
var basan = null              # kalkani basan ruh
var u := 0.0
var v := 0.0
var yaricap := 1.7
var kalan := 1.6
var sure := 1.6
var dayaniklilik := 20.0
var son_vurus_t := 999.0      # son emilen vurustan / deflect'ten beri gecen sure
var bitti := false

func p() -> Vector2:
	return Vector2(u, v)
