import 'dart:async';
import 'dart:math';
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
      isTr ? 'Parmağınla sağa/sola kaydır' : 'Slide left or right';
  String get plusTen => '+10';

  String missToast(int miss, int maxMiss) =>
      isTr ? 'ISKA! ($miss/$maxMiss)' : 'MISS! ($miss/$maxMiss)';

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

class _OyunEkraniState extends State<OyunEkrani> with TickerProviderStateMixin {
  static const int agacSayisi = 4;
  static const int maxIska = 10;
  static const String rekorKey = 'canopy_bunch_best_score_v1';

  final Random _rnd = Random();

  late final AnimationController _gameLoopController;
  DateTime? _sonFrameZamani;

  int puan = 0;
  int rekor = 0;
  int iska = 0;
  bool oyunBitti = false;
  bool yeniRekorKirildi = false;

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

  @override
  void initState() {
    super.initState();
    _rekoruYukle();

    _gameLoopController = AnimationController(
      vsync: this,
      duration: const Duration(days: 1),
    )..addListener(_onTick);

    _gameLoopController.repeat();
  }

  Future<void> _rekoruYukle() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      rekor = prefs.getInt(rekorKey) ?? 0;
    });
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

    if (oyunBitti || reklamGosteriliyor) return;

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

  void _oyunuBitir() {
    oyunBitti = true;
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
      setState(() {
        if (reklamGecKalanSaniye > 0) {
          reklamGecKalanSaniye -= 1;
        } else {
          timer.cancel();
        }
      });
    });
  }

  void _reklamiKapatVeYenidenBaslat() {
    _reklamTimer?.cancel();
    setState(() {
      reklamGosteriliyor = false;
      oyunBitti = false;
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
      _sonFrameZamani = null;
    });
  }

  void _hareketEttir(double localX, double genislik) {
    if (oyunBitti || reklamGosteriliyor || genislik <= 0) return;
    setState(() {
      oyuncuX = (localX / genislik).clamp(0.14, 0.86);
    });
  }

  @override
  void dispose() {
    _reklamTimer?.cancel();
    _gameLoopController.dispose();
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
                        horizontal: 14, vertical: 10),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _BilgiRozeti(
                              baslik: t.bestLabel,
                              deger: '$rekor',
                              ikon: Icons.emoji_events,
                              vurguRengi: Colors.amber,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: Colors.amberAccent, width: 2),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    t.scoreLabel,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  Text(
                                    '$puan',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w900,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _BilgiRozeti(
                              baslik: t.missLabel,
                              deger: '$iska / $maxIska',
                              ikon: Icons.close_rounded,
                              vurguRengi: iska >= 7
                                  ? Colors.redAccent
                                  : Colors.orangeAccent,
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
                        ),
                        if (aktifMesaj != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            aktifMesaj,
                            style: TextStyle(
                              color: mesajRengi,
                              fontSize: 22,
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
                if (reklamGosteriliyor) _ReklamVeOyunSonuKatmani(),
              ],
            ),
          );
        },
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
                          onPressed: _reklamiKapatVeYenidenBaslat,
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
                      onPressed: gecilebilir ? _reklamiKapatVeYenidenBaslat : null,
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: vurguRengi.withOpacity(0.7), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, color: vurguRengi, size: 18),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                baslik,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                deger,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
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

    for (final muz in muzlar) {
      _muzuCiz(canvas, size, muz);
    }

    for (int i = 0; i < agacSayisi; i++) {
      final cx = agacMerkezXFn(i) * size.width;
      _muzAgaciVeMaymunCiz(canvas, size, cx, i == aktifMaymunAgac);
    }

    _sepetliKarakteriCiz(canvas, size, oyuncuX * size.width);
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

    // 1. Muz ağacı yalancı gövdesi (üst üste binen boğumlu/katmanlı yaprak kılıfları)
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

      // Dikey lif çizgileri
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

    // 2. Arka plandaki geniş muz yaprakları (kavisli ve uzun)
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

    // 3. Maymun (gerçeğe yakın oranlar ve yüz detayları)
    if (maymunCikti) {
      final maymunY = tepeY + 42;
      final kurkKoyu = Paint()..color = const Color(0xFF4E342E);
      final kurkAcik = Paint()..color = const Color(0xFF6D4C41);
      final tenRengi = Paint()..color = const Color(0xFFD7A87E);
      final tenKoyu = Paint()..color = const Color(0xFFB6835A);

      // Kulaklar (dış + iç kıvrım)
      for (final yon in [-1.0, 1.0]) {
        final kulakMerkez = Offset(cx + yon * 23, maymunY - 2);
        canvas.drawCircle(kulakMerkez, 10.5, kurkKoyu);
        canvas.drawCircle(kulakMerkez, 6.8, tenRengi);
      }

      // Kafa ve hafif yanak/çene konturu
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY), width: 42, height: 38),
        kurkAcik,
      );
      // Tepe tüy tutamı
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, maymunY - 17), width: 16, height: 8),
        kurkKoyu,
      );

      // Yüz maskesi (göz çevresi + burun/ağız bölgesi)
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx - 6.5, maymunY - 1), width: 13, height: 12),
        tenRengi,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx + 6.5, maymunY - 1), width: 13, height: 12),
        tenRengi,
      );
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, maymunY + 6.5), width: 22, height: 15),
        tenRengi,
      );

      // Kaşlar ve gözler
      final gozPaint = Paint()..color = const Color(0xFF1A120B);
      final parlaklikPaint = Paint()..color = Colors.white;
      for (final yon in [-1.0, 1.0]) {
        final gx = cx + yon * 6.5;
        final gy = maymunY - 1.5;

        canvas.drawLine(
          Offset(gx - 4.5, gy - 6.5),
          Offset(gx + 4.5, gy - 5.5),
          Paint()
            ..color = kurkKoyu.color
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(gx, gy), 3.3, gozPaint);
        canvas.drawCircle(Offset(gx + 1.0, gy - 1.0), 1.1, parlaklikPaint);
      }

      // Burun delikleri
      canvas.drawCircle(Offset(cx - 2.6, maymunY + 4.2), 1.4, tenKoyu);
      canvas.drawCircle(Offset(cx + 2.6, maymunY + 4.2), 1.4, tenKoyu);

      // Ağız çizgisi
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, maymunY + 8.5), width: 12, height: 7),
        0.2,
        pi - 0.4,
        false,
        Paint()
          ..color = const Color(0xFF3E2723)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // 4. Ön plandaki sarkan muz ağacı yaprakları
    muzYapraciCiz(0.42, 54, const Color(0xFF52B788));
    muzYapraciCiz(pi - 0.42, 54, const Color(0xFF52B788));
    muzYapraciCiz(0.15, 44, const Color(0xFF74C69D));
    muzYapraciCiz(pi - 0.15, 44, const Color(0xFF74C69D));
  }

  void _muzuCiz(Canvas canvas, Size size, UcanMuz muz) {
    canvas.save();
    canvas.translate(muz.x * size.width, muz.y * size.height);
    canvas.rotate(muz.aci);
    // Muzları bir tık büyüt (1.35x)
    canvas.scale(1.35);

    final path = Path()
      ..moveTo(-14, -6)
      ..quadraticBezierTo(0, 16, 15, -5)
      ..quadraticBezierTo(2, 6, -14, -6)
      ..close();

    final muzPaint = Paint()..color = const Color(0xFFFFD60A);
    final golgePaint = Paint()
      ..color = const Color(0xFFE5B800).withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final kenarPaint = Paint()
      ..color = const Color(0xFF6F4518)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7;

    canvas.drawPath(path, muzPaint);
    canvas.drawLine(
      const Offset(-10, -2),
      const Offset(10, -1),
      golgePaint,
    );
    canvas.drawPath(path, kenarPaint);
    canvas.drawCircle(
        const Offset(-14, -6), 2.8, Paint()..color = const Color(0xFF4A2E1B));

    canvas.restore();
  }

  void _sepetliKarakteriCiz(Canvas canvas, Size size, double cx) {
    final zeminY = size.height * 0.91;
    // Karakteri %40 daha büyük çiz (1.4x)
    const double olcek = 1.4;

    canvas.save();
    canvas.translate(cx, zeminY);
    canvas.scale(olcek);

    // Bacaklar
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

    // Gövde (tişört)
    final govdePaint = Paint()..color = const Color(0xFF1D3557);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromCenter(center: Offset(0, -34), width: 34, height: 32),
        const Radius.circular(10),
      ),
      govdePaint,
    );

    // Baş
    final tenPaint = Paint()..color = const Color(0xFFF1C27D);
    canvas.drawCircle(const Offset(0, -63), 16, tenPaint);

    // Gözler ve gülümseme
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

    // Kafanın üzerindeki ÖRGÜLÜ sepet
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

    // Sepet gövdesi + iç koyu dolgu
    canvas.drawPath(sepetPath, Paint()..color = const Color(0xFFD49A6A));

    // Örgü çizgilerini sepet sınırları içinde kırp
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

    // Yatay örgü sıraları
    for (double y = sepetUstY + 4; y < sepetAltY; y += 5.5) {
      canvas.drawLine(
        Offset(-sepetGenislik * 0.6, y),
        Offset(sepetGenislik * 0.6, y),
        orguKoyu,
      );
    }

    // Çapraz hasır örgü çizgileri (sağa ve sola eğimli)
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

    // Sepet içi üst gölge bandı
    canvas.drawRect(
      Rect.fromLTWH(
          -sepetGenislik * 0.6, sepetUstY, sepetGenislik * 1.2, 5.0),
      Paint()..color = const Color(0xFF4A2E1B).withOpacity(0.45),
    );

    canvas.restore();

    // Sepet dış çerçevesi ve kalın örülü ağız kenarı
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
