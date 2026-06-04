import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../../services/auth_service.dart';
import '../../core/database/database_helper.dart';
import '../../data/models/user_profile.dart';
import '../main_screen.dart';
import '../theme/app_theme.dart';

class IdentityLockScreen extends StatefulWidget {
  const IdentityLockScreen({super.key});

  @override
  State<IdentityLockScreen> createState() => _IdentityLockScreenState();
}

class _IdentityLockScreenState extends State<IdentityLockScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpSent = false;
  int _bypassCounter = 0; // Emergency Bypass Counter

  void _sendOtp() {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      _showError('Please enter your phone number with country code');
      return;
    }

    context.read<AuthService>().verifyPhone(
      phoneNumber: phone,
      onCodeSent: (id) => setState(() => _otpSent = true),
      onError: (msg) => _showError(msg),
    );
  }

  Future<void> _verifyOtp() async {
    final code = _otpController.text.trim();
    if (code.isEmpty) return;

    final success = await context.read<AuthService>().signInWithOtp(code);
    if (success) _onAuthSuccess();
    else _showError(context.read<AuthService>().errorMessage ?? 'Invalid verification code.');
  }

  Future<void> _continueWithGoogle() async {
    final success = await context.read<AuthService>().signInWithGoogle();
    if (success) _onAuthSuccess();
    else {
      final error = context.read<AuthService>().errorMessage;
      if (error != null) _showError(error);
    }
  }

  // ─── EMERGENCY BYPASS (For Developer/Admin Testing) ──────────────────────
  void _triggerEmergencyBypass() {
    _bypassCounter++;
    if (_bypassCounter >= 5) {
      _showError('Emergency Bypass Activated: Entering Test Mode...');
      Future.delayed(const Duration(seconds: 1), () => _onAuthSuccess(isBypass: true));
    }
  }

  Future<void> _onAuthSuccess({bool isBypass = false}) async {
    if (!mounted) return;
    
    String phone = _phoneController.text.trim();
    if (!isBypass) {
      final data = await context.read<AuthService>().getCloudData();
      phone = data['phone'] ?? phone;
    } else {
      phone = '080TESTMODE';
    }
    
    await DatabaseHelper.instance.saveUserProfile(
      UserProfile(primaryNumber: phone.isEmpty ? 'Verified User' : phone),
    );
    
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, anim, _) => const MainScreen(),
          transitionsBuilder: (context, anim, _, child) => FadeTransition(opacity: anim, child: child),
        ),
      );
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(label: 'OK', textColor: Colors.white, onPressed: () {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final isIos = Platform.isIOS;
    
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.5,
                  colors: [Color(0xFF1A2E22), AppTheme.bgColor],
                  stops: [0.0, 0.8],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  children: [
                    // LOGO WITH HIDDEN BYPASS TRIGGER
                    GestureDetector(
                      onLongPress: _triggerEmergencyBypass,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.05),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
                        ),
                        child: const Icon(Icons.lock_open_rounded, size: 48, color: AppTheme.primaryColor),
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text('Identity Verification', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.textColor)),
                    const SizedBox(height: 12),
                    const Text(
                      'Verify your identity to unlock your enterprise credits and campaign dashboard.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.mutedColor),
                    ),
                    const SizedBox(height: 48),

                    if (!_otpSent) ...[
                      if (!isIos) ...[
                        _buildInput(
                          controller: _phoneController,
                          label: 'Phone Number',
                          hint: '+234 812 345 6789',
                          icon: Icons.phone_android_rounded,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 24),
                        _buildButton(
                          onPressed: auth.isLoading ? null : _sendOtp,
                          label: 'VERIFY VIA SMS',
                          isLoading: auth.isLoading,
                        ),
                        const SizedBox(height: 24),
                        const Text('─ OR ─', style: TextStyle(color: AppTheme.mutedColor, fontSize: 10, letterSpacing: 2)),
                        const SizedBox(height: 24),
                      ],
                      
                      _buildGoogleButton(
                        onPressed: auth.isLoading ? null : _continueWithGoogle,
                        isLoading: auth.isLoading,
                      ),
                      
                      const SizedBox(height: 32),
                      const Text(
                        'Secure Hardware Fingerprinting Active',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.mutedColor, fontSize: 11, fontStyle: FontStyle.italic),
                      ),
                    ] else ...[
                      _buildInput(
                        controller: _otpController,
                        label: '6-Digit OTP',
                        hint: '123456',
                        icon: Icons.pin_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 32),
                      _buildButton(
                        onPressed: auth.isLoading ? null : _verifyOtp,
                        label: 'CONFIRM CODE',
                        isLoading: auth.isLoading,
                      ),
                      TextButton(
                        onPressed: () => setState(() => _otpSent = false),
                        child: const Text('Change Login Method', style: TextStyle(color: AppTheme.mutedColor)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required TextInputType keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(color: AppTheme.cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor)),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(color: AppTheme.textColor, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: AppTheme.primaryColor),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildButton({required VoidCallback? onPressed, required String label, required bool isLoading}) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 8,
          shadowColor: AppTheme.primaryColor.withOpacity(0.3),
        ),
        child: isLoading 
          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2)) 
          : Text(label, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
    );
  }

  Widget _buildGoogleButton({required VoidCallback? onPressed, required bool isLoading}) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppTheme.borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: AppTheme.cardColor,
        ),
        child: isLoading 
          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppTheme.primaryColor, strokeWidth: 2))
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.mail_outline_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                const Text('SIGN IN WITH GOOGLE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)),
              ],
            ),
      ),
    );
  }
}
