class_name AkisDurum
extends RefCounted
## Akis yoneticisinin (autoload `Akis`) disariya acik tek bayragi. Statik, yani autoload olmayan ortamlarda
## (headless testler, tek sahne calistirma) da guvenle okunur.
## zincir = true: oyunlar `Akis` ile art arda oynaniyor; sonuc ekraninda alt dugme (Carpi) "yeniden" degil "devam".
## Oyunlarin sonuc yazilari bunu okur (kosu / dans / duello / tatil arayuzu).

static var zincir := false
