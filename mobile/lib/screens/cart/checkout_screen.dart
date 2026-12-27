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

enum _DeliveryPayOption { upi, cash, mix }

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
  final _recipientNameCtrl = TextEditingController();

  String _addrLabel = 'Home';
  final _addrLineCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();

  bool _forSomeoneElse = false;
  bool _someoneElsePinPicked = false;
  _DeliveryPayOption _payOption = _DeliveryPayOption.upi;
  bool _needChangeFor500 = false;

  double? _orderLat;
  double? _orderLng;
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
    _loadAddresses();
    _useCurrentGpsLocation(forceFresh: false);
  }

  @override
  void dispose() {
    _instructionsCtrl.dispose();
    _phoneCtrl.dispose();
    _recipientNameCtrl.dispose();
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
        if (!_forSomeoneElse) {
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

  void _switchOrderTarget(bool forSomeoneElse) {
    if (_forSomeoneElse == forSomeoneElse) return;
    setState(() {
      _forSomeoneElse = forSomeoneElse;
      _error = null;
      if (forSomeoneElse) {
        _someoneElsePinPicked = false;
        _addrLabel = 'Other';
        _saveForFuture = false;
        _addrLineCtrl.clear();
        _landmarkCtrl.clear();
        _phoneCtrl.clear();
        _gpsMapsUrl = null;
      } else {
        _saveForFuture = true;
        _addrLabel = 'Home';
        if (_addresses.isNotEmpty) {
          final first = _addresses.first;
          _selectedAddress = first;
          _addingDifferent = false;
          _phoneCtrl.text = first.contactPhone.isNotEmpty
              ? first.contactPhone
              : (widget.authStore.user?.phone ?? '');
          if (first.latitude != null && first.longitude != null) {
            _orderLat = first.latitude;
            _orderLng = first.longitude;
            _gpsMapsUrl =
                'https://maps.google.com/?q=${first.latitude!.toStringAsFixed(6)},${first.longitude!.toStringAsFixed(6)}';
            widget.cartStore.recalculateDeliveryCharges(_orderLat, _orderLng);
          } else {
            _useCurrentGpsLocation(forceFresh: false);
          }
        } else {
          _selectedAddress = null;
          _addingDifferent = true;
          _phoneCtrl.text = widget.authStore.user?.phone ?? '';
          _useCurrentGpsLocation(forceFresh: false);
        }
      }
    });
  }

  Future<void> _openMapLocationPicker({required bool forRecipient}) async {
    final initLat = _orderLat ?? widget.authStore.latitude ?? 11.1085;
    final initLng = _orderLng ?? widget.authStore.longitude ?? 77.3411;

    final picked = await Navigator.of(context).push<PickedDeliveryLocation>(
      MaterialPageRoute(
        builder: (_) => DeliveryLocationPickerScreen(
          api: widget.api,
          initialLatitude: initLat,
          initialLongitude: initLng,
          initialIsCustom: forRecipient,
          title: forRecipient
              ? 'Recipient\'s Delivery Pin'
              : 'Adjust Delivery Pin',
        ),
      ),
    );

    if (picked == null || !mounted) return;

    widget.cartStore.recalculateDeliveryCharges(
      picked.latitude,
      picked.longitude,
    );

    if (forRecipient) {
      setState(() {
        _forSomeoneElse = true;
        _someoneElsePinPicked = true;
        _orderLat = picked.latitude;
        _orderLng = picked.longitude;
        _gpsMapsUrl = picked.mapsUrl;
        _error = null;
        if (picked.savedAddress != null) {
          _addrLineCtrl.text = picked.savedAddress!.addressLine;
          _landmarkCtrl.text = picked.savedAddress!.landmark ?? '';
          if (picked.savedAddress!.contactPhone.trim().isNotEmpty) {
            _phoneCtrl.text = picked.savedAddress!.contactPhone;
          }
          if (_recipientNameCtrl.text.trim().isEmpty &&
              picked.savedAddress!.label != 'Home' &&
              picked.savedAddress!.label != 'Work') {
            _recipientNameCtrl.text = picked.savedAddress!.label;
          }
        } else {
          _addrLineCtrl.text = picked.addressLine;
          _landmarkCtrl.text = picked.landmark;
        }
      });
      return;
    }

    // For Myself
    if (picked.savedAddress != null) {
      setState(() {
        _selectedAddress = picked.savedAddress;
        _addingDifferent = false;
        _orderLat = picked.latitude;
        _orderLng = picked.longitude;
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
      _gpsMapsUrl = picked.mapsUrl;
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

      if (mounted) {
        setState(() {
          _orderLat = lat;
          _orderLng = lng;
          _gpsMapsUrl =
              'https://maps.google.com/?q=${lat!.toStringAsFixed(6)},${lng!.toStringAsFixed(6)}';
          _fetchingGps = false;
        });
      }
      widget.cartStore.recalculateDeliveryCharges(lat, lng);

      final geo = await widget.api.get(
        '/api/public/geocode?lat=$lat&lng=$lng',
      );
      if (!mounted || _forSomeoneElse) return;
      setState(() {
        final detectedLine = (geo['addressLine'] as String?) ?? '';
        if ((forceFresh || _addrLineCtrl.text.trim().isEmpty) &&
            detectedLine.isNotEmpty) {
          _addrLineCtrl.text = detectedLine;
        }
        final lm = (geo['landmark'] as String?) ?? '';
        if ((forceFresh || _landmarkCtrl.text.trim().isEmpty) &&
            lm.isNotEmpty) {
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
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select Delivery Address',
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
                      _useCurrentGpsLocation(forceFresh: false);
                    },
                    icon: const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: Color(0xFFB45309),
                    ),
                    label: const Text(
                      'Add New',
                      style: TextStyle(
                        color: Color(0xFFB45309),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.45,
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: _addresses.map((addr) {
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
                            if (addr.latitude != null &&
                                addr.longitude != null) {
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
                  }).toList(),
                ),
              ),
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

    if (_forSomeoneElse && !_someoneElsePinPicked) {
      setState(
        () => _error =
            'Please pick the recipient\'s location on the map (or paste their Google Maps link) so the delivery fee and pin are accurate.',
      );
      return;
    }

    final recipientName = _recipientNameCtrl.text.trim();
    if (_forSomeoneElse && recipientName.length < 2) {
      setState(() => _error = 'Please enter the recipient\'s name.');
      return;
    }

    final phone = _phoneCtrl.text.trim();
    if (phone.length < 8) {
      setState(
        () => _error = _forSomeoneElse
            ? 'Please enter the recipient\'s phone number.'
            : 'Please enter a valid contact phone number.',
      );
      return;
    }

    String deliveryAddressText;
    if (!_forSomeoneElse && !_addingDifferent && _selectedAddress != null) {
      deliveryAddressText = _selectedAddress!.formattedAddress;
    } else {
      final line = _addrLineCtrl.text.trim();
      if (line.length < 5) {
        setState(
          () => _error =
              'Please enter the house / street address or pick a pin on the map.',
        );
        return;
      }
      final lm = _landmarkCtrl.text.trim();
      deliveryAddressText = lm.isNotEmpty ? '$line ($lm)' : line;
    }

    if (_forSomeoneElse && recipientName.isNotEmpty) {
      deliveryAddressText = 'For $recipientName — $deliveryAddressText';
    }

    setState(() {
      _placingOrder = true;
      _error = null;
    });

    try {
      final finalLat = _orderLat ?? widget.authStore.latitude;
      final finalLng = _orderLng ?? widget.authStore.longitude;

      final shouldSaveAddress = _forSomeoneElse
          ? _saveForFuture
          : ((_addingDifferent || _selectedAddress == null) && _saveForFuture);

      if (shouldSaveAddress) {
        final addrLineToSave = _addrLineCtrl.text.trim();
        final landmarkToSave = _landmarkCtrl.text.trim();
        final saveLabel = _forSomeoneElse && recipientName.isNotEmpty
            ? recipientName
            : _addrLabel;
        unawaited(
          widget.api
              .post('/api/customer/addresses', {
                'cityId': branch.cityId,
                'label': saveLabel.length > 38
                    ? saveLabel.substring(0, 38)
                    : saveLabel,
                'addressLine': addrLineToSave,
                'landmark': landmarkToSave.isEmpty ? null : landmarkToSave,
                'contactPhone': phone,
                'latitude': finalLat,
                'longitude': finalLng,
                'isDefault': !_forSomeoneElse,
              })
              .then<void>((_) {}, onError: (_) {}),
        );
      }

      final instructionsParts = <String>[
        'Pay Mode: ${_selectedPayModeLabel()}',
      ];
      if (_forSomeoneElse && recipientName.isNotEmpty) {
        instructionsParts.add('Deliver to: $recipientName ($phone)');
      }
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

  InputDecoration _lightInputDecoration(String hint, {IconData? prefixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13.5),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: const Color(0xFF9CA3AF))
          : null,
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

  IconData _iconForAddressLabel(String label) {
    final l = label.toLowerCase();
    if (l == 'home') return Icons.home_rounded;
    if (l == 'work' || l == 'office') return Icons.work_rounded;
    return Icons.location_on_rounded;
  }

  String _selectedPayModeLabel() {
    switch (_payOption) {
      case _DeliveryPayOption.upi:
        return 'UPI on Delivery';
      case _DeliveryPayOption.cash:
        return _needChangeFor500
            ? 'Cash on Delivery (Change for ₹500)'
            : 'Cash on Delivery';
      case _DeliveryPayOption.mix:
        return 'Cash + UPI (Mix)';
    }
  }

  Widget _buildPayOptionTile({
    required _DeliveryPayOption value,
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? extraChild,
  }) {
    final selected = _payOption == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _payOption = value),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFFFFFBEB)
                  : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFE5E7EB),
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF111827)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF111827)
                              : const Color(0xFFE5E7EB),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        icon,
                        size: 20,
                        color: selected
                            ? EatsquadColors.amber
                            : const Color(0xFF4B5563),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFD1D5DB),
                      size: 21,
                    ),
                  ],
                ),
                if (selected && extraChild != null) ...[
                  const SizedBox(height: 10),
                  extraChild,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _modeTab(
              label: 'For Myself',
              icon: Icons.my_location_rounded,
              selected: !_forSomeoneElse,
              onTap: () => _switchOrderTarget(false),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _modeTab(
              label: 'For Someone Else',
              icon: Icons.person_pin_circle_rounded,
              selected: _forSomeoneElse,
              onTap: () => _switchOrderTarget(true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        height: 40,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF111827) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? EatsquadColors.amber : const Color(0xFF6B7280),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : const Color(0xFF4B5563),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinStatusTile({
    required bool hasPin,
    required String title,
    required String subtitle,
    required String actionLabel,
    required IconData actionIcon,
    required VoidCallback onAction,
    bool highlightPrimary = false,
    VoidCallback? onRefreshGps,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: hasPin
              ? const [Color(0xFFFFFBEB), Color(0xFFFFFFFF)]
              : const [Color(0xFFFEF3C7), Color(0xFFFFFBEB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: hasPin ? const Color(0xFFFCD34D) : const Color(0xFFF59E0B),
          width: hasPin ? 1.2 : 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF111827),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: _fetchingGps
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: EatsquadColors.amber,
                        ),
                      )
                    : Icon(
                        hasPin
                            ? Icons.pin_drop_rounded
                            : Icons.add_location_alt_rounded,
                        color: EatsquadColors.amber,
                        size: 22,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                        if (hasPin) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: Color(0xFF16A34A),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4B5563),
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRefreshGps != null) ...[
                const SizedBox(width: 6),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: _fetchingGps ? null : onRefreshGps,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.my_location_rounded,
                        size: 18,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: highlightPrimary
                    ? EatsquadColors.amber
                    : const Color(0xFF111827),
                foregroundColor: highlightPrimary
                    ? const Color(0xFF0A0B0E)
                    : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                actionIcon,
                size: 19,
                color: highlightPrimary
                    ? const Color(0xFF0A0B0E)
                    : EatsquadColors.amber,
              ),
              label: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedAddressSummary(CustomerAddressModel addr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFDFBF7),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFFCD34D), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _iconForAddressLabel(addr.label),
                      color: const Color(0xFFB45309),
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
                              addr.label,
                              style: const TextStyle(
                                color: Color(0xFF111827),
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: _openAddressPickerSheet,
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFD1D5DB),
                                  ),
                                ),
                                child: const Text(
                                  'Change Address',
                                  style: TextStyle(
                                    color: Color(0xFFB45309),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          addr.formattedAddress,
                          style: const TextStyle(
                            color: Color(0xFF4B5563),
                            fontSize: 13,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              const Divider(height: 1, color: Color(0xFFF3E8D2)),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    size: 15,
                    color: Color(0xFF16A34A),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: GestureDetector(
                      onTap: _gpsMapsUrl != null
                          ? () => launchUrl(
                                Uri.parse(_gpsMapsUrl!),
                                mode: LaunchMode.externalApplication,
                              )
                          : null,
                      child: Text(
                        _gpsMapsUrl != null
                            ? 'GPS pin attached • Tap to preview in Maps'
                            : 'Using saved address',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton.icon(
                  onPressed: () => _openMapLocationPicker(forRecipient: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF111827),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.edit_location_alt_rounded,
                    size: 19,
                    color: EatsquadColors.amber,
                  ),
                  label: const Text(
                    'Adjust Delivery Pin on Map',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelfAddressForm() {
    final hasPin = _orderLat != null && _orderLng != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_addresses.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () {
                  setState(() {
                    _addingDifferent = false;
                    _selectedAddress = _addresses.first;
                  });
                },
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    '← Back to Saved Addresses',
                    style: TextStyle(
                      color: Color(0xFFB45309),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        _buildPinStatusTile(
          hasPin: hasPin,
          title: _fetchingGps
              ? 'Detecting your GPS pin...'
              : (hasPin ? 'Delivery Pin Attached' : 'Set Your Delivery Pin'),
          subtitle: hasPin
              ? '${_orderLat!.toStringAsFixed(4)}, ${_orderLng!.toStringAsFixed(4)} • Accurate distance fee'
              : 'Tap button below or GPS icon to lock your pin',
          actionLabel: hasPin
              ? 'Adjust Delivery Pin on Map'
              : 'Pick Delivery Pin on Map',
          actionIcon: hasPin
              ? Icons.edit_location_alt_rounded
              : Icons.add_location_alt_rounded,
          highlightPrimary: !hasPin,
          onAction: () => _openMapLocationPicker(forRecipient: false),
          onRefreshGps: () => _useCurrentGpsLocation(forceFresh: true),
        ),
        const SizedBox(height: 14),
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
                    height: 36,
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
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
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
        const SizedBox(height: 12),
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
        const SizedBox(height: 10),
        _buildSaveCheckbox('Save this address for future orders'),
      ],
    );
  }

  Widget _buildSomeoneElseSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPinStatusTile(
          hasPin: _someoneElsePinPicked,
          title: _someoneElsePinPicked
              ? 'Recipient Pin Selected'
              : 'Recipient Delivery Location',
          subtitle: _someoneElsePinPicked &&
                  _orderLat != null &&
                  _orderLng != null
              ? 'Map pin locked (${_orderLat!.toStringAsFixed(4)}, ${_orderLng!.toStringAsFixed(4)})'
              : 'Drag map pin, search area, or paste WhatsApp location link',
          actionLabel: _someoneElsePinPicked
              ? 'Change Recipient Pin on Map'
              : 'Pick Recipient Location on Map',
          actionIcon: _someoneElsePinPicked
              ? Icons.edit_location_alt_rounded
              : Icons.add_location_alt_rounded,
          highlightPrimary: !_someoneElsePinPicked,
          onAction: () => _openMapLocationPicker(forRecipient: true),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recipient Name *',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _recipientNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 14,
                    ),
                    decoration: _lightInputDecoration(
                      'e.g. Arun / Mom',
                      prefixIcon: Icons.person_outline_rounded,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recipient Phone *',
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
                    decoration: _lightInputDecoration(
                      '9876543210',
                      prefixIcon: Icons.call_outlined,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Door No / Street / Area *',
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
          decoration: _lightInputDecoration(
            'Auto-filled when you pick pin — add door/flat no.',
          ),
        ),
        const SizedBox(height: 12),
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
          decoration: _lightInputDecoration('e.g. Near Bus Stand'),
        ),
        const SizedBox(height: 10),
        _buildSaveCheckbox('Save recipient address for next time'),
      ],
    );
  }

  Widget _buildSaveCheckbox(String text) {
    return InkWell(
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
            const SizedBox(width: 9),
            Text(
              text,
              style: const TextStyle(
                color: Color(0xFF374151),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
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
              border: Border(
                top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
              ),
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
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 18,
                                ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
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

              // Unified Delivery Details Card (For Myself | For Someone Else)
              _lightCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Delivery Details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildModeSwitcher(),
                    const SizedBox(height: 14),
                    if (_loadingAddresses)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: EatsquadColors.amberDark,
                          ),
                        ),
                      )
                    else if (_forSomeoneElse)
                      _buildSomeoneElseSection()
                    else if (!_addingDifferent && _selectedAddress != null)
                      _buildSavedAddressSummary(_selectedAddress!)
                    else
                      _buildSelfAddressForm(),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Contact (when ordering for self) & Delivery Instructions
              _lightCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _forSomeoneElse
                          ? 'Delivery Instructions'
                          : 'Contact & Instructions',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    if (!_forSomeoneElse) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Your Contact Phone *',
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
                        decoration: _lightInputDecoration(
                          '9876543210',
                          prefixIcon: Icons.call_outlined,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      'Rider Note (Optional)',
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

              // Live Bill Summary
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
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF4B5563),
                          ),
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

              // Pay on Delivery Selector (UPI / Cash / Cash + UPI Mix)
              _lightCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pay on Delivery',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Choose how you prefer to pay the rider when food arrives',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildPayOptionTile(
                      value: _DeliveryPayOption.upi,
                      icon: Icons.qr_code_scanner_rounded,
                      title: 'UPI on Delivery',
                      subtitle: 'Scan QR via GPay, PhonePe, or Paytm at your door',
                    ),
                    _buildPayOptionTile(
                      value: _DeliveryPayOption.cash,
                      icon: Icons.payments_outlined,
                      title: 'Cash on Delivery',
                      subtitle: 'Pay cash at your doorstep',
                      extraChild: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _needChangeFor500 = false),
                              child: Container(
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: !_needChangeFor500
                                      ? const Color(0xFF111827)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: !_needChangeFor500
                                        ? const Color(0xFF111827)
                                        : const Color(0xFFD1D5DB),
                                  ),
                                ),
                                child: Text(
                                  'Exact Cash',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: !_needChangeFor500
                                        ? Colors.white
                                        : const Color(0xFF374151),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _needChangeFor500 = true),
                              child: Container(
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _needChangeFor500
                                      ? const Color(0xFF111827)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: _needChangeFor500
                                        ? const Color(0xFF111827)
                                        : const Color(0xFFD1D5DB),
                                  ),
                                ),
                                child: Text(
                                  'Need Change for ₹500',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _needChangeFor500
                                        ? Colors.white
                                        : const Color(0xFF374151),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildPayOptionTile(
                      value: _DeliveryPayOption.mix,
                      icon: Icons.currency_exchange_rounded,
                      title: 'Cash + UPI (Mix)',
                      subtitle: 'Pay part cash and part UPI at delivery',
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
}
