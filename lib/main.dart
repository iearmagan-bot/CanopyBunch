@@ -1,5 +1,7 @@
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

@@ -27,6 +29,17 @@ class OyuncuMetinleri {
  String missToast(int miss, int maxMiss) =>
      isTr ? 'ISKA! ($miss/$maxMiss)' : 'MISS! ($miss/$maxMiss)';

  String get settingsTitle => isTr ? 'Ayarlar' : 'Settings';
  String get soundAndMusic =>
      isTr ? 'Orman Müziği ve Sesler' : 'Jungle Music & SFX';
  String get soundOn => isTr ? 'Açık' : 'On';
  String get soundOff => isTr ? 'Kapalı' : 'Off';
  String get closeBtn => isTr ? 'Kapat' : 'Close';

  String get pausedTitle => isTr ? 'OYUN DURAKLATILDI' : 'GAME PAUSED';
  String get resumeBtn => isTr ? 'DEVAM ET' : 'RESUME';
  String get restartGameBtn => isTr ? 'YENİDEN BAŞLAT' : 'RESTART';

  String get adBadge => isTr ? 'REKLAM' : 'AD';
  String skipCountdown(int sec) => isTr ? 'Geç: ${sec}s' : 'Skip: ${sec}s';
  String get skipAd => isTr ? 'Reklamı Geç' : 'Skip Ad';
@@ -52,6 +65,266 @@ class OyuncuMetinleri {
      isTr ? 'YENİDEN BAŞLA (${sec}s)' : 'RESTART (${sec}s)';
}

/// Harici asset dosyasına ihtiyaç duymadan WAV sesleri üreten motor
class OrmanSesMotoru {
  final AudioPlayer _muzikPlayer = AudioPlayer();
  final AudioPlayer _efektPlayer = AudioPlayer();

  late final Uint8List _muzLoopWav;
  late final Uint8List _maymunWav;
  late final Uint8List _yakalaWav;
  late final Uint8List _iskaWav;

  bool _hazirlandi = false;
  bool _sesAcik = true;

  bool get sesAcik => _sesAcik;

  Future<void> hazirla(bool baslangicAcik) async {
    _sesAcik = baslangicAcik;
    if (!_hazirlandi) {
      _muzLoopWav = _ormanMuzikDongusuOlustur();
      _maymunWav = _maymunSesiOlustur();
      _yakalaWav = _yakalamaSesiOlustur();
      _iskaWav = _iskaSesiOlustur();

      await _muzikPlayer.setReleaseMode(ReleaseMode.loop);
      await _muzikPlayer.setVolume(0.32);
      await _efektPlayer.setReleaseMode(ReleaseMode.stop);
      await _efektPlayer.setVolume(0.75);
      _hazirlandi = true;
    }

    if (_sesAcik) {
      await muzigiBaslat();
    } else {
      await muzigiDurdur();
    }
  }

  Future<void> sesDurumunuAyarla(bool acik) async {
    _sesAcik = acik;
    if (!_hazirlandi) return;
    if (_sesAcik) {
      await muzigiBaslat();
    } else {
      await muzigiDurdur();
    }
  }

  Future<void> muzigiBaslat() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _muzikPlayer.play(BytesSource(_muzLoopWav));
    } catch (_) {}
  }

  Future<void> muzigiDurdur() async {
    if (!_hazirlandi) return;
    try {
      await _muzikPlayer.pause();
    } catch (_) {}
  }

  Future<void> maymunSesiCal() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _efektPlayer.stop();
      await _efektPlayer.play(BytesSource(_maymunWav));
    } catch (_) {}
  }

  Future<void> yakalaSesiCal() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _efektPlayer.stop();
      await _efektPlayer.play(BytesSource(_yakalaWav));
    } catch (_) {}
  }

  Future<void> iskaSesiCal() async {
    if (!_sesAcik || !_hazirlandi) return;
    try {
      await _efektPlayer.stop();
      await _efektPlayer.play(BytesSource(_iskaWav));
    } catch (_) {}
  }

  Future<void> kapat() async {
    try {
      await _muzikPlayer.dispose();
      await _efektPlayer.dispose();
    } catch (_) {}
  }

  Uint8List _wavPaketle(List<double> samples, {int sampleRate = 22050}) {
    final int numSamples = samples.length;
    final int dataSize = numSamples * 2;
    final ByteData buffer = ByteData(44 + dataSize);

    // RIFF header
    buffer.setUint8(0, 0x52); // R
    buffer.setUint8(1, 0x49); // I
    buffer.setUint8(2, 0x46); // F
    buffer.setUint8(3, 0x46); // F
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    buffer.setUint8(8, 0x57); // W
    buffer.setUint8(9, 0x41); // A
    buffer.setUint8(10, 0x56); // V
    buffer.setUint8(11, 0x45); // E

    // fmt chunk
    buffer.setUint8(12, 0x66); // f
    buffer.setUint8(13, 0x6D); // m
    buffer.setUint8(14, 0x74); // t
    buffer.setUint8(15, 0x20); // ' '
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little); // PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);

    // data chunk
    buffer.setUint8(36, 0x64); // d
    buffer.setUint8(37, 0x61); // a
    buffer.setUint8(38, 0x74); // t
    buffer.setUint8(39, 0x61); // a
    buffer.setUint32(40, dataSize, Endian.little);

    int offset = 44;
    for (int i = 0; i < numSamples; i++) {
      final double clamped = samples[i].clamp(-1.0, 1.0);
      final int pcm = (clamped * 32767).round();
      buffer.setInt16(offset, pcm, Endian.little);
      offset += 2;
    }

    return buffer.buffer.asUint8List();
  }

  /// Hafif eğlenceli, tempolu orman ritmi ve bas/melodi döngüsü (4 saniye)
  Uint8List _ormanMuzikDongusuOlustur() {
    const int sr = 22050;
    const double sureSn = 4.0;
    final int toplam = (sr * sureSn).round();
    final Random r = Random(42);
    final List<double> out = List<double>.filled(toplam, 0.0);

    // 16 vuruşluk (0.25sn adım) enerjik pentatonik/majör orman ritmi
    const List<double> basNotalar = [
      130.81, 130.81, 164.81, 196.00,
      146.83, 146.83, 174.61, 220.00,
      130.81, 130.81, 196.00, 220.00,
      174.61, 196.00, 164.81, 146.83,
    ];
    const List<double> melodiNotalar = [
      523.25, 0, 659.25, 783.99,
      587.33, 659.25, 0, 880.00,
      783.99, 659.25, 523.25, 659.25,
      698.46, 783.99, 659.25, 587.33,
    ];

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final int adim = ((t / 0.25).floor()) % basNotalar.length;
      final double adimIci = (t % 0.25) / 0.25;

      // Yumuşak orman rüzgarı / yaprak hışırtısı
      final double ruzgar = (r.nextDouble() * 2.0 - 1.0) * 0.035;

      // Bas vuruşu
      final double basZarf = exp(-adimIci * 6.5);
      final double bas =
          sin(2 * pi * basNotalar[adim] * t) * 0.22 * basZarf;

      // Hafif perküsyon tıklaması her 2 adımda
      final double perk = (adim % 2 == 0)
          ? (r.nextDouble() * 2.0 - 1.0) * 0.08 * exp(-adimIci * 22.0)
          : 0.0;

      // Eğlenceli melodi
      double melodi = 0.0;
      final double mFrek = melodiNotalar[adim];
      if (mFrek > 0) {
        final double mZarf = sin(min(1.0, adimIci * 1.2) * pi) * 0.65 + 0.35;
        melodi = (sin(2 * pi * mFrek * t) * 0.75 +
                sin(2 * pi * mFrek * 2.0 * t) * 0.25) *
            0.14 *
            mZarf;
      }

      out[i] = ruzgar + bas + perk + melodi;
    }

    return _wavPaketle(out, sampleRate: sr);
  }

  /// Maymun "ooh-aah" benzeri kısa vokal sesi
  Uint8List _maymunSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.34;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
      // İki kısa hece: yukarı çıkıp aşağı inen maymun çığlığı
      final double hece1 = p < 0.45 ? sin((p / 0.45) * pi) : 0.0;
      final double hece2 =
          (p >= 0.45 && p <= 1.0) ? sin(((p - 0.45) / 0.55) * pi) : 0.0;
      final double zarf = max(hece1, hece2);

      final double frekans = 340 + sin(p * pi * 3.0) * 190 + p * 120;
      final double dalga = sin(2 * pi * frekans * t) * 0.65 +
          sin(2 * pi * frekans * 1.5 * t) * 0.25 +
          sin(2 * pi * frekans * 2.2 * t) * 0.10;

      out[i] = dalga * zarf * 0.7;
    }

    return _wavPaketle(out, sampleRate: sr);
  }

  /// Muz sepete girince mutlu yükselen ses
  Uint8List _yakalamaSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.18;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
      final double frekans = 520 + p * 440;
      final double zarf = (1.0 - p) * sin(p * pi).clamp(0.0, 1.0);
      out[i] = sin(2 * pi * frekans * t) * zarf * 0.65;
    }

    return _wavPaketle(out, sampleRate: sr);
  }

  /// Muz yere düşünce (ıska) kısa tok ses
  Uint8List _iskaSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.22;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
      final double frekans = 230 - p * 95;
      final double zarf = exp(-p * 5.0);
      out[i] = sin(2 * pi * frekans * t) * zarf * 0.65;
    }

    return _wavPaketle(out, sampleRate: sr);
  }
}

