shader_type canvas_item;
render_mode unshaded;

// Son Savas golgelendiricisi (tek ekran): dag zirvesindeki eski tapinak terasi (12 Aralik takim karari).
// Alev Diyari / Golge Mahzeni ile ayni ASCII kurallari: malzeme basina harf takimi ve rampa,
// once dolgu sonra harf, isik rampada KONUM secer, izgara dunyaya civili, bulaniklik / bloom yok,
// kare basina gurultu yok (bulutlar ve ruzgar yalnizca zamanla yavasca kayar).
// Teras merkezi (0,0), ust yuzu z = 0. Kenari duzensiz (sinir(): harmonikler + 48 kenar dilimi; oyun
// kurali ayni fonksiyonu kullanir). Kenarin disinda ucurum yuzu asagi iner, altta bulut denizi,
// bulutlardan uzak zirveler cikar. Dikey cisimler (sutun, ruzgar borusu, can diregi, kaya sivrisi)
// gercek silindir; sunaklar 45 derece donuk tas kutular; zirveler koni. Hucrenin isininda kameraya
// en yakin kati yuzey cizilir.

uniform sampler2D rampa : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 hucre = vec2(6.0, 10.0);
uniform ivec2 karo = ivec2(6, 10);
uniform vec2 kam_px = vec2(0.0);
uniform float olcek = 80.0;
uniform float zaman = 0.0;

uniform float arena_r = 9.0;
uniform vec4 harmonikler[4];       // kat, genlik, faz, -
uniform int harmonik_sayisi = 0;
uniform float kenar_ofs[48];
uniform float kenar = 0.45;
uniform float bulut_z = -3.4;
uniform vec4 sovalye_yer = vec4(0.0);    // u0, v0, u1, v1
uniform vec2 kenar_uyari = vec2(0.0);    // takim basina 0 / 1

uniform vec4 silindirler[24];      // u, v, yaricap, boy (tepe z)
uniform vec4 silindir_tur[24];     // tur (0 sutun, 1 ruzgar borusu, 2 can diregi, 3 kaya sivrisi), durum, takim, taban z
uniform int silindir_sayisi = 0;
uniform vec4 sunaklar[2];          // u, v, run parlamasi 0..1, hazir iksir orani 0..1
uniform vec4 sunak_boyut = vec4(0.58, 0.74, 0.95, 0.17);   // govde yari en, tabla yari en, boy, tabla kalinligi
uniform vec4 zirveler[8];          // u, v, egim, tepe z
uniform int zirve_sayisi = 0;
uniform vec4 sivriler[8];          // ucurumdan yukselen kaya sivrileri (koni): u, v, egim, tepe z
uniform int sivri_sayisi = 0;
uniform vec4 seritler[4];          // ruzgar borusu esinti seridi: u0, v0, u1, v1
uniform vec4 serit_durum[4];       // durum (0 yok, 1 uyari, 2 esinti), oran, takim, -
uniform int serit_sayisi = 0;
uniform vec4 sarkac = vec4(0.0);   // can diregi uclari: uc0.uv, uc1.uv
uniform vec4 sarkac_durum = vec4(0.0);  // durum, oran, takim, can yeri
uniform vec4 dikenler[4];          // u, v, yaricap, etkin
uniform vec4 diken_durum[4];       // takim, oran, -, -
uniform int diken_sayisi = 0;
// dag olaylari
uniform vec4 yildirim = vec4(0.0);      // u, v, yaricap, durum (0 yok, [1,2) uyari + oran, [2,3) dustu + oran)
uniform vec4 kaya = vec4(0.0);          // yol: bas.uv, son.uv
uniform vec4 kaya_durum = vec4(0.0);    // durum (1 uyari, 2 etkin), oran, yaricap, -
uniform vec4 buzlar[2];                 // u, v, yaricap, -
uniform vec4 buz_durum[2];              // durum (1 uyari, 2 etkin), oran, kalan (1 -> 0 erirken), -
uniform int buz_sayisi = 0;
uniform float parlama = 0.0;            // yildirim beyaz parlamasi 1 -> 0

const float IX = 0.70710678;
const float IY = 0.35355339;
const float K = 1.2247449;        // 1 m yukseklik = (u + K, v - K)

const int TAS = 1;
const int DERZ = 2;
const int RUN = 3;
const int KAR = 4;
const int YOSUN = 5;
const int KENAR = 6;
const int UCURUM = 7;
const int BULUT = 8;
const int ZIRVE = 9;
const int SUNAK = 10;
const int SUNAK_RUN = 11;
const int BORU = 12;
const int AHSAP = 13;
const int BUZ = 14;
const int SUTUN = 15;
const int UYARI = 16;
const int RUZGAR = 17;

