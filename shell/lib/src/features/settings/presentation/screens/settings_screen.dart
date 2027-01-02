import 'package:eigen_shell/src/features/auth/presentation/widgets/branded_google_button.dart';
import 'package:eigen_shell/src/features/auth/presentation/widgets/email_sign_in.dart';
import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/src/shared/widgets/busy_indicator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/core/theme/theme_provider.dart';
import 'package:eigen_shell/src/core/utils/deep_links.dart';
import 'package:eigen_shell/src/core/utils/package_info_provider.dart';
import 'package:eigen_shell/src/features/auth/providers/auth_controller.dart';
import 'package:eigen_shell/src/shared/widgets/made_by_credit.dart';
import 'package:url_launcher/link.dart';

/// Settings screen with navigation to profile and app settings.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(appConfigProvider).engine;
    final appHost = engine.appHost;
    final gameplay = ref.watch(currentGameModuleProvider).settingsBuilder;

    return ConstrainedContentPane(
      maxWidth: 720,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // Profile Section
          const _SectionHeader(title: 'Account'),
          if (engine.canRegister && ref.watch(isAnonymousProvider))
            _UpgradeAccountCard(engine),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: const _ProfileAvatarLeading(),
              title: const Text('Edit Profile'),
              subtitle: const Text('Update your profile details'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/settings/profile'),
            ),
          ),
          const SizedBox(height: 16),

          // Preferences Section
          const _SectionHeader(title: 'Preferences'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                _ThemeSelector(),
                const Divider(height: 1),
                const _NotificationsSection(),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (gameplay != null) ...[
            const _SectionHeader(title: 'Gameplay'),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Builder(builder: gameplay),
            ),
            const SizedBox(height: 16),
          ],

          // About Section
          const _SectionHeader(title: 'About'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                const _AppVersionTile(),
                if (appHost != null) ...[
                  const Divider(height: 1),
                  _LegalListTile(
                    uri: legalPageUrl('/terms', appHost: appHost)!,
                    icon: Icons.description_outlined,
                    label: 'Terms of Service',
                  ),
                  const Divider(height: 1),
                  _LegalListTile(
                    uri: legalPageUrl('/privacy', appHost: appHost)!,
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy Policy',
                  ),
                  const Divider(height: 1),
                  _LegalListTile(
                    uri: legalPageUrl('/support', appHost: appHost)!,
                    icon: Icons.help_outline,
                    label: 'Support',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 32),

          const _DeleteAccountTile(),

          const SizedBox(height: 32),

          const MadeByCredit(),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Notification settings section. Shows permission status and per-category
/// descriptions when enabled; prompts to enable or open Settings when not.
class _NotificationsSection extends ConsumerWidget {
  const _NotificationsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusAsync = ref.watch(notificationPermissionStatusProvider);

    return statusAsync.when(
      loading: () => ListTile(
        leading: Icon(
          Icons.notifications_outlined,
          color: colorScheme.onSurfaceVariant,
        ),
        title: const Text('Notifications'),
        subtitle: const LinearProgressIndicator(),
      ),
      error: (_, _) => ListTile(
        leading: Icon(
          Icons.notifications_outlined,
          color: colorScheme.onSurfaceVariant,
        ),
        title: const Text('Notifications'),
        subtitle: const Text('Could not check permission status'),
      ),
      data: (status) => switch (status) {
        NotificationPermissionState.unavailable => const _UnavailableTile(),
        NotificationPermissionState.promptable => const _NotDeterminedTile(),
        NotificationPermissionState.enabled => const _EnabledSection(),
        NotificationPermissionState.blocked => const _DeniedTile(),
      },
    );
  }
}

/// Shown when this browser lacks Web Push support.
class _UnavailableTile extends StatelessWidget {
  const _UnavailableTile();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        Icons.notifications_off_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      title: const Text('Notifications'),
      subtitle: const Text('Notifications aren’t available here'),
    );
  }
}

