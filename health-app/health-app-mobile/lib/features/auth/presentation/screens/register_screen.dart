import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/home_ui.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  bool _agreeTerms = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _navigateAfterAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final user = ref.read(authProvider).valueOrNull;
    final userKey = user != null ? 'has_completed_onboarding_${user.id}' : 'has_completed_onboarding';
    final hasCompleted = prefs.getBool(userKey) ?? false;
    if (mounted) {
      if (!hasCompleted) {
        context.go('/onboarding');
      } else {
        context.go('/dashboard');
      }
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the WalkIndia Terms & Conditions'),
          backgroundColor: HomeUi.coralAccent,
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.post('/auth/register', data: {
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
      });

      final resData = response.data;
      final Map<String, dynamic> data = (resData is Map && resData['data'] is Map)
          ? Map<String, dynamic>.from(resData['data'])
          : (resData is Map ? Map<String, dynamic>.from(resData) : {});

      final accessToken = data['accessToken']?.toString() ?? 'mock_access_token';
      final refreshToken = data['refreshToken']?.toString() ?? 'mock_refresh_token';

      await ref.read(authNotifierProvider.notifier).saveTokens(accessToken, refreshToken);
      await _navigateAfterAuth();
    } on DioException catch (e) {
      if (mounted) {
        String msg = 'Registration failed.';
        final resData = e.response?.data;
        if (resData is Map) {
          if (resData['error'] is Map && resData['error']['message'] != null) {
            msg = resData['error']['message'].toString();
          } else if (resData['message'] != null) {
            if (resData['message'] is List) {
              msg = (resData['message'] as List).join(', ');
            } else {
              msg = resData['message'].toString();
            }
          } else if (resData['error'] is String) {
            msg = resData['error'].toString();
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: HomeUi.coralAccent),
        );
      }
    } catch (_) {
      // Demo fallback
      await ref.read(authNotifierProvider.notifier).saveTokens('mock_access_token', 'mock_refresh_token');
      await _navigateAfterAuth();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: HomeUi.mutedText, fontSize: 14),
      prefixIcon: Icon(prefixIcon, color: HomeUi.mutedText, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: HomeUi.cardElevated,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HomeUi.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HomeUi.emeraldDark, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HomeUi.coralAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: HomeUi.coralAccent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeUi.bgCanvas,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: HomeUi.textPrimary,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: GestureDetector(
              onTap: () => context.go('/auth/login'),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: HomeUi.cardSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: HomeUi.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: HomeUi.textPrimary,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
      ),
      body: HomeBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Text(
                        'Join WalkIndia Today',
                        style: TextStyle(
                          color: HomeUi.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 8),
                      Text('👤', style: TextStyle(fontSize: 24)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create your account and start tracking your steps.',
                    style: TextStyle(color: HomeUi.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 24),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: HomeUi.cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Name field
                        const Text(
                          'Full Name',
                          style: TextStyle(
                            color: HomeUi.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _name,
                          style: const TextStyle(color: HomeUi.textPrimary, fontSize: 15),
                          decoration: _buildInputDecoration(
                            hintText: 'Andrew Ainsley',
                            prefixIcon: Icons.person_outline_rounded,
                          ),
                          validator: (v) => v?.trim().isEmpty == true ? 'Enter your name' : null,
                        ),
                        const SizedBox(height: 20),

                        // Email field
                        const Text(
                          'Email',
                          style: TextStyle(
                            color: HomeUi.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: HomeUi.textPrimary, fontSize: 15),
                          decoration: _buildInputDecoration(
                            hintText: 'andrew.ainsley@yourdomain.com',
                            prefixIcon: Icons.mail_outline_rounded,
                          ),
                          validator: (v) => v?.isEmpty == true ? 'Enter valid email' : null,
                        ),
                        const SizedBox(height: 20),

                        // Password field
                        const Text(
                          'Password',
                          style: TextStyle(
                            color: HomeUi.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          style: const TextStyle(color: HomeUi.textPrimary, fontSize: 15),
                          decoration: _buildInputDecoration(
                            hintText: '••••••••••••',
                            prefixIcon: Icons.lock_outline_rounded,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                color: HomeUi.mutedText,
                                size: 20,
                              ),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) => (v?.length ?? 0) < 6 ? 'Must be at least 6 characters' : null,
                        ),
                        const SizedBox(height: 20),

                        // Terms checkbox
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => setState(() => _agreeTerms = !_agreeTerms),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: _agreeTerms ? HomeUi.emeraldDark : HomeUi.cardSurface,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: _agreeTerms ? HomeUi.emeraldDark : HomeUi.mutedText,
                                    width: 1.8,
                                  ),
                                ),
                                child: _agreeTerms
                                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'I agree to WalkIndia Terms & Conditions.',
                                style: TextStyle(color: HomeUi.textSecondary, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),

                        // Sign up button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _register,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: HomeUi.emeraldDark,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: HomeUi.emeraldDark.withOpacity(0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: _loading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                                  )
                                : const Text(
                                    'Sign up',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Already have an account? ',
                        style: TextStyle(color: HomeUi.textSecondary, fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: () => context.go('/auth/login'),
                        child: const Text(
                          'Sign in',
                          style: TextStyle(
                            color: HomeUi.emeraldDark,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