const vec3 MAVI = vec3(0.290, 0.659, 1.0);
const vec3 KIRMIZI = vec3(1.0, 0.353, 0.290);
const vec3 SIMSEK = vec3(1.0, 0.95, 0.55);
const vec3 KAYA_UYARI = vec3(1.0, 0.62, 0.28);
// gunes: ekranin solundan ve biraz onden (gorunen ucurum yuzleri aydinlik kalsin)
const vec2 GUNES = vec2(-0.8, -0.6);

vec3 takim_rengi(float t) {
	return t < 0.5 ? MAVI : KIRMIZI;
}

float hash1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash1(i);
	float b = hash1(i + vec2(1.0, 0.0));
	float c = hash1(i + vec2(0.0, 1.0));
	float d = hash1(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	return 0.6 * vn(p) + 0.3 * vn(p * 2.1 + 7.3) + 0.1 * vn(p * 4.3 + 19.1);
}

// Terasin a acisindaki kenar yaricapi (savas_arena.gd sinir() ile ayni)
float sinir(vec2 p) {
	float a = atan(p.y, p.x);
	float r = arena_r;
	for (int i = 0; i < harmonik_sayisi; i++) {
		vec4 h = harmonikler[i];
		r += h.y * cos(h.x * a + h.z);
	}
	int idx = clamp(int(floor(fract(a / TAU) * 48.0)), 0, 47);
	return r + kenar_ofs[idx];
}

// Bulut denizinin ust yuzu (yavasca kayar)
float bulut_yuk(vec2 p) {
	vec2 k = vec2(zaman * 0.05, zaman * 0.02);
	return bulut_z + 0.75 * (fbm(p * 0.11 + k) - 0.5) + 0.25 * (vn(p * 0.4 - k * 2.0) - 0.5);
}

// Dikey silindir [z0, tepe]: hucre isininda kameraya en yakin nokta (en buyuk t). Yoksa -99.
float silindir_t(vec2 w, vec4 c, float z0, out bool ust) {
	vec2 q = w - c.xy;
	vec2 d = vec2(K, -K);
	float A = dot(d, d);
	float B = 2.0 * dot(q, d);
	float C = dot(q, q) - c.z * c.z;
	float D = B * B - 4.0 * A * C;
	ust = false;
	if (D < 0.0) { return -99.0; }
	float s = sqrt(D);
	float t1 = (-B - s) / (2.0 * A);
	float t2 = (-B + s) / (2.0 * A);
	float a = max(t1, z0);
	float b = min(t2, c.w);
	if (b < a) { return -99.0; }
	ust = b >= c.w - 0.0001;
	return b;
}

// 45 derece donuk kutu (merkez c, yari en h, z0..z1). Donuk eksende isin yalnizca derinlik
// ekseninde ilerler: on yuz ve ust yuz gorunur. Doner: t ya da -99; on = on yuze mi degdi.
float sunak_kutu_t(vec2 w, vec2 c, float h, float z0, float z1, out bool ust, out vec2 yerel) {
	vec2 q = w - c;
	vec2 l = vec2(q.x + q.y, q.y - q.x) * IX;     // x: ekranda yatay, y: derinlik (+ geride)
	float dy = -2.0 * K * IX;                       // isinin yerel y hizi (t basina)
	ust = false;
	yerel = l;
	if (abs(l.x) > h) { return -99.0; }
	float ta = (h - l.y) / dy;
	float tb = (-h - l.y) / dy;
	float t0 = max(min(ta, tb), z0);
	float t1 = min(max(ta, tb), z1);
	if (t1 < t0) { return -99.0; }
	ust = t1 >= z1 - 0.0001;
	yerel = vec2(l.x, l.y + dy * t1);
	return t1;
}

// Koni (zirve): tepe z = c.w, yaricap = egim * (tepe - z). En buyuk t ya da -99.
float koni_t(vec2 w, vec4 c) {
	vec2 q = w - c.xy;
	vec2 d = vec2(K, -K);
	float s2 = c.z * c.z;
	float A = dot(d, d) - s2;
	float B = 2.0 * dot(q, d) + 2.0 * s2 * c.w;
	float C = dot(q, q) - s2 * c.w * c.w;
	float D = B * B - 4.0 * A * C;
	if (D < 0.0) { return -99.0; }
	float s = sqrt(D);
	float t1 = (-B - s) / (2.0 * A);
	float t2 = (-B + s) / (2.0 * A);
	float b = min(t2, c.w);
	if (b < t1) { return -99.0; }
	return b;
}

float cizgi_uzakligi(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return length(p - a - ab * h);
}