class CanopyBunchApp extends StatefulWidget {
  const CanopyBunchApp({super.key});

@@ -152,12 +425,15 @@ class OyunEkrani extends StatefulWidget {
  State<OyunEkrani> createState() => _OyunEkraniState();
}

class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
class _OyunEkraniState extends State<OyunEkrani>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const int agacSayisi = 4;
  static const int maxIska = 10;
  static const String rekorKey = 'canopy_bunch_best_score_v1';
  static const String sesAyariKey = 'canopy_bunch_sound_enabled_v1';

  final Random _rnd = Random();
  final OrmanSesMotoru _sesMotoru = OrmanSesMotoru();

  late final AnimationController _gameLoopController;
  DateTime? _sonFrameZamani;
@@ -166,7 +442,10 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
  int rekor = 0;
  int iska = 0;
  bool oyunBitti = false;
  bool oyunDuraklatildi = false;
  bool ayarlarAcik = false;
  bool yeniRekorKirildi = false;
  bool sesAcik = true;

  double oyuncuX = 0.5;

@@ -187,10 +466,14 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {

  OyuncuMetinleri get t => widget.metinler;

  bool get _oyunAktifDegil =>
      oyunBitti || reklamGosteriliyor || oyunDuraklatildi || ayarlarAcik;

  @override
  void initState() {
    super.initState();
    _rekoruYukle();
    WidgetsBinding.instance.addObserver(this);
    _kayitliAyarlariYukle();

    _gameLoopController = AnimationController(
      vsync: this,
@@ -200,11 +483,40 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
    _gameLoopController.repeat();
  }

  Future<void> _rekoruYukle() async {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _sesMotoru.muzigiDurdur();
    } else if (state == AppLifecycleState.resumed) {
      if (sesAcik && !_oyunAktifDegil) {
        _sesMotoru.muzigiBaslat();
      }
    }
  }

  Future<void> _kayitliAyarlariYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitliSes = prefs.getBool(sesAyariKey) ?? true;
    final kayitliRekor = prefs.getInt(rekorKey) ?? 0;

    await _sesMotoru.hazirla(kayitliSes);

    if (!mounted) return;
    setState(() {
      rekor = prefs.getInt(rekorKey) ?? 0;
      rekor = kayitliRekor;
      sesAcik = kayitliSes;
    });
  }

