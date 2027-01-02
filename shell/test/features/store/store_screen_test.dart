import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/store/presentation/screens/store_screen.dart';
import 'package:eigen_shell/src/features/store/providers/store_providers.dart';
import 'package:eigen_shell/src/shared/widgets/refusal_snack_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

CommerceCatalog _catalog() => CommerceCatalog.fromJson({
  'offers': [
    {
      'key': 'supporter',
      'name': 'Supporter',
      'description': 'Permanent cosmetics',
      'kind': 'oneTime',
      'entitlements': ['supporter'],
      'repeatable': false,
      'products': [
        {
          'provider': 'stripe',
          'providerReference': 'price_supporter',
          'displayPrice': r'$4.99',
          'currencyCode': 'USD',
        },
      ],
    },
    {
      'key': 'pro_monthly',
      'name': 'Pro',
      'description': 'Monthly analysis',
      'kind': 'subscription',
      'entitlements': ['pro'],
      'repeatable': false,
      'products': [
        {
          'provider': 'stripe',
          'providerReference': 'price_pro',
          'displayPrice': r'$9.99',
          'currencyCode': 'USD',
        },
      ],
    },
    {
      'key': 'android_only',
      'name': 'Android only',
      'description': 'Sold elsewhere',
      'kind': 'oneTime',
      'entitlements': ['extra'],
      'repeatable': false,
      'products': <Object>[],
    },
  ],
});

AccessSnapshot _access({List<String> entitlements = const ['supporter']}) =>
    AccessSnapshot.fromJson({
      'entitlements': [
        for (final key in entitlements)
          {'key': key, 'validFrom': 1000, 'validUntil': null},
      ],
      'permissions': <Object>[],
      'content': <Object>[],
      'limits': [
        {
          'metric': 'game.create.success',
          'maximum': 20,
          'noCommercialLimit': false,
          'period': 'calendarMonth',
          'used': 3,
          'remaining': 17,
          'resetsAt': null,
        },
      ],
    });

/// A hosted storefront that is never opened; its presence is what decides
/// whether a subscription can be managed from here.
class _Hosted implements HostedStorefront {
  @override
  String get provider => 'stripe';

  @override
  Uri get returnUrl => Uri.parse('https://game.example/return');

  @override
  Future<PurchaseUpdate> present(
    Uri checkoutUrl, {
    required String offerKey,
    required String providerReference,
  }) async => throw UnimplementedError();

  @override
  PurchaseUpdate? resume(Uri uri) => null;
}

