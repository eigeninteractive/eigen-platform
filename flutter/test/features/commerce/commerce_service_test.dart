import 'package:eigen_client/runtime.dart';
import 'package:eigen_flutter/src/features/commerce/data/commerce_service.dart';
import 'package:eigen_flutter/src/features/commerce/domain/purchase_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

AccessSnapshot _access() => AccessSnapshot.fromJson({
  'entitlements': [
    {'key': 'supporter', 'validFrom': 1000, 'validUntil': null},
  ],
  'permissions': <Object>[],
  'content': <Object>[],
  'limits': <Object>[],
});

CommerceCatalog _catalog({bool repeatable = false}) =>
    CommerceCatalog.fromJson({
      'offers': [
        {
          'key': 'supporter',
          'name': 'Supporter',
          'description': 'Permanent cosmetics',
          'kind': 'oneTime',
          'entitlements': ['supporter'],
          'repeatable': repeatable,
          'products': [
            {
              'provider': 'google_play',
              'providerReference': 'supporter_once',
              'displayPrice': r'$4.99',
              'currencyCode': 'USD',
            },
            {
              'provider': 'stripe',
              'providerReference': 'price_supporter',
              'displayPrice': r'$4.99',
              'currencyCode': 'USD',
            },
          ],
        },
      ],
    });

class _Repository implements CommerceRepository {
  _Repository({CommerceCatalog Function() catalog = _catalog, this.failedToken})
    : _catalogFor = catalog;

  final CommerceCatalog Function() _catalogFor;
  final String? failedToken;
  final claims = <CommercePurchaseClaim>[];
  final checkouts =
      <({String provider, String offerKey, String operationId})>[];
  bool loseCheckout = false;
  final checkoutReturnUrls = <Uri>[];
  Iterable<String>? requestedProviders;

  @override
  Future<AccessSnapshot> claim(CommercePurchaseClaim claim) async {
    claims.add(claim);
    if (failedToken != null && claim.evidence['purchaseToken'] == failedToken) {
      throw StateError('Provider verification temporarily unavailable.');
    }
    return _access();
  }

  @override
  Future<CommerceCatalog> getCatalog({Iterable<String>? providers}) async {
    requestedProviders = providers;
    return _catalogFor();
  }

