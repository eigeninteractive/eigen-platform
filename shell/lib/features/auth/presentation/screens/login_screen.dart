import 'package:eigen_shell/features/auth/presentation/widgets/email_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/shared/widgets/brand_mark.dart';
import 'package:eigen_shell/shared/widgets/busy_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/core/utils/deep_links.dart';
import 'package:eigen_shell/features/auth/providers/auth_controller.dart';
import 'package:eigen_shell/features/auth/presentation/widgets/branded_google_button.dart';
import 'package:url_launcher/link.dart';

/// Sign-in choices enabled by the game operator.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final engine = config.engine;
    ref.listen(authControllerProvider, (_, next) {
      next.whenOrNull(
        error: (error, _) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(humanize(error))));
        },
      );
    });

    final appName = config.branding.appName;
    final appHost = engine.appHost;
    final guestOnly = engine.googleClientId.isEmpty && !engine.emailOtpEnabled;
    return Scaffold(
      body: SafeArea(
        child: ConstrainedContentPane(
          maxWidth: 480,
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (config.branding.logoBuilder case final logo?)
                  BrandMark(logo, size: 80)
                else
                  Icon(
                    Icons.games_outlined,
                    size: 80,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                const SizedBox(height: 24),

                Text(
                  'Welcome to $appName',
                  style: Theme.of(context).textTheme.headlineMediumEmphasized,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                if (engine.googleClientId.isNotEmpty)
                  const Center(
                    child: SizedBox(width: 180, child: GoogleSignInButton()),
                  ),
                if (engine.emailOtpEnabled)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: FilledButton.tonalIcon(
                        icon: const Icon(Icons.email_outlined),
                        label: const Text('Continue with email'),
                        onPressed: ref.watch(authControllerProvider).isLoading
                            ? null
                            : () => showEmailSignIn(context),
                      ),
                    ),
                  ),
                PlayAsGuestButton(primary: guestOnly),
                if (appHost != null) ...[
                  const SizedBox(height: 24),
                  Text(
                    'By continuing, you agree to our',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      _LegalLink(
                        label: 'Terms of Service',
                        uri: legalPageUrl('/terms', appHost: appHost)!,
                      ),
                      _LegalLink(
                        label: 'Privacy Policy',
                        uri: legalPageUrl('/privacy', appHost: appHost)!,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Google Sign-In button that crossfades to a spinner while signing in.
class GoogleSignInButton extends ConsumerWidget {
  const GoogleSignInButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(
      authControllerProvider.select((state) => state.isLoading),
    );

    return BrandedGoogleButton(
      isLoading: isLoading,
      onPressed: isLoading
          ? null
          : () => ref.read(authControllerProvider.notifier).signInWithGoogle(),
    );
  }
}

/// Lets a visitor try the app without an account by starting an anonymous
/// (guest) session. Disabled while any auth operation is in flight.
class PlayAsGuestButton extends ConsumerWidget {
  const PlayAsGuestButton({super.key, required this.primary});

  final bool primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(
      authControllerProvider.select((state) => state.isLoading),
    );

    final signIn = isLoading
        ? null
        : () => ref.read(authControllerProvider.notifier).signInAnonymously();
    const label = Text('Play as guest');
    if (!primary) {
      return Center(
        child: TextButton(onPressed: signIn, child: label),
      );
    }
    return FilledButton(
      style: const ButtonStyle(sizeVariant: ButtonSizeVariant.medium),
      onPressed: signIn,
      child: isLoading ? const BusyIndicator() : label,
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.uri});

  final String label;
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    return Link(
      uri: uri,
      target: LinkTarget.blank,
      builder: (context, followLink) => Semantics(
        link: true,
        linkUrl: uri,
        label: label,
        enabled: followLink != null,
        onTap: followLink,
        excludeSemantics: true,
        child: TextButton(
          onPressed: followLink,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