  Future<void> _sesAyariniDegistir(bool yeniDurum) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(sesAyariKey, yeniDurum);
    await _sesMotoru.sesDurumunuAyarla(yeniDurum);

    if (!mounted) return;
    setState(() {
      sesAcik = yeniDurum;
    });
  }

@@ -233,7 +545,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
            .clamp(0.0, 0.05);
    _sonFrameZamani = simdi;

    if (oyunBitti || reklamGosteriliyor) return;
    if (_oyunAktifDegil) return;

    setState(() {
      _guncelle(dt);
@@ -282,6 +594,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
        puanMesajiAktif = true;
        iskaMesajiAktif = false;
        durumMesajSure = 0.55;
        _sesMotoru.yakalaSesiCal();

        if (puan > rekor) {
          rekor = puan;
@@ -296,6 +609,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
        iskaMesajiAktif = true;
        puanMesajiAktif = false;
        durumMesajSure = 0.7;
        _sesMotoru.iskaSesiCal();

        if (iska >= maxIska) {
          _oyunuBitir();
@@ -316,6 +630,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
    final int secilenAgac = _rnd.nextInt(agacSayisi);
    aktifMaymunAgac = secilenAgac;
    maymunKalanSure = 0.65;
    _sesMotoru.maymunSesiCal();

    final double baslangicX = _agacMerkezX(secilenAgac);
    final double hedefeEgilim = (oyuncuX - baslangicX) * 0.25;
@@ -342,8 +657,36 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
    return solKenar + (sagKenar - solKenar) * (index / (agacSayisi - 1));
  }

  void _oyunuDuraklat() {
    if (oyunBitti || reklamGosteriliyor) return;
    setState(() {
      oyunDuraklatildi = true;
    });
  }

  void _oyunuDevamEttir() {
    setState(() {
      oyunDuraklatildi = false;
      _sonFrameZamani = DateTime.now();
    });
  }

  void _ayarlariAc() {
    setState(() {
      ayarlarAcik = true;
    });
  }

  void _ayarlariKapat() {
    setState(() {
      ayarlarAcik = false;
      _sonFrameZamani = DateTime.now();
    });
  }

  void _oyunuBitir() {
    oyunBitti = true;
    oyunDuraklatildi = false;
    _reklamiBaslat();
  }

@@ -357,6 +700,8 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
        timer.cancel();
        return;
      }
      if (ayarlarAcik) return;

      setState(() {
        if (reklamGecKalanSaniye > 0) {
          reklamGecKalanSaniye -= 1;
@@ -367,11 +712,13 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
    });
  }

  void _reklamiKapatVeYenidenBaslat() {
  void _oyunuSifirla() {
    _reklamTimer?.cancel();
    setState(() {
      reklamGosteriliyor = false;
      oyunBitti = false;
      oyunDuraklatildi = false;
      ayarlarAcik = false;
      yeniRekorKirildi = false;
      puan = 0;
      iska = 0;
@@ -382,21 +729,23 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
      iskaMesajiAktif = false;
      puanMesajiAktif = false;
      _muzlar.clear();
      _sonFrameZamani = null;
      _sonFrameZamani = DateTime.now();
    });
  }

  void _hareketEttir(double localX, double genislik) {
    if (oyunBitti || reklamGosteriliyor || genislik <= 0) return;
    if (_oyunAktifDegil || genislik <= 0) return;
    setState(() {
      oyuncuX = (localX / genislik).clamp(0.14, 0.86);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reklamTimer?.cancel();
    _gameLoopController.dispose();
    _sesMotoru.kapat();
    super.dispose();
  }

@@ -456,7 +805,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 8),
                                  horizontal: 20, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(24),
@@ -478,7 +827,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
                                    '$puan',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      height: 1.1,
                                    ),
@@ -496,19 +845,44 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${t.speedLabel}: ${_zorlukCarpani.toStringAsFixed(1)}x  •  ${t.dragHint}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.35),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${t.speedLabel}: ${_zorlukCarpani.toStringAsFixed(1)}x  •  ${t.dragHint}',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 11.5),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _KucukKontrolButonu(
                                  ikon: oyunDuraklatildi
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                  onTap: oyunBitti || reklamGosteriliyor
                                      ? null
                                      : (oyunDuraklatildi
                                          ? _oyunuDevamEttir
                                          : _oyunuDuraklat),
                                ),
                                const SizedBox(width: 8),
                                _KucukKontrolButonu(
                                  ikon: Icons.settings_rounded,
                                  onTap: _ayarlariAc,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (aktifMesaj != null) ...[
                          const SizedBox(height: 16),
@@ -531,7 +905,10 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
                    ),
                  ),
                ),
                if (oyunDuraklatildi && !reklamGosteriliyor)
                  _DuraklatildiKatmani(),
                if (reklamGosteriliyor) _ReklamVeOyunSonuKatmani(),
                if (ayarlarAcik) _AyarlarKatmani(),
              ],
            ),
          );
