import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CanopyBunchApp());
}

class OyuncuMetinleri {
  final Locale locale;

  const OyuncuMetinleri(this.locale);

  bool get isTr => locale.languageCode.toLowerCase() == 'tr';

  String get appTitle => 'CanopyBunch';
  String get bestLabel => isTr ? 'REKOR' : 'BEST';
  String get scoreLabel => isTr ? 'PUAN' : 'SCORE';
  String get missLabel => isTr ? 'ISKA' : 'MISS';
  String get speedLabel => isTr ? 'Hız' : 'Speed';
  String get dragHint =>
      isTr ? 'Sağa / sola kaydır' : 'Slide left / right';
  String get plusTen => '+10';

  String missToast(int miss, int maxMiss) =>
      isTr ? 'ISKA! ($miss/$maxMiss)' : 'MISS! ($miss/$maxMiss)';

  String get settingsTitle => isTr ? 'Ayarlar' : 'Settings';
  String get soundToggleLabel => isTr ? 'Ses & Müzik' : 'Sound & Music';
  String get soundOn => isTr ? 'Açık' : 'On';
  String get soundOff => isTr ? 'Kapalı' : 'Off';
  String get closeBtn => isTr ? 'Kapat' : 'Close';

  String get pausedTitle => isTr ? 'OYUN DURAKLATILDI' : 'GAME PAUSED';
  String get resumeBtn => isTr ? 'DEVAM ET' : 'RESUME';
  String get restartGameBtn => isTr ? 'YENİDEN BAŞLAT' : 'RESTART';

  String get adBadge => isTr ? 'REKLAM' : 'AD';
  String skipCountdown(int sec) => isTr ? 'Geç: ${sec}s' : 'Skip: ${sec}s';
  String get skipAd => isTr ? 'Reklamı Geç' : 'Skip Ad';
  String get gameOver => isTr ? 'OYUN BİTTİ!' : 'GAME OVER!';
  String get newBest => isTr ? '🎉 YENİ REKOR KIRDIN!' : '🎉 NEW BEST SCORE!';
  String get yourScore => isTr ? 'Puanın' : 'Your Score';
  String get bestScore => isTr ? 'Rekor' : 'Best';
  String get adPlaceholderTitle =>
      isTr ? 'Sponsorlu Reklam Alanı' : 'Sponsored Ad Slot';
  String adReadyDesc(bool skippable, int sec) {
    if (isTr) {
      return skippable
          ? 'Reklamı geçebilir veya hemen yeniden başlayabilirsin.'
          : 'Reklam $sec saniye içinde geçilebilir olacak...';
    }
    return skippable
        ? 'You can skip the ad or play again now.'
        : 'Ad can be skipped in ${sec}s...';
  }

