import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/navigasi.dart';
import 'services/session.dart';
import 'services/push_notification_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await PushNotificationService.initialize();
  runApp(const ReloopApp());
}

const Color reloopGreen = Color(0xFF009B73);
const Color mintGreen = Color(0xFFCBE8D9);
const Color darkGreen = Color(0xFF193B2B);

class ReloopApp extends StatelessWidget {
  const ReloopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: PushNotificationService.scaffoldMessengerKey,
      title: 'Reloop',
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginPage(),
      },
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/'),
          builder: (_) => const SplashScreen(),
        ),
      ],
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: reloopGreen),
        fontFamily: 'Poppins',
      ),
      builder: (context, child) {
        return IPhone15Preview(child: child ?? const SizedBox.shrink());
      },
    );
  }
}

// PREVIEW IPHONE 15
class IPhone15Preview extends StatefulWidget {
  final Widget child;

  const IPhone15Preview({super.key, required this.child});

  static const double screenWidth = 393;
  static const double screenHeight = 852;
  static const double frameWidth = 413;
  static const double frameHeight = 872;

  @override
  State<IPhone15Preview> createState() => _IPhone15PreviewState();
}

class _IPhone15PreviewState extends State<IPhone15Preview>
    with WidgetsBindingObserver {
  late DateTime _now;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Session.isAuthenticated.addListener(_onAuthenticationChanged);
    _now = DateTime.now();
    _scheduleNextMinute();
  }

  void _onAuthenticationChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _clockTimer?.cancel();
      setState(() => _now = DateTime.now());
      _scheduleNextMinute();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Session.isAuthenticated.removeListener(_onAuthenticationChanged);
    _clockTimer?.cancel();
    super.dispose();
  }

  void _scheduleNextMinute() {
    final nextMinute = DateTime(
      _now.year,
      _now.month,
      _now.day,
      _now.hour,
      _now.minute + 1,
    );
    _clockTimer = Timer(nextMinute.difference(DateTime.now()), () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _scheduleNextMinute();
    });
  }

  @override
  Widget build(BuildContext context) {
    final statusBarColor = Session.isAuthenticated.value
        ? Colors.white
        : Colors.black;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Jika browser terlalu sempit, gunakan layar penuh.
        if (constraints.maxWidth < 600 || constraints.maxHeight < 650) {
          return PushNotificationBannerHost(child: widget.child);
        }

        final scale = [
          (constraints.maxWidth - 40) / IPhone15Preview.frameWidth,
          (constraints.maxHeight - 40) / IPhone15Preview.frameHeight,
          1.0,
        ].reduce((a, b) => a < b ? a : b);

        final simulatedMedia = MediaQuery.of(context).copyWith(
          size: const Size(
            IPhone15Preview.screenWidth,
            IPhone15Preview.screenHeight,
          ),
          padding: const EdgeInsets.only(top: 59, bottom: 34),
          viewPadding: const EdgeInsets.only(top: 59, bottom: 34),
          viewInsets: EdgeInsets.zero,
        );

        return ColoredBox(
          color: const Color(0xFFF0F1F0),
          child: Center(
            child: Transform.scale(
              scale: scale,
              child: SizedBox(
                width: IPhone15Preview.frameWidth,
                height: IPhone15Preview.frameHeight,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF171717),
                    borderRadius: BorderRadius.circular(54),
                    border: Border.all(
                      color: const Color(0xFF444444),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x30000000),
                        blurRadius: 35,
                        offset: Offset(0, 18),
                      ),
                    ],
                  ),

                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(43),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: MediaQuery(
                              data: simulatedMedia,
                              child: PushNotificationBannerHost(
                                child: widget.child,
                              ),
                            ),
                          ),

                          // JAM DI KIRI ATAS
                          Positioned(
                            top: 17,
                            left: 25,
                            child: Text(
                              _formatTime(_now),
                              style: TextStyle(
                                color: statusBarColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),

                          // DYNAMIC ISLAND
                          Positioned(
                            top: 10,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                width: 104,
                                height: 29,
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),

                          // SINYAL, WIFI, DAN BATERAI
                          Positioned(
                            top: 16,
                            right: 24,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.signal_cellular_alt,
                                  size: 16,
                                  color: statusBarColor,
                                ),
                                SizedBox(width: 5),
                                Icon(
                                  Icons.wifi,
                                  size: 17,
                                  color: statusBarColor,
                                ),
                                SizedBox(width: 5),
                                Icon(
                                  Icons.battery_full,
                                  size: 19,
                                  color: statusBarColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PushNotificationBannerHost extends StatefulWidget {
  const PushNotificationBannerHost({super.key, required this.child});

  final Widget child;

  @override
  State<PushNotificationBannerHost> createState() =>
      _PushNotificationBannerHostState();
}

class _PushNotificationBannerHostState extends State<PushNotificationBannerHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PushNotificationService.setAppForeground(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    PushNotificationService.setAppForeground(
      state == AppLifecycleState.resumed,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

String _formatTime(DateTime now) {
  final hour = now.hour.toString().padLeft(2, '0');
  final minute = now.minute.toString().padLeft(2, '0');

  return '$hour:$minute';
}

// HALAMAN 1: SPLASH SCREEN
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Future<bool> _sessionRestore;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.addStatusListener(_onSplashAnimationStatusChanged);
    _sessionRestore = Session.pulihkan().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'sesi',
          context: ErrorDescription(
            'saat memulihkan sesi saat aplikasi dibuka',
          ),
        ),
      );
      return false;
    });

    _controller.forward();
  }

  Future<void> _onSplashAnimationStatusChanged(AnimationStatus status) async {
    if (status != AnimationStatus.completed || _hasNavigated || !mounted) {
      return;
    }
    _hasNavigated = true;
    final hasSession = await _sessionRestore;
    if (!mounted) return;
    if (hasSession) {
      unawaited(PushNotificationService.initializeForSignedInUser());
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondaryAnimation) =>
            hasSession ? const Navigasi() : const OnboardingPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: Image.asset(
            'assets/images/logo_reloop.png',
            width: 125,
            height: 125,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

// HALAMAN 2: ONBOARDING
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _position;
  late final AnimationController _bobController;
  late final Animation<double> _bob;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );

    _position = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _bob = CurvedAnimation(parent: _bobController, curve: Curves.easeInOut);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _bobController.repeat(reverse: true);
      }
    });

    _controller.forward();
    // _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _bobController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SizedBox(
              height: screenHeight * 0.51,
              child: ClipRect(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // LATAR MINT
                    const Positioned.fill(child: ColoredBox(color: mintGreen)),

                    // JALAN BERGELOMBANG DI BAGIAN BAWAH
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 85,
                      child: CustomPaint(painter: WavePainter()),
                    ),

                    // KURA-KURA BERGERAK DI ATAS JALAN
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_position, _bob]),
                        builder: (context, child) {
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final imageWidth = constraints.maxWidth * 0.48;

                              final left =
                                  (constraints.maxWidth - imageWidth) *
                                  _position.value;

                              // naik turun hingga 12 piksel
                              final bobOffset = -_bob.value * 12;

                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned(
                                    left: left,
                                    bottom: 0,
                                    width: imageWidth,
                                    height: imageWidth,
                                    child: Transform.translate(
                                      offset: Offset(0, bobOffset),
                                      child: child!,
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        child: Image.asset(
                          'assets/images/kura_motor.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),

                    // GELOMBANG HIJAU DI BAGIAN BAWAH
                    // GELOMBANG HIJAU MENYATU DENGAN TEPI BAWAH

                    // GELOMBANG HIJAU TIPIS DI BAGIAN BAWAH
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 85,
                      child: CustomPaint(painter: WavePainter()),
                    ),
                  ],
                ),
              ),
            ),

            // BAGIAN TEKS
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selamat Datang di Reloop!',
                      style: TextStyle(
                        color: darkGreen,
                        fontSize: 22,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Jual beli barang preloved dengan '
                      'mudah dan aman sesama mahasiswa '
                      'POLINES.',
                      style: TextStyle(
                        color: Color(0xFF45564B),
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),

                    const Spacer(),

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            PageRouteBuilder(
                              transitionDuration: const Duration(
                                milliseconds: 400,
                              ),
                              pageBuilder:
                                  (context, animation, secondaryAnimation) {
                                    return const AuthChoicePage();
                                  },
                              transitionsBuilder:
                                  (
                                    context,
                                    animation,
                                    secondaryAnimation,
                                    child,
                                  ) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    );
                                  },
                            ),
                          );
                        },

                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Selanjutnya',
                              style: TextStyle(
                                color: darkGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 5),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 13,
                              color: darkGreen,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = reloopGreen
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path()
      // Permukaan atas jalan: turun di tengah, lalu naik ke kanan
      ..moveTo(0, size.height * 0.18)
      ..cubicTo(
        size.width * 0.20,
        size.height * 0.12,
        size.width * 0.27,
        size.height * 0.58,
        size.width * 0.52,
        size.height * 0.68,
      )
      ..cubicTo(
        size.width * 0.72,
        size.height * 0.78,
        size.width * 0.86,
        size.height * 0.45,
        size.width,
        size.height * 0.40,
      )
      // Ujung kanan dan tepi bawah jalan
      ..lineTo(size.width, size.height * 0.68)
      // Bagian bawah jalan mengikuti lengkungan atas
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.75,
        size.width * 0.68,
        size.height * 0.98,
        size.width * 0.49,
        size.height * 0.88,
      )
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.76,
        size.width * 0.18,
        size.height * 0.40,
        0,
        size.height * 0.42,
      )
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) {
    return false;
  }
}

// halaman pilihan daftar dan masuk
class AuthChoicePage extends StatelessWidget {
  const AuthChoicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // maskot reloop
                Image.asset(
                  'assets/images/belanja.png',
                  width: 250,
                  height: 250,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 12),

                // tombol daftar
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RegisterPage(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: reloopGreen,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: reloopGreen.withValues(alpha: 0.25),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    child: const Text(
                      'DAFTAR',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // tombol masuk
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginPage(),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: reloopGreen,
                      side: const BorderSide(color: reloopGreen, width: 2.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    child: const Text(
                      'MASUK',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
