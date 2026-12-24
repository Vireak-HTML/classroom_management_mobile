import '../../core/api/api_service.dart';

extension AuthApi on ApiService {
  Future<void> forgotPassword(String email) async {
    await post('/v1/auth/forgot-password', body: {'email': email});
  }

  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String email,
    required String password,
    required String confirmPassword,
    required bool invite,
  }) async {
    return await post('/v1/auth/reset-password', body: {
      'token': token,
      'email': email,
      'password': password,
      'password_confirmation': confirmPassword,
      'invite': invite,
    }) as Map<String, dynamic>;
  }

  /// Returns the key to enter in the authenticator app.
  Future<String> startTwoStep(String password) async =>
      (await post('/v1/account/two-factor', body: {'password': password}))['secret'] as String;

  /// Turns it on and returns the backup codes.
  Future<List<String>> confirmTwoStep(String code) async {
    final data = await post('/v1/account/two-factor/confirm', body: {'code': code});
    currentUser = {...?currentUser, 'two_factor_enabled': true, 'two_factor_setup_required': false};
    return (data['backup_codes'] as List).cast<String>();
  }

  Future<List<String>> newBackupCodes(String code) async =>
      ((await post('/v1/account/two-factor/backup-codes', body: {'code': code}))['backup_codes'] as List).cast<String>();

  Future<void> turnOffTwoStep(String code) async {
    await post('/v1/account/two-factor/turn-off', body: {'code': code});
    currentUser = {...?currentUser, 'two_factor_enabled': false};
  }
}
