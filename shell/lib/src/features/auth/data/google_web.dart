import 'package:eigen_flutter/shell_support.dart';
import 'package:web/web.dart' as web;

/// Open synchronously while the browser still has user activation. No
/// credential travels through the opener or a redirect URL.
Future<Map<String, dynamic>?> googleSignIn(
  String clientId,
  Future<Map<String, dynamic>> Function(Map<String, dynamic>) submit,
) async {
  final popup = web.window.open(
    'about:blank',
    '_blank',
    'popup,width=500,height=680',
  );
  if (popup == null) throw const AuthWindowBlockedException();
  try {
    final result = await submit({});
    if (popup.closed) return null;
    popup.location.href = result['url'] as String;
    final deadline = DateTime.now().add(const Duration(minutes: 5));
    while (!popup.closed && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    return result;
  } finally {
    if (!popup.closed) popup.close();
  }
}
