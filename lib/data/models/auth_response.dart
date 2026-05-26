class AuthResponse {
  final int statusCode;
  final String msg;
  final AuthData? data;
  final AuthError? error;

  AuthResponse({
    required this.statusCode,
    required this.msg,
    this.data,
    this.error,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    AuthData? data;
    AuthError? error;

    if (rawData is Map<String, dynamic>) {
      if (rawData.containsKey('access_token')) {
        data = AuthData.fromJson(rawData);
      } else if (rawData.containsKey('error')) {
        error = AuthError.fromJson(rawData);
      }
    }

    return AuthResponse(
      statusCode: json['statuscode'] ?? 0,
      msg: json['msg'] ?? '',
      data: data,
      error: error,
    );
  }

  bool get isSuccess => statusCode == 200 && data != null;
}

class AuthData {
  final String accessToken;
  final String tokenType;
  final int expiresIn;

  AuthData({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
  });

  factory AuthData.fromJson(Map<String, dynamic> json) {
    return AuthData(
      accessToken: json['access_token'] ?? '',
      tokenType: json['token_type'] ?? 'bearer',
      expiresIn: json['expires_in'] ?? 3600,
    );
  }
}

class AuthError {
  final String message;

  AuthError({required this.message});

  factory AuthError.fromJson(Map<String, dynamic> json) {
    return AuthError(message: json['error'] ?? 'Unknown error');
  }
}
