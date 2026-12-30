import 'package:google_sign_in/google_sign_in.dart';

Future<void>? _ready;

/// Exchange Google's Android credential at the same Worker as web sign-in.
Future<Map<String, dynamic>?> googleSignIn(
  String clientId,
  Future<Map<String, dynamic>> Function(Map<String, dynamic>) submit,
) async {
  final google = GoogleSignIn.instance;
  await (_ready ??= google.initialize(serverClientId: clientId));
  try {
    final account = await google.authenticate();
    return await submit({'idToken': account.authentication.idToken});
  } on GoogleSignInException catch (error) {
    if (error.code == GoogleSignInExceptionCode.canceled) return null;
    rethrow;
  }
}
