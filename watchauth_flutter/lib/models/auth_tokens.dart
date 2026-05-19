class AuthTokens {
  AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  static AuthTokens? tryParse(Map<String, dynamic> json) {
    final a = json['accessToken'];
    final r = json['refreshToken'];
    if (a is String && a.isNotEmpty && r is String && r.isNotEmpty) {
      return AuthTokens(accessToken: a, refreshToken: r);
    }
    return null;
  }
}

