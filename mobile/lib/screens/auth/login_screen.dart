import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';
import '../../state/auth_store.dart';

class LoginScreen extends StatefulWidget {
  final AuthStore authStore;

  const LoginScreen({super.key, required this.authStore});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with WidgetsBindingObserver {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;
  bool _loading = false;
  bool _handlingCallback = false;
  String? _error;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initDeepLinks();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage('assets/onboarding/login_bg.jpg'), context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _loading && !_handlingCallback) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted && _loading && !_handlingCallback) {
          setState(() => _loading = false);
        }
      });
    }
  }

  void _initDeepLinks() {
    _linkSub = _appLinks.uriLinkStream.listen(_handleAuthUri);
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) {
        _handleAuthUri(uri);
      }
    });
  }

  Future<void> _handleAuthUri(Uri uri) async {
    if (uri.scheme != 'eatsquad' || uri.host != 'auth') return;

    final error = uri.queryParameters['error'];
    if (error != null && error.isNotEmpty) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error;
        });
      }
      return;
    }

    final token = uri.queryParameters['token'];
    if (token == null || token.isEmpty) return;

    if (mounted) {
      _handlingCallback = true;
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      await widget.authStore.completeTokenLogin(token);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      _handlingCallback = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.authStore.signInWithGoogleBrowser();
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0B0E),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: const Alignment(0, -0.35),
            child: ShaderMask(
              shaderCallback: (Rect bounds) {
                return const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.06, 0.88, 1.0],
                ).createShader(bounds);
              },
              blendMode: BlendMode.dstIn,
              child: Image.asset(
                'assets/onboarding/login_bg.jpg',
                width: double.infinity,
                fit: BoxFit.fitWidth,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 42),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_error != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xEB1F1215),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFCA5A5),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      elevation: 6,
                      shadowColor: Colors.black54,
                      child: InkWell(
                        onTap: _loading ? null : _handleGoogleSignIn,
                        borderRadius: BorderRadius.circular(28),
                        splashColor: const Color(0x14000000),
                        highlightColor: const Color(0x0A000000),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: const Color(0xFFE5E7EB),
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Color(0xFF1F2937),
                                  ),
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _GoogleLogo(size: 22),
                                    SizedBox(width: 12),
                                    Text(
                                      'Continue with Google',
                                      style: TextStyle(
                                        color: Color(0xFF1F2937),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.15,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  final double size;

  const _GoogleLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double stroke = w * 0.19;
    final double radius = (w - stroke) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red (top-left to top-right)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.45, 1.75, false, paint);

    // Yellow (left)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.55, 1.32, false, paint);

    // Green (bottom)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.85, false, paint);

    // Blue (bottom-right arc + horizontal bar)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.04, 0.80, false, paint);

    final Paint barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.50, h * 0.50 - stroke * 0.48, w * 0.46, stroke * 0.96),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