void fragment() {
	// --- izgara dunyaya civili ---
	vec2 pw = FRAGCOORD.xy + kam_px;
	vec2 hv = floor(pw / hucre);
	vec2 pr = ((hv + 0.5) * hucre) / olcek;
	float a0 = pr.x / IX;
	float b0 = pr.y / IY;
	vec2 w = vec2((a0 + b0) * 0.5, (a0 - b0) * 0.5);
	float n = hash1(hv);
	vec2 dr = vec2(K, -K);

	// --- 1) taban: teras ustu, ucurum yuzu ya da bulut denizi ---
	float en_t = 0.0;
	int tip = 0;            // 0 teras, 1 silindir, 2 ucurum, 3 bulut, 4 zirve, 5 sunak
	float wr = length(w);
	bool icerde = wr <= sinir(w);
	if (!icerde) {
		// bulut yuzu: sabit nokta yinelemesi (yuzey yavas degisir)
		float tb = bulut_z;
		for (int i = 0; i < 3; i++) { tb = bulut_yuk(w + dr * tb); }
		en_t = tb;
		tip = 3;
		// ucurum: isin asagi inerken terasin icine girerse duvara degmistir.
		// Isin parcasi merkeze en fazla ~10,4 m yaklasmiyorsa duvar yok (hiz).
		vec2 p1 = w + dr * tb;
		vec2 ab = p1 - w;
		float hh = clamp(-dot(w, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
		if (length(w + ab * hh) < arena_r + 1.3) {
			float t_onceki = 0.0;
			for (int i = 1; i <= 24; i++) {
				float t = -float(i) * 0.16;
				if (t < tb) { break; }
				vec2 P = w + dr * t;
				if (length(P) <= sinir(P)) {
					// ince ayar: iki adim arasi yarilama
					float lo = t;
					float hi = t_onceki;
					for (int j = 0; j < 4; j++) {
						float mid = (lo + hi) * 0.5;
						vec2 Pm = w + dr * mid;
						if (length(Pm) <= sinir(Pm)) { lo = mid; } else { hi = mid; }
					}
					en_t = lo;
					tip = 2;
					break;
				}
				t_onceki = t;
			}
		}
	}

	// --- 2) zirveler, silindirler, sunaklar (kameraya en yakin) ---
	int zir_i = -1;
	for (int i = 0; i < zirve_sayisi; i++) {
		float t = koni_t(w, zirveler[i]);
		if (t > en_t + 0.001) {
			en_t = t;
			tip = 4;
			zir_i = i;
		}
	}
	int siv_i = -1;
	for (int i = 0; i < sivri_sayisi; i++) {
		float t = koni_t(w, sivriler[i]);
		if (t > en_t + 0.001) {
			en_t = t;
			tip = 6;
			siv_i = i;
		}
	}
	int sil_i = -1;
	bool sil_ust = false;
	for (int i = 0; i < silindir_sayisi; i++) {
		bool ust;
		float t = silindir_t(w, silindirler[i], silindir_tur[i].w, ust);
		if (t > en_t + 0.0005) {
			en_t = t;
			tip = 1;
			sil_i = i;
			sil_ust = ust;
		}
	}
	int sun_i = -1;
	int sun_parca = 0;      // 0 kaide, 1 govde, 2 tabla
	bool sun_ust = false;
	vec2 sun_yerel = vec2(0.0);
	float govde_ust = sunak_boyut.z - sunak_boyut.w;
	for (int i = 0; i < 2; i++) {
		for (int k = 0; k < 3; k++) {
			float h = k == 0 ? sunak_boyut.x + 0.1 : (k == 1 ? sunak_boyut.x : sunak_boyut.y);
			float z0 = k == 0 ? 0.0 : (k == 1 ? 0.0 : govde_ust);
			float z1 = k == 0 ? 0.14 : (k == 1 ? govde_ust : sunak_boyut.z);
			bool ust;
			vec2 yl;
			float t = sunak_kutu_t(w, sunaklar[i].xy, h, z0, z1, ust, yl);
			if (t > en_t + 0.0005) {
				en_t = t;
				tip = 5;
				sun_i = i;
				sun_parca = k;
				sun_ust = ust;
				sun_yerel = yl;
			}
		}
	}

	vec3 P = vec3(w + dr * en_t, en_t);
	float d = length(P.xy);
	int m = 0;
	float s = 0.5;
	float yuz_k = 1.0;
	bool isik_yok = false;     // kendi isigi olan (run, uyari, ruzgar)
	vec3 boya = vec3(1.0);     // notr malzemeler icin renk
	float boya_k = 0.0;
	float isik = 0.95 + 0.9 * parlama;

	if (tip == 6) {
		// kaya sivrisi: katmanli koyu kaya, gunes alan yuz aydinlik, tepede ve cikintilarda kar
		vec4 c = sivriler[siv_i];
		vec2 nr = normalize(P.xy - c.xy + vec2(0.0001));
		float ac = atan(nr.y, nr.x);
		float isin = clamp(dot(nr, GUNES) * 0.6 + 0.45, 0.0, 1.0);
		float katman = fract(P.z * 1.4 + 0.3 * vn(vec2(ac * 5.0, c.x)));
		m = UCURUM;
		s = 0.25 + 0.5 * isin + 0.12 * step(0.8, katman) + 0.06 * n;
		if (P.z > c.w - 0.45 - 0.3 * vn(vec2(ac * 4.0, c.y)) || (katman > 0.88 && isin > 0.5)) {
			m = KAR;
			s = 0.45 + 0.4 * isin;
		}
		float sis = clamp((P.z - bulut_z) / 1.4, 0.0, 1.0);
		if (sis < 0.55) { m = BULUT; s = 0.4 + 0.25 * (1.0 - sis) + 0.05 * n; }
	} else if (tip == 4) {
		// uzak zirve: yamac cizgileri, tepede kar, gunes alan yuz aydinlik
		vec4 c = zirveler[zir_i];
		vec2 nr = normalize(P.xy - c.xy + vec2(0.0001));
		float ac = atan(nr.y, nr.x);
		float isin = clamp(dot(nr, GUNES) * 0.7 + 0.35, 0.0, 1.0);
		m = ZIRVE;
		s = 0.2 + 0.5 * isin + 0.12 * abs(sin(ac * 7.0 + P.z * 1.3)) + 0.05 * n;
		float kar_sinir = c.w - 1.4 - 0.6 * vn(vec2(ac * 3.0, c.x));
		if (P.z > kar_sinir) {
			m = ZIRVE;
			s = 0.62 + 0.36 * isin + 0.03 * n;
		}
		// bulutun hemen ustu pusla erir
		float pus = clamp((P.z - bulut_z) / 1.2, 0.0, 1.0);
		s = mix(0.55, s, pus);
	} else if (tip == 3) {
		// bulut denizi: kabarik ust yuz parlak, cukurlar golgede; ince akintilar
		m = BULUT;
		float yuk = (P.z - bulut_z) / 0.75 + 0.5;
		float akinti = vn(vec2(P.x * 0.9 + P.y * 0.3, P.y * 0.25) + vec2(zaman * 0.12, 0.0));
		s = clamp(0.28 + 0.62 * yuk + 0.12 * (akinti - 0.5) + 0.05 * n, 0.05, 1.0);
		// terasin altinda golge (bulut terasin golgesinde kalir)
		vec2 gol = P.xy + GUNES * 2.5;
		if (length(gol) < sinir(gol) - 0.3) { s *= 0.62; }
	} else if (tip == 2) {
		// ucurum yuzu: koyu kaya katmanlari, cikintilarda kar, alta dogru sis
		m = UCURUM;
		vec2 nr = normalize(P.xy);
		float isin = clamp(dot(nr, GUNES) * 0.6 + 0.45, 0.0, 1.0);
		float ac = atan(P.y, P.x);
		float katman = fract(P.z * 1.7 + 0.35 * vn(vec2(ac * 9.0, 2.0)));
		s = 0.24 + 0.46 * isin + 0.14 * step(0.82, katman) + 0.06 * n;
		if (katman > 0.9 && vn(vec2(ac * 14.0, P.z * 2.0)) > 0.45) { m = KAR; s = 0.45 + 0.3 * isin; }
		// kenarin hemen alti: dudak golgesi
		if (P.z > -0.18) { m = KENAR; s = 0.22; }
		float sis = clamp((P.z - bulut_z) / 1.4, 0.0, 1.0);
		if (sis < 0.6) { m = BULUT; s = 0.35 + 0.25 * (1.0 - sis) + 0.06 * n; }
	} else if (tip == 5) {
		// tas sunak (kurban tasi): kaide, govde, tabla. Runler takim renginde, iksir yapilirken
		// ve muhurleme vurusunda parlar.
		vec4 su = sunaklar[sun_i];
		float parl = su.z;
		float hazir = su.w;
		vec3 tr = takim_rengi(float(sun_i));
		m = SUNAK;
		float tas_blok = hash1(floor(vec2(sun_yerel.x * 3.0 + 7.0, P.z * 4.0)) + float(sun_i) * 9.0);
		s = 0.32 + 0.22 * tas_blok + 0.08 * n;
		yuz_k = sun_ust ? 1.0 : 0.8;
		if (sun_ust) {
			float rr = length(sun_yerel);
			if (sun_parca == 2) {
				// tabla: ortada run cemberi ve merkez muhur
				if (abs(rr - 0.42) < 0.07 || rr < 0.12) {
					m = SUNAK_RUN;
					isik_yok = true;
					float runler = step(0.45, fract(atan(sun_yerel.y, sun_yerel.x) / TAU * 12.0));
					s = 0.22 + 0.25 * hazir + 0.55 * parl * (0.6 + 0.4 * runler) + 0.1 * runler;
					boya = mix(vec3(1.0), tr * 1.35, 0.85);
					boya_k = 1.0;
				} else if (max(abs(sun_yerel.x), abs(sun_yerel.y)) > sunak_boyut.y - 0.07) {
					s = 0.62;    // tabla kenari
				}
			} else {
				s = 0.5;
			}
		} else {
			if (sun_parca == 2) {
				s = 0.58 + 0.06 * n;     // tablanin on kenari: acik
			} else if (sun_parca == 1) {
				// govdenin on yuzu: ortada run seridi
				float zz = P.z;
				if (abs(zz - govde_ust * 0.55) < 0.12 && abs(sun_yerel.x) < sunak_boyut.x - 0.08) {
					m = SUNAK_RUN;
					isik_yok = true;
					float runler = step(0.4, fract(sun_yerel.x * 4.5 + 0.2));
					s = 0.14 + 0.3 * hazir * runler + 0.6 * parl * (0.5 + 0.5 * runler) + 0.08 * runler;
					boya = mix(vec3(1.0), tr * 1.35, 0.85);
					boya_k = 1.0;
				} else if (abs(sun_yerel.x) > sunak_boyut.x - 0.05) {
					s *= 0.7;
				}
			} else {
				s = 0.24 + 0.08 * n;     // kaide
			}
		}
	} else if (tip == 1) {
		vec4 c = silindirler[sil_i];
		vec4 st = silindir_tur[sil_i];
		int ct = int(st.x + 0.5);
		vec2 nr = (P.xy - c.xy) / max(c.z, 0.001);
		float ac = atan(nr.y, nr.x);
		yuz_k = sil_ust ? 1.0 : (0.6 + 0.42 * clamp(dot(nr, GUNES) * 0.7 + 0.45, 0.0, 1.0));
		if (ct == 0) {
			// kirik sutun: yivli govde, kirik tepede kar
			m = SUTUN;
			s = 0.3 + 0.32 * abs(sin(ac * 6.0)) + 0.08 * n;
			if (P.z < 0.18) { s = 0.6; }
			if (sil_ust) {
				m = KAR;
				s = 0.55 + 0.3 * vn(P.xy * 5.0);
			} else if (P.z > c.w - 0.22 - 0.2 * vn(vec2(ac * 4.0, c.x))) {
				s = 0.75;    // kirik agiz
			}
		} else if (ct == 1) {
			// ruzgar borusunun tas kaidesi (boynuzun kendisi karakter katmaninda cizilir);
			// uyarida kaidenin ust kenari takim renginde yanip soner, esintide beyaz
			m = SUTUN;
			s = 0.42 + 0.14 * abs(sin(ac * 4.0)) + 0.06 * n;
			if (sil_ust) { s = 0.66; }
			if (st.y >= 1.0 && P.z > c.w - 0.12) {
				isik_yok = true;
				m = UYARI;
				boya = st.y >= 2.9 ? vec3(1.0) : takim_rengi(st.z);
				boya_k = 1.0;
				s = 0.5 + 0.5 * step(0.5, fract(zaman * 8.0));
			}
		} else if (ct == 2) {
			// can diregi: ahsap, demir halkalar, tepede kar
			m = AHSAP;
			s = 0.32 + 0.2 * abs(sin(ac * 3.0 + P.z * 0.5)) + 0.1 * n;
			if (fract(P.z * 1.6) < 0.1) { m = DERZ; s = 0.4; }
			if (sil_ust) { m = KAR; s = 0.7; }
		} else {
			// kaya sivrisi (ucurumdan yukselir): katmanli kaya, tepede ve cikintilarda kar
			m = SUTUN;
			float katman = fract(P.z * 1.3 + 0.3 * vn(vec2(ac * 5.0, c.x)));
			s = 0.2 + 0.36 * clamp(dot(nr, GUNES) * 0.6 + 0.4, 0.0, 1.0) + 0.1 * step(0.8, katman) + 0.06 * n;
			if (sil_ust || P.z > c.w - 0.35 || (katman > 0.86 && dot(nr, GUNES) > -0.2)) {
				m = KAR;
				s = 0.5 + 0.3 * clamp(dot(nr, GUNES) + 0.5, 0.0, 1.0);
			}
			float sis = clamp((P.z - bulut_z) / 1.4, 0.0, 1.0);
			if (sis < 0.5) { m = BULUT; s = 0.4 + 0.2 * (1.0 - sis); }
		}
	} else {
		// --- teras ustu ---
		float kd = sinir(P.xy) - d;     // kenara uzaklik
		// duzensiz dosemeler (Voronoi): her hucre bir tas levha
		vec2 g = P.xy / 1.15;
		vec2 ip = floor(g);
		vec2 fp = fract(g);
		float d1 = 9.0;
		float d2 = 9.0;
		vec2 id1 = ip;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 o = vec2(float(i), float(j));
				vec2 rp = vec2(hash1(ip + o), hash1(ip + o + 17.3)) * 0.8 + 0.1;
				vec2 r = o + rp - fp;
				float dd = dot(r, r);
				if (dd < d1) { d2 = d1; d1 = dd; id1 = ip + o; }
				else if (dd < d2) { d2 = dd; }
			}
		}
		float derz = (sqrt(d2) - sqrt(d1)) * 1.15 * 0.5;
		float th = hash1(id1 + vec2(3.1, 7.7));
		m = TAS;
		s = 0.4 + 0.16 * th + 0.06 * vn(P.xy * 1.3) + 0.04 * n;
		bool yarik = false;
		if (th < 0.06) { s = 0.3 + 0.06 * n; }        // cokmus levha
		if (th > 0.9) {
			vec2 cy = vec2(cos(th * 40.0), sin(th * 40.0));
			if (abs(sin(dot(P.xy, cy) * 3.0 + th * 9.0)) < 0.09) { yarik = true; }   // catlak
		}
		if (derz < 0.028 || yarik) {
			m = DERZ;
			s = 0.35 + 0.15 * n;
			yarik = true;
		}
		// asinmis run halkasi parcalari (r 2,4 ve 4,6 m)
		float ra = atan(P.y, P.x);
		for (int h = 0; h < 2; h++) {
			float hr = h == 0 ? 2.4 : 4.6;
			float hw = h == 0 ? 0.13 : 0.17;
			if (abs(d - hr) < hw && vn(vec2(ra * (h == 0 ? 2.0 : 3.5), float(h) * 7.0)) > 0.38) {
				m = RUN;
				float run = step(0.5, fract(ra * hr / 0.32));
				s = 0.22 + 0.32 * run * vn(vec2(ra * 6.0, 1.0)) + 0.08 * n;
				if (abs(abs(d - hr) - hw) < 0.035) { s = 0.42; }
			}
		}
		// kar ortusu (kenara dogru artar) ve derzlerde kar / yosun
		float kar = fbm(P.xy * 0.3 + vec2(3.1, 1.7)) + 0.26 * clamp(1.0 - kd / 1.8, 0.0, 1.0);
		float yos = fbm(P.xy * 0.55 + vec2(11.0, 4.0));
		if (kar > 0.78 || (yarik && kar > 0.68)) {
			m = KAR;
			s = 0.55 + 0.25 * vn(P.xy * 2.3) + 0.04 * n;
		} else if (yarik && yos > 0.62) {
			m = YOSUN;
			s = 0.4 + 0.25 * vn(P.xy * 3.0);
		}
		// kenar taslari: ucurumun dudagi; dis kenarda acik, keskin cizgi
		if (kd < kenar) {
			float yay = ra * sinir(P.xy) / 0.62;
			float blok = hash1(vec2(floor(yay), 5.0));
			m = KENAR;
			s = 0.5 + 0.22 * blok + 0.06 * n;
			if (fract(yay) < 0.08) { m = DERZ; s = 0.25; }
			if (kd > kenar - 0.06) { m = DERZ; s = 0.2; }
			if (kd < 0.09) { m = KENAR; s = 0.95; }
			if (kar > 0.7 && kd > 0.12) { m = KAR; s = 0.62 + 0.2 * n; }
		}
		// kenar uyarisi: kenara yakin sovalyenin cevresinde kenar takim renginde yanip soner
		for (int i = 0; i < 2; i++) {
			float uy = i == 0 ? kenar_uyari.x : kenar_uyari.y;
			vec2 sp = i == 0 ? sovalye_yer.xy : sovalye_yer.zw;
			if (uy > 0.5 && kd < kenar + 0.1 && length(P.xy - sp) < 2.6) {
				m = UYARI;
				boya = mix(vec3(1.0), takim_rengi(float(i)), 0.7);
				boya_k = 1.0;
				isik_yok = true;
				float yan = step(0.5, fract(zaman * 4.0));
				s = (kd < 0.12 ? 1.0 : 0.55) * (0.55 + 0.45 * yan);
			}
		}
		// buz dikeni plakalari
		for (int i = 0; i < diken_sayisi; i++) {
			vec4 dk = dikenler[i];
			float r = length(P.xy - dk.xy);
			if (r < dk.z) {
				m = BUZ;
				vec2 gg = fract(P.xy * 2.4);
				float delik = length(gg - 0.5);
				s = (delik < 0.2) ? 0.2 : 0.38 + 0.12 * n;
				if (r > dk.z - 0.12) { s = 0.66; }
				if (dk.w > 0.5) {
					// dikenler: tetikleyen takimin renginde parlar
					s = (delik < 0.28) ? 1.0 : 0.55;
					boya = mix(vec3(1.0), takim_rengi(diken_durum[i].x), 0.45);
					boya_k = 1.0;
					isik += 0.35;
				}
			}
		}
		// can hatti: zeminde ince oluk; uyari / gecis sirasinda takim renginde tarama
		float sl = cizgi_uzakligi(P.xy, sarkac.xy, sarkac.zw);
		if (sarkac_durum.x > 0.5 && sl < 0.6) {
			m = UYARI;
			boya = takim_rengi(sarkac_durum.z);
			boya_k = 1.0;
			isik_yok = true;
			float yan = sarkac_durum.x < 1.5 ? step(0.5, fract(zaman * 8.0)) : 1.0;
			s = (fract((P.x - P.y) * 1.3 - zaman * 2.0) < 0.5 ? 0.85 : 0.35) * (0.55 + 0.45 * yan);
		} else if (sl < 0.06 && length(sarkac.xy) > 0.1) {
			// bekleme (durum 0): can hatti noktali, 2 hucrede 1 (Denetim #01; teras ortasinda tam koyu
			// dikey cizgi durmasin). Uyari ve gecis zaten yukarida tam parlak ve kesintisiz boyaniyor.
			// yer tutucu - Kaan'a haber
			if (mod(hv.x + hv.y, 2.0) < 0.5) {
				m = DERZ;
				s = 0.5;
			}
		}
		// ruzgar borusu seritleri: uyari taramasi, esintide akan beyaz cizgiler
		for (int i = 0; i < serit_sayisi; i++) {
			vec4 k = seritler[i];
			vec4 sd = serit_durum[i];
			if (sd.x < 0.5) { continue; }
			if (P.x > k.x && P.x < k.z && P.y > k.y && P.y < k.w) {
				vec2 orta = (k.xy + k.zw) * 0.5;
				vec2 yon = abs(k.z - k.x) > abs(k.w - k.y) ? vec2(-sign(orta.x), 0.0) : vec2(0.0, -sign(orta.y));
				vec2 yan = vec2(-yon.y, yon.x);
				isik_yok = true;
				boya_k = 1.0;
				if (sd.x < 1.5) {
					m = UYARI;
					boya = takim_rengi(sd.z);
					float yan_s = step(0.5, fract(zaman * 9.0));
					s = (fract((P.x + P.y) * 1.4) < 0.5 ? 0.9 : 0.3) * (0.5 + 0.5 * yan_s) * (0.6 + 0.4 * sd.y);
				} else {
					m = RUZGAR;
					boya = mix(vec3(1.0), takim_rengi(sd.z), 0.25);
					float serit = floor(dot(P.xy, yan) * 3.2);
					float akis = fract(dot(P.xy, yon) * 0.8 - zaman * 7.0 + hash1(vec2(serit, 3.0)));
					s = akis < 0.4 ? 0.65 + 0.35 * (akis / 0.4) : 0.18;
				}
			}
		}
		// --- dag olaylari ---
		// buzlu zemin: uyarida kiragi yayilir, etkinde parlak buz (yansima cizgileri, catlaklar)
		for (int i = 0; i < buz_sayisi; i++) {
			vec4 bz = buzlar[i];
			vec4 bd = buz_durum[i];
			float r = length(P.xy - bz.xy);
			if (bd.x < 1.5) {
				if (r < bz.z * bd.y && vn(P.xy * 3.0) > 0.35) {
					m = BUZ;
					s = 0.3 + 0.25 * vn(P.xy * 5.0);
				}
				if (abs(r - bz.z) < 0.07 && fract(atan(P.y - bz.y, P.x - bz.x) * 6.0) < 0.5) {
					m = BUZ;
					s = 0.8;
				}
			} else if (r < bz.z) {
				float erime = bd.z;
				if (erime > 0.3 || vn(P.xy * 2.5) < erime * 2.0) {
					m = BUZ;
					float yans = fract((P.x - P.y) * 0.9 + 0.3 * vn(P.xy));
					s = 0.42 + 0.4 * step(0.86, yans) + 0.08 * n;
					if (abs(sin(P.x * 2.3 + P.y * 1.1)) < 0.05) { s = 0.2; }
					if (r > bz.z - 0.1) { s = 0.85; }
				}
			}
		}
		// kaya yolu: uyarida yol boyunca kehribar tarama + ok
		if (kaya_durum.x > 0.5 && kaya_durum.x < 1.5) {
			float kl = cizgi_uzakligi(P.xy, kaya.xy, kaya.zw);
			if (kl < kaya_durum.z) {
				m = UYARI;
				boya = KAYA_UYARI;
				boya_k = 1.0;
				isik_yok = true;
				vec2 ky = normalize(kaya.zw - kaya.xy);
				float yan = step(0.5, fract(zaman * (5.0 + 6.0 * kaya_durum.y)));
				float ok = fract(dot(P.xy, ky) * 0.7 - zaman * 2.5 - abs(dot(P.xy - kaya.xy, vec2(-ky.y, ky.x))) * 0.35);
				s = (ok < 0.35 ? 0.95 : 0.3) * (0.55 + 0.45 * yan);
				if (kl > kaya_durum.z - 0.1) { s = 0.9 * (0.6 + 0.4 * yan); }
			}
		}
		// yildirim halkasi: uyarida daralan ic halka zamanlamayi gosterir; dusunce yanik iz
		if (yildirim.w >= 1.0) {
			float r = length(P.xy - yildirim.xy);
			float yr = yildirim.z;
			if (yildirim.w < 2.0) {
				float o = (yildirim.w - 1.0) / 0.99;
				if (r < yr) {
					m = UYARI;
					boya = SIMSEK;
					boya_k = 1.0;
					isik_yok = true;
					float yan = step(0.5, fract(zaman * (4.0 + 10.0 * o)));
					s = (fract((P.x - P.y) * 1.6) < 0.4 ? 0.55 : 0.18) * (0.6 + 0.4 * yan);
					if (r > yr - 0.12) { s = 0.95; }
					if (abs(r - yr * (1.0 - o)) < 0.09) { s = 1.0; }
				}
			} else {
				float o = (yildirim.w - 2.0) / 0.99;
				if (r < yr * 0.75) {
					m = DERZ;
					s = 0.08;
					if (vn(P.xy * 6.0) > 0.62) {
						m = UYARI;
						boya = SIMSEK;
						boya_k = 1.0;
						isik_yok = true;
						s = 1.0 - o;
					}
				}
			}
		}
		// sunaklarin isigi zemine takim renginde vurur
		for (int i = 0; i < 2; i++) {
			float ds = length(P.xy - sunaklar[i].xy);
			float g = (0.25 * sunaklar[i].w + 0.7 * sunaklar[i].z) * exp(-ds * 1.1);
			if (g > 0.04 && !isik_yok) {
				boya = mix(boya, takim_rengi(float(i)) * 1.3, clamp(g, 0.0, 0.6));
				boya_k = max(boya_k, clamp(g * 1.5, 0.0, 0.8));
				isik += g;
			}
		}
	}

	if (m == 0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec4 meta = texelFetch(rampa, ivec2(16, m), 0);
		float L = min(isik, 2.2);
		float sp = s;
		vec3 c;
		if (isik_yok) {
			c = texelFetch(rampa, ivec2(int(round(clamp(sp, 0.0, 1.0) * 15.0)), m), 0).rgb;
		} else {
			sp = clamp(s * (0.75 + 0.25 * min(L, 1.2)) + 0.25 * (L - 0.95), 0.0, 0.94);
			c = texelFetch(rampa, ivec2(int(round(sp * 15.0)), m), 0).rgb;
			// soguk gun isigi; yildirim parlamasinda beyaza kayar
			vec3 ton = mix(vec3(0.88, 0.94, 1.04), vec3(1.0), clamp(parlama, 0.0, 1.0));
			c *= ton * (0.72 + 0.3 * min(L, 1.3)) * yuz_k;
		}
		if (boya_k > 0.0) {
			c = mix(c, c * boya * 1.25, boya_k);
		}
		vec3 hr = c * 1.3 + vec3(8.0, 8.0, 10.0) / 255.0;
		float mx = max(hr.r, max(hr.g, hr.b));
		if (mx > 1.0) { hr /= mx; }
		vec3 dolgu = min(c * meta.g, hr * (meta.g / 1.3));
		float br = clamp((0.2 + 0.8 * s) * (isik_yok ? 1.0 : (0.35 + 0.6 * min(L, 1.2))), 0.0, 1.0);
		int say = max(1, int(round(meta.r * 16.0)));
		int k = min(say - 1, int(round(clamp(br * 1.1, 0.0, 1.0) * float(say - 1))));
		ivec2 ic2 = ivec2(fract(pw / hucre) * vec2(karo));
		float alfa = texelFetch(atlas, ivec2(k, m) * karo + ic2, 0).a;
		COLOR = vec4(mix(dolgu, hr, alfa), 1.0);
	}
}
