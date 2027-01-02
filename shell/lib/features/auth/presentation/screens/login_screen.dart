import 'package:eigen_shell/features/auth/presentation/widgets/email_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/shared/widgets/brand_mark.dart';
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
    return Scaffold(
      body: SafeArea(
        child: ConstrainedContentPane(
          maxWidth: 480,
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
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

                // Welcome text
                Text(
                  'Welcome to $appName',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),

                Text(
                  'Sign in to continue',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                Card(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Get Started',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),

                        if (engine.googleClientId.isNotEmpty)
                          const GoogleSignInButton(),
                        if (engine.emailOtpEnabled)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.email_outlined),
                              label: const Text("Continue with email"),
                              onPressed:
                                  ref.watch(authControllerProvider).isLoading
                                  ? null
                                  : () => showEmailSignIn(context),
                            ),
                          ),
                        const PlayAsGuestButton(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Terms and privacy are real links when the app host exists.
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'By signing in, you agree to our ',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    _LegalLink(
                      label: 'Terms of Service',
                      uri: legalPageUrl('/terms', appHost: appHost),
                    ),
                    Text(
                      ' and ',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    _LegalLink(
                      label: 'Privacy Policy',
                      uri: legalPageUrl('/privacy', appHost: appHost),
                    ),
                    Text(
                      '.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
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
  const PlayAsGuestButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(
      authControllerProvider.select((state) => state.isLoading),
    );

    return TextButton(
      onPressed: isLoading
          ? null
          : () => ref.read(authControllerProvider.notifier).signInAnonymously(),
      child: const Text('Play as guest'),
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.uri});

  final String label;
  final Uri? uri;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: uri == null
          ? Theme.of(context).colorScheme.onSurfaceVariant
          : Theme.of(context).colorScheme.primary,
      decoration: uri == null ? null : TextDecoration.underline,
      decorationColor: Theme.of(context).colorScheme.primary,
    );
    if (uri == null) return Text(label, style: style);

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
            padding: const EdgeInsets.symmetric(horizontal: 2),
          ),
          child: Text(label, style: style),
        ),
      ),
    );
  }
}
