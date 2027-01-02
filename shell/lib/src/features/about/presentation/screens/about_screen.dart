import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:eigen_shell/src/shared/widgets/brand_mark.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/core/utils/package_info_provider.dart';
import 'package:eigen_shell/src/shared/widgets/made_by_credit.dart';

/// About page: app identity, the active game's rules, and version/credit.
///
/// A top-level shell destination, so it relies on the shell scaffold for its
/// [AppBar]; the body is a bare [ListView] (same convention as the settings
/// screen). The rules content is supplied by the active game via
/// [GameModule.buildRules].
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(appConfigProvider).branding;
    final appName = brand.appName;
    final module = ref.watch(currentGameModuleProvider);
    final rules = module.buildRules(context);

    return ConstrainedContentPane(
      maxWidth: 720,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (brand.logoBuilder case final logo?) BrandMark(logo, size: 64),
          _AppHeader(appName: appName),
          const SizedBox(height: 16),
          const _SectionHeader(title: 'How to Play'),
          if (module.tutorialPages.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text('Learn to play'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/tutorial'),
            ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SelectionArea(
              child: Padding(padding: const EdgeInsets.all(16), child: rules),
            ),
          ),
          const SizedBox(height: 16),
          const _SectionHeader(title: 'About'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                const _AppVersionTile(),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.article_outlined),
                  title: const Text('Open-source licenses'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: appName,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          const MadeByCredit(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Centered app name shown at the top of the page.
class _AppHeader extends StatelessWidget {
  const _AppHeader({required this.appName});

  final String appName;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(
          appName,
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// App version tile, mirroring the one on the settings screen.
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

/// Section header, matching the settings screen grouping style.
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
