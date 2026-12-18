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
      backgroundColor: const Color(0xFF151821),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Edit Profile',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Mobile Number'),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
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
        const SnackBar(
          content: Text('Support WhatsApp number is not configured yet.'),
        ),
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
        const SnackBar(
          content: Text('Support phone number is not configured yet.'),
        ),
      );
      return;
    }
    final uri = Uri.parse('tel:$phone');
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authStore,
      builder: (context, _) {
        final user = widget.authStore.user;
        final initial =
            (user?.name.isNotEmpty == true ? user!.name[0] : 'E').toUpperCase();

        return Container(
          color: const Color(0xFF0B0D12),
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                // Header + top-right blended food graphic overlapping above the user card
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: -6,
                      top: 26,
                      width: 155,
                      height: 155,
                      child: IgnorePointer(
                        child: ShaderMask(
                          shaderCallback: (rect) => const RadialGradient(
                            center: Alignment(0.15, -0.05),
                            radius: 0.78,
                            colors: [
                              Colors.white,
                              Colors.white,
                              Colors.transparent,
                            ],
                            stops: [0.0, 0.58, 1.0],
                          ).createShader(rect),
                          blendMode: BlendMode.dstIn,
                          child: Opacity(
                            opacity: 0.92,
                            child: Image.asset(
                              'assets/home/banner_burger.jpg',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.asset(
                          'assets/brand/logo-horizontal.png',
                          height: 40,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'My Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Manage your account and preferences',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 18),
                        // User Profile Card
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF1A1D26),
                                Color(0xFF13161E),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: EatsquadColors.amber.withValues(alpha: 0.45),
                              width: 1.1,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 18,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: const BoxDecoration(
                                  color: EatsquadColors.amber,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    color: Color(0xFF0A0B0E),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 38,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                color: const Color(0xFF282E3A),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user?.name ?? 'Customer',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      user?.email ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF9CA3AF),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    if (user?.phone != null &&
                                        user!.phone!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        user.phone!,
                                        style: const TextStyle(
                                          color: Color(0xFF7D8596),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Material(
                                color: const Color(0xFF1D222D),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  onTap: _openEditProfile,
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFF2E3545),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.edit_outlined,
                                      color: Colors.white70,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                const _SectionHeading(title: 'Support'),
                const SizedBox(height: 10),
                _DarkCardGroup(
                  children: [
                    _ProfileTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: const Color(0xFF25D366),
                      iconBg: const Color(0xFF122C20),
                      title: 'WhatsApp Support',
                      subtitle: widget.settings.supportWhatsapp.isNotEmpty
                          ? widget.settings.supportWhatsapp
                          : 'Chat with Eatsquad support',
                      onTap: _openWhatsApp,
                    ),
                    const _CardDivider(),
                    _ProfileTile(
                      icon: Icons.call_rounded,
                      iconColor: EatsquadColors.amber,
                      iconBg: const Color(0xFF242112),
                      title: 'Call Support',
                      subtitle: widget.settings.supportPhone.isNotEmpty
                          ? widget.settings.supportPhone
                          : 'Speak with Eatsquad support',
                      onTap: _callSupport,
                    ),
                  ],
                ),

                const SizedBox(height: 22),
                const _SectionHeading(title: 'Information'),
                const SizedBox(height: 10),
                _DarkCardGroup(
                  children: [
                    _ProfileTile(
                      icon: Icons.verified_user_outlined,
                      iconColor: Colors.white,
                      iconBg: Colors.transparent,
                      title: 'Privacy Policy',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LegalScreen(doc: widget.privacyPolicy),
                        ),
                      ),
                    ),
                    const _CardDivider(),
                    _ProfileTile(
                      icon: Icons.description_outlined,
                      iconColor: Colors.white,
                      iconBg: Colors.transparent,
                      title: 'Terms & Conditions',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LegalScreen(doc: widget.terms),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                _DarkCardGroup(
                  children: [
                    _ProfileTile(
                      icon: Icons.logout_rounded,
                      iconColor: Colors.white,
                      iconBg: Colors.transparent,
                      title: 'Sign Out',
                      onTap: () async {
                        widget.cartStore.clear();
                        await widget.authStore.logout();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  const _SectionHeading({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3.5,
          height: 18,
          decoration: BoxDecoration(
            color: EatsquadColors.amber,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _DarkCardGroup extends StatelessWidget {
  final List<Widget> children;
  const _DarkCardGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF151821),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF222733)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFF222733),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasBg = iconBg != Colors.transparent;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Container(
                width: hasBg ? 38 : 28,
                height: hasBg ? 38 : 28,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: iconColor, size: hasBg ? 20 : 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF9CA3AF),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
