import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';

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

  // Inline / New Address detail boxes
  String _addrLabel = 'Home';
  final _addrLineCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();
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
    _loadAddresses();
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
        _selectedAddress = matching.isNotEmpty ? matching.first : null;
        _addingDifferent = matching.isEmpty;
        if (_selectedAddress != null && _phoneCtrl.text.trim().isEmpty) {
          _phoneCtrl.text = _selectedAddress!.contactPhone;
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

  Future<void> _useCurrentGpsLocation() async {
    setState(() {
      _fetchingGps = true;
      _error = null;
    });
    try {
      double? lat = widget.authStore.latitude;
      double? lng = widget.authStore.longitude;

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
          throw Exception('Location permission is required to detect address.');
        }
        final pos =
            await Geolocator.getLastKnownPosition() ??
            await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: Duration(seconds: 8),
              ),
            );
        lat = pos.latitude;
        lng = pos.longitude;
        widget.authStore.setLocation(lat, lng);
      }

      final geo = await widget.api.get(
        '/api/public/geocode?lat=$lat&lng=$lng',
      );
      if (!mounted) return;
      setState(() {
        _addrLineCtrl.text = (geo['addressLine'] as String?) ?? '';
        final lm = (geo['landmark'] as String?) ?? '';
        if (lm.isNotEmpty && _landmarkCtrl.text.trim().isEmpty) {
          _landmarkCtrl.text = lm;
        }
        _gpsMapsUrl = geo['mapsUrl'] as String?;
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
      backgroundColor: EatsquadColors.darkSurface,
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
                      color: Colors.white,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _addingDifferent = true;
                        _selectedAddress = null;
                        _addrLineCtrl.clear();
                        _landmarkCtrl.clear();
                        _gpsMapsUrl = null;
                      });
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New Address'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._addresses.map((addr) {
                final selected = _selectedAddress?.id == addr.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? EatsquadColors.amber.withValues(alpha: 0.12)
                        : EatsquadColors.darkElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? EatsquadColors.amber
                          : EatsquadColors.border,
                    ),
                  ),
                  child: ListTile(
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        _selectedAddress = addr;
                        _addingDifferent = false;
                        _phoneCtrl.text = addr.contactPhone;
                      });
                    },
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected
                          ? EatsquadColors.amber
                          : EatsquadColors.textSecondary,
                    ),
                    title: Text(
                      addr.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${addr.formattedAddress}\nPhone: ${addr.contactPhone}',
                      style: const TextStyle(
                        color: EatsquadColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: EatsquadColors.textSecondary,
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
              'Please enter your street address or tap "Use Current Location".',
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
      // Auto-save new address for future orders if enabled
      if ((_addingDifferent || _selectedAddress == null) && _saveForFuture) {
        try {
          await widget.api.post('/api/customer/addresses', {
            'cityId': branch.cityId,
            'label': _addrLabel,
            'addressLine': _addrLineCtrl.text.trim(),
            'landmark': _landmarkCtrl.text.trim().isEmpty
                ? null
                : _landmarkCtrl.text.trim(),
            'contactPhone': phone,
            'isDefault': true,
          });
        } catch (_) {
          // Do not block order placement if address save fails
        }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF161A23),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: EatsquadColors.amber.withValues(alpha: 0.55),
                width: 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x80000000),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TOTAL PAYABLE',
                        style: TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '₹${widget.cartStore.totalAmount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _placingOrder ? null : _placeOrder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: EatsquadColors.amber,
                      foregroundColor: const Color(0xFF0A0B0E),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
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
                                  fontSize: 14.5,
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
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1F1215),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Delivery Address Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _loadingAddresses
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: EatsquadColors.amber,
                        ),
                      ),
                    )
                  : (!_addingDifferent && _selectedAddress != null)
                      ? _buildSavedAddressSummary(_selectedAddress!)
                      : _buildAddressEntryForm(),
            ),
          ),
          const SizedBox(height: 14),

          // Contact & Delivery Notes
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Contact & Delivery Notes',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Contact Phone *',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: '9876543210',
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Delivery Instructions (Optional)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _instructionsCtrl,
                    maxLines: 2,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'e.g. Ring bell, call when outside...',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Payment Method (COD)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Payment Method',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: EatsquadColors.darkElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: EatsquadColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.payments_outlined,
                          color: EatsquadColors.amber,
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
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Pay cash when your order arrives',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF9CA3AF),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.check_circle_rounded,
                          color: EatsquadColors.amber,
                          size: 18,
                        ),
                      ],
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
                color: Colors.white,
              ),
            ),
            TextButton.icon(
              onPressed: _openAddressPickerSheet,
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('Use Different Address'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: EatsquadColors.darkElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: EatsquadColors.amber.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: EatsquadColors.amber,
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
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      addr.formattedAddress,
                      style: const TextStyle(
                        color: Color(0xFFD1D5DB),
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
                color: Colors.white,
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
                child: const Text('Use Saved'),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Share / Use Current GPS Location from Google Maps
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: _fetchingGps ? null : _useCurrentGpsLocation,
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color(0xFF1E2430),
              foregroundColor: EatsquadColors.amber,
              side: BorderSide(
                color: EatsquadColors.amber.withValues(alpha: 0.55),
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
                      color: EatsquadColors.amber,
                    ),
                  )
                : const Icon(Icons.my_location_rounded, size: 18),
            label: Text(
              _fetchingGps
                  ? 'Detecting Current Location...'
                  : 'Use Current GPS Location',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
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
                  Icons.location_on_outlined,
                  size: 14,
                  color: Color(0xFF9CA3AF),
                ),
                SizedBox(width: 5),
                Text(
                  'Location pin attached • View on Google Maps',
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),

        // Segmented Address Label Pills (no Material checkmark)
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
                          ? EatsquadColors.amber.withValues(alpha: 0.14)
                          : EatsquadColors.darkElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? EatsquadColors.amber
                            : EatsquadColors.border,
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: selected ? EatsquadColors.amber : Colors.white,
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
            color: Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _addrLineCtrl,
          maxLines: 2,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'e.g. 42 Avinashi Road, Tiruppur',
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Landmark (Optional)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _landmarkCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'e.g. Near Pushpa Stop',
          ),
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
                      ? EatsquadColors.amber
                      : const Color(0xFF9CA3AF),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Save this address for future orders',
                  style: TextStyle(color: Color(0xFFD1D5DB), fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
