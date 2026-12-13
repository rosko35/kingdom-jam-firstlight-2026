class_name DuelloMermi
extends RefCounted

# Alev topu (ruhun Kare'si). Yalniz veri; hareket ve carpisma duello.gd'de.

var kimlik := 0
var takim := 0
var u := 0.0
var v := 0.0
var z := 1.0
var hiz := Vector2.ZERO
var yaricap := 0.35
var yas := 0.0
var sekti := false            # kilicla sektirildi ya da kalkanla deflect edildi
var yol := 0.0                # son atis / sekmeden beri gidilen yol (menzil)
var hasar_carpani := 1.0
var bitti := false
var carpismaz := 0.0          # sektirme / deflect sonrasi baska topla carpismama suresi (kalan)
var atan := -1                # oyuncular dizisindeki sira (son sahip)

func p() -> Vector2:
	return Vector2(u, v)
