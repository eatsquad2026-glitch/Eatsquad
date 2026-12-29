import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../state/auth_store.dart';
import '../../theme/app_theme.dart';

class PhoneVerificationScreen extends StatefulWidget {
  final AuthStore authStore;

  const PhoneVerificationScreen({super.key, required this.authStore});

  @override
  State<PhoneVerificationScreen> createState() =>
      _PhoneVerificationScreenState();
}

class _PhoneVerificationScreenState extends State<PhoneVerificationScreen> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _otpFocus = FocusNode();

  bool _otpSent = false;
  bool _sendingOtp = false;
  bool _verifyingOtp = false;
  bool _loggingOut = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void initState() {
    super.initState();
    _otpFocus.addListener(_onFocusChange);
    final raw = (widget.authStore.user?.phone ?? '').replaceAll(RegExp(r'\D'), '');
    if (raw.length >= 10) {
      _phoneCtrl.text = raw.substring(raw.length - 10);
    }
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _otpFocus.removeListener(_onFocusChange);
    _cooldownTimer?.cancel();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _phoneFocus.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  String get _cleanPhone => _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
  bool get _isValidPhone => RegExp(r'^[6-9]\d{9}$').hasMatch(_cleanPhone);

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _handleSendOtp() async {
    if (_sendingOtp || _verifyingOtp) return;
    if (!_isValidPhone) {
      setState(() {
        _errorMessage = 'Please enter a valid 10-digit Indian mobile number.';
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _sendingOtp = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      final waitSec = await widget.authStore.sendPhoneOtp(_cleanPhone);
      if (!mounted) return;
      _otpCtrl.clear();
      setState(() {
        _otpSent = true;
        _sendingOtp = false;
        _infoMessage = '6-digit code sent to WhatsApp +91 $_cleanPhone';
      });
      _startCooldown(waitSec);
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (mounted) _otpFocus.requestFocus();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sendingOtp = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _handleVerifyOtp() async {
    if (_verifyingOtp || _sendingOtp) return;
    final code = _otpCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      setState(() {
        _errorMessage = 'Please enter the 6-digit code sent to your WhatsApp.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _verifyingOtp = true;
      _errorMessage = null;
    });

    try {
      await widget.authStore.verifyPhoneOtp(
        phone: _cleanPhone,
        code: code,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifyingOtp = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _handleSwitchAccount() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    await widget.authStore.logout();
  }

  void _handleChangeNumber() {
    _cooldownTimer?.cancel();
    _otpCtrl.clear();
    setState(() {
      _otpSent = false;
      _cooldownSeconds = 0;
      _errorMessage = null;
      _infoMessage = null;
    });
    Future<void>.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _phoneFocus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    const bg = EatsquadColors.darkBg;
    const gold = EatsquadColors.amber;
    final firstName =
        (widget.authStore.user?.name.trim().split(' ').first ?? '').trim();

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 44,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // Top Bar: Logo + Switch Account
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Image.asset(
                              'assets/brand/logo-horizontal.png',
                              height: 38,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
                            TextButton.icon(
                              onPressed:
                                  _loggingOut ? null : _handleSwitchAccount,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF9CA3AF),
                                backgroundColor: const Color(0xFF141821),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: const BorderSide(
                                    color: Color(0xFF252A35),
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.logout_rounded, size: 15),
                              label: Text(
                                _loggingOut ? 'Signing out...' : 'Switch',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),

                        // Concentric Radar-Ring WhatsApp Verification Graphic
                        SizedBox(
                          width: 128,
                          height: 128,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 128,
                                height: 128,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: gold.withValues(alpha: 0.16),
                                      blurRadius: 36,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                  border: Border.all(
                                    color: gold.withValues(alpha: 0.48),
                                    width: 1.4,
                                  ),
                                  color: const Color(0xFF13161E),
                                ),
                              ),
                              Container(
                                width: 94,
                                height: 94,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: gold.withValues(alpha: 0.22),
                                    width: 1.1,
                                  ),
                                ),
                              ),
                              Container(
                                width: 62,
                                height: 62,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: gold.withValues(alpha: 0.12),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  _otpSent
                                      ? Icons.mark_chat_read_rounded
                                      : Icons.verified_user_rounded,
                                  size: 34,
                                  color: gold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Headline & Subtitle
                        Text(
                          _otpSent
                              ? 'Enter WhatsApp OTP'
                              : (firstName.isNotEmpty
                                  ? 'Hi $firstName, verify your number'
                                  : 'Verify your mobile number'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            _otpSent
                                ? 'Enter the 6-digit verification code sent to your WhatsApp on +91 $_cleanPhone.'
                                : 'We send a quick 6-digit OTP on WhatsApp so riders and restaurants can reach you reliably.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 13.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Main Verification Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                          decoration: BoxDecoration(
                            color: const Color(0xFF12151C),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFF252A35),
                              width: 1.1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF122C20),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.chat_rounded,
                                          size: 12,
                                          color: Color(0xFF4ADE80),
                                        ),
                                        SizedBox(width: 5),
                                        Text(
                                          'WHATSAPP VERIFICATION',
                                          style: TextStyle(
                                            color: Color(0xFF4ADE80),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_otpSent)
                                    GestureDetector(
                                      onTap: _verifyingOtp
                                          ? null
                                          : _handleChangeNumber,
                                      child: const Text(
                                        'Change Number',
                                        style: TextStyle(
                                          color: gold,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              if (!_otpSent) ...[
                                const Text(
                                  'WhatsApp Mobile Number',
                                  style: TextStyle(
                                    color: Color(0xFFD1D5DB),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A1E28),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _isValidPhone
                                          ? gold.withValues(alpha: 0.65)
                                          : const Color(0xFF2B3140),
                                      width: 1.3,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 15,
                                        ),
                                        decoration: const BoxDecoration(
                                          border: Border(
                                            right: BorderSide(
                                              color: Color(0xFF2B3140),
                                            ),
                                          ),
                                        ),
                                        child: const Text(
                                          '🇮🇳 +91',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: TextField(
                                          controller: _phoneCtrl,
                                          focusNode: _phoneFocus,
                                          keyboardType: TextInputType.number,
                                          textInputAction: TextInputAction.done,
                                          autofillHints: const [
                                            AutofillHints.telephoneNumberNational,
                                          ],
                                          inputFormatters: [
                                            FilteringTextInputFormatter
                                                .digitsOnly,
                                            LengthLimitingTextInputFormatter(
                                              10,
                                            ),
                                          ],
                                          onChanged: (_) {
                                            setState(() {
                                              if (_errorMessage != null) {
                                                _errorMessage = null;
                                              }
                                            });
                                          },
                                          onSubmitted: (_) => _handleSendOtp(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.2,
                                          ),
                                          cursorColor: gold,
                                          decoration: const InputDecoration(
                                            hintText: '98765 43210',
                                            hintStyle: TextStyle(
                                              color: Color(0xFF6B7280),
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 1.0,
                                            ),
                                            filled: false,
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 15,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_isValidPhone)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 12),
                                          child: Icon(
                                            Icons.check_circle_rounded,
                                            color: Color(0xFF4ADE80),
                                            size: 20,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                const Text(
                                  '6-Digit Verification Code',
                                  style: TextStyle(
                                    color: Color(0xFFD1D5DB),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _buildOtpBoxes(gold),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Didn\'t receive it?',
                                      style: TextStyle(
                                        color: Color(0xFF9CA3AF),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    if (_cooldownSeconds > 0)
                                      Text(
                                        'Resend in ${_cooldownSeconds}s',
                                        style: const TextStyle(
                                          color: Color(0xFF6B7280),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      )
                                    else
                                      GestureDetector(
                                        onTap: (_sendingOtp || _verifyingOtp)
                                            ? null
                                            : _handleSendOtp,
                                        child: Text(
                                          _sendingOtp
                                              ? 'Sending...'
                                              : 'Resend OTP on WhatsApp',
                                          style: const TextStyle(
                                            color: gold,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),

                        if (_infoMessage != null && _errorMessage == null) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F241B),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF22C55E)
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              _infoMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF86EFAC),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 12),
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
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFFCA5A5),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],

                        const Spacer(),
                        const SizedBox(height: 22),

                        // Compulsory Notice Line
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 15,
                              color: Color(0xFF8B93A3),
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'One-time verification required before location setup',
                                style: TextStyle(
                                  color: Color(0xFF8B93A3),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Primary CTA Button
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _otpSent
                                ? ((_otpCtrl.text.length == 6 && !_verifyingOtp)
                                    ? _handleVerifyOtp
                                    : null)
                                : ((_isValidPhone && !_sendingOtp)
                                    ? _handleSendOtp
                                    : null),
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
                            child: (_sendingOtp || _verifyingOtp)
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Color(0xFF0A0B0E),
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _otpSent
                                            ? 'Verify & Continue'
                                            : 'Send OTP on WhatsApp',
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 19,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBoxes(Color gold) {
    final digits = _otpCtrl.text;
    return GestureDetector(
      onTap: () => _otpFocus.requestFocus(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Underlying transparent TextField handles paste, autofill, and backspace reliably
          Opacity(
            opacity: 0.0,
            child: SizedBox(
              height: 54,
              width: double.infinity,
              child: TextField(
                controller: _otpCtrl,
                focusNode: _otpFocus,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (val) {
                  setState(() {
                    if (_errorMessage != null) _errorMessage = null;
                  });
                  if (val.length == 6 && !_verifyingOtp) {
                    _handleVerifyOtp();
                  }
                },
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (idx) {
              final hasChar = idx < digits.length;
              final isActive =
                  _otpFocus.hasFocus &&
                  (idx == digits.length ||
                      (digits.length == 6 && idx == 5));
              return AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 45,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1E28),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: isActive
                        ? gold
                        : hasChar
                            ? gold.withValues(alpha: 0.55)
                            : const Color(0xFF2B3140),
                    width: isActive ? 1.8 : 1.2,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: gold.withValues(alpha: 0.2),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  hasChar ? digits[idx] : '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
