import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';

class CheckoutScreen extends StatefulWidget {
  final ApiClient api;
  final AuthStore authStore;
  final CartStore cartStore;
  final void Function(OrderModel placedOrder) onOrderPlaced;

  const CheckoutScreen({
    super.key,
    required this.api,
    required this.authStore,
    required this.cartStore,
    required this.onOrderPlaced,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _instructionsCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _loadingAddresses = true;
  bool _placingOrder = false;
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
        if (_selectedAddress != null && _phoneCtrl.text.trim().isEmpty) {
          _phoneCtrl.text = _selectedAddress!.contactPhone;
        }
        _loadingAddresses = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loadingAddresses = false;
        });
      }
    }
  }

  Future<void> _openAddAddressSheet() async {
    final branch = widget.cartStore.branch;
    if (branch == null) return;

    final labelCtrl = TextEditingController(text: 'Home');
    final addrCtrl = TextEditingController();
    final landmarkCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(
      text: _phoneCtrl.text.isNotEmpty
          ? _phoneCtrl.text
          : (widget.authStore.user?.phone ?? ''),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Delivery Address',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Label (Home / Work / Other)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addrCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Full Street Address *',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: landmarkCtrl,
                decoration: const InputDecoration(
                  labelText: 'Landmark (Optional)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Contact Phone *',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (addrCtrl.text.trim().length < 5 ||
                        phoneCtrl.text.trim().length < 8) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Enter a full address and phone number'),
                        ),
                      );
                      return;
                    }
                    try {
                      final res = await widget.api.post(
                        '/api/customer/addresses',
                        {
                          'cityId': branch.cityId,
                          'label': labelCtrl.text.trim().isEmpty
                              ? 'Home'
                              : labelCtrl.text.trim(),
                          'addressLine': addrCtrl.text.trim(),
                          'landmark': landmarkCtrl.text.trim().isEmpty
                              ? null
                              : landmarkCtrl.text.trim(),
                          'contactPhone': phoneCtrl.text.trim(),
                          'isDefault': true,
                        },
                      );
                      final created = CustomerAddressModel.fromJson(
                        res['address'] as Map<String, dynamic>,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      setState(() {
                        _addresses = [created, ..._addresses];
                        _selectedAddress = created;
                        _phoneCtrl.text = created.contactPhone;
                      });
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    }
                  },
                  child: const Text('Save Address'),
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

    if (_selectedAddress == null) {
      setState(() => _error = 'Please add or select a delivery address');
      return;
    }
    if (_phoneCtrl.text.trim().length < 8) {
      setState(() => _error = 'Please enter a valid contact phone number');
      return;
    }

    setState(() {
      _placingOrder = true;
      _error = null;
    });

    try {
      final res = await widget.api.post('/api/customer/orders', {
        'branchId': branch.id,
        'cityId': branch.cityId,
        'deliveryAddress': _selectedAddress!.formattedAddress,
        'contactPhone': _phoneCtrl.text.trim(),
        'deliveryInstructions': _instructionsCtrl.text.trim().isEmpty
            ? null
            : _instructionsCtrl.text.trim(),
        'items': widget.cartStore.items
            .map(
              (line) => {
                'menuItemId': line.item.id,
                'quantity': line.quantity,
              },
            )
            .toList(),
      });

      final order = OrderModel.fromJson(res['order'] as Map<String, dynamic>);
      widget.cartStore.clear();
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onOrderPlaced(order);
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
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: EatsquadColors.border)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _placingOrder ? null : _placeOrder,
              child: Text(
                _placingOrder
                    ? 'Placing Order...'
                    : 'Place COD Order Â· â‚¹${widget.cartStore.totalAmount}',
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECDD3)),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFBE123C), fontSize: 13),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Delivery Address Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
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
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _openAddAddressSheet,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add New'),
                      ),
                    ],
                  ),
                  if (_loadingAddresses)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_addresses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No saved addresses for this city. Tap "Add New" to add your delivery address.',
                        style: TextStyle(
                          fontSize: 13,
                          color: EatsquadColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    ..._addresses.map((addr) {
                      final selected = _selectedAddress?.id == addr.id;
                      return Container(
                        margin: const EdgeInsets.only(top: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? EatsquadColors.amberDark
                                : EatsquadColors.border,
                            width: selected ? 1.6 : 1,
                          ),
                          color: selected
                              ? const Color(0xFFFFFBEB)
                              : Colors.white,
                        ),
                        child: ListTile(
                          onTap: () {
                            setState(() {
                              _selectedAddress = addr;
                              _phoneCtrl.text = addr.contactPhone;
                            });
                          },
                          leading: Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: selected
                                ? EatsquadColors.amberDark
                                : EatsquadColors.textSecondary,
                          ),
                          title: Text(
                            addr.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${addr.formattedAddress}\nPhone: ${addr.contactPhone}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          trailing: IconButton(
                            onPressed: () => _deleteAddress(addr),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 19,
                              color: EatsquadColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Contact & Delivery Instructions
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Contact & Delivery Instructions',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Contact Phone *',
                      hintText: '+91 98765 43210',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _instructionsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Delivery Instructions (Optional)',
                      hintText: 'e.g. Ring doorbell, near temple...',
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
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.payments_outlined, color: Color(0xFF059669)),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Cash on Delivery (Pay cash when your order arrives)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Payable',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'â‚¹${widget.cartStore.totalAmount}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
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