Future<void> _pump(
  WidgetTester tester, {
  required List<Override> overrides,
  Widget? child,
}) async {
  final router = GoRouter(
    initialLocation: '/store',
    routes: [
      GoRoute(
        path: '/store',
        name: 'store',
        builder: (context, state) =>
            Scaffold(body: child ?? const StoreScreen()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('says so plainly when the app sells nothing', (tester) async {
    await _pump(tester, overrides: const []);

    expect(find.text('There is nothing for sale in this app.'), findsOneWidget);
  });

  testWidgets('shows what is held, what it costs, and what it is spending', (
    tester,
  ) async {
    await _pump(
      tester,
      overrides: [
        storeAvailableProvider.overrideWithValue(true),
        storeCatalogProvider.overrideWith((ref) async => _catalog()),
        storeAccessProvider.overrideWith((ref) async => _access()),
        storeProductsProvider.overrideWith((ref) async => const {}),
      ],
    );

    // The entitlement is named by the offer that grants it, not by its engine
    // key: that is the name the player saw when they bought it.
    expect(find.text('Supporter'), findsNWidgets(2));
    // The catalog's own price, because a hosted storefront has no SDK to ask.
    expect(find.text(r'$4.99'), findsOneWidget);
    // Engine vocabulary belongs in a policy, not on a screen.
    expect(find.text('Games created'), findsOneWidget);
    expect(find.text('3 of 20 used'), findsOneWidget);
  });

  testWidgets('offers no way to buy what this build cannot sell', (
    tester,
  ) async {
    await _pump(
      tester,
      overrides: [
        storeAvailableProvider.overrideWithValue(true),
        storeCatalogProvider.overrideWith((ref) async => _catalog()),
        storeAccessProvider.overrideWith((ref) async => _access()),
        storeProductsProvider.overrideWith((ref) async => const {}),
      ],
    );

    // Listed, because the offer exists; unbuyable, because no storefront here
    // sells it. Hiding it would leave a player unable to explain the gap.
    expect(find.text('Android only'), findsOneWidget);
    final unavailable = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Unavailable'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(unavailable.onPressed, isNull);
  });

  testWidgets('says what a trial costs first, and what it costs after', (
    tester,
  ) async {
    await _pump(
      tester,
      overrides: [
        storeAvailableProvider.overrideWithValue(true),
        storeCatalogProvider.overrideWith((ref) async => _catalog()),
        storeAccessProvider.overrideWith((ref) async => _access()),
        storeProductsProvider.overrideWith(
          (ref) async => const {
            'stripe:price_pro': StoreProduct(
              providerReference: 'price_pro',
              displayPrice: r'$9.99',
              introductoryPrices: [
                IntroductoryPrice(
                  displayPrice: 'Free',
                  billingPeriod: 'P1W',
                  cycles: 1,
                ),
              ],
            ),
          },
        ),
      ],
    );

    expect(
      find.text(
        'Monthly analysis\nSubscription · Free for 1 week, then \$9.99',
      ),
      findsOneWidget,
    );
    // The button is what it renews at, not "Free".
    expect(find.text(r'$9.99'), findsOneWidget);
  });

  group('the upgrade call to action', () {
    Widget probe(Object error) => Builder(
      builder: (context) => Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => showRefusal(context, ref, error),
          child: const Text('go'),
        ),
      ),
    );

    testWidgets('offers the store for a refusal a purchase can lift', (
      tester,
    ) async {
      await _pump(
        tester,
        overrides: [storeAvailableProvider.overrideWithValue(true)],
        child: probe(
          const EngineException('nope', code: ErrorCode.capabilityRequired),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();

      expect(find.text('See options'), findsOneWidget);
    });

    testWidgets('does not for one it cannot', (tester) async {
      // Already paid, only waiting. Inviting another purchase would be asking
      // someone to pay twice for the same thing.
      await _pump(
        tester,
        overrides: [storeAvailableProvider.overrideWithValue(true)],
        child: probe(
          const EngineException('wait', code: ErrorCode.purchasePending),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();

      expect(find.text('See options'), findsNothing);
    });

    testWidgets('never advertises a store this build does not have', (
      tester,
    ) async {
      await _pump(
        tester,
        overrides: const [],
        child: probe(
          const EngineException('nope', code: ErrorCode.capabilityRequired),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();

      expect(find.text('See options'), findsNothing);
    });
  });

  group('managing a subscription', () {
    List<Override> overrides({required bool subscribed}) => [
      storeAvailableProvider.overrideWithValue(true),
      storefrontsProvider.overrideWithValue([_Hosted()]),
      storeCatalogProvider.overrideWith((ref) async => _catalog()),
      storeAccessProvider.overrideWith(
        (ref) async =>
            subscribed ? _access(entitlements: const ['pro']) : _access(),
      ),
      storeProductsProvider.overrideWith((ref) async => const {}),
    ];

    testWidgets('is offered to an account holding one', (tester) async {
      await _pump(tester, overrides: overrides(subscribed: true));

      // Both stores expect a subscriber to be able to cancel from inside the
      // app; a store screen with only Restore leaves them nowhere to go.
      expect(find.text('Manage subscription'), findsOneWidget);
    });

    testWidgets('is not offered to an account holding none', (tester) async {
      await _pump(tester, overrides: overrides(subscribed: false));

      expect(find.text('Manage subscription'), findsNothing);
      expect(find.text('Restore purchases'), findsOneWidget);
    });
  });
}