/// Shown when notifications are granted. Lists the categories so the
/// user knows what each channel controls; a link opens system settings for
/// per-channel management (Android) or the app settings page (iOS).
class _EnabledSection extends StatelessWidget {
  const _EnabledSection();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        ListTile(
          leading: Icon(
            Icons.notifications_active_outlined,
            color: colorScheme.primary,
          ),
          title: const Text('Notifications'),
          subtitle: Text(
            kIsWeb ? 'Enabled in this browser' : 'Tap to manage in Settings',
          ),
          trailing: kIsWeb ? null : const Icon(Icons.chevron_right, size: 18),
          onTap: kIsWeb
              ? null
              : () => AppSettings.openAppSettings(
                  type: AppSettingsType.notification,
                ),
        ),
        const Divider(height: 1, indent: 56),
        const _CategoryRow(
          icon: Icons.sports_esports_outlined,
          label: 'Your Turn',
          description: 'When it\'s your move in a game',
        ),
        const _CategoryRow(
          icon: Icons.emoji_events_outlined,
          label: 'Game Updates',
          description: 'When a game starts or finishes',
        ),
        const _CategoryRow(
          icon: Icons.group_add_outlined,
          label: 'Game Invites',
          description: 'When a friend starts a game for you',
        ),
        const _CategoryRow(
          icon: Icons.people_outline,
          label: 'Social & Friends',
          description: 'Friend requests and accepts',
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Shown when the user has explicitly denied notifications.
class _DeniedTile extends StatelessWidget {
  const _DeniedTile();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        Icons.notifications_off_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      title: const Text('Notifications'),
      subtitle: Text(
        kIsWeb
            ? 'Blocked: enable notifications in this site’s browser settings'
            : 'Disabled: tap to open Settings',
      ),
      trailing: kIsWeb ? null : const Icon(Icons.open_in_new, size: 18),
      onTap: kIsWeb
          ? null
          : () =>
                AppSettings.openAppSettings(type: AppSettingsType.notification),
    );
  }
}

/// Shown when the user has not yet been asked for permission.
class _NotDeterminedTile extends ConsumerStatefulWidget {
  const _NotDeterminedTile();

  @override
  ConsumerState<_NotDeterminedTile> createState() => _NotDeterminedTileState();
}

class _NotDeterminedTileState extends ConsumerState<_NotDeterminedTile> {
  bool _requesting = false;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        Icons.notifications_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      title: const Text('Notifications'),
      subtitle: const Text('Stay updated with game alerts'),
      trailing: FilledButton.tonal(
        onPressed: _requesting ? null : _requestPermission,
        child: _requesting
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Enable'),
      ),
    );
  }

  Future<void> _requestPermission() async {
    setState(() => _requesting = true);
    try {
      final state = await ref
          .read(notificationServiceProvider)
          .requestPermission();
      if (!mounted) return;
      switch (state) {
        case NotificationPermissionState.blocked:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notifications weren’t enabled.')),
          );
        case NotificationPermissionState.unavailable:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Notifications aren’t available here.'),
            ),
          );
        case NotificationPermissionState.promptable ||
            NotificationPermissionState.enabled:
          break;
      }
    } on NotificationRegistrationException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Permission was granted, but notification setup didn’t finish. '
            'We’ll retry automatically.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not enable notifications. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        ref.invalidate(notificationPermissionStatusProvider);
        setState(() => _requesting = false);
      }
    }
  }
}

/// A single notification category row displayed when notifications are enabled.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.icon,
    required this.label,
    required this.description,
  });

  final IconData icon;
  final String label;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          const SizedBox(width: 40),
          Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppVersionTile extends ConsumerWidget {
  const _AppVersionTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final infoAsync = ref.watch(packageInfoProvider);

    return ListTile(
      leading: Icon(Icons.info_outline, color: colorScheme.onSurfaceVariant),
      title: const Text('App Version'),
      subtitle: infoAsync.when(
        data: (info) => Text(info.version),
        loading: () => const Text('...'),
        error: (_, _) => const Text('Unknown'),
      ),
    );
  }
}

/// Theme selector widget with Material 3 SegmentedButton.
class _ThemeSelector extends ConsumerWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeAsync = ref.watch(themeControllerProvider);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.palette_outlined,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Text('Theme', style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
          const SizedBox(height: 12),
          themeAsync.when(
            data: (currentTheme) => AdaptiveSingleChoice<ThemeMode>(
              choices: const [
                AdaptiveChoice(
                  value: ThemeMode.light,
                  icon: Icons.light_mode_outlined,
                  label: 'Light',
                ),
                AdaptiveChoice(
                  value: ThemeMode.system,
                  icon: Icons.brightness_auto_outlined,
                  label: 'System',
                ),
                AdaptiveChoice(
                  value: ThemeMode.dark,
                  icon: Icons.dark_mode_outlined,
                  label: 'Dark',
                ),
              ],
              value: currentTheme,
              minimumSegmentWidth: 104,
              onChanged: (theme) {
                ref.read(themeControllerProvider.notifier).setTheme(theme);
              },
            ),
            loading: () => const Center(
              child: SizedBox(height: 48, child: BusyIndicator()),
            ),
            error: (_, _) => const Text('Failed to load theme preference'),
          ),
        ],
      ),
    );
  }
}

/// Offers the configured sign-in methods for saving guest progress.
class _UpgradeAccountCard extends ConsumerWidget {
  const _UpgradeAccountCard(this.engine);

  final EngineConfig engine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final onContainer = colorScheme.onPrimaryContainer;

