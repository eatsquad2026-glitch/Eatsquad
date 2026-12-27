import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import '../../state/auth_store.dart';
import '../../theme/app_theme.dart';

class LocationPermissionScreen extends StatefulWidget {
  final AuthStore authStore;

  const LocationPermissionScreen({super.key, required this.authStore});

  @override
  State<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen>
    with WidgetsBindingObserver {
  bool _checking = true;
  bool _requesting = false;
  bool _permanentlyDenied = false;
  bool _serviceDisabled = false;
  bool _locationGranted = false;
  double? _grantedLat;
  double? _grantedLng;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkExistingPermission(autoEnterIfGranted: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_locationGranted && !_requesting) {
      _checkExistingPermission(autoEnterIfGranted: false);
    }
  }

  Future<void> _checkExistingPermission({required bool autoEnterIfGranted}) async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          setState(() {
            _serviceDisabled = true;
            _checking = false;
          });
        }
        return;
      }

      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final coords = await _readCoordinates();
        if (!mounted) return;
        if (coords != null) {
          if (autoEnterIfGranted) {
            widget.authStore.setLocation(coords.$1, coords.$2);
            return;
          }
          setState(() {
            _serviceDisabled = false;
            _permanentlyDenied = false;
            _locationGranted = true;
            _grantedLat = coords.$1;
            _grantedLng = coords.$2;
            _statusMessage = null;
            _checking = false;
          });
          return;
        }
      }

      if (mounted) {
        setState(() {
          _serviceDisabled = false;
          _permanentlyDenied = perm == LocationPermission.deniedForever;
          _checking = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<(double, double)?> _readCoordinates() async {
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) {
      return (last.latitude, last.longitude);
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 8),
      ),
    );
    return (pos.latitude, pos.longitude);
  }

  Future<void> _handleAllowPressed() async {
    if (_locationGranted || _requesting) return;

    if (_permanentlyDenied) {
      await Geolocator.openAppSettings();
      return;
    }

    setState(() {
      _requesting = true;
      _statusMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _serviceDisabled = true;
            _statusMessage =
                'Please turn on GPS / Location Services on your phone.';
            _requesting = false;
          });
        }
        await Geolocator.openLocationSettings();
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.denied) {
        if (mounted) {
          setState(() {
            _serviceDisabled = false;
            _statusMessage =
                'Location access is required to enter EatSquad. Please tap Allow.';
            _requesting = false;
          });
        }
        return;
      }

      if (perm == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _serviceDisabled = false;
            _permanentlyDenied = true;
            _statusMessage =
                'Location permission is turned off in Settings. Enable it to continue.';
            _requesting = false;
          });
        }
        return;
      }

      final coords = await _readCoordinates();
      if (!mounted) return;
      if (coords == null) {
        setState(() {
          _statusMessage =
              'Could not get your GPS location. Please step near a window and retry.';
          _requesting = false;
        });
        return;
      }

      setState(() {
        _serviceDisabled = false;
        _permanentlyDenied = false;
        _locationGranted = true;
        _grantedLat = coords.$1;
        _grantedLng = coords.$2;
        _statusMessage = null;
        _requesting = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Unable to access location right now. Please tap Allow to try again.';
          _requesting = false;
        });
      }
    }
  }

  void _handleNext() {
    if (!_locationGranted || _grantedLat == null || _grantedLng == null) return;
    widget.authStore.setLocation(_grantedLat!, _grantedLng!);
  }

  @override
  Widget build(BuildContext context) {
    const bg = EatsquadColors.darkBg;
    const gold = EatsquadColors.amber;

    if (_checking) {
      return const Scaffold(
        backgroundColor: bg,
        body: Center(child: CircularProgressIndicator(color: gold)),
      );
    }

    final allowButtonLabel = _permanentlyDenied
        ? 'Settings'
        : _serviceDisabled
            ? 'Turn On'
            : 'Allow';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
            child: Column(
              children: [
                // Brand Logo
                Center(
                  child: Image.asset(
                    'assets/brand/logo-horizontal.png',
                    height: 44,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                const Spacer(flex: 2),

                // Concentric Radar-Ring Pin Graphic
                SizedBox(
                  width: 148,
                  height: 148,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 148,
                        height: 148,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: gold.withValues(alpha: 0.16),
                              blurRadius: 40,
                              spreadRadius: 6,
                            ),
                          ],
                          border: Border.all(
                            color: gold.withValues(alpha: 0.5),
                            width: 1.4,
                          ),
                          color: const Color(0xFF13161E),
                        ),
                      ),
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: gold.withValues(alpha: 0.22),
                            width: 1.1,
                          ),
                        ),
                      ),
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: gold.withValues(alpha: 0.18),
                            width: 1,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.location_on_rounded,
                        size: 54,
                        color: gold,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Headline & Subtitle
                const Text(
                  'Find restaurants near you',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    'Allow location access so we can show shops delivering to your area and calculate exact delivery fees.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // REQUIRED ACCESS Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12151C),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _locationGranted
                          ? const Color(0xFF22C55E).withValues(alpha: 0.55)
                          : const Color(0xFF252A35),
                      width: 1.1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Pill Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _locationGranted
                              ? const Color(0xFF122C20)
                              : const Color(0xFF272213),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _locationGranted ? 'ACCESS GRANTED' : 'REQUIRED ACCESS',
                          style: TextStyle(
                            color: _locationGranted
                                ? const Color(0xFF4ADE80)
                                : const Color(0xFFF5C451),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _locationGranted
                                  ? const Color(0xFF22C55E)
                                  : gold,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              _locationGranted
                                  ? Icons.check_rounded
                                  : Icons.location_on_outlined,
                              color: const Color(0xFF0A0B0E),
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Allow Location Access',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _locationGranted
                                      ? 'Location enabled for nearby restaurants'
                                      : 'Mandatory permission to see delivery options',
                                  style: const TextStyle(
                                    color: Color(0xFF9CA3AF),
                                    fontSize: 12.5,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (_locationGranted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF122C20),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFF22C55E)
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: const Text(
                                'Allowed',
                                style: TextStyle(
                                  color: Color(0xFF4ADE80),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 38,
                              child: ElevatedButton(
                                onPressed:
                                    _requesting ? null : _handleAllowPressed,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: gold,
                                  foregroundColor: const Color(0xFF0A0B0E),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                                child: _requesting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Color(0xFF0A0B0E),
                                        ),
                                      )
                                    : Text(
                                        allowButtonLabel,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (_statusMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1215),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _statusMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFCA5A5),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],

                const Spacer(flex: 3),

                // Compulsory Notice Line
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _locationGranted
                          ? Icons.check_circle_outline_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: _locationGranted
                          ? const Color(0xFF4ADE80)
                          : const Color(0xFF8B93A3),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        _locationGranted
                            ? 'Location access enabled — tap Next to continue'
                            : 'Location access must be enabled to proceed into the app',
                        style: TextStyle(
                          color: _locationGranted
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFF8B93A3),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Full-Width Next -> CTA (disabled until location is allowed)
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _locationGranted ? _handleNext : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: const Color(0xFF0A0B0E),
                      disabledBackgroundColor: const Color(0xFF232833),
                      disabledForegroundColor: const Color(0xFF6B7280),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Next',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 19),
                      ],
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
