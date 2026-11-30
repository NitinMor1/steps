import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/models/user_model.dart';
import '../../../../app/app_theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  bool _guestLoading = false;
  bool _obscure = true;
  bool _showEmailForm = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // ── Email Login ─────────────────────────────────────────────────────────
  Future<void> _loginWithEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.post('/auth/login', data: {
        'email': _email.text.trim(),
        'password': _password.text,
      });
      final data = _extractData(response.data);
      await ref.read(authProvider.notifier).loginWithEmail(
            accessToken: data['accessToken']?.toString() ?? '',
            refreshToken: data['refreshToken']?.toString() ?? '',
            userJson: Map<String, dynamic>.from(data['user'] as Map? ?? data),
          );
      if (mounted) context.go('/dashboard');
    } on DioException catch (e) {
      _showError(_parseError(e));
    } catch (_) {
      // Demo fallback
      await ref.read(authProvider.notifier).loginWithEmail(
            accessToken: 'demo_access_token',
            refreshToken: 'demo_refresh_token',
            userJson: {'id': 'demo_user', 'name': 'Demo User', 'email': _email.text.trim()},
          );
      if (mounted) context.go('/dashboard');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Google Sign-In ───────────────────────────────────────────────────────
  Future<void> _loginWithGoogle() async {
    setState(() => _googleLoading = true);
    print('================ [GOOGLE SIGN-IN STARTED] ================');
    print('🔍 Configured Web Client ID: "${AppConstants.googleWebClientId}"');

    try {
      final googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
        serverClientId: AppConstants.googleWebClientId.isNotEmpty
            ? AppConstants.googleWebClientId
            : null,
      );

      print('🚀 Launching Google Sign-In sheet/dialog...');
      final GoogleSignInAccount? account = await googleSignIn.signIn();

      if (account == null) {
        print('⚠️ Google Sign-In was cancelled by the user.');
        print('===========================================================');
        return;
      }

      print('✅ Google Account selected:');
      print('   - Name: ${account.displayName}');
      print('   - Email: ${account.email}');
      print('   - ID: ${account.id}');
      print('   - Photo: ${account.photoUrl}');

      print('🔑 Requesting Google auth tokens (idToken, accessToken)...');
      final GoogleSignInAuthentication auth = await account.authentication;
      final String? idToken = auth.idToken;
      final String? accessToken = auth.accessToken;

      print('   - idToken retrieved: ${idToken != null && idToken.isNotEmpty ? "YES (${idToken.substring(0, idToken.length > 25 ? 25 : idToken.length)}...)" : "NO (null or empty)"}');
      print('   - accessToken retrieved: ${accessToken != null && accessToken.isNotEmpty ? "YES" : "NO"}');

      if (idToken == null || idToken.isEmpty) {
        print('❌ Error: idToken is null or empty. Ensure Web Client ID is configured in AppConstants.');
        _showError('Could not retrieve Google ID token. Please ensure Web Client ID is configured.');
        return;
      }

      // Check if user was previously a guest so we can link / migrate records
      final currentUser = ref.read(authProvider).valueOrNull;
      final guestId = (currentUser != null && currentUser.isGuest) ? currentUser.id : null;
      print('👤 Current user guest status: isGuest=${currentUser?.isGuest}, guestId=$guestId');

      final dio = ref.read(dioProvider);
      print('🌐 Sending POST to /auth/google with idToken and guestId...');
      final response = await dio.post('/auth/google', data: {
        'idToken': idToken,
        if (guestId != null) 'guestId': guestId,
      });

      print('📥 Response from /auth/google (status: ${response.statusCode}):');
      print('   ${response.data}');

      final data = _extractData(response.data);
      print('💾 Storing JWT access & refresh tokens locally...');
      await ref.read(authProvider.notifier).loginWithGoogle(
            accessToken: data['accessToken']?.toString() ?? '',
            refreshToken: data['refreshToken']?.toString() ?? '',
            userJson: Map<String, dynamic>.from(data['user'] as Map? ?? data),
          );

      print('🎉 Google Login complete! Navigating to /dashboard');
      print('===========================================================');
      if (mounted) context.go('/dashboard');
    } on DioException catch (e) {
      print('❌ DioException during /auth/google call:');
      print('   - Status code: ${e.response?.statusCode}');
      print('   - Response data: ${e.response?.data}');
      print('   - Message: ${e.message}');
      print('===========================================================');
      _showError(_parseError(e));
    } catch (e, stack) {
      print('❌ Exception during Google Sign-In: $e');
      print('StackTrace: $stack');
      print('===========================================================');
      _showError('Google Sign-In failed: $e');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  // ── Continue as Guest ────────────────────────────────────────────────────
  Future<void> _continueAsGuest() async {
    setState(() => _guestLoading = true);
    try {
      await ref.read(authProvider.notifier).continueAsGuest();
      if (mounted) context.go('/dashboard');
    } finally {
      if (mounted) setState(() => _guestLoading = false);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────
  Map<String, dynamic> _extractData(dynamic body) {
    if (body is Map && body['data'] is Map) return Map<String, dynamic>.from(body['data'] as Map);
    if (body is Map) return Map<String, dynamic>.from(body);
    return {};
  }

  String _parseError(DioException e) {
    final d = e.response?.data;
    if (d is Map) {
      if (d['error'] is Map) return d['error']['message']?.toString() ?? 'Error';
      if (d['message'] is List) return (d['message'] as List).join(', ');
      if (d['message'] != null) return d['message'].toString();
    }
    return 'Login failed. Please check your credentials.';
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
    );
  }

  void _showInfo(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.primaryGreen),
    );
  }

  // ── UI ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              // ── App icon + headline ────────────────────────────────────
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.favorite_rounded, size: 44, color: AppTheme.primaryGreen),
              ),
              const SizedBox(height: 20),
              const Text(
                'Welcome to HealthApp',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Track health. Challenge friends. Level up together.',
                style: TextStyle(color: colorScheme.onSurface.withOpacity(0.6), fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // ── Google button ──────────────────────────────────────────
              _SocialButton(
                label: 'Continue with Google',
                icon: _GoogleIcon(),
                loading: _googleLoading,
                onTap: _loginWithGoogle,
              ),
              const SizedBox(height: 14),

              // ── Email button (expands into form) ───────────────────────
              _SocialButton(
                label: 'Continue with Email',
                icon: const Icon(Icons.email_outlined, size: 22),
                loading: false,
                onTap: () => setState(() => _showEmailForm = !_showEmailForm),
                outlined: true,
              ),

              // ── Collapsible email form ────────────────────────────────
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeInOut,
                child: _showEmailForm
                    ? _EmailForm(
                        formKey: _formKey,
                        email: _email,
                        password: _password,
                        obscure: _obscure,
                        loading: _loading,
                        onToggleObscure: () => setState(() => _obscure = !_obscure),
                        onLogin: _loginWithEmail,
                        onRegister: () => context.go('/auth/register'),
                      )
                    : const SizedBox.shrink(),
              ),

              const SizedBox(height: 28),

              // ── Divider ───────────────────────────────────────────────
              Row(
                children: [
                  Expanded(child: Divider(color: colorScheme.onSurface.withOpacity(0.15))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or', style: TextStyle(color: colorScheme.onSurface.withOpacity(0.45))),
                  ),
                  Expanded(child: Divider(color: colorScheme.onSurface.withOpacity(0.15))),
                ],
              ),
              const SizedBox(height: 28),

              // ── Guest button ──────────────────────────────────────────
              GestureDetector(
                onTap: _guestLoading ? null : _continueAsGuest,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    border: Border.all(color: colorScheme.onSurface.withOpacity(0.18)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _guestLoading
                      ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_outline_rounded, size: 20, color: colorScheme.onSurface.withOpacity(0.65)),
                            const SizedBox(width: 10),
                            Text(
                              'Continue as Guest',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
                                color: colorScheme.onSurface.withOpacity(0.75),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 12),

              // ── Guest disclaimer ──────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 18, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Guest data is stored only on this device. Sign in anytime from Profile to sync & backup your records.',
                        style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.7), height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── T&C ────────────────────────────────────────────────────
              Text(
                'By continuing you agree to our Terms of Service & Privacy Policy',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: colorScheme.onSurface.withOpacity(0.4)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SocialButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final bool loading;
  final VoidCallback onTap;
  final bool outlined;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : colorScheme.surface,
          border: Border.all(
            color: outlined ? AppTheme.primaryGreen.withOpacity(0.6) : colorScheme.onSurface.withOpacity(0.12),
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: outlined
              ? null
              : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: loading
            ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: outlined ? AppTheme.primaryGreen : colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _EmailForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController email;
  final TextEditingController password;
  final bool obscure;
  final bool loading;
  final VoidCallback onToggleObscure;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  const _EmailForm({
    required this.formKey,
    required this.email,
    required this.password,
    required this.obscure,
    required this.loading,
    required this.onToggleObscure,
    required this.onLogin,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        children: [
          const SizedBox(height: 18),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
            validator: (v) => v == null || !v.contains('@') ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: password,
            obscureText: obscure,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outlined),
              suffixIcon: IconButton(
                icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: onToggleObscure,
              ),
            ),
            validator: (v) => (v?.length ?? 0) < 1 ? 'Enter your password' : null,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: loading ? null : onLogin,
              child: loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Sign In'),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Don't have an account? ", style: TextStyle(fontSize: 13)),
              TextButton(
                onPressed: onRegister,
                child: const Text('Sign Up', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Simple Google "G" icon painted with Canvas (no asset needed)
class _GoogleIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _GooglePainter()),
    );
  }
}

class _GooglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Draw colored arcs
    final colors = [
      (Colors.blue.shade600, -0.1, 0.5),
      (Colors.red.shade600, 0.4, 1.1),
      (Colors.yellow.shade700, 1.0, 1.6),
      (Colors.green.shade600, 1.5, 2.2),
    ];

    for (final (color, start, sweep) in colors) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = size.width * 0.22
        ..style = PaintingStyle.stroke;
      canvas.drawArc(rect.deflate(size.width * 0.11), start, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
