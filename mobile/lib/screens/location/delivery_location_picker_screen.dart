import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';

class PickedDeliveryLocation {
  final double latitude;
  final double longitude;
  final String addressLine;
  final String landmark;
  final String mapsUrl;
  final String shortLabel;
  final bool isCurrentGps;
  final CustomerAddressModel? savedAddress;

  const PickedDeliveryLocation({
    required this.latitude,
    required this.longitude,
    required this.addressLine,
    required this.landmark,
    required this.mapsUrl,
    required this.shortLabel,
    this.isCurrentGps = false,
    this.savedAddress,
  });
}

class _PlaceSearchResult {
  final String title;
  final String subtitle;
  final String addressLine;
  final String landmark;
  final double latitude;
  final double longitude;

  const _PlaceSearchResult({
    required this.title,
    required this.subtitle,
    required this.addressLine,
    required this.landmark,
    required this.latitude,
    required this.longitude,
  });

  factory _PlaceSearchResult.fromJson(Map<String, dynamic> json) {
    return _PlaceSearchResult(
      title: (json['title'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      addressLine: (json['addressLine'] as String?) ?? '',
      landmark: (json['landmark'] as String?) ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }
}

class DeliveryLocationPickerScreen extends StatefulWidget {
  final ApiClient api;
  final double initialLatitude;
  final double initialLongitude;
  final bool initialIsCustom;
  final String? title;

  const DeliveryLocationPickerScreen({
    super.key,
    required this.api,
    required this.initialLatitude,
    required this.initialLongitude,
    this.initialIsCustom = false,
    this.title,
  });

  @override
  State<DeliveryLocationPickerScreen> createState() =>
      _DeliveryLocationPickerScreenState();
}

class _DeliveryLocationPickerScreenState
    extends State<DeliveryLocationPickerScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();

  Timer? _reverseDebounce;
  Timer? _searchDebounce;

  late double _lat;
  late double _lng;
  bool _isCurrentGps = false;

  String _addressLine = '';
  String _landmark = '';
  String _mapsUrl = '';

  bool _resolvingAddress = true;
  bool _searching = false;
  bool _detectingGps = false;
  String? _error;

  List<_PlaceSearchResult> _searchResults = [];
  List<CustomerAddressModel> _savedAddresses = [];

  @override
  void initState() {
    super.initState();
    _lat = widget.initialLatitude;
    _lng = widget.initialLongitude;
    _isCurrentGps = !widget.initialIsCustom;
    _mapsUrl =
        'https://maps.google.com/?q=${_lat.toStringAsFixed(6)},${_lng.toStringAsFixed(6)}';
    _reverseGeocode(_lat, _lng);
    _loadSavedAddresses();
  }

  @override
  void dispose() {
    _reverseDebounce?.cancel();
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedAddresses() async {
    if (widget.api.token == null || widget.api.token!.isEmpty) return;
    try {
      final data = await widget.api.get('/api/customer/addresses');
      final list = ((data['addresses'] as List<dynamic>?) ?? [])
          .map((e) => CustomerAddressModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) {
        setState(() => _savedAddresses = list);
      }
    } catch (_) {
      // Ignore if unauthenticated or offline
    }
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    setState(() {
      _resolvingAddress = true;
      _error = null;
      _mapsUrl =
          'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
    });
    try {
      final geo = await widget.api.get('/api/public/geocode?lat=$lat&lng=$lng');
      if (!mounted) return;
      setState(() {
        _addressLine = (geo['addressLine'] as String?)?.trim() ??
            '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
        _landmark = (geo['landmark'] as String?)?.trim() ?? '';
        final remoteUrl = geo['mapsUrl'] as String?;
        if (remoteUrl != null && remoteUrl.isNotEmpty) {
          _mapsUrl = remoteUrl;
        }
        _resolvingAddress = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _addressLine = '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
        _resolvingAddress = false;
      });
    }
  }

  void _scheduleReverseGeocode() {
    _reverseDebounce?.cancel();
    _reverseDebounce = Timer(const Duration(milliseconds: 550), () {
      _reverseGeocode(_lat, _lng);
    });
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    final q = raw.trim();
    if (q.length < 2) {
      setState(() {
        _searchResults = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 380), () async {
      try {
        final res = await widget.api.get(
          '/api/public/geocode?q=${Uri.encodeQueryComponent(q)}',
        );
        final list = ((res['results'] as List<dynamic>?) ?? [])
            .map((e) => _PlaceSearchResult.fromJson(e as Map<String, dynamic>))
            .toList();
        if (!mounted) return;
        setState(() {
          _searchResults = list;
          _searching = false;
        });
      } catch (_) {
        if (mounted) {
          setState(() {
            _searchResults = [];
            _searching = false;
          });
        }
      }
    });
  }

  void _moveMapTo(
    double lat,
    double lng, {
    bool isCurrentGps = false,
    String? prefilledAddress,
    String? prefilledLandmark,
    double zoom = 16.0,
  }) {
    _reverseDebounce?.cancel();
    setState(() {
      _lat = lat;
      _lng = lng;
      _isCurrentGps = isCurrentGps;
      _searchResults = [];
      _error = null;
      _mapsUrl =
          'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
      if (prefilledAddress != null && prefilledAddress.trim().isNotEmpty) {
        _addressLine = prefilledAddress.trim();
        _landmark = prefilledLandmark?.trim() ?? '';
        _resolvingAddress = false;
      }
    });
    _mapController.move(LatLng(lat, lng), zoom);
    if (prefilledAddress == null || prefilledAddress.trim().isEmpty) {
      _reverseGeocode(lat, lng);
    }
  }

  Future<void> _snapToMyGps() async {
    setState(() {
      _detectingGps = true;
      _error = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        throw Exception('Please turn on GPS / Location Services on your phone.');
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        throw Exception('Location permission is required.');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      ).catchError((_) async {
        final last = await Geolocator.getLastKnownPosition();
        if (last == null) {
          throw Exception('Could not detect current GPS position.');
        }
        return last;
      });

      if (!mounted) return;
      _searchCtrl.clear();
      _moveMapTo(pos.latitude, pos.longitude, isCurrentGps: true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _detectingGps = false);
    }
  }

  Future<void> _openPasteMapsLinkSheet() async {
    final linkCtrl = TextEditingController();
    bool resolving = false;
    String? sheetError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> resolveLink() async {
              final raw = linkCtrl.text.trim();
              if (raw.length < 6) {
                setSheetState(
                  () => sheetError =
                      'Paste a Google Maps share link or coordinates.',
                );
                return;
              }
              setSheetState(() {
                resolving = true;
                sheetError = null;
              });
              try {
                final res = await widget.api.post('/api/public/maps/resolve', {
                  'rawText': raw,
                });
                final lat = (res['latitude'] as num).toDouble();
                final lng = (res['longitude'] as num).toDouble();
                final addr = (res['addressLine'] as String?) ?? '';
                final lm = (res['landmark'] as String?) ?? '';
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _searchCtrl.clear();
                _moveMapTo(
                  lat,
                  lng,
                  isCurrentGps: false,
                  prefilledAddress: addr,
                  prefilledLandmark: lm,
                );
              } on ApiException catch (e) {
                setSheetState(() {
                  sheetError = e.message;
                  resolving = false;
                });
              } catch (e) {
                setSheetState(() {
                  sheetError = e.toString();
                  resolving = false;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Paste WhatsApp / Google Maps Link',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Ordering for family or a friend? Ask them to share their location on WhatsApp and paste the link here.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF6B7280),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: linkCtrl,
                    autofocus: true,
                    maxLines: 2,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          'https://maps.app.goo.gl/... or 11.1085, 77.3411',
                      hintStyle: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFFF59E0B),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () async {
                        final clip = await Clipboard.getData('text/plain');
                        final txt = clip?.text?.trim() ?? '';
                        if (txt.isNotEmpty) {
                          linkCtrl.text = txt;
                          setSheetState(() => sheetError = null);
                        }
                      },
                      icon: const Icon(
                        Icons.content_paste_rounded,
                        size: 16,
                        color: Color(0xFFB45309),
                      ),
                      label: const Text(
                        'Paste from Clipboard',
                        style: TextStyle(
                          color: Color(0xFFB45309),
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                  if (sheetError != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        sheetError!,
                        style: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: resolving ? null : resolveLink,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EatsquadColors.amber,
                        foregroundColor: const Color(0xFF0A0B0E),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: resolving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFF0A0B0E),
                              ),
                            )
                          : const Icon(Icons.pin_drop_rounded, size: 19),
                      label: Text(
                        resolving ? 'Locating Pin...' : 'Find Exact Pin on Map',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openSavedAddressesSheet() async {
    final withCoords = _savedAddresses
        .where((a) => a.latitude != null && a.longitude != null)
        .toList();
    final withoutCoords = _savedAddresses
        .where((a) => a.latitude == null || a.longitude == null)
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saved Delivery Locations',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 10),
                if (withCoords.isEmpty && withoutCoords.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No saved addresses yet.',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                  ),
                ...withCoords.map(
                  (addr) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.bookmark_rounded,
                        color: Color(0xFFB45309),
                      ),
                      title: Text(
                        addr.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF111827),
                        ),
                      ),
                      subtitle: Text(
                        addr.formattedAddress,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.pop(
                          context,
                          PickedDeliveryLocation(
                            latitude: addr.latitude!,
                            longitude: addr.longitude!,
                            addressLine: addr.addressLine,
                            landmark: addr.landmark ?? '',
                            mapsUrl:
                                'https://maps.google.com/?q=${addr.latitude!.toStringAsFixed(6)},${addr.longitude!.toStringAsFixed(6)}',
                            shortLabel: '${addr.label} • ${addr.addressLine}',
                            isCurrentGps: false,
                            savedAddress: addr,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                ...withoutCoords.map(
                  (addr) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF6B7280),
                      ),
                      title: Text(
                        '${addr.label} (Locate on map)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: Color(0xFF111827),
                        ),
                      ),
                      subtitle: Text(
                        addr.formattedAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _searchCtrl.text = addr.addressLine;
                        _onSearchChanged(addr.addressLine);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmSelection() {
    final cleanAddr = _addressLine.trim().isNotEmpty
        ? _addressLine.trim()
        : '${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}';
    final shortLabel = _isCurrentGps
        ? (_landmark.isNotEmpty ? 'GPS • $_landmark' : 'Current GPS Location')
        : (_landmark.isNotEmpty ? _landmark : cleanAddr.split(',').first.trim());

    Navigator.pop(
      context,
      PickedDeliveryLocation(
        latitude: _lat,
        longitude: _lng,
        addressLine: cleanAddr,
        landmark: _landmark,
        mapsUrl: _mapsUrl,
        shortLabel: shortLabel,
        isCurrentGps: _isCurrentGps,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.title ?? 'Choose Delivery Location',
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 17.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
        ),
      ),
      body: Column(
        children: [
          // Top Search + Quick Options Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'Search area, street or landmark (e.g. Puspa Stop)...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFFB45309),
                      size: 20,
                    ),
                    suffixIcon: _searching
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          )
                        : (_searchCtrl.text.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _searchResults = []);
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: Color(0xFF6B7280),
                                ),
                              )
                            : null),
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFFF59E0B),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _quickActionChip(
                        icon: Icons.my_location_rounded,
                        iconColor: const Color(0xFFB45309),
                        bgColor: const Color(0xFFFEF3C7),
                        borderColor: const Color(0xFFF59E0B),
                        label: _detectingGps ? 'Detecting...' : 'My Current GPS',
                        onTap: _detectingGps ? null : _snapToMyGps,
                      ),
                      const SizedBox(width: 8),
                      _quickActionChip(
                        icon: Icons.add_link_rounded,
                        iconColor: const Color(0xFF15803D),
                        bgColor: const Color(0xFFF0FDF4),
                        borderColor: const Color(0xFF86EFAC),
                        label: 'Paste Maps / WhatsApp Link',
                        onTap: _openPasteMapsLinkSheet,
                      ),
                      if (_savedAddresses.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _quickActionChip(
                          icon: Icons.bookmarks_outlined,
                          iconColor: const Color(0xFF1D4ED8),
                          bgColor: const Color(0xFFEFF6FF),
                          borderColor: const Color(0xFFBFDBFE),
                          label: 'Saved (${_savedAddresses.length})',
                          onTap: _openSavedAddressesSheet,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Map + Floating Search Results + Floating Center Pin
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: LatLng(_lat, _lng),
                    initialZoom: 15.5,
                    minZoom: 5,
                    maxZoom: 19,
                    onPositionChanged: (camera, hasGesture) {
                      _lat = camera.center.latitude;
                      _lng = camera.center.longitude;
                      if (hasGesture) {
                        if (_isCurrentGps) {
                          setState(() => _isCurrentGps = false);
                        }
                        _scheduleReverseGeocode();
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.eatsquad.app',
                    ),
                  ],
                ),

                // Top Hint Pill
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xE6111827),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x26000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Move map to place pin at exact delivery door',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),

                // Center Fixed Pin
                IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 36),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x40000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              size: 46,
                              color: Color(0xFFD97706),
                            ),
                          ),
                          Container(
                            width: 8,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0x66000000),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Floating My-GPS Snap Button
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 4,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _detectingGps ? null : _snapToMyGps,
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.my_location_rounded,
                          color: Color(0xFF111827),
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),

                // Search Results Overlay
                if (_searchResults.isNotEmpty)
                  Positioned(
                    top: 6,
                    left: 14,
                    right: 14,
                    child: Material(
                      color: Colors.white,
                      elevation: 8,
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 250),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          shrinkWrap: true,
                          itemCount: _searchResults.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            color: Color(0xFFF3F4F6),
                          ),
                          itemBuilder: (_, i) {
                            final item = _searchResults[i];
                            return ListTile(
                              dense: true,
                              leading: const Icon(
                                Icons.place_rounded,
                                color: Color(0xFFB45309),
                                size: 20,
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              subtitle: Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                _moveMapTo(
                                  item.latitude,
                                  item.longitude,
                                  isCurrentGps: false,
                                  prefilledAddress: item.addressLine,
                                  prefilledLandmark: item.landmark,
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Selected Location Card + Confirm CTA
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 14,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_error != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _isCurrentGps
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          _isCurrentGps
                              ? Icons.my_location_rounded
                              : Icons.person_pin_circle_rounded,
                          color: _isCurrentGps
                              ? const Color(0xFFB45309)
                              : const Color(0xFF1D4ED8),
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _isCurrentGps
                                      ? 'CURRENT GPS PIN'
                                      : 'CUSTOM DELIVERY PIN',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: _isCurrentGps
                                        ? const Color(0xFFB45309)
                                        : const Color(0xFF1D4ED8),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '(${_lat.toStringAsFixed(4)}, ${_lng.toStringAsFixed(4)})',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: Color(0xFF9CA3AF),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _resolvingAddress
                                  ? 'Fetching street address...'
                                  : _addressLine,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111827),
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _resolvingAddress ? null : _confirmSelection,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: EatsquadColors.amber,
                        foregroundColor: const Color(0xFF0A0B0E),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_rounded, size: 19),
                      label: const Text(
                        'Confirm Delivery Location',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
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

  Widget _quickActionChip({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String label,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