  @override
  Future<Uri> createCheckout({
    required String provider,
    required String offerKey,
    required Uri returnUrl,
    required String operationId,
  }) async {
    checkouts.add((
      provider: provider,
      offerKey: offerKey,
      operationId: operationId,
    ));
    checkoutReturnUrls.add(returnUrl);
    if (loseCheckout) throw const EngineException('gateway', statusCode: 502);
    return Uri.parse('https://checkout.example/$offerKey');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Gateway implements PurchaseGateway {
  _Gateway(this.updates, {this.coverage});

  /// How this store reports purchases, when it reports less than the catalog
  /// names. Exact match otherwise.
  final bool Function(String providerReference, PurchaseUpdate update)?
  coverage;

  @override
  final Stream<PurchaseUpdate> updates;

  @override
  String get provider => 'google_play';

  String? purchasedFor;
  final restoredFor = <String>[];
  String? purchasedOffer;
  bool? purchasedRepeatable;
  PurchaseUpdate? completedUpdate;

  @override
  Future<List<StoreProduct>> products(Set<String> providerReferences) async => [
    if (providerReferences.contains('supporter_once'))
      const StoreProduct(
        providerReference: 'supporter_once',
        displayPrice: r'$4.99',
        currencyCode: 'USD',
      ),
  ];

  @override
  Future<void> purchase({
    required String accountId,
    required String offerKey,
    required StoreProduct product,
    required bool repeatable,
  }) async {
    purchasedFor = accountId;
    purchasedOffer = offerKey;
    purchasedRepeatable = repeatable;
  }

  @override
  Future<void> restore({required String accountId}) async =>
      restoredFor.add(accountId);

  @override
  bool covers(String providerReference, PurchaseUpdate update) =>
      coverage?.call(providerReference, update) ??
      providerReference == update.providerReference;

  @override
  Future<void> complete(PurchaseUpdate update) async {
    completedUpdate = update;
  }
}

class _Deliveries implements PurchaseDeliveryStore {
  final values = <String, PurchaseUpdate>{};

  @override
  Future<List<PurchaseUpdate>> pending(String provider) async => [
    for (final entry in values.entries)
      if (entry.key.startsWith('$provider:')) entry.value,
  ];

  @override
  Future<void> put(String provider, PurchaseUpdate update) async {
    values['$provider:${update.deliveryId}'] = update;
  }

  @override
  Future<void> remove(String provider, String deliveryId) async {
    values.remove('$provider:$deliveryId');
  }
}

/// A provider-hosted page, scripted to return whatever the test needs.
class _Hosted implements HostedStorefront {
  _Hosted(this._outcome);

  final PurchaseUpdate Function(Uri checkoutUrl) _outcome;
  final presented = <Uri>[];

  @override
  String get provider => 'stripe';

  @override
  Uri get returnUrl => Uri.parse('https://game.example/return');

  @override
  Future<PurchaseUpdate> present(
    Uri checkoutUrl, {
    required String offerKey,
    required String providerReference,
  }) async {
    presented.add(checkoutUrl);
    return _outcome(checkoutUrl);
  }

  @override
  PurchaseUpdate? resume(Uri uri) {
    final offerKey = uri.queryParameters[hostedOfferQueryParameter];
    if (offerKey == null) return null;
    return PurchaseUpdate(
      deliveryId: uri.queryParameters['session_id'],
      offerKey: offerKey,
      providerReference: '',
      state: PurchaseUpdateState.purchased,
      evidence: {'sessionId': uri.queryParameters['session_id']!},
    );
  }
}

void main() {
  test('loads and purchases only the active gateway product mapping', () async {
    final gateway = _Gateway(const Stream.empty());
    final service = CommerceService(
      _Repository(),
      [gateway],
      _Deliveries(),
      accountId: 'alice',
    );
    final catalog = _catalog();

    final products = await service.productsFor(catalog);
    expect(products.keys, ['google_play:supporter_once']);
    await service.purchase(catalog.offers.single, products);
    expect(gateway.purchasedOffer, 'supporter');
  });

  test('buys and restores for the account the service belongs to', () async {
    // The store binds the purchase to this account, and the Worker checks a
    // claim against it, so the application never supplies one.
    final gateway = _Gateway(const Stream.empty());
    final service = CommerceService(
      _Repository(),
      [gateway],
      _Deliveries(),
      accountId: 'alice',
    );
    final catalog = _catalog();

    await service.purchase(
      catalog.offers.single,
      await service.productsFor(catalog),
    );
    await service.restore();

    expect(gateway.purchasedFor, 'alice');
    expect(gateway.restoredFor, ['alice']);
  });

  test('refuses to buy or restore while signed out', () async {
    final gateway = _Gateway(const Stream.empty());
    final service = CommerceService(
      _Repository(),
      [gateway],
      _Deliveries(),
      accountId: null,
    );
    final catalog = _catalog();
    final products = await service.productsFor(catalog);

    await expectLater(
      service.purchase(catalog.offers.single, products),
      throwsStateError,
    );
    await expectLater(service.restore(), throwsStateError);
    expect(gateway.purchasedOffer, isNull);
    expect(gateway.restoredFor, isEmpty);
  });

  test('server-verifies completed updates before exposing access', () async {
    final repository = _Repository();
    final gateway = _Gateway(
      Stream.fromIterable([
        const PurchaseUpdate(
          offerKey: 'supporter',
          providerReference: 'supporter_once',
          state: PurchaseUpdateState.pending,
        ),
        const PurchaseUpdate(
          deliveryId: 'purchase-1',
          offerKey: 'supporter',
          providerReference: 'supporter_once',
          state: PurchaseUpdateState.purchased,
          evidence: {'purchaseToken': 'verified-remotely'},
        ),
      ]),
    );
    final deliveries = _Deliveries();
    final service = CommerceService(
      repository,
      [gateway],
      deliveries,
      accountId: 'alice',
    );

    final events = await service.verifiedUpdates().take(2).toList();
    expect(events.first.access, isNull);
    expect(events.last.access?.entitlements.single.key, 'supporter');
    expect(repository.claims.single.provider, 'google_play');
    expect(
      repository.claims.single.evidence['purchaseToken'],
      'verified-remotely',
    );
    expect(gateway.completedUpdate, same(events.last.update));
    expect(deliveries.values, isEmpty);
  });

  test('completed update without evidence fails closed', () async {
    final gateway = _Gateway(
      Stream.value(
        const PurchaseUpdate(
          offerKey: 'supporter',
          providerReference: 'supporter_once',
          state: PurchaseUpdateState.purchased,
        ),
      ),
    );
    final service = CommerceService(
      _Repository(),
      [gateway],
      _Deliveries(),
      accountId: 'alice',
    );

    expect(service.verifiedUpdates(), emitsError(isA<StateError>()));
    expect(gateway.completedUpdate, isNull);
  });

  test('retries a persisted delivery after restart', () async {
    const pending = PurchaseUpdate(
      deliveryId: 'purchase-retry',
      offerKey: 'supporter',
      providerReference: 'supporter_once',
      state: PurchaseUpdateState.restored,
      evidence: {'purchaseToken': 'persisted'},
    );
    final deliveries = _Deliveries()
      ..values['google_play:${pending.deliveryId}'] = pending;
    final repository = _Repository();
    final gateway = _Gateway(const Stream.empty());
    final service = CommerceService(
      repository,
      [gateway],
      deliveries,
      accountId: 'alice',
    );

    final events = await service.verifiedUpdates().take(1).toList();

    expect(events.single.access?.entitlements.single.key, 'supporter');
    expect(gateway.completedUpdate?.deliveryId, 'purchase-retry');
    expect(deliveries.values, isEmpty);
  });

  test('one blocked delivery leaves the next purchase claimable', () async {
    PurchaseUpdate purchase(String id) => PurchaseUpdate(
      deliveryId: id,
      offerKey: 'supporter',
      providerReference: 'supporter_once',
      state: PurchaseUpdateState.purchased,
      evidence: {'purchaseToken': id},
    );
    final repository = _Repository(failedToken: 'blocked');
    final deliveries = _Deliveries()
      ..values['google_play:blocked'] = purchase('blocked');
    final gateway = _Gateway(Stream.value(purchase('ready')));
    final service = CommerceService(
      repository,
      [gateway],
      deliveries,
      accountId: 'alice',
    );

    await expectLater(
      service.verifiedUpdates(),
      emitsInOrder([
        emitsError(isA<StateError>()),
        predicate<VerifiedPurchaseUpdate>(
          (event) => event.update.deliveryId == 'ready' && event.access != null,
        ),
      ]),
    );
    expect(deliveries.values.keys, ['google_play:blocked']);
    expect(gateway.completedUpdate?.deliveryId, 'ready');
  });

  test('ignores a storefront callback for another signed-in account', () async {
    PurchaseUpdate purchase(String id, String accountId) => PurchaseUpdate(
      deliveryId: id,
      accountId: accountId,
      offerKey: 'supporter',
      providerReference: 'supporter_once',
      state: PurchaseUpdateState.purchased,
      evidence: {'purchaseToken': id},
    );
    final repository = _Repository();
    final deliveries = _Deliveries();
    final gateway = _Gateway(
      Stream.fromIterable([
        purchase('alice-order', 'alice'),
        purchase('bob-order', 'bob'),
      ]),
    );
    final service = CommerceService(
      repository,
      [gateway],
      deliveries,
      accountId: 'bob',
    );

    final event = await service.verifiedUpdates().first;
    expect(event.update.deliveryId, 'bob-order');
    expect(repository.claims.single.evidence['purchaseToken'], 'bob-order');
    expect(deliveries.values, isEmpty);
  });

  test('asks the Worker only for the storefronts this build carries', () async {
    final repository = _Repository();
    final service = CommerceService(
      repository,
      [_Gateway(const Stream.empty())],
      _Deliveries(),
      accountId: 'alice',
    );

    await service.getCatalog();

    // Every other provider's price lookup is a round trip to a payment API for
    // a number this build could never render, on a request a player waits for.
    expect(repository.requestedProviders, ['google_play']);
  });

  test(
    'a lost checkout reuses its ID until the next deliberate purchase',
    () async {
      final repository = _Repository()..loseCheckout = true;
      final hosted = _Hosted(
        (_) => const PurchaseUpdate(
          offerKey: 'supporter',
          providerReference: 'price_supporter',
          state: PurchaseUpdateState.cancelled,
        ),
      );
      final service = CommerceService(
        repository,
        [hosted],
        _Deliveries(),
        accountId: 'alice',
      );
      final offer = _catalog(repeatable: true).offers.single;
      await expectLater(
        service.purchase(offer, const {}),
        throwsA(isA<EngineException>()),
      );
      repository.loseCheckout = false;
      await service.purchase(offer, const {});
      await service.purchase(offer, const {});
      final ids = repository.checkouts.map((c) => c.operationId).toList();
      expect(ids[1], ids[0]);
      expect(ids[2], isNot(ids[0]));
      await service.dispose();
    },
  );

  test('prices hosted offers from the server, never from an SDK', () async {
    final hosted = _Hosted(
      (_) => const PurchaseUpdate(
        offerKey: 'supporter',
        providerReference: 'price_supporter',
        state: PurchaseUpdateState.cancelled,
      ),
    );
    final service = CommerceService(
      _Repository(),
      [hosted],
      _Deliveries(),
      accountId: 'alice',
    );

    final products = await service.productsFor(_catalog());

    // A hosted page has no SDK to ask: its price arrived with the catalog.
    expect(products, isEmpty);
  });

  test('buys through the first storefront the offer is sold by', () async {
    final repository = _Repository();
    final hosted = _Hosted(
      (_) => const PurchaseUpdate(
        deliveryId: 'cs_test_1',
        offerKey: 'supporter',
        providerReference: 'price_supporter',
        state: PurchaseUpdateState.purchased,
        evidence: {'sessionId': 'cs_test_1'},
      ),
    );
    final gateway = _Gateway(const Stream.empty());
    // Hosted first: ordering the storefronts orders the preference.
    final service = CommerceService(
      repository,
      [hosted, gateway],
      _Deliveries(),
      accountId: 'alice',
    );
    final catalog = _catalog();

    final updates = service.verifiedUpdates().take(1).toList();
    await service.purchase(catalog.offers.single, const {});

    expect(repository.checkouts.single.provider, 'stripe');
    expect(repository.checkouts.single.offerKey, 'supporter');
    expect(hosted.presented.single.toString(), contains('supporter'));
    // The SDK gateway was never asked, so nothing was bought twice.
    expect(gateway.purchasedOffer, isNull);
    expect((await updates).single.access?.entitlements.single.key, 'supporter');
    expect(repository.claims.single.provider, 'stripe');
    await service.dispose();
  });

  test(
    'a hosted return that settles nothing still reaches the store',
    () async {
      // A browser closed on a slow network says nothing about the money. The
      // provider webhook remains authoritative, so this must surface as an
      // unresolved update rather than a failure or a silent unlock.
      final repository = _Repository();
      final hosted = _Hosted(
        (_) => const PurchaseUpdate(
          offerKey: 'supporter',
          providerReference: 'price_supporter',
          state: PurchaseUpdateState.pending,
        ),
      );
      final deliveries = _Deliveries();
      final service = CommerceService(
        repository,
        [hosted],
        deliveries,
        accountId: 'alice',
      );

      final updates = service.verifiedUpdates().take(1).toList();
      await service.purchase(_catalog().offers.single, const {});

      expect((await updates).single.access, isNull);
      expect(repository.claims, isEmpty);
      expect(deliveries.values, isEmpty);
      await service.dispose();
    },
  );

  test('never settles a hosted purchase at an SDK', () async {
    // `complete` acknowledges a store transaction. A hosted page holds none,
    // and calling it on the wrong storefront would acknowledge someone else's.
    final hosted = _Hosted(
      (_) => const PurchaseUpdate(
        deliveryId: 'cs_test_2',
        offerKey: 'supporter',
        providerReference: 'price_supporter',
        state: PurchaseUpdateState.purchased,
        evidence: {'sessionId': 'cs_test_2'},
      ),
    );
    final gateway = _Gateway(const Stream.empty());
    final service = CommerceService(
      _Repository(),
      [hosted, gateway],
      _Deliveries(),
      accountId: 'alice',
    );

    final updates = service.verifiedUpdates().take(1).toList();
    await service.purchase(_catalog().offers.single, const {});
    await updates;

    expect(gateway.completedUpdate, isNull);
    await service.dispose();
  });

  test('refuses an offer no storefront here sells', () async {
    final service = CommerceService(
      _Repository(),
      [_Hosted((_) => throw StateError('unreachable'))],
      _Deliveries(),
      accountId: 'alice',
    );
    final playOnly = CommerceCatalog.fromJson({
      'offers': [
        {
          'key': 'android_only',
          'name': 'Android only',
          'description': '',
          'kind': 'oneTime',
          'entitlements': <Object>[],
          'repeatable': false,
          'products': [
            {
              'provider': 'google_play',
              'providerReference': 'android_only',
              'displayPrice': null,
              'currencyCode': null,
            },
          ],
        },
      ],
    });

    await expectLater(
      service.purchase(playOnly.offers.single, const {}),
      throwsStateError,
    );
  });

  test(
    'carries the offer key on the return URL it asks the provider for',
    () async {
      // A provider return names a session or a payment, never the offer the
      // player thought they were buying, and a claim is made against the offer.
      final repository = _Repository();
      final hosted = _Hosted(
        (_) => const PurchaseUpdate(
          offerKey: 'supporter',
          providerReference: 'price_supporter',
          state: PurchaseUpdateState.pending,
        ),
      );
      final service = CommerceService(
        repository,
        [hosted],
        _Deliveries(),
        accountId: 'alice',
      );

      await service.purchase(_catalog().offers.single, const {});

      expect(
        repository
            .checkoutReturnUrls
            .single
            .queryParameters[hostedOfferQueryParameter],
        'supporter',
      );
      await service.dispose();
    },
  );

  test('claims a return that arrives as a cold start', () async {
    // On the web, leaving for the provider unloads the app entirely: the
    // return is a fresh launch that happens to carry a purchase.
    final repository = _Repository();
    final deliveries = _Deliveries();
    final hosted = _Hosted((_) => throw StateError('nothing was presented'));
    final service = CommerceService(
      repository,
      [hosted],
      deliveries,
      accountId: 'alice',
    );

    final updates = service.verifiedUpdates().take(1).toList();
    final claimed = await service.resumeFrom(
      Uri.parse(
        'https://game.example/return?$hostedOfferQueryParameter=supporter&session_id=cs_cold',
      ),
    );

    expect(claimed, isTrue);
    expect((await updates).single.access?.entitlements.single.key, 'supporter');
    expect(repository.claims.single.evidence, {'sessionId': 'cs_cold'});
    // Durable before announced, so a claim interrupted here is retried.
    expect(deliveries.values, isEmpty);
    await service.dispose();
  });

  test('ignores a URL that no storefront claims', () async {
    final service = CommerceService(
      _Repository(),
      [_Hosted((_) => throw StateError('nothing was presented'))],
      _Deliveries(),
      accountId: 'alice',
    );

    expect(
      await service.resumeFrom(Uri.parse('https://game.example/games/42')),
      isFalse,
    );
    await service.dispose();
  });

  test('resolves an SDK product id to the offer it sells', () async {
    // A store SDK reports its own product identifier and knows nothing about
    // offers. Claiming with a product id would be rejected as an unknown offer.
    final repository = _Repository();
    final gateway = _Gateway(
      Stream.value(
        const PurchaseUpdate(
          deliveryId: 'purchase-9',
          offerKey: 'supporter_once',
          providerReference: 'supporter_once',
          state: PurchaseUpdateState.purchased,
          evidence: {'purchaseToken': 'tok'},
        ),
      ),
    );
    final service = CommerceService(
      repository,
      [gateway],
      _Deliveries(),
      accountId: 'alice',
    );

    await service.verifiedUpdates().take(1).toList();

    expect(repository.claims.single.offerKey, 'supporter');
    // Resolved without a store screen having asked for the catalog first: a
    // restored purchase can arrive before anything else does.
    expect(repository.requestedProviders, ['google_play']);
    await service.dispose();
  });

  test('claims under an offer the store cannot tell apart, leaving the Worker to say which', () async {
    // Play's purchase names the subscription product, never its base plan, so
    // both plans cover it. Either is a valid claim: the Worker records the
    // plan Play verifies, not the one claimed.
    CommerceCatalog plans() => CommerceCatalog.fromJson({
      'offers': [
        for (final plan in ['monthly', 'yearly'])
          {
            'key': 'pro_$plan',
            'name': 'Pro $plan',
            'description': '',
            'kind': 'subscription',
            'entitlements': ['pro'],
            'repeatable': false,
            'products': [
              {
                'provider': 'google_play',
                'providerReference': 'pro:$plan',
                'displayPrice': null,
                'currencyCode': null,
              },
            ],
          },
      ],
    });
    final repository = _Repository(catalog: plans);
    final gateway = _Gateway(
      Stream.value(
        const PurchaseUpdate(
          deliveryId: 'GPA.2',
          offerKey: 'pro',
          providerReference: 'pro',
          state: PurchaseUpdateState.restored,
          evidence: {'purchaseToken': 'tok'},
        ),
      ),
      coverage: (reference, update) =>
          reference.startsWith('${update.providerReference}:'),
    );
    final service = CommerceService(
      repository,
      [gateway],
      _Deliveries(),
      accountId: 'alice',
    );

    await service.verifiedUpdates().take(1).toList();

    expect(repository.claims.single.offerKey, 'pro_monthly');
    await service.dispose();
  });
}
