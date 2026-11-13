// Core user model — works for both Guest and Authenticated users
enum AuthMode { guest, google, email, apple }

class AppUser {
  final String id; // local UUID for guest, server UUID for logged-in
  final String name;
  final String? email;
  final String? avatarUrl;
  final AuthMode authMode;
  final bool isGuest;
  final String? accessToken;
  final String? refreshToken;

  const AppUser({
    required this.id,
    required this.name,
    this.email,
    this.avatarUrl,
    required this.authMode,
    this.isGuest = false,
    this.accessToken,
    this.refreshToken,
  });

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    String? avatarUrl,
    AuthMode? authMode,
    bool? isGuest,
    String? accessToken,
    String? refreshToken,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      authMode: authMode ?? this.authMode,
      isGuest: isGuest ?? this.isGuest,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'avatarUrl': avatarUrl,
        'authMode': authMode.name,
        'isGuest': isGuest,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        authMode: AuthMode.values.firstWhere(
          (e) => e.name == json['authMode'],
          orElse: () => AuthMode.guest,
        ),
        isGuest: json['isGuest'] as bool? ?? false,
        accessToken: json['accessToken'] as String?,
        refreshToken: json['refreshToken'] as String?,
      );

  /// Guest user — no account, data lives only on device
  factory AppUser.guest() => AppUser(
        id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
        name: 'Guest',
        authMode: AuthMode.guest,
        isGuest: true,
      );
}
