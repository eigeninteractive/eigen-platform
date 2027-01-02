import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/shared/widgets/brand_mark.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/core/updates/update_notifier.dart';
import 'package:eigen_shell/features/auth/providers/auth_controller.dart';
import 'package:eigen_shell/features/social/providers/social_providers.dart';

enum _ShellBranch {
  home('Home', Icon(Icons.home_outlined), Icon(Icons.home_rounded)),
  lobby('Lobby', Icon(Icons.groups_outlined), Icon(Icons.groups_rounded)),
  history('History', Icon(Icons.history_outlined), Icon(Icons.history_rounded)),
  social(
    'Social',
    _SocialDrawerIcon(selected: false),
    _SocialDrawerIcon(selected: true),
  ),
  about('About', Icon(Icons.info_outline), Icon(Icons.info_rounded)),
  settings(
    'Settings',
    Icon(Icons.settings_outlined),
    Icon(Icons.settings_rounded),
  );

  const _ShellBranch(this.label, this.icon, this.selectedIcon);

  final String label;
  final Widget icon;
  final Widget selectedIcon;
}

/// Shell scaffold that wraps all routes with persistent navigation.
class ShellScaffold extends ConsumerWidget {
  const ShellScaffold({required this.navigationShell, super.key});

  /// The navigation shell and container for the branch Navigators.
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(updateProvider, (_, next) {
      if (next == UpdateInstallStatus.downloadComplete) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('A new version is ready.'),
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'Restart',
              onPressed: () =>
                  ref.read(updateProvider.notifier).completeUpdate(),
            ),
          ),
        );
      }
    });
    final isOffline = ref.watch(isOfflineProvider);
    final isGuest = ref.watch(isAnonymousProvider);
    final index = navigationShell.currentIndex;
    final branch = _ShellBranch.values[index];
    final title = switch (branch) {
      _ShellBranch.home => ref.watch(appConfigProvider).branding.appName,
      _ShellBranch.lobby => 'Game Lobby',
      _ => branch.label,
    };

    Future<void> signOut() async {
      if (isGuest) {
        final engine = ref.read(appConfigProvider).engine;
        final canLink =
            engine.emailOtpEnabled || engine.googleClientId.isNotEmpty;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Leave your guest account?'),
            content: Text(
              canLink
                  ? 'You won’t be able to return to your guest games. Link an account in Settings first to keep them.'
                  : 'You won’t be able to return to your guest games after signing out.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Sign out'),
              ),
            ],
          ),
        );
        if (confirmed != true ||
            !context.mounted ||
            !ref.read(isAnonymousProvider)) {
          return;
        }
      }
      await ref.read(authControllerProvider.notifier).signOut();
      if (!context.mounted) return;
      if (ref.read(authControllerProvider).hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not sign out. Please try again.'),
          ),
        );
      }
    }

    void selectBranch(int i) {
      navigationShell.goBranch(i, initialLocation: i == index);
    }

    return AdaptiveLayoutBuilder(
      builder: (context, constraints, windowClass) {
        final compact = windowClass.isCompact;
        final expandedRail = windowClass.isAtLeastExpanded;
        final content = Column(
          children: [
            AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: isOffline
                  ? const _OfflineBanner()
                  : const SizedBox.shrink(),
            ),
            Expanded(child: SafeArea(child: navigationShell)),
          ],
        );

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: compact,
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          drawer: compact
              ? NavigationDrawer(
                  selectedIndex: index,
                  onDestinationSelected: (int i) {
                    Navigator.of(context).pop();
                    selectBranch(i);
                  },
                  children: [
                    const _BrandHeader(),
                    for (final item in _ShellBranch.values)
                      NavigationDrawerDestination(
                        enabled: !isGuest || item != _ShellBranch.social,
                        icon: item.icon,
                        selectedIcon: item.selectedIcon,
                        label: Text(item.label),
                      ),
                    const Divider(),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 28,
                      ),
                      leading: const Icon(Icons.logout),
                      title: const Text('Sign out'),
                      onTap: () {
                        Navigator.of(context).pop();
                        signOut();
                      },
                    ),
                  ],
                )
              : null,
          body: compact
              ? content
              : Row(
                  children: [
                    SafeArea(
                      right: false,
                      child: NavigationRail(
                        extended: expandedRail,
                        selectedIndex: index,
                        onDestinationSelected: selectBranch,
                        labelType: expandedRail
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        groupAlignment: -1,
                        scrollable: true,
                        leadingAtTop: false,
                        leading: expandedRail
                            ? const _BrandHeader(rail: true)
                            : const SizedBox(height: 16),
                        trailing: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: IconButton(
                            onPressed: signOut,
                            icon: const Icon(Icons.logout),
                            tooltip: 'Sign out',
                          ),
                        ),
                        trailingAtBottom: true,
                        destinations: [
                          for (final item in _ShellBranch.values)
                            NavigationRailDestination(
                              disabled: isGuest && item == _ShellBranch.social,
                              icon: item.icon,
                              selectedIcon: item.selectedIcon,
                              label: Text(item.label),
                            ),
                        ],
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: content),
                  ],
                ),
        );
      },
    );
  }
}

/// Slim banner shown when the device has no network connectivity.
///
/// Neutral rather than an error: every screen reads the device's own copy, so
/// being offline changes where data comes from, not whether the app works
/// (decision 0013). Actions that need the server say so where they are offered.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return StatusBanner(
      leading: Icon(
        Icons.cloud_off_rounded,
        size: 16,
        color: colorScheme.onSurfaceVariant,
      ),
      label: 'Offline · showing what this device has',
      backgroundColor: colorScheme.surfaceContainerHigh,
      foregroundColor: colorScheme.onSurfaceVariant,
    );
  }
}

class _BrandHeader extends ConsumerWidget {
  const _BrandHeader({this.rail = false});

  final bool rail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(appConfigProvider).branding;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: rail
          ? const EdgeInsets.fromLTRB(24, 16, 24, 24)
          : const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: rail
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (brand.logoBuilder case final logo?) ...[
            BrandMark(logo, size: 40),
            const SizedBox(height: 8),
          ],
          Text(
            brand.appName,
            style: rail ? text.titleMedium : text.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Social icon with a badge showing the number of incoming friend requests.
class _SocialDrawerIcon extends ConsumerWidget {
  const _SocialDrawerIcon({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = switch (ref.watch(incomingRequestsProvider)) {
      AsyncData(:final value) => value.length,
      _ => 0,
    };
    final icon = Icon(selected ? Icons.people_rounded : Icons.people_outline);
    if (count > 0) {
      return Badge.count(count: count, child: icon);
    }
    return icon;
  }
}