  String get playAgain => isTr ? 'TEKRAR OYNA' : 'PLAY AGAIN';
  String restartCountdown(int sec) =>
      isTr ? 'YENİDEN BAŞLA (${sec}s)' : 'RESTART (${sec}s)';
}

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
      try {
        await _efektPlayer.stop();
      } catch (_) {}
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

    buffer.setUint8(0, 0x52);
    buffer.setUint8(1, 0x49);
    buffer.setUint8(2, 0x46);
    buffer.setUint8(3, 0x46);
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    buffer.setUint8(8, 0x57);
    buffer.setUint8(9, 0x41);
    buffer.setUint8(10, 0x56);
    buffer.setUint8(11, 0x45);

    buffer.setUint8(12, 0x66);
    buffer.setUint8(13, 0x6D);
    buffer.setUint8(14, 0x74);
    buffer.setUint8(15, 0x20);
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little);
    buffer.setUint16(22, 1, Endian.little);
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);

    buffer.setUint8(36, 0x64);
    buffer.setUint8(37, 0x61);
    buffer.setUint8(38, 0x74);
    buffer.setUint8(39, 0x61);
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

  Uint8List _ormanMuzikDongusuOlustur() {
    const int sr = 22050;
    const double sureSn = 4.0;
    final int toplam = (sr * sureSn).round();
    final Random r = Random(42);
    final List<double> out = List<double>.filled(toplam, 0.0);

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

      final double ruzgar = (r.nextDouble() * 2.0 - 1.0) * 0.035;
      final double basZarf = exp(-adimIci * 6.5);
      final double bas =
          sin(2 * pi * basNotalar[adim] * t) * 0.22 * basZarf;

      final double perk = (adim % 2 == 0)
          ? (r.nextDouble() * 2.0 - 1.0) * 0.08 * exp(-adimIci * 22.0)
          : 0.0;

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

  Uint8List _maymunSesiOlustur() {
    const int sr = 22050;
    const double sureSn = 0.34;
    final int toplam = (sr * sureSn).round();
    final List<double> out = List<double>.filled(toplam, 0.0);

    for (int i = 0; i < toplam; i++) {
      final double t = i / sr;
      final double p = t / sureSn;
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

  @override
  State<CanopyBunchApp> createState() => _CanopyBunchAppState();
}

class _CanopyBunchAppState extends State<CanopyBunchApp>
    with WidgetsBindingObserver {
  Locale _aktifLocale = _dilCoz(
    WidgetsBinding.instance.platformDispatcher.locales,
  );

  static Locale _dilCoz(List<Locale> cihazDilleri) {
    for (final dil in cihazDilleri) {
      if (dil.languageCode.toLowerCase() == 'tr') {
        return const Locale('tr');
      }
      if (dil.languageCode.toLowerCase() == 'en') {
        return const Locale('en');
      }
    }
    return const Locale('en');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales == null || locales.isEmpty) return;
    final yeniDil = _dilCoz(locales);
    if (yeniDil != _aktifLocale) {
      setState(() {
        _aktifLocale = yeniDil;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metinler = OyuncuMetinleri(_aktifLocale);

    return MaterialApp(
      title: metinler.appTitle,
      debugShowCheckedModeBanner: false,
      locale: _aktifLocale,
      supportedLocales: const [
        Locale('en'),
        Locale('tr'),
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: OyunEkrani(metinler: metinler),
    );
  }
}

class UcanMuz {
  final int id;
  final int agacIndex;
  double x;
  double y;
  double vx;
  double vy;
  double aci;
  double donusHizi;

  UcanMuz({
    required this.id,
    required this.agacIndex,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.aci,
    required this.donusHizi,
  });
}

class OyunEkrani extends StatefulWidget {
  final OyuncuMetinleri metinler;

  const OyunEkrani({super.key, required this.metinler});

  @override
  State<OyunEkrani> createState() => _OyunEkraniState();
}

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

  int puan = 0;
  int rekor = 0;
  int iska = 0;
  bool oyunBitti = false;
  bool oyunDuraklatildi = false;
  bool ayarlarAcik = false;
  bool yeniRekorKirildi = false;
  bool sesAcik = true;

  double oyuncuX = 0.5;

  int? aktifMaymunAgac;
  double maymunKalanSure = 0.0;

  double firlatmaSayaci = 0.6;
  int _muzIdSayaci = 0;
  final List<UcanMuz> _muzlar = [];

  bool iskaMesajiAktif = false;
  bool puanMesajiAktif = false;
  double durumMesajSure = 0.0;

  bool reklamGosteriliyor = false;
  int reklamGecKalanSaniye = 5;
  Timer? _reklamTimer;

  OyuncuMetinleri get t => widget.metinler;

  bool get _oyunAktifDegil =>
      oyunBitti || reklamGosteriliyor || oyunDuraklatildi || ayarlarAcik;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _kayitliAyarlariYukle();

    _gameLoopController = AnimationController(
      vsync: this,
      duration: const Duration(days: 1),
    )..addListener(_onTick);

    _gameLoopController.repeat();
  }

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

    if (!mounted) return;
    setState(() {
      rekor = kayitliRekor;
      sesAcik = kayitliSes;
    });

    await _sesMotoru.hazirla(kayitliSes);
  }

  Future<void> _sesAyariniDegistir(bool yeniDurum) async {
    setState(() {
      sesAcik = yeniDurum;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(sesAyariKey, yeniDurum);
    await _sesMotoru.sesDurumunuAyarla(yeniDurum);
  }

  Future<void> _rekoruKaydet(int yeniRekor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(rekorKey, yeniRekor);
  }

  double get _zorlukCarpani {
    return (1.0 + (puan / 140.0)).clamp(1.0, 2.8);
  }

  double get _firlatmaAraligi {
    return (1.35 / _zorlukCarpani).clamp(0.42, 1.45);
  }

  void _onTick() {
    final simdi = DateTime.now();
    if (_sonFrameZamani == null) {
      _sonFrameZamani = simdi;
      return;
    }

    final dt =
        (simdi.difference(_sonFrameZamani!).inMicroseconds / 1000000.0)
            .clamp(0.0, 0.05);
    _sonFrameZamani = simdi;

    if (_oyunAktifDegil) return;

    setState(() {
      _guncelle(dt);
    });
  }

  void _guncelle(double dt) {
    if (maymunKalanSure > 0) {
      maymunKalanSure -= dt;
      if (maymunKalanSure <= 0) {
        aktifMaymunAgac = null;
      }
    }

    if (durumMesajSure > 0) {
      durumMesajSure -= dt;
      if (durumMesajSure <= 0) {
        iskaMesajiAktif = false;
        puanMesajiAktif = false;
      }
    }

    firlatmaSayaci -= dt;
    if (firlatmaSayaci <= 0) {
      _maymunVeMuzFirlat();
      firlatmaSayaci = _firlatmaAraligi * (0.8 + _rnd.nextDouble() * 0.45);
    }

    const double sepetY = 0.82;
    const double sepetYariGenislik = 0.135;
    const double zeminY = 0.91;

    final List<UcanMuz> kalacakMuzlar = [];

    for (final muz in _muzlar) {
      muz.vy += 0.14 * _zorlukCarpani * dt;
      muz.x = (muz.x + muz.vx * dt).clamp(0.06, 0.94);
      muz.y += muz.vy * dt;
      muz.aci += muz.donusHizi * dt;

      final dikeyYakin = (muz.y - sepetY).abs() < 0.052;
      final yatayYakin = (muz.x - oyuncuX).abs() <= sepetYariGenislik;

      if (dikeyYakin && yatayYakin && muz.vy > 0) {
        puan += 10;
        puanMesajiAktif = true;
        iskaMesajiAktif = false;
        durumMesajSure = 0.55;
        _sesMotoru.yakalaSesiCal();

        if (puan > rekor) {
          rekor = puan;
          yeniRekorKirildi = true;
          _rekoruKaydet(rekor);
        }
        continue;
      }

      if (muz.y >= zeminY) {
        iska += 1;
        iskaMesajiAktif = true;
        puanMesajiAktif = false;
        durumMesajSure = 0.7;
        _sesMotoru.iskaSesiCal();

        if (iska >= maxIska) {
          _oyunuBitir();
          return;
        }
        continue;
      }

      kalacakMuzlar.add(muz);
    }

    _muzlar
      ..clear()
      ..addAll(kalacakMuzlar);
  }

  void _maymunVeMuzFirlat() {
    final int secilenAgac = _rnd.nextInt(agacSayisi);
    aktifMaymunAgac = secilenAgac;
    maymunKalanSure = 0.65;
    _sesMotoru.maymunSesiCal();

    final double baslangicX = _agacMerkezX(secilenAgac);
    final double hedefeEgilim = (oyuncuX - baslangicX) * 0.25;
    final double rastgeleSapma = (_rnd.nextDouble() - 0.5) * 0.16;

    _muzlar.add(
      UcanMuz(
        id: ++_muzIdSayaci,
        agacIndex: secilenAgac,
        x: baslangicX,
        y: 0.24,
        vx: (hedefeEgilim + rastgeleSapma).clamp(-0.22, 0.22),
        vy: (0.34 + _rnd.nextDouble() * 0.12) * _zorlukCarpani,
        aci: _rnd.nextDouble() * pi * 2,
        donusHizi: (_rnd.nextBool() ? 1 : -1) * (4.0 + _rnd.nextDouble() * 4.0),
      ),
    );
  }

  double _agacMerkezX(int index) {
    const double solKenar = 0.14;
    const double sagKenar = 0.86;
    if (agacSayisi == 1) return 0.5;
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

  void _reklamiBaslat() {
    _reklamTimer?.cancel();
    reklamGosteriliyor = true;
    reklamGecKalanSaniye = 5;

    _reklamTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (ayarlarAcik) return;

      setState(() {
        if (reklamGecKalanSaniye > 0) {
          reklamGecKalanSaniye -= 1;
        } else {
          timer.cancel();
        }
      });
    });
  }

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
      oyuncuX = 0.5;
      aktifMaymunAgac = null;
      maymunKalanSure = 0;
      firlatmaSayaci = 0.5;
      iskaMesajiAktif = false;
      puanMesajiAktif = false;
      _muzlar.clear();
      _sonFrameZamani = DateTime.now();
    });
  }

  void _hareketEttir(double localX, double genislik) {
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

  @override
  Widget build(BuildContext context) {
    String? aktifMesaj;
    Color mesajRengi = Colors.white;
    if (puanMesajiAktif) {
      aktifMesaj = t.plusTen;
      mesajRengi = Colors.amberAccent;
    } else if (iskaMesajiAktif) {
      aktifMesaj = t.missToast(iska, maxIska);
      mesajRengi = Colors.redAccent.shade100;
    }

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) =>
                _hareketEttir(details.localPosition.dx, width),
            onPanUpdate: (details) =>
                _hareketEttir(details.localPosition.dx, width),
            onTapDown: (details) =>
                _hareketEttir(details.localPosition.dx, width),
            child: Stack(
              children: [
                CustomPaint(
                  size: Size(width, height),
                  painter: OrmanOyunuPainter(
                    agacSayisi: agacSayisi,
                    agacMerkezXFn: _agacMerkezX,
                    aktifMaymunAgac: aktifMaymunAgac,
                    oyuncuX: oyuncuX,
                    muzlar: _muzlar,
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Flexible(
                              flex: 3,
                              child: _BilgiRozeti(
                                baslik: t.bestLabel,
                                deger: '$rekor',
                                ikon: Icons.emoji_events,
                                vurguRengi: Colors.amber,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              flex: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.58),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.amberAccent, width: 2),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      t.scoreLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    Text(
                                      '$puan',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              flex: 3,
                              child: _BilgiRozeti(
                                baslik: t.missLabel,
                                deger: '$iska/$maxIska',
                                ikon: Icons.close_rounded,
                                vurguRengi: iska >= 7
                                    ? Colors.redAccent
                                    : Colors.orangeAccent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.38),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${t.speedLabel}: ${_zorlukCarpani.toStringAsFixed(1)}x • ${t.dragHint}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 11),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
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
                                const SizedBox(width: 6),
                                _KucukKontrolButonu(
                                  ikon: Icons.settings_rounded,
                                  onTap: _ayarlariAc,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (aktifMesaj != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            aktifMesaj,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: mesajRengi,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              shadows: const [
                                Shadow(
                                    blurRadius: 6,
                                    color: Colors.black,
                                    offset: Offset(1, 2)),
                              ],
                            ),
                          ),
                        ],
                      ],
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
        },
      ),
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
          padding: const EdgeInsets.all(20),
          constraints: const BoxConstraints(maxWidth: 340),
          decoration: BoxDecoration(
            color: const Color(0xFF16241B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.amberAccent, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.settingsTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          sesAcik
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: Colors.amberAccent,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${t.soundToggleLabel}: ${sesAcik ? t.soundOn : t.soundOff}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: sesAcik,
                      activeColor: Colors.amberAccent,
                      onChanged: (val) => _sesAyariniDegistir(val),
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

    return Container(
      color: Colors.black.withOpacity(0.85),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(20),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.amber),
                        ),
                        child: Text(
                          t.adBadge,
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!gecilebilir)
                        Text(
                          t.skipCountdown(reklamGecKalanSaniye),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13),
                        )
                      else
                        TextButton.icon(
                          onPressed: _oyunuSifirla,
                          icon: const Icon(Icons.skip_next,
                              color: Colors.amberAccent),
                          label: Text(
                            t.skipAd,
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.gameOver,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  if (yeniRekorKirildi) ...[
                    const SizedBox(height: 6),
                    Text(
                      t.newBest,
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _OzetKutusu(etiket: t.yourScore, deger: '$puan'),
                      _OzetKutusu(etiket: t.bestScore, deger: '$rekor'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    height: 170,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF283593), Color(0xFF00838F)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_circle_fill,
                            color: Colors.white, size: 46),
                        const SizedBox(height: 8),
                        Text(
                          t.adPlaceholderTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.adReadyDesc(gecilebilir, reklamGecKalanSaniye),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: gecilebilir ? _oyunuSifirla : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amberAccent,
                        foregroundColor: Colors.black,
                        disabledBackgroundColor: Colors.white12,
                        disabledForegroundColor: Colors.white38,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.replay),
                      label: Text(
                        gecilebilir
                            ? t.playAgain
                            : t.restartCountdown(reklamGecKalanSaniye),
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
        ),
      ),
    );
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
  final IconData ikon;
  final Color vurguRengi;

  const _BilgiRozeti({
    required this.baslik,
    required this.deger,
    required this.ikon,
    required this.vurguRengi,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.52),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: vurguRengi.withOpacity(0.75), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, color: vurguRengi, size: 16),
          const SizedBox(width: 5),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  baslik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  deger,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OzetKutusu extends StatelessWidget {
  final String etiket;
  final String deger;

  const _OzetKutusu({required this.etiket, required this.deger});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(etiket,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text(
            deger,
            style: const TextStyle(
              color: Colors.amberAccent,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class OrmanOyunuPainter extends CustomPainter {
  final int agacSayisi;
  final double Function(int) agacMerkezXFn;
  final int? aktifMaymunAgac;
  final double oyuncuX;
  final List<UcanMuz> muzlar;

  OrmanOyunuPainter({
    required this.agacSayisi,
    required this.agacMerkezXFn,
    required this.aktifMaymunAgac,
    required this.oyuncuX,
    required this.muzlar,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _ormanArkaPlaniniCiz(canvas, size);

    for (int i = 0; i < agacSayisi; i++) {
      final cx = agacMerkezXFn(i) * size.width;
      _muzAgaciVeMaymunCiz(canvas, size, cx, i == aktifMaymunAgac);
    }

    _sepetliKarakteriCiz(canvas, size, oyuncuX * size.width);

    for (final muz in muzlar) {
      _muzuCiz(canvas, size, muz);
    }
  }

  void _ormanArkaPlaniniCiz(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF1B4332),
          Color(0xFF2D6A4F),
          Color(0xFF52B788),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final uzakAgacPaint = Paint()
      ..color = const Color(0xFF1E4634).withOpacity(0.65);
    final uzakYaprakPaint = Paint()
      ..color = const Color(0xFF285943).withOpacity(0.7);
    for (double x = size.width * 0.08;
        x < size.width;
        x += size.width * 0.22) {
      canvas.drawRect(
        Rect.fromLTWH(x - 10, size.height * 0.12, 20, size.height * 0.8),
        uzakAgacPaint,
      );
      canvas.drawCircle(
          Offset(x, size.height * 0.22), 54, uzakYaprakPaint);
      canvas.drawCircle(
          Offset(x - 30, size.height * 0.27), 42, uzakYaprakPaint);
      canvas.drawCircle(
          Offset(x + 30, size.height * 0.27), 42, uzakYaprakPaint);
    }

    final zeminTop = size.height * 0.90;
    final zeminPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF40916C), Color(0xFF1B4332)],
      ).createShader(Rect.fromLTWH(0, zeminTop, size.width, size.height - zeminTop));
    canvas.drawRect(
      Rect.fromLTWH(0, zeminTop, size.width, size.height - zeminTop),
      zeminPaint,
    );
  }

  void _muzAgaciVeMaymunCiz(
      Canvas canvas, Size size, double cx, bool maymunCikti) {
    final tepeY = size.height * 0.14;
    final govdeAltY = size.height * 0.90;

    const int katmanSayisi = 6;
    final double govdeYukseklik = govdeAltY - tepeY;
    final double katmanYukseklik = govdeYukseklik / katmanSayisi;

    for (int k = 0; k < katmanSayisi; k++) {
      final y1 = tepeY + k * katmanYukseklik;
      final y2 = y1 + katmanYukseklik * 1.12;
      final oran = k / katmanSayisi;
      final yarimGenislik = 13.0 + oran * 6.0;

      final govdeRenk = k.isEven
          ? const Color(0xFF6B8E23)
          : const Color(0xFF556B2F);
      final katmanRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - yarimGenislik, y1, cx + yarimGenislik, y2),
        const Radius.circular(6),
      );

      canvas.drawRRect(katmanRect, Paint()..color = govdeRenk);
      canvas.drawRRect(
        katmanRect,
        Paint()
          ..color = const Color(0xFF2F4518)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      canvas.drawLine(
        Offset(cx - yarimGenislik * 0.35, y1 + 3),
        Offset(cx - yarimGenislik * 0.35, y2 - 3),
        Paint()
          ..color = const Color(0xFF8FA84A).withOpacity(0.45)
          ..strokeWidth = 1.2,
      );
      canvas.drawLine(
        Offset(cx + yarimGenislik * 0.35, y1 + 3),
        Offset(cx + yarimGenislik * 0.35, y2 - 3),
        Paint()
          ..color = const Color(0xFF3A521E).withOpacity(0.55)
          ..strokeWidth = 1.2,
      );
    }

    void muzYapraciCiz(double aci, double uzunluk, Color renk) {
      canvas.save();
      canvas.translate(cx, tepeY);
      canvas.rotate(aci);

      final yaprakPath = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(uzunluk * 0.45, -18, uzunluk, 6)
        ..quadraticBezierTo(uzunluk * 0.48, 12, 0, 2)
        ..close();

      canvas.drawPath(yaprakPath, Paint()..color = renk);
      canvas.drawLine(
        const Offset(0, 1),
        Offset(uzunluk * 0.95, 5),
        Paint()
          ..color = const Color(0xFFA7C957)
          ..strokeWidth = 1.6,
      );
      canvas.restore();
    }

    muzYapraciCiz(-0.65, 52, const Color(0xFF2D6A4F));
    muzYapraciCiz(-pi + 0.65, 52, const Color(0xFF2D6A4F));
    muzYapraciCiz(-0.28, 58, const Color(0xFF40916C));
    muzYapraciCiz(-pi + 0.28, 58, const Color(0xFF40916C));

    if (maymunCikti) {
      final maymunY = tepeY + 44;
      final kurkKoyu = Paint()..color = const Color(0xFF3E2723);
      final kurkOrta = Paint()..color = const Color(0xFF5D4037);
      final kurkAcik = Paint()..color = const Color(0xFF795548);
      final tenRengi = Paint()..color = const Color(0xFFD9A679);
      final tenGolge = Paint()..color = const Color(0xFFBA8456);

      // Omuz / üst gövde tüy katmanı
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY + 18), width: 44, height: 22),
        kurkOrta,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY + 19), width: 22, height: 15),
        tenGolge,
      );

      // Kulaklar (dış kabuk + iç kıvrım gölgesi)
      for (final yon in [-1.0, 1.0]) {
        final kulakMerkez = Offset(cx + yon * 24.5, maymunY - 1);
        canvas.drawCircle(kulakMerkez, 11.5, kurkKoyu);
        canvas.drawCircle(kulakMerkez, 7.6, tenRengi);
        canvas.drawArc(
          Rect.fromCenter(center: kulakMerkez, width: 8, height: 8),
          0.3,
          pi * 1.3,
          false,
          Paint()
            ..color = tenGolge.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

      // Yan yanak tüy tutamları
      for (final yon in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(cx + yon * 18, maymunY + 3), width: 14, height: 18),
          kurkAcik,
        );
      }

      // Ana kafa ve tepe tüyü
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY - 1), width: 42, height: 39),
        kurkOrta,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY - 18), width: 18, height: 9),
        kurkKoyu,
      );

      // Yüz maskesi (göz çukurları + burun + ağız bölgesi)
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx - 7.0, maymunY - 2.5), width: 14, height: 13),
        tenRengi,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx + 7.0, maymunY - 2.5), width: 14, height: 13),
        tenRengi,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, maymunY + 6.5), width: 24, height: 16),
        tenRengi,
      );

      // Kaşlar, gözler ve canlı ışık yansıması
      final gozPaint = Paint()..color = const Color(0xFF140D09);
      final parlaklikPaint = Paint()..color = Colors.white;
      for (final yon in [-1.0, 1.0]) {
        final gx = cx + yon * 7.0;
        final gy = maymunY - 2.5;

        canvas.drawLine(
          Offset(gx - 5.0, gy - 7.5),
          Offset(gx + 5.0, gy - 6.0),
          Paint()
            ..color = kurkKoyu.color
            ..strokeWidth = 2.3
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(gx, gy), 3.6, gozPaint);
        canvas.drawCircle(Offset(gx + 1.1, gy - 1.1), 1.2, parlaklikPaint);
      }

      // Burun sırtı ve burun delikleri
      canvas.drawLine(
        Offset(cx, maymunY - 1.5),
        Offset(cx, maymunY + 3.2),
        Paint()
          ..color = tenGolge.color
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(Offset(cx - 3.0, maymunY + 4.5), 1.6, tenGolge);
      canvas.drawCircle(Offset(cx + 3.0, maymunY + 4.5), 1.6, tenGolge);

      // Ağız ve alt dudak vurgusu
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, maymunY + 8.5), width: 13, height: 7.5),
        0.18,
        pi - 0.36,
        false,
        Paint()
          ..color = const Color(0xFF3E2723)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, maymunY + 10.5), width: 10, height: 4.5),
        0.25,
        pi - 0.5,
        false,
        Paint()
          ..color = tenGolge.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }

    muzYapraciCiz(0.42, 54, const Color(0xFF52B788));
    muzYapraciCiz(pi - 0.42, 54, const Color(0xFF52B788));
    muzYapraciCiz(0.15, 44, const Color(0xFF74C69D));
    muzYapraciCiz(pi - 0.15, 44, const Color(0xFF74C69D));
  }

  void _muzuCiz(Canvas canvas, Size size, UcanMuz muz) {
    canvas.save();
    canvas.translate(muz.x * size.width, muz.y * size.height);
    canvas.rotate(muz.aci);
    canvas.scale(1.42);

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

    final muzPaint = Paint()..color = const Color(0xFFFFE135);
    final golgePaint = Paint()
      ..color = const Color(0xFFE5B800).withOpacity(0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final kenarPaint = Paint()
      ..color = const Color(0xFF5C3A21)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawPath(haloPath, muzPaint);
    canvas.drawLine(
      const Offset(-10, -2),
      const Offset(10, -1),
      golgePaint,
    );
    canvas.drawPath(haloPath, kenarPaint);
    canvas.drawCircle(
        const Offset(-14, -6), 2.8, Paint()..color = const Color(0xFF4A2E1B));

    canvas.restore();
  }

  void _sepetliKarakteriCiz(Canvas canvas, Size size, double cx) {
    final zeminY = size.height * 0.91;
    const double olcek = 1.4;

    canvas.save();
    canvas.translate(cx, zeminY);
    canvas.scale(olcek);

    final pantolonPaint = Paint()..color = const Color(0xFF264653);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -20, 9, 20),
        const Radius.circular(3),
      ),
      pantolonPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3, -20, 9, 20),
        const Radius.circular(3),
      ),
      pantolonPaint,
    );

    final govdePaint = Paint()..color = const Color(0xFF1D3557);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-17, -50, 34, 32),
        const Radius.circular(10),
      ),
      govdePaint,
    );

    final tenPaint = Paint()..color = const Color(0xFFF1C27D);
    canvas.drawCircle(const Offset(0, -63), 16, tenPaint);

    canvas.drawCircle(
        const Offset(-5, -64), 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(
        const Offset(5, -64), 2.2, Paint()..color = Colors.black);
    canvas.drawArc(
      const Rect.fromLTWH(-4, -60, 8, 5),
      0.2,
      pi - 0.4,
      false,
      Paint()
        ..color = const Color(0xFF6D4C41)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    const double sepetGenislik = 58;
    const double sepetYukseklik = 24;
    const double sepetAltY = -79;
    const double sepetUstY = sepetAltY - sepetYukseklik;

    final sepetPath = Path()
      ..moveTo(-sepetGenislik * 0.42, sepetUstY)
      ..lineTo(sepetGenislik * 0.42, sepetUstY)
      ..lineTo(sepetGenislik * 0.54, sepetAltY)
      ..lineTo(-sepetGenislik * 0.54, sepetAltY)
      ..close();

    canvas.drawPath(sepetPath, Paint()..color = const Color(0xFFD49A6A));

    canvas.save();
    canvas.clipPath(sepetPath);

    final orguKoyu = Paint()
      ..color = const Color(0xFF7F4F24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final orguAcik = Paint()
      ..color = const Color(0xFFE6B88A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (double y = sepetUstY + 4; y < sepetAltY; y += 5.5) {
      canvas.drawLine(
        Offset(-sepetGenislik * 0.6, y),
        Offset(sepetGenislik * 0.6, y),
        orguKoyu,
      );
    }

    for (double offset = -45; offset <= 45; offset += 8.0) {
      canvas.drawLine(
        Offset(offset, sepetUstY),
        Offset(offset + 14, sepetAltY),
        orguKoyu,
      );
      canvas.drawLine(
        Offset(offset + 14, sepetUstY),
        Offset(offset, sepetAltY),
        orguAcik,
      );
    }

    canvas.drawRect(
      Rect.fromLTWH(
          -sepetGenislik * 0.6, sepetUstY, sepetGenislik * 1.2, 5.0),
      Paint()..color = const Color(0xFF4A2E1B).withOpacity(0.45),
    );

    canvas.restore();

    canvas.drawPath(
      sepetPath,
      Paint()
        ..color = const Color(0xFF5C3A21)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final agizKenarRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: const Offset(0, sepetUstY),
        width: sepetGenislik * 0.94,
        height: 5.5,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(agizKenarRect, Paint()..color = const Color(0xFF9C6644));
    canvas.drawRRect(
      agizKenarRect,
      Paint()
        ..color = const Color(0xFF5C3A21)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OrmanOyunuPainter oldDelegate) => true;
}