@@ -540,6 +917,194 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
    );
  }

  Widget _DuraklatildiKatmani() {
    return Container(
      color: Colors.black.withOpacity(0.72),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 360),
          decoration: BoxDecoration(
            color: const Color(0xFF16241B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.amberAccent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pause_circle_filled_rounded,
                  color: Colors.amberAccent, size: 54),
              const SizedBox(height: 12),
              Text(
                t.pausedTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _oyunuDevamEttir,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amberAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    t.resumeBtn,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _oyunuSifirla,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(
                    t.restartGameBtn,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _AyarlarKatmani() {
    return Container(
      color: Colors.black.withOpacity(0.78),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(22),
          constraints: const BoxConstraints(maxWidth: 380),
          decoration: BoxDecoration(
            color: const Color(0xFF16241B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.amberAccent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.settingsTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  IconButton(
                    onPressed: _ayarlariKapat,
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          sesAcik
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: Colors.amberAccent,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.soundAndMusic,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              sesAcik ? t.soundOn : t.soundOff,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Switch(
                      value: sesAcik,
                      activeColor: Colors.amberAccent,
                      onChanged: _sesAyariniDegistir,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _ayarlariKapat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amberAccent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    t.closeBtn,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ReklamVeOyunSonuKatmani() {
    final bool gecilebilir = reklamGecKalanSaniye <= 0;

@@ -589,7 +1154,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
                        )
                      else
                        TextButton.icon(
                          onPressed: _reklamiKapatVeYenidenBaslat,
                          onPressed: _oyunuSifirla,
                          icon: const Icon(Icons.skip_next,
                              color: Colors.amberAccent),
                          label: Text(
@@ -673,7 +1238,7 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: gecilebilir ? _reklamiKapatVeYenidenBaslat : null,
                      onPressed: gecilebilir ? _oyunuSifirla : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amberAccent,
                        foregroundColor: Colors.black,
@@ -706,6 +1271,40 @@ class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
  }
}

class _KucukKontrolButonu extends StatelessWidget {
  final IconData ikon;
  final VoidCallback? onTap;

  const _KucukKontrolButonu({
    required this.ikon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(onTap == null ? 0.25 : 0.55),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(
            ikon,
            color: onTap == null ? Colors.white38 : Colors.amberAccent,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _BilgiRozeti extends StatelessWidget {
  final String baslik;
  final String deger;
@@ -809,18 +1408,22 @@ class OrmanOyunuPainter extends CustomPainter {

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Orman arka planı ve zemin
    _ormanArkaPlaniniCiz(canvas, size);

    for (final muz in muzlar) {
      _muzuCiz(canvas, size, muz);
    }

    // 2. Muz ağaçları ve maymunlar (arka/orta katman)
    for (int i = 0; i < agacSayisi; i++) {
      final cx = agacMerkezXFn(i) * size.width;
      _muzAgaciVeMaymunCiz(canvas, size, cx, i == aktifMaymunAgac);
    }

    // 3. Sepetli karakter (ön katman)
    _sepetliKarakteriCiz(canvas, size, oyuncuX * size.width);

    // 4. Uçan muzlar (EN ÖN PLAN - ağaç gövdesinin önünde net görünür)
    for (final muz in muzlar) {
      _muzuCiz(canvas, size, muz);
    }
  }

  void _ormanArkaPlaniniCiz(Canvas canvas, Size size) {
@@ -1024,31 +1627,39 @@ class OrmanOyunuPainter extends CustomPainter {
    canvas.save();
    canvas.translate(muz.x * size.width, muz.y * size.height);
    canvas.rotate(muz.aci);
    canvas.scale(1.35);
    canvas.scale(1.42);

    final path = Path()
    // Muzun arka plan gövdelerinden net ayrılması için hafif koyu dış hare
    final haloPath = Path()
      ..moveTo(-14, -6)
      ..quadraticBezierTo(0, 16, 15, -5)
      ..quadraticBezierTo(2, 6, -14, -6)
      ..close();
    canvas.drawPath(
      haloPath,
      Paint()
        ..color = Colors.black.withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8,
    );

    final muzPaint = Paint()..color = const Color(0xFFFFD60A);
    final muzPaint = Paint()..color = const Color(0xFFFFE135);
    final golgePaint = Paint()
      ..color = const Color(0xFFE5B800).withOpacity(0.55)
      ..color = const Color(0xFFE5B800).withOpacity(0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final kenarPaint = Paint()
      ..color = const Color(0xFF6F4518)
      ..color = const Color(0xFF5C3A21)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7;
      ..strokeWidth = 1.8;

    canvas.drawPath(path, muzPaint);
    canvas.drawPath(haloPath, muzPaint);
    canvas.drawLine(
      const Offset(-10, -2),
      const Offset(10, -1),
      golgePaint,
    );
    canvas.drawPath(path, kenarPaint);
    canvas.drawPath(haloPath, kenarPaint);
    canvas.drawCircle(
        const Offset(-14, -6), 2.8, Paint()..color = const Color(0xFF4A2E1B));
