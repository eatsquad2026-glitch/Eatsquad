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

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  bool _checking = true;
  bool _requesting = false;
  bool _permanentlyDenied = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _checkExistingPermission();
  }

  Future<void> _checkExistingPermission() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) setState(() => _checking = false);
        return;
      }
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        await _fetchAndProceed();
        return;
      }
      if (perm == LocationPermission.deniedForever && mounted) {
        setState(() => _permanentlyDenied = true);
      }
    } catch (_) {
      // Fall back to manual button prompt
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _requestLocation() async {
    setState(() {
      _requesting = true;
      _statusMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Please turn on GPS / Location Services on your phone and try again.';
            _requesting = false;
          });
        }
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.denied) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Location permission is needed to find nearby restaurants.';
            _requesting = false;
          });
        }
        return;
      }

      if (perm == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _permanentlyDenied = true;
            _statusMessage =
                'Location permission is disabled in system settings.';
            _requesting = false;
          });
        }
        return;
      }

      await _fetchAndProceed();
    } catch (e) {
      if (mounted) {
        final msg = e.toString().contains('MissingPluginException')
            ? 'GPS plugin not loaded yet — stop and re-run "flutter run".'
            : 'Could not read GPS (${e.runtimeType}). Try again or tap Continue without location.';
        setState(() {
          _statusMessage = msg;
          _requesting = false;
        });
      }
    }
  }

  Future<void> _fetchAndProceed() async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        widget.authStore.setLocation(last.latitude, last.longitude);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      widget.authStore.setLocation(pos.latitude, pos.longitude);
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Unable to get GPS fix indoors. Retry or tap Continue without location.';
          _requesting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = EatsquadColors.darkBg;
    const surface = EatsquadColors.darkSurface;
    const border = EatsquadColors.border;
    const gold = EatsquadColors.amber;

    if (_checking) {
      return const Scaffold(
        backgroundColor: bg,
        body: Center(child: CircularProgressIndicator(color: gold)),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          child: Column(
            children: [
              Center(
                child: Image.asset(
                  'assets/brand/logo-horizontal.png',
                  height: 44,
                  fit: BoxFit.contain,
                ),
              ),
              const Spacer(),
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: surface,
                  border: Border.all(color: gold.withValues(alpha: 0.45), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: gold.withValues(alpha: 0.14),
                      blurRadius: 32,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 52,
                  color: gold,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Find restaurants near you',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Allow location access so we can show shops delivering to your area and calculate exact delivery fees.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFCA5A5),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _requesting
                      ? null
                      : _permanentlyDenied
                          ? () => Geolocator.openAppSettings()
                          : _requestLocation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: const Color(0xFF0A0B0E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: _requesting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Color(0xFF0A0B0E),
                          ),
                        )
                      : Text(
                          _permanentlyDenied
                              ? 'Open App Settings'
                              : 'Allow Location Access',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _requesting
                    ? null
                    : () => widget.authStore.skipLocation(),
                child: const Text(
                  'Continue without location',
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
