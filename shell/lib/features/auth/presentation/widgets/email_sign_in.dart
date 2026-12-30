import 'dart:async';

import 'package:dio/dio.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/features/auth/providers/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Reuse the same challenge when signing in and when saving guest progress.
Future<AuthUpgradeResult> showEmailSignIn(BuildContext context) async =>
    await showDialog<AuthUpgradeResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _EmailChallenge(),
    ) ??
    AuthUpgradeResult.cancelled;

class _EmailChallenge extends ConsumerStatefulWidget {
  const _EmailChallenge();
  @override
  ConsumerState<_EmailChallenge> createState() => _EmailChallengeState();
}

class _EmailChallengeState extends ConsumerState<_EmailChallenge> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _error;
  Timer? _timer;
  int _wait = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit({bool resend = false}) async {
    if (_busy) return;
    final email = _email.text.trim();
    final verify = _sent && !resend;
    if (!email.contains('@') ||
        verify && !RegExp(r'^\d{6}$').hasMatch(_code.text.trim())) {
      setState(
        () => _error = verify
            ? 'Enter all six digits.'
            : 'Enter your email address.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (verify) {
        final outcome = await ref
            .read(authControllerProvider.notifier)
            .verifyCode(email, _code.text.trim());
        if (mounted) Navigator.pop(context, outcome);
        return;
      }
      await ref.read(authServiceProvider).sendCode(email);
      if (!mounted) return;
      _sent = true;
      _code.clear();
      _wait = 30;
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _wait--);
        if (_wait == 0) timer.cancel();
      });
    } catch (error) {
      _error = error is DioException && error.response?.statusCode == 429
          ? 'Please wait before trying again.'
          : verify
          ? 'Check your code or request a new one.'
          : 'Could not send a code. Check your address and connection.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: Text(_sent ? 'Check your email' : 'Continue with email'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_sent) ...[
            Text(
              'We sent a code to ${_email.text.trim()}. It expires in 5 minutes.',
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            key: ValueKey(_sent),
            controller: _sent ? _code : _email,
            autofocus: true,
            enabled: !_busy,
            keyboardType: _sent
                ? TextInputType.number
                : TextInputType.emailAddress,
            autofillHints: [
              _sent ? AutofillHints.oneTimeCode : AutofillHints.email,
            ],
            decoration: InputDecoration(
              labelText: _sent ? '6-digit code' : 'Email address',
              errorText: _error,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (_sent)
            TextButton(
              onPressed: _busy || _wait > 0
                  ? null
                  : () => _submit(resend: true),
              child: Text(_wait > 0 ? 'Resend in ${_wait}s' : 'Resend code'),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : () => _submit(),
          child: Text(
            _busy
                ? 'Please wait…'
                : _sent
                ? 'Verify'
                : 'Send code',
          ),
        ),
      ],
    ),
  );
}
