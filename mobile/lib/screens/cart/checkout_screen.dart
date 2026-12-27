import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import '../location/delivery_location_picker_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final ApiClient api;
  final AuthStore authStore;
  final CartStore cartStore;
  final void Function(List<OrderModel> placedOrders) onOrdersPlaced;

  const CheckoutScreen({
    super.key,
    required this.api,
    required this.authStore,
    required this.cartStore,
    required this.onOrdersPlaced,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _instructionsCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _addrLabel = 'Home';
  final _addrLineCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();
  double? _orderLat;
  double? _orderLng;
  bool _isCustomPin = false;
  String? _gpsMapsUrl;
  bool _saveForFuture = true;

  bool _loadingAddresses = true;
  bool _fetchingGps = false;
  bool _placingOrder = false;
  bool _addingDifferent = false;
  String? _error;

  List<CustomerAddressModel> _addresses = [];
  CustomerAddressModel? _selectedAddress;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.text = widget.authStore.user?.phone ?? '';
    _orderLat = widget.authStore.latitude;
    _orderLng = widget.authStore.longitude;
    _isCustomPin = widget.authStore.isCustomLocation;
    _loadAddresses();
    if (_isCustomPin && _orderLat != null && _orderLng != null) {
      _addrLabel = 'Other';
      _applyPinCoordinates(_orderLat!, _orderLng!, isCustom: true);
    } else {
      // Attach cached/last-known GPS pin immediately, then refine non-blockingly
      _useCurrentGpsLocation(forceFresh: false);
    }
  }

  @override
  void dispose() {
    _instructionsCtrl.dispose();
    _phoneCtrl.dispose();
    _addrLineCtrl.dispose();
    _landmarkCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAddresses() async {
    setState(() => _loadingAddresses = true);
    try {
      final data = await widget.api.get('/api/customer/addresses');
      final all = ((data['addresses'] as List<dynamic>?) ?? [])
          .map((e) => CustomerAddressModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final branchCityId = widget.cartStore.branch?.cityId;
      final matching = branchCityId != null
          ? all.where((a) => a.cityId == branchCityId).toList()
          : all;

      if (!mounted) return;
      setState(() {
        _addresses = matching;
        if (_isCustomPin) {
          _selectedAddress = null;
          _addingDifferent = true;
        } else {
          _selectedAddress = matching.isNotEmpty ? matching.first : null;
          _addingDifferent = matching.isEmpty;
          if (_selectedAddress != null) {
            if (_phoneCtrl.text.trim().isEmpty) {
              _phoneCtrl.text = _selectedAddress!.contactPhone;
            }
            if (_selectedAddress!.latitude != null &&
                _selectedAddress!.longitude != null) {
              _orderLat = _selectedAddress!.latitude;
              _orderLng = _selectedAddress!.longitude;
              _gpsMapsUrl =
                  'https://maps.google.com/?q=${_orderLat!.toStringAsFixed(6)},${_orderLng!.toStringAsFixed(6)}';
              widget.cartStore.recalculateDeliveryCharges(_orderLat, _orderLng);
            }
          }
        }
        _loadingAddresses = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _addingDifferent = true;
          _loadingAddresses = false;
        });
      }
    }
  }

  Future<void> _applyPinCoordinates(
    double lat,
    double lng, {
    bool isCustom = false,
    String? prefilledAddress,
    String? prefilledLandmark,
  }) async {
    setState(() {
      _orderLat = lat;
      _orderLng = lng;
      _isCustomPin = isCustom;
      _gpsMapsUrl =
          'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
      if (prefilledAddress != null && prefilledAddress.trim().isNotEmpty) {
        _addrLineCtrl.text = prefilledAddress.trim();
      }
      if (prefilledLandmark != null && prefilledLandmark.trim().isNotEmpty) {
        _landmarkCtrl.text = prefilledLandmark.trim();
      }
    });
    widget.cartStore.recalculateDeliveryCharges(lat, lng);

    if (prefilledAddress != null && prefilledAddress.trim().isNotEmpty) {
      return;
    }

    try {
      final geo = await widget.api.get('/api/public/geocode?lat=$lat&lng=$lng');
      if (!mounted) return;
      setState(() {
        final detectedLine = (geo['addressLine'] as String?) ?? '';
        if ((isCustom || _addrLineCtrl.text.trim().isEmpty) &&
            detectedLine.isNotEmpty) {
          _addrLineCtrl.text = detectedLine;
        }
        final lm = (geo['landmark'] as String?) ?? '';
        if ((isCustom || _landmarkCtrl.text.trim().isEmpty) && lm.isNotEmpty) {
          _landmarkCtrl.text = lm;
        }
        final remoteUrl = geo['mapsUrl'] as String?;
        if (remoteUrl != null && remoteUrl.isNotEmpty) {
          _gpsMapsUrl = remoteUrl;
        }
      });
    } catch (_) {
      // Ignore reverse-geocode failure; coordinates & map URL are already attached.
    }
  }

  Future<void> _openMapLocationPicker() async {
    final initLat = _orderLat ?? widget.authStore.latitude ?? 11.1085;
    final initLng = _orderLng ?? widget.authStore.longitude ?? 77.3411;

    final picked = await Navigator.of(context).push<PickedDeliveryLocation>(
      MaterialPageRoute(
        builder: (_) => DeliveryLocationPickerScreen(
          api: widget.api,
          initialLatitude: initLat,
          initialLongitude: initLng,
          initialIsCustom: _isCustomPin,
          title: 'Pick Delivery Pin',
        ),
      ),
    );

    if (picked == null || !mounted) return;

    widget.authStore.setLocation(
      picked.latitude,
      picked.longitude,
      label: picked.shortLabel,
      isCustom: !picked.isCurrentGps,
    );
    widget.cartStore.recalculateDeliveryCharges(
      picked.latitude,
      picked.longitude,
    );

    if (picked.savedAddress != null) {
      setState(() {
        _selectedAddress = picked.savedAddress;
        _addingDifferent = false;
        _orderLat = picked.latitude;
        _orderLng = picked.longitude;
        _isCustomPin = true;
        _gpsMapsUrl = picked.mapsUrl;
        if (picked.savedAddress!.contactPhone.trim().isNotEmpty) {
          _phoneCtrl.text = picked.savedAddress!.contactPhone;
        }
      });
      return;
    }

    setState(() {
      _addingDifferent = true;
      _selectedAddress = null;
      _orderLat = picked.latitude;
      _orderLng = picked.longitude;
      _isCustomPin = !picked.isCurrentGps;
      _gpsMapsUrl = picked.mapsUrl;
      if (!picked.isCurrentGps) {
        _addrLabel = 'Other';
      }
      _addrLineCtrl.text = picked.addressLine;
      _landmarkCtrl.text = picked.landmark;
    });
  }

  Future<void> _useCurrentGpsLocation({bool forceFresh = false}) async {
    setState(() {
      _fetchingGps = true;
      _error = null;
    });
    try {
      double? lat = forceFresh ? null : widget.authStore.latitude;
      double? lng = forceFresh ? null : widget.authStore.longitude;

      if (lat == null || lng == null) {
        final enabled = await Geolocator.isLocationServiceEnabled();
        if (!enabled) {
          throw Exception('Turn on GPS / Location Services on your phone.');
        }
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.denied ||
            perm == LocationPermission.deniedForever) {
          throw Exception('Location permission is required to detect your pin.');
        }

        // Fast path: check OS last-known position first (< 50ms) unless forceFresh
        Position? pos = forceFresh
            ? null
            : await Geolocator.getLastKnownPosition();
        pos ??= await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 4),
          ),
        ).catchError((_) async {
          final last = await Geolocator.getLastKnownPosition();
          if (last == null) {
            throw Exception('Unable to get current GPS location.');
          }
          return last;
        });

        lat = pos.latitude;
        lng = pos.longitude;
        widget.authStore.setLocation(lat, lng, isCustom: false);
      }

      // Attach Google Maps pin immediately without waiting for reverse-geocode
      if (mounted) {
        setState(() {
          _orderLat = lat;
          _orderLng = lng;
          _isCustomPin = false;
          _gpsMapsUrl =
              'https://maps.google.com/?q=${lat!.toStringAsFixed(6)},${lng!.toStringAsFixed(6)}';
          _fetchingGps = false;
        });
      }
      widget.cartStore.recalculateDeliveryCharges(lat, lng);

      // Reverse-geocode in background to fill street/landmark if blank
      final geo = await widget.api.get(
        '/api/public/geocode?lat=$lat&lng=$lng',
      );
      if (!mounted) return;
      setState(() {
        final detectedLine = (geo['addressLine'] as String?) ?? '';
        if (_addrLineCtrl.text.trim().isEmpty && detectedLine.isNotEmpty) {
          _addrLineCtrl.text = detectedLine;
        }
        final lm = (geo['landmark'] as String?) ?? '';
        if (lm.isNotEmpty && _landmarkCtrl.text.trim().isEmpty) {
          _landmarkCtrl.text = lm;
        }
        final remoteUrl = geo['mapsUrl'] as String?;
        if (remoteUrl != null && remoteUrl.isNotEmpty) {
          _gpsMapsUrl = remoteUrl;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  Future<void> _openAddressPickerSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Choose Delivery Address',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _addingDifferent = true;
                        _selectedAddress = null;
                      });
                    },
                    icon: const Icon(
                      Icons.add,
                      size: 18,
                      color: Color(0xFFB45309),
                    ),
                    label: const Text(
                      'New Address',
                      style: TextStyle(
                        color: Color(0xFFB45309),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ..._addresses.map((addr) {
                final selected = _selectedAddress?.id == addr.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: ListTile(
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _selectedAddress = addr;
                        _addingDifferent = false;
                        _phoneCtrl.text = addr.contactPhone;
                        if (addr.latitude != null && addr.longitude != null) {
                          _orderLat = addr.latitude;
                          _orderLng = addr.longitude;
                          _gpsMapsUrl =
                              'https://maps.google.com/?q=${addr.latitude!.toStringAsFixed(6)},${addr.longitude!.toStringAsFixed(6)}';
                        }
                      });
                      if (addr.latitude != null && addr.longitude != null) {
                        widget.cartStore.recalculateDeliveryCharges(
                          addr.latitude,
                          addr.longitude,
                        );
                      }
                    },
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected
                          ? const Color(0xFFB45309)
                          : const Color(0xFF9CA3AF),
                    ),
                    title: Text(
                      addr.label,
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${addr.formattedAddress}\nPhone: ${addr.contactPhone}',
                      style: const TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 12.5,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Color(0xFF6B7280),
                        size: 19,
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _deleteAddress(addr);
                      },
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteAddress(CustomerAddressModel addr) async {
    try {
      await widget.api.delete('/api/customer/addresses/${addr.id}');
      await _loadAddresses();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _placeOrder() async {
    final branch = widget.cartStore.branch;
    if (branch == null) return;

    final phone = _phoneCtrl.text.trim();
    if (phone.length < 8) {
      setState(() => _error = 'Please enter a valid contact phone number.');
      return;
    }

    String deliveryAddressText;
    if (!_addingDifferent && _selectedAddress != null) {
      deliveryAddressText = _selectedAddress!.formattedAddress;
    } else {
      final line = _addrLineCtrl.text.trim();
      if (line.length < 5) {
        setState(
          () => _error =
              'Please enter your street address or tap "Detect Current Location".',
        );
        return;
      }
      final lm = _landmarkCtrl.text.trim();
      deliveryAddressText = lm.isNotEmpty ? '$line ($lm)' : line;
    }

    setState(() {
      _placingOrder = true;
      _error = null;
    });

    try {
      // Save address in parallel without delaying order placement
      final finalLat = _orderLat ?? widget.authStore.latitude;
      final finalLng = _orderLng ?? widget.authStore.longitude;
      if ((_addingDifferent || _selectedAddress == null) && _saveForFuture) {
        final addrLineToSave = _addrLineCtrl.text.trim();
        final landmarkToSave = _landmarkCtrl.text.trim();
        unawaited(
          widget.api
              .post('/api/customer/addresses', {
                'cityId': branch.cityId,
                'label': _addrLabel,
                'addressLine': addrLineToSave,
                'landmark': landmarkToSave.isEmpty ? null : landmarkToSave,
                'contactPhone': phone,
                'latitude': finalLat,
                'longitude': finalLng,
                'isDefault': !_isCustomPin,
              })
              .then<void>((_) {}, onError: (_) {}),
        );
      }

      final instructionsParts = <String>[];
      if (_instructionsCtrl.text.trim().isNotEmpty) {
        instructionsParts.add(_instructionsCtrl.text.trim());
      }
      if (_gpsMapsUrl != null && _gpsMapsUrl!.isNotEmpty) {
        instructionsParts.add('Map Pin: $_gpsMapsUrl');
      }

      final res = await widget.api.post('/api/customer/orders', {
        'deliveryAddress': deliveryAddressText,
        'contactPhone': phone,
        'deliveryInstructions': instructionsParts.isEmpty
            ? null
            : instructionsParts.join(' | '),
        'lat': finalLat,
        'lng': finalLng,
        'orders': widget.cartStore.groups
            .map(
              (group) => {
                'branchId': group.branch.id,
                'cityId': group.branch.cityId,
                'items': group.items
                    .map(
                      (line) => {
                        'menuItemId': line.item.id,
                        'quantity': line.quantity,
                      },
                    )
                    .toList(),
              },
            )
            .toList(),
      });

      final rawOrders = res['orders'] as List<dynamic>?;
      final placedOrders = rawOrders != null && rawOrders.isNotEmpty
          ? rawOrders
              .map((o) => OrderModel.fromJson(o as Map<String, dynamic>))
              .toList()
          : [OrderModel.fromJson(res['order'] as Map<String, dynamic>)];

      widget.cartStore.clear();
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onOrdersPlaced(placedOrders);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  InputDecoration _lightInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13.5),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        borderSide: const BorderSide(color: Color(0xFFF59E0B), width: 1.5),
      ),
    );
  }

  Widget _lightCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.cartStore,
      builder: (context, _) {
        final groupCount = widget.cartStore.groups.length;

        return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
        ),
        title: const Text(
          'Checkout',
          style: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL PAYABLE',
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '₹${widget.cartStore.totalAmount}',
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _placingOrder ? null : _placeOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EatsquadColors.amber,
                    foregroundColor: const Color(0xFF0A0B0E),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _placingOrder
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFF0A0B0E),
                          ),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Place Order',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.check_circle_outline_rounded, size: 18),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (groupCount > 1) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: Text(
                'Ordering from $groupCount hotels • $groupCount separate orders will be placed automatically.',
                style: const TextStyle(
                  color: Color(0xFF92400E),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFB91C1C),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Delivery Address + Always-On Live GPS Section
          _lightCard(
            child: _loadingAddresses
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: EatsquadColors.amberDark,
                      ),
                    ),
                  )
                : (!_addingDifferent && _selectedAddress != null)
                    ? _buildSavedAddressSummary(_selectedAddress!)
                    : _buildAddressEntryForm(),
          ),
          const SizedBox(height: 14),

          // Contact & Delivery Notes
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Contact & Delivery Notes',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Recipient / Contact Phone *',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 14,
                  ),
                  decoration: _lightInputDecoration('9876543210'),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Delivery Instructions (Optional)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _instructionsCtrl,
                  maxLines: 2,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 14,
                  ),
                  decoration: _lightInputDecoration(
                    'e.g. Ring bell, call when outside...',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Live Bill Summary (recalculates delivery fee when pin changes)
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bill Summary',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Items Subtotal',
                      style: TextStyle(fontSize: 13.5, color: Color(0xFF4B5563)),
                    ),
                    Text(
                      '₹${widget.cartStore.subtotal}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      groupCount > 1
                          ? 'Delivery Fee ($groupCount hotels • ₹20/km)'
                          : 'Delivery Fee (distance × ₹20/km)',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                    Text(
                      '₹${widget.cartStore.cityDeliveryCharge}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: Color(0xFFE5E7EB)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Payable',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    Text(
                      '₹${widget.cartStore.totalAmount}',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Payment Method (COD)
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Payment Method',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        color: Color(0xFFB45309),
                        size: 22,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cash on Delivery',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Color(0xFF111827),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Pay cash when your order arrives',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF16A34A),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildGpsBanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Order for someone else / Pick on Map or Paste Link
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: _openMapLocationPicker,
            style: OutlinedButton.styleFrom(
              backgroundColor: _isCustomPin
                  ? const Color(0xFFEFF6FF)
                  : const Color(0xFFF9FAFB),
              foregroundColor: _isCustomPin
                  ? const Color(0xFF1D4ED8)
                  : const Color(0xFF111827),
              side: BorderSide(
                color: _isCustomPin
                    ? const Color(0xFF60A5FA)
                    : const Color(0xFFD1D5DB),
                width: _isCustomPin ? 1.5 : 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(
              Icons.person_pin_circle_rounded,
              size: 19,
              color: _isCustomPin
                  ? const Color(0xFF1D4ED8)
                  : const Color(0xFFB45309),
            ),
            label: Text(
              _isCustomPin
                  ? 'Change Other Person\'s Pin / Paste Link'
                  : 'Ordering for Someone Else? Pick Location',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 42,
          child: OutlinedButton.icon(
            onPressed: _fetchingGps
                ? null
                : () => _useCurrentGpsLocation(forceFresh: true),
            style: OutlinedButton.styleFrom(
              backgroundColor: !_isCustomPin
                  ? const Color(0xFFFEF3C7)
                  : Colors.white,
              foregroundColor: const Color(0xFF92400E),
              side: BorderSide(
                color: !_isCustomPin
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFE5E7EB),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _fetchingGps
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF92400E),
                    ),
                  )
                : const Icon(Icons.my_location_rounded, size: 17),
            label: Text(
              _fetchingGps
                  ? 'Detecting Current GPS Location...'
                  : 'Use My Current GPS Location',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
        if (_gpsMapsUrl != null) ...[
          const SizedBox(height: 8),
          InkWell(
            onTap: () => launchUrl(
              Uri.parse(_gpsMapsUrl!),
              mode: LaunchMode.externalApplication,
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 15,
                  color: Color(0xFF16A34A),
                ),
                SizedBox(width: 6),
                Text(
                  'Live Google Maps pin attached • View Map',
                  style: TextStyle(
                    color: Color(0xFF15803D),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSavedAddressSummary(CustomerAddressModel addr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Delivering To',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              ),
            ),
            TextButton.icon(
              onPressed: _openAddressPickerSheet,
              icon: const Icon(
                Icons.swap_horiz_rounded,
                size: 18,
                color: Color(0xFFB45309),
              ),
              label: const Text(
                'Change',
                style: TextStyle(
                  color: Color(0xFFB45309),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF59E0B)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Color(0xFFB45309),
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      addr.label,
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      addr.formattedAddress,
                      style: const TextStyle(
                        color: Color(0xFF4B5563),
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildGpsBanner(),
      ],
    );
  }

  Widget _buildAddressEntryForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Delivery Address',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              ),
            ),
            if (_addresses.isNotEmpty)
              TextButton(
                onPressed: () {
                  setState(() {
                    _addingDifferent = false;
                    _selectedAddress = _addresses.first;
                  });
                },
                child: const Text(
                  'Use Saved',
                  style: TextStyle(
                    color: Color(0xFFB45309),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _buildGpsBanner(),
        const SizedBox(height: 16),

        // Segmented Address Label Pills
        Row(
          children: ['Home', 'Work', 'Other'].map((label) {
            final selected = _addrLabel == label;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: label == 'Other' ? 0 : 8),
                child: GestureDetector(
                  onTap: () => setState(() => _addrLabel = label),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: selected
                            ? const Color(0xFF92400E)
                            : const Color(0xFF374151),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        const Text(
          'House No / Street / Area *',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _addrLineCtrl,
          maxLines: 2,
          style: const TextStyle(color: Color(0xFF111827), fontSize: 14),
          decoration: _lightInputDecoration('e.g. 42 Avinashi Road, Tiruppur'),
        ),
        const SizedBox(height: 14),
        const Text(
          'Landmark (Optional)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _landmarkCtrl,
          style: const TextStyle(color: Color(0xFF111827), fontSize: 14),
          decoration: _lightInputDecoration('e.g. Near Pushpa Stop'),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => setState(() => _saveForFuture = !_saveForFuture),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(
                  _saveForFuture
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 20,
                  color: _saveForFuture
                      ? const Color(0xFFB45309)
                      : const Color(0xFF9CA3AF),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Save this address for future orders',
                  style: TextStyle(
                    color: Color(0xFF374151),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
