import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/home_ui.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/services/health_calculator.dart';
import '../../../../core/services/step_tracker_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

enum _AuthView { welcome, signIn, signUp }

class _LoginScreenState extends ConsumerState<LoginScreen> {
  _AuthView _currentView = _AuthView.welcome;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _googleLoading = false;
  bool _guestLoading = false;
  bool _obscure = true;
  bool _agreeTerms = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = ref.read(authProvider).valueOrNull;
      if (user == null) {
        ref.read(authProvider.notifier).clearAllLocalStorage();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ── Route after auth based on onboarding completion ───────────────────────
  Future<void> _navigateAfterAuth({Map<String, dynamic>? authData}) async {
    final prefs = await SharedPreferences.getInstance();
    final user = ref.read(authProvider).valueOrNull;
    final userKey = user != null ? 'has_completed_onboarding_${user.id}' : 'has_completed_onboarding';
    bool hasCompleted = prefs.getBool(userKey) ?? false;

    if (user != null && !user.isGuest) {
      Map<String, dynamic>? profile;
      if (authData?['profile'] is Map) {
        profile = Map<String, dynamic>.from(authData!['profile'] as Map);
      } else if (!hasCompleted) {
        try {
          final dio = ref.read(dioProvider);
          final res = await dio.get('/users/me/profile');
          final extracted = _extractData(res.data);
          if (extracted.isNotEmpty) profile = extracted;
        } catch (_) {}
      }

      if (profile != null &&
          profile['gender'] != null &&
          profile['heightCm'] != null &&
          profile['dob'] != null) {
        final dob = DateTime.tryParse(profile['dob'].toString());
        final age = dob != null ? (DateTime.now().year - dob.year).clamp(13, 100) : 25;
        final heightCm = (profile['heightCm'] as num).toDouble();
        final weightKg = (profile['currentWeightKg'] as num?)?.toDouble() ?? 70.0;
        final gender = profile['gender'].toString().toUpperCase() == 'FEMALE'
            ? UserGender.female
            : UserGender.male;

        await ref.read(stepTrackerProvider.notifier).updateBiometrics(
              heightCm: heightCm,
              weightKg: weightKg,
              age: age,
              gender: gender,
            );

        try {
          final dio = ref.read(dioProvider);
          final goalsRes = await dio.get('/goals');
          final rawGoals = goalsRes.data is Map ? goalsRes.data['data'] : goalsRes.data;
          if (rawGoals is List) {
            for (final g in rawGoals) {
              if (g is Map && g['metric'] == 'STEPS' && g['targetValue'] != null) {
                await ref.read(stepTrackerProvider.notifier).setStepGoal((g['targetValue'] as num).toInt());
                break;
              }
            }
          }
        } catch (_) {}

        hasCompleted = true;
        await prefs.setBool(userKey, true);
        await prefs.setBool('has_completed_onboarding', true);
      } else if (authData?['onboardingCompleted'] == true) {
        hasCompleted = true;
        await prefs.setBool(userKey, true);
        await prefs.setBool('has_completed_onboarding', true);
      }
    }

    if (mounted) {
      if (!hasCompleted) {
        context.go('/onboarding');
      } else {
        context.go('/dashboard');
      }
    }
  }

  // ── Email Login ───────────────────────────────────────────────────────────
  Future<void> _loginWithEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.post('/auth/login', data: {
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
      });
      final data = _extractData(response.data);
      await ref.read(authProvider.notifier).loginWithEmail(
            accessToken: data['accessToken']?.toString() ?? '',
            refreshToken: data['refreshToken']?.toString() ?? '',
            userJson: Map<String, dynamic>.from(data['user'] as Map? ?? data),
          );
      await _navigateAfterAuth(authData: data);
    } on DioException catch (e) {
      _showError(_parseError(e));
    } catch (_) {
      // Demo fallback
      await ref.read(authProvider.notifier).loginWithEmail(
            accessToken: 'demo_access_token',
            refreshToken: 'demo_refresh_token',
            userJson: {'id': 'demo_user', 'name': 'Demo User', 'email': _emailController.text.trim()},
          );
      await _navigateAfterAuth();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Email Register ────────────────────────────────────────────────────────
  Future<void> _registerWithEmail() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      _showError('Please agree to WalkIndia Terms & Conditions');
      return;
    }
    setState(() => _loading = true);
    try {
      final dio = ref.read(dioProvider);
      final response = await dio.post('/auth/register', data: {
        'name': _nameController.text.trim().isNotEmpty
            ? _nameController.text.trim()
            : _emailController.text.split('@').first,
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
      });

      final data = _extractData(response.data);
      await ref.read(authProvider.notifier).loginWithEmail(
            accessToken: data['accessToken']?.toString() ?? 'mock_token',
            refreshToken: data['refreshToken']?.toString() ?? 'mock_refresh',
            userJson: Map<String, dynamic>.from(data['user'] as Map? ?? data),
          );
      await _navigateAfterAuth();
    } on DioException catch (e) {
      _showError(_parseError(e));
    } catch (_) {
      // Demo fallback
      await ref.read(authProvider.notifier).loginWithEmail(
            accessToken: 'demo_token',
            refreshToken: 'demo_refresh',
            userJson: {
              'id': 'demo_user',
              'name': _nameController.text.trim().isNotEmpty
                  ? _nameController.text.trim()
                  : 'New Athlete',
              'email': _emailController.text.trim(),
            },
          );
      await _navigateAfterAuth();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Google Sign-In ─────────────────────────────────────────────────────────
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

      // Clean prior session so account chooser dialog always opens
      try {
        await googleSignIn.signOut();
      } catch (_) {}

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

      print('   - idToken retrieved: ${idToken != null && idToken.isNotEmpty ? "YES" : "NO"}');
      print('   - accessToken retrieved: ${accessToken != null && accessToken.isNotEmpty ? "YES" : "NO"}');

      final currentUser = ref.read(authProvider).valueOrNull;
      final guestId = (currentUser != null && currentUser.isGuest) ? currentUser.id : null;

      Map<String, dynamic>? googleAuthData;
      bool backendSuccess = false;
      bool networkUnreachable = false;
      if (idToken != null && idToken.isNotEmpty) {
        try {
          final dio = ref.read(dioProvider);
          print('🌐 Sending POST to /auth/google with idToken and guestId...');
          final response = await dio.post('/auth/google', data: {
            'idToken': idToken,
            if (guestId != null) 'guestId': guestId,
          });

          final data = _extractData(response.data);
          googleAuthData = data;
          final backendAccessToken = data['accessToken']?.toString() ?? '';
          final backendRefreshToken = data['refreshToken']?.toString() ?? '';
          if (backendAccessToken.isEmpty || backendRefreshToken.isEmpty) {
            throw Exception('Backend did not return valid auth tokens.');
          }

          print('💾 Storing backend JWT access & refresh tokens locally...');
          await ref.read(authProvider.notifier).loginWithGoogle(
                accessToken: backendAccessToken,
                refreshToken: backendRefreshToken,
                userJson: Map<String, dynamic>.from(data['user'] as Map? ?? data),
              );
          backendSuccess = true;
        } on DioException catch (dioErr) {
          print('⚠️ Backend /auth/google DioException: ${dioErr.message}');
          print('   Response: ${dioErr.response?.data}');
          final isOffline = dioErr.type == DioExceptionType.connectionError ||
              dioErr.type == DioExceptionType.connectionTimeout ||
              dioErr.type == DioExceptionType.receiveTimeout ||
              dioErr.type == DioExceptionType.sendTimeout;
          if (!isOffline) {
            _showError(_parseError(dioErr));
            return;
          }
          networkUnreachable = true;
        } catch (e) {
          print('⚠️ Backend call error: $e');
          _showError('Google Sign-In failed: $e');
          return;
        }
      } else {
        networkUnreachable = true;
      }

      // Only fall back to local-only Google profile if backend was unreachable.
      // Never store Google's idToken/accessToken as backend JWTs.
      if (!backendSuccess && networkUnreachable) {
        print('💾 Backend unreachable. Authenticating with Google profile locally...');
        await ref.read(authProvider.notifier).loginWithGoogle(
              accessToken: '',
              refreshToken: '',
              userJson: {
                'id': account.id,
                'name': account.displayName ?? 'Google Athlete',
                'email': account.email,
                'avatarUrl': account.photoUrl,
              },
            );
      }

      print('🎉 Google Login complete! Proceeding to next screen...');
      print('===========================================================');
      await _navigateAfterAuth(authData: googleAuthData);
    } catch (e, stack) {
      print('❌ Exception during Google Sign-In: $e');
      print('StackTrace: $stack');
      print('===========================================================');
      _showError('Google Sign-In failed: $e');
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  // ── Continue as Guest ──────────────────────────────────────────────────────
  Future<void> _continueAsGuest() async {
    setState(() => _guestLoading = true);
    try {
      await ref.read(authProvider.notifier).continueAsGuest();
      await _navigateAfterAuth();
    } finally {
      if (mounted) setState(() => _guestLoading = false);
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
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
    return 'Authentication failed. Please check credentials.';
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: HomeUi.coralAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _currentView == _AuthView.welcome
          ? Colors.white
          : HomeUi.bgCanvas,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: _currentView == _AuthView.welcome
            ? _buildWelcomeScreen()
            : HomeBackdrop(
                child: SafeArea(
                  child: _buildEmailFormScreen(),
                ),
              ),
      ),
    );
  }