    final isLoading = ref.watch(
      authControllerProvider.select((state) => state.isLoading),
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_circle, color: onContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Save your progress',
                    style: textTheme.titleMedium?.copyWith(color: onContainer),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Link your guest account to keep your games and unlock rated '
              'games and social features.',
              style: textTheme.bodyMedium?.copyWith(color: onContainer),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.schedule_outlined, size: 18, color: onContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Inactive guest accounts may be deleted.',
                    style: textTheme.bodySmall?.copyWith(color: onContainer),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (engine.googleClientId.isNotEmpty)
                  BrandedGoogleButton(
                    isLoading: isLoading,
                    onPressed: () => _upgrade(context, ref),
                  ),
                if (engine.emailOtpEnabled)
                  FilledButton(
                    onPressed: isLoading
                        ? null
                        : () => _upgrade(context, ref, email: true),
                    child: const Text('Continue with email'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _upgrade(
    BuildContext context,
    WidgetRef ref, {
    bool email = false,
  }) async {
    // Capture before the await, since on success this card is removed from the tree
    // (isAnonymous flips false), but the messenger ancestor survives.
    final messenger = ScaffoldMessenger.of(context);
    try {
      final outcome = email
          ? await showEmailSignIn(context)
          : (await ref.read(authControllerProvider.notifier).signInWithGoogle())
                .requireValue;
      switch (outcome) {
        case AuthSignInResult.cancelled:
          return;
        case AuthSignInResult.signedIn:
          messenger.showSnackBar(
            const SnackBar(
              content: Text('Account created. Your games are saved.'),
            ),
          );
        case AuthSignInResult.existingAccount:
          if (!context.mounted) return;
          final auth = ref.read(authServiceProvider);
          final shouldSwitch = await showExistingAccountSwitchDialog(context);
          if (!shouldSwitch || !context.mounted) {
            auth.cancelExistingAccountSwitch();
            return;
          }
          await ref.read(authControllerProvider.notifier).switchToExisting();
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Signed in to your existing account. Guest progress wasn\'t '
                'transferred.',
              ),
            ),
          );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not create account: ${humanize(e)}')),
      );
    }
  }
}

/// Confirms the destructive half of a guest-to-existing-account transition.
///
/// Kept as a separate function so the behavior is directly widget-testable and
/// every caller presents the same warning before guest progress is abandoned.
@visibleForTesting
Future<bool> showExistingAccountSwitchDialog(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('Sign in to your existing account?'),
          content: const Text(
            'That account already exists. You can sign in to it, but '
            'your guest games cannot be transferred.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep playing as guest'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Sign in'),
            ),
          ],
        ),
      ) ??
      false;
}

class _DeleteAccountTile extends StatelessWidget {
  const _DeleteAccountTile();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Icon(Icons.delete_forever_outlined, color: colorScheme.error),
        title: Text(
          'Delete Account',
          style: TextStyle(color: colorScheme.error),
        ),
        trailing: Icon(Icons.chevron_right, color: colorScheme.error),
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => const _DeleteAccountDialog(),
        ),
      ),
    );
  }
}

/// Confirmation dialog for account deletion.
class _DeleteAccountDialog extends ConsumerStatefulWidget {
  const _DeleteAccountDialog();

  @override
  ConsumerState<_DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<_DeleteAccountDialog> {
  bool _deleting = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      scrollable: true,
      title: const Text('Delete account?'),
      content: const Text(
        'This permanently deletes your account, all your games, and your '
        'ratings. This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          ),
          onPressed: _deleting ? null : _deleteAccount,
          child: _deleting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Delete account'),
        ),
      ],
    );
  }

  Future<void> _deleteAccount() async {
    setState(() => _deleting = true);

    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete account: $e')));
    }
  }
}

class _LegalListTile extends StatelessWidget {
  const _LegalListTile({
    required this.uri,
    required this.icon,
    required this.label,
  });

  final Uri uri;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Link(
      uri: uri,
      target: LinkTarget.blank,
      builder: (context, followLink) => ListTile(
        leading: Icon(
          icon,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        title: Text(label),
        trailing: const Icon(Icons.open_in_new, size: 18),
        onTap: followLink,
      ),
    );
  }
}

/// Shows the current user's profile avatar, falling back to a generic icon.
class _ProfileAvatarLeading extends ConsumerWidget {
  const _ProfileAvatarLeading();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final fallback = CircleAvatar(
      backgroundColor: colorScheme.primaryContainer,
      child: Icon(Icons.person_outline, color: colorScheme.onPrimaryContainer),
    );

    final currentUser = ref.watch(currentUserProvider);
    if (currentUser == null) return fallback;

    return ref
        .watch(playerIdentityProvider(id: currentUser.id))
        .when(
          data: (player) => player == null
              ? fallback
              : PlayerAvatar(avatarUrl: player.avatarUrl, radius: 20),
          loading: () => fallback,
          error: (_, _) => fallback,
        );
  }
}

/// Section header widget for settings groups.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
