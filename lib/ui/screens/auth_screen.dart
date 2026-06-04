import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../main_screen.dart';
import 'admin_dashboard_screen.dart';
import 'legal_consent_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  
  bool _isLogin = true;
  bool _isPhoneAuth = false;
  bool _isLoading = false;
  bool _showOtpField = false;
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_acceptedTerms) {
      _showError('You must accept the Terms of Service and Privacy Policy to continue.');
      return;
    }

    final auth = context.read<AuthService>();
    setState(() => _isLoading = true);

    try {
      if (_isPhoneAuth) {
        if (!_showOtpField) {
          // Verify Phone
          await auth.verifyPhone(
            phoneNumber: _phoneController.text.trim(),
            onCodeSent: (id) => setState(() => _showOtpField = true),
            onError: (msg) => _showError(msg),
          );
        } else {
          // Sign In with OTP
          final success = await auth.signInWithOtp(_otpController.text.trim());
          if (success) _onAuthSuccess();
        }
      } else {
        // Email Auth
        if (_isLogin) {
          await auth.signIn(_emailController.text.trim(), _passwordController.text.trim());
        } else {
          await auth.signUp(_emailController.text.trim(), _passwordController.text.trim());
        }
        _onAuthSuccess();
      }
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onAuthSuccess() {
    if (mounted) {
      final email = _emailController.text.toLowerCase().trim();
      if (email == 'admin@tagora.com') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainScreen()),
        );
      }
    }
  }

  void _showError(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      body: Stack(
        children: [
          // Background Gradient
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topRight,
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
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset('assets/images/logo.png', width: 90, height: 90),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'TagoraFlow',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textColor,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isPhoneAuth ? 'Instant Access via Phone' : (_isLogin ? 'Welcome back, strategist.' : 'Initialize your empire.'),
                      style: const TextStyle(color: AppTheme.mutedColor, fontSize: 14),
                    ),
                    const SizedBox(height: 32),

                    // Auth Type Toggle
                    Container(
                      height: 50,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Row(
                        children: [
                          _AuthTypeBtn(
                            label: 'EMAIL',
                            isActive: !_isPhoneAuth,
                            onTap: () => setState(() {
                              _isPhoneAuth = false;
                              _showOtpField = false;
                            }),
                          ),
                          _AuthTypeBtn(
                            label: 'PHONE',
                            isActive: _isPhoneAuth,
                            onTap: () => setState(() => _isPhoneAuth = true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Glassmorphic Form Container
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.borderColor.withOpacity(0.5)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10)),
                        ],
                      ),
                      child: Column(
                        children: [
                          if (_isPhoneAuth) ...[
                            _buildTextField(
                              controller: _phoneController,
                              label: 'Phone Number (+234...)',
                              icon: Icons.phone_android_outlined,
                              enabled: !_showOtpField,
                            ),
                            if (_showOtpField) ...[
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _otpController,
                                label: 'Verification Code (OTP)',
                                icon: Icons.sms_outlined,
                              ),
                            ],
                          ] else ...[
                            _buildTextField(
                              controller: _emailController,
                              label: 'Email Address',
                              icon: Icons.email_outlined,
                              isEmail: true,
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _passwordController,
                              label: 'Password',
                              icon: Icons.lock_outline,
                              isPassword: true,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: _acceptedTerms,
                                  onChanged: (val) => setState(() => _acceptedTerms = val ?? false),
                                  activeColor: AppTheme.primaryColor,
                                  checkColor: AppTheme.bgColor,
                                  side: const BorderSide(color: AppTheme.mutedColor),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalConsentScreen()));
                                  },
                                  child: const Text(
                                    'I agree to the Terms of Service, Privacy Policy, and Anti-Spam Policy.',
                                    style: TextStyle(color: AppTheme.mutedColor, fontSize: 12, decoration: TextDecoration.underline),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: AppTheme.bgColor,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 0,
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 24, height: 24,
                                      child: CircularProgressIndicator(color: AppTheme.bgColor, strokeWidth: 2.5),
                                    )
                                  : Text(
                                      _isPhoneAuth 
                                        ? (_showOtpField ? 'VERIFY OTP' : 'SEND CODE')
                                        : (_isLogin ? 'AUTHENTICATE' : 'INITIALIZE ACCOUNT'),
                                      style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    if (!_isPhoneAuth)
                      TextButton(
                        onPressed: () => setState(() => _isLogin = !_isLogin),
                        child: Text(
                          _isLogin ? 'No account? Create one.' : 'Already initialized? Login.',
                          style: const TextStyle(color: AppTheme.primaryColor),
                        ),
                      ),
                    
                    if (_isPhoneAuth && _showOtpField)
                      TextButton(
                        onPressed: () => setState(() => _showOtpField = false),
                        child: const Text('Change Phone Number', style: TextStyle(color: AppTheme.mutedColor)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool isEmail = false,
    bool enabled = true,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      enabled: enabled,
      keyboardType: isEmail ? TextInputType.emailAddress : (label.contains('Phone') ? TextInputType.phone : TextInputType.text),
      style: TextStyle(color: enabled ? AppTheme.textColor : AppTheme.mutedColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppTheme.mutedColor),
        prefixIcon: Icon(icon, color: AppTheme.mutedColor),
        filled: true,
        fillColor: AppTheme.bgColor.withOpacity(0.5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), 
          borderSide: BorderSide(color: AppTheme.borderColor.withOpacity(0.5)),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), 
          borderSide: BorderSide(color: AppTheme.borderColor.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor)),
      ),
    );
  }
}

class _AuthTypeBtn extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _AuthTypeBtn({required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? AppTheme.primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? AppTheme.bgColor : AppTheme.mutedColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}