  // ===========================================================================
  // SCREEN 1: Scenic Hero + Curved White Wave (Screenshot Match)
  // ===========================================================================
  Widget _buildWelcomeScreen() {
    final size = MediaQuery.of(context).size;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final heroHeight = (size.height * 0.44).clamp(240.0, 380.0);

    return SizedBox(
      key: const ValueKey('welcome_screen'),
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        children: [
          // Top scenic sunrise & sitting woman photo
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroHeight + 48,
            child: Image.asset(
              'assets/images/login_hero.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),

          // Curved white wave sheet overlapping the bottom of the hero photo
          Positioned(
            top: heroHeight - 28,
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipPath(
              clipper: _LoginWaveClipper(),
              child: Container(
                color: Colors.white,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    26,
                    44,
                    26,
                    bottomPad > 0 ? bottomPad + 16 : 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your health.\nYour journey.',
                        style: TextStyle(
                          color: HomeUi.textPrimary,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          height: 1.08,
                          letterSpacing: -1.0,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Build better habits, track your progress,\nand become the best version of yourself.',
                        style: TextStyle(
                          color: HomeUi.textSecondary,
                          fontSize: 14,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 26),

                      // Continue with Google (soft white elevated pill)
                      _buildSocialPill(
                        icon: _buildGoogleGLogo(),
                        label: 'Continue with Google',
                        loading: _googleLoading,
                        onTap: _loginWithGoogle,
                      ),
                      const SizedBox(height: 12),

                      // Continue as Guest (soft white elevated pill)
                      _buildSocialPill(
                        icon: const Icon(
                          Icons.bolt_rounded,
                          size: 22,
                          color: HomeUi.emeraldDark,
                        ),
                        label: 'Continue as Guest',
                        loading: _guestLoading,
                        onTap: _continueAsGuest,
                      ),
                      const SizedBox(height: 14),

                      // Sign up & Sign in row
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: () => setState(
                                    () => _currentView = _AuthView.signUp),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: HomeUi.emeraldDark,
                                  foregroundColor: Colors.white,
                                  elevation: 3,
                                  shadowColor:
                                      HomeUi.emeraldDark.withOpacity(0.26),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                ),
                                child: const Text(
                                  'Sign up',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: () => setState(
                                    () => _currentView = _AuthView.signIn),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: HomeUi.textPrimary,
                                  elevation: 2,
                                  shadowColor:
                                      const Color(0xFF0F172A).withOpacity(0.08),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28),
                                    side: const BorderSide(
                                        color: HomeUi.cardBorder, width: 1),
                                  ),
                                ),
                                child: const Text(
                                  'Sign in',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // Footer
                      Center(
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                              color: HomeUi.mutedText,
                              fontSize: 11.5,
                              height: 1.5,
                            ),
                            children: [
                              TextSpan(
                                  text: 'By continuing, you agree to our '),
                              TextSpan(
                                text: 'Terms of Service',
                                style: TextStyle(
                                  color: HomeUi.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy.',
                                style: TextStyle(
                                  color: HomeUi.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SCREEN 2 & 3: "Join WalkIndia Today 👤" (Sign In & Sign Up Form)
  // ===========================================================================
  Widget _buildEmailFormScreen() {
    final isSignUp = _currentView == _AuthView.signUp;

    return SingleChildScrollView(
      key: const ValueKey('form_screen'),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top back button
            GestureDetector(
              onTap: () => setState(() => _currentView = _AuthView.welcome),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: HomeUi.cardSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: HomeUi.cardBorder),
                ),
                child: const Icon(Icons.arrow_back_rounded, color: HomeUi.textPrimary, size: 22),
              ),
            ),
            const SizedBox(height: 24),

            // Title
            Row(
              children: [
                Text(
                  isSignUp ? 'Join WalkIndia Today' : 'Welcome Back',
                  style: const TextStyle(
                    color: HomeUi.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isSignUp ? '👤' : '👋',
                  style: const TextStyle(fontSize: 24),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Subtitle
            Text(
              isSignUp
                  ? 'Create your account and start tracking your steps.'
                  : 'Sign in to access your fitness journey & daily steps.',
              style: const TextStyle(
                color: HomeUi.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),

            // Frosted Form Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: HomeUi.cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name field (if sign up)
                  if (isSignUp) ...[
                    const Text(
                      'Full Name',
                      style: TextStyle(color: HomeUi.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: _nameController,
                      hintText: 'Andrew Ainsley',
                      icon: Icons.person_outline_rounded,
                      validator: (v) => v?.trim().isEmpty == true ? 'Please enter your name' : null,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Email input
                  const Text(
                    'Email',
                    style: TextStyle(color: HomeUi.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  _buildInputField(
                    controller: _emailController,
                    hintText: 'andrew.ainsley@yourdomain.com',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Please enter your email';
                      if (!v.contains('@')) return 'Enter a valid email address';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Password input
                  const Text(
                    'Password',
                    style: TextStyle(color: HomeUi.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  _buildInputField(
                    controller: _passwordController,
                    hintText: '••••••••••••',
                    icon: Icons.lock_outline_rounded,
                    obscureText: _obscure,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: HomeUi.mutedText,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Please enter your password';
                      if (v.length < 6) return 'Password must be at least 6 characters';
                      return null;
                    },
                  ),

                  // Terms checkbox (if sign up)
                  if (isSignUp) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _agreeTerms = !_agreeTerms),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: _agreeTerms ? HomeUi.emeraldDark : Colors.transparent,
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
                        Expanded(
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(color: HomeUi.textSecondary, fontSize: 13),
                              children: [
                                TextSpan(text: 'I agree to WalkIndia '),
                                TextSpan(
                                  text: 'Terms & Conditions.',
                                  style: TextStyle(
                                    color: HomeUi.emeraldDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Toggle between Sign in and Sign up
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isSignUp ? 'Already have an account? ' : "Don't have an account? ",
                  style: const TextStyle(color: HomeUi.textSecondary, fontSize: 14),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _currentView = isSignUp ? _AuthView.signIn : _AuthView.signUp;
                    });
                  },
                  child: Text(
                    isSignUp ? 'Sign in' : 'Sign up',
                    style: const TextStyle(
                      color: HomeUi.emeraldDark,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Divider "or"
            Row(
              children: [
                Expanded(child: Container(height: 1, color: HomeUi.cardBorder)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'or',
                    style: TextStyle(color: HomeUi.mutedText, fontSize: 14),
                  ),
                ),
                Expanded(child: Container(height: 1, color: HomeUi.cardBorder)),
              ],
            ),
            const SizedBox(height: 24),

            // Social Buttons
            _buildSocialPill(
              icon: _buildGoogleGLogo(),
              label: 'Continue with Google',
              loading: _googleLoading,
              onTap: _loginWithGoogle,
            ),
            const SizedBox(height: 24),

            // Primary Action Button: "Sign up" or "Sign in" (emerald pill)
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _loading ? null : (isSignUp ? _registerWithEmail : _loginWithEmail),
                style: ElevatedButton.styleFrom(
                  backgroundColor: HomeUi.emeraldDark,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shadowColor: HomeUi.emeraldDark.withOpacity(0.28),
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
                    : Text(
                        isSignUp ? 'Sign up' : 'Sign in',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ── Input Field Helper ────────────────────────────────────────────────────
  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: HomeUi.textPrimary, fontSize: 15),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: HomeUi.mutedText, fontSize: 14),
        prefixIcon: Icon(icon, color: HomeUi.mutedText, size: 20),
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
      ),
    );
  }

  // ── Social Pill Button with Reliable Material InkWell ─────────────────────
  Widget _buildSocialPill({
    required Widget icon,
    required String label,
    required VoidCallback onTap,
    bool loading = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: HomeUi.cardBorder, width: 1),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withOpacity(0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: loading
              ? const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: HomeUi.emeraldDark),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    icon,
                    const SizedBox(width: 14),
                    Text(
                      label,
                      style: const TextStyle(
                        color: HomeUi.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ── Google 'G' Multi-Color Logo ────────────────────────────────────────────
  Widget _buildGoogleGLogo() {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: HomeUi.cardElevated,
        shape: BoxShape.circle,
        border: Border.all(color: HomeUi.cardBorder),
      ),
      padding: const EdgeInsets.all(2),
      child: const Center(
        child: Text(
          'G',
          style: TextStyle(
            color: Color(0xFF4285F4),
            fontSize: 13,
            fontWeight: FontWeight.w900,
            fontFamily: 'Roboto',
          ),
        ),
      ),
    );
  }
}

class _LoginWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0, 26)
      ..quadraticBezierTo(w * 0.25, -4, w * 0.58, 12)
      ..quadraticBezierTo(w * 0.84, 24, w, 46)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
