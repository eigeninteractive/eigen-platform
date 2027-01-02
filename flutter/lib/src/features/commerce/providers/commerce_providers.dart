import 'package:eigen_client/runtime.dart';
import 'package:eigen_flutter/src/core/api/engine_api_providers.dart';
import 'package:eigen_flutter/src/features/auth/providers/auth_providers.dart';
import 'package:eigen_flutter/src/features/commerce/data/commerce_service.dart';
import 'package:eigen_flutter/src/features/commerce/data/drift_purchase_delivery_store.dart';
import 'package:eigen_flutter/src/features/commerce/domain/purchase_gateway.dart';
import 'package:eigen_flutter/src/core/replica/replica_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'commerce_providers.g.dart';

/// The storefronts this build can buy through, in preference order.
///
/// Empty by default: a game that sells nothing overrides nothing. A commerce
/// application overrides this at its composition root with the storefronts its
/// platform allows — typically a [PurchaseGateway] for the store SDK on
/// Android, and a [HostedStorefront] per merchant account on the web. There is
/// no server-side routing policy, so this list is the decision, and changing
/// it is an app release.
@Riverpod(keepAlive: true)
List<Storefront> storefronts(Ref ref) => const [];

/// Pure-Dart access to the Worker's commerce API.
@Riverpod(keepAlive: true)
CommerceRepository commerceRepository(Ref ref) =>
    CommerceRepository(ref.watch(engineDioProvider));

/// Provider-neutral coordinator joining storefront updates to server
/// verification.
///
/// Rebuilt for each signed-in account, so a purchase is always bound to the
/// account the Worker will check its claim against.
@Riverpod(keepAlive: true)
CommerceService commerceService(Ref ref) {
  final accountId = ref.watch(currentUserIdProvider);
  final service = CommerceService(
    ref.watch(commerceRepositoryProvider),
    ref.watch(storefrontsProvider),
    DriftPurchaseDeliveryStore(
      ref.watch(replicaDatabaseProvider.future),
      accountId,
    ),
    accountId: accountId,
  );
  ref.onDispose(service.dispose);
  return service;
}
