import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import 'legal_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AuthStore authStore;
  final CartStore cartStore;
  final PlatformSettingsModel settings;
  final LegalDocModel privacyPolicy;
  final LegalDocModel terms;

  const ProfileScreen({
    super.key,
    required this.authStore,
    required this.cartStore,
    required this.settings,
    required this.privacyPolicy,
    required this.terms,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _openEditProfile() async {
    final user = widget.authStore.user;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Edit Profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Mobile Number'),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  try {
                    await widget.authStore.updateProfile(
                      name: nameCtrl.text,
                      phone: phoneCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                },
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWhatsApp() async {
    final raw = widget.settings.supportWhatsapp.replaceAll(RegExp(r'\D'), '');
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Support WhatsApp number is not configured yet.')),
      );
      return;
    }
    final uri = Uri.parse(
      'https://wa.me/$raw?text=${Uri.encodeComponent('Hi Eatsquad Support, I need help with my order.')}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _callSupport() async {
    final phone = widget.settings.supportPhone.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Support phone number is not configured yet.')),
      );
      return;
    }
    final uri = Uri.parse('tel:$phone');
    await launchUrl(uri);
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This will permanently deactivate your Eatsquad customer account and sign you out.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: EatsquadColors.nonVeg),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await widget.authStore.deleteAccount();
        widget.cartStore.clear();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authStore,
      builder: (context, _) {
        final user = widget.authStore.user;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: EatsquadColors.darkBg,
                      child: Text(
                        (user?.name.isNotEmpty == true ? user!.name[0] : 'E')
                            .toUpperCase(),
                        style: const TextStyle(
                          color: EatsquadColors.amber,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Customer',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              color: EatsquadColors.textSecondary,
                            ),
                          ),
                          if (user?.phone != null && user!.phone!.isNotEmpty)
                            Text(
                              user.phone!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: EatsquadColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _openEditProfile,
                      icon: const Icon(Icons.edit_outlined, size: 20),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Support Card
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.chat_outlined, color: Color(0xFF16A34A)),
                    title: const Text(
                      'WhatsApp Customer Support',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      widget.settings.supportWhatsapp.isNotEmpty
                          ? widget.settings.supportWhatsapp
                          : 'Chat with Eatsquad support',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openWhatsApp,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phone_outlined, color: EatsquadColors.amberDark),
                    title: const Text(
                      'Call Customer Support',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      widget.settings.supportPhone.isNotEmpty
                          ? widget.settings.supportPhone
                          : 'Speak with Eatsquad support',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _callSupport,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // About & Legal
            Card(
              child: Column(
                children: [
                  if (widget.settings.aboutText.trim().isNotEmpty) ...[
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text(
                        'About Eatsquad',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          widget.settings.aboutText,
                          style: const TextStyle(fontSize: 12.5, height: 1.4),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text(
                      'Privacy Policy',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LegalScreen(doc: widget.privacyPolicy),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text(
                      'Terms & Conditions',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LegalScreen(doc: widget.terms),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Sign Out & Account Deletion
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.logout_rounded),
                    title: const Text(
                      'Sign Out',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    onTap: () async {
                      widget.cartStore.clear();
                      await widget.authStore.logout();
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.delete_forever_outlined,
                      color: EatsquadColors.nonVeg,
                    ),
                    title: const Text(
                      'Delete Account',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: EatsquadColors.nonVeg,
                      ),
                    ),
                    onTap: _confirmDeleteAccount,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
