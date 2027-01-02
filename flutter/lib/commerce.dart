// ignore_for_file: unnecessary_library_name

/// Purchases, restoration, access checks and storefront integration.
library eigen_flutter.commerce;

export 'package:eigen_client/eigen_client.dart'
    show
        AccessCapability,
        AccessCapabilityAccessEnum,
        AccessCapabilityKindEnum,
        AccessSnapshot,
        ActiveEntitlement,
        CommerceCatalog,
        CommerceOffer,
        CommerceOfferKindEnum,
        CommerceProduct,
        CommercialLimitAccess,
        CommercialLimitAccessMetricEnum,
        CommercialPeriodKind,
        ContentGrant;

export 'src/features/commerce/data/commerce_service.dart';
export 'src/features/commerce/data/hosted_storefront.dart';
export 'src/features/commerce/data/razorpay_storefront.dart';
export 'src/features/commerce/data/stripe_storefront.dart';
export 'src/features/commerce/domain/platform_storefronts.dart';
export 'src/features/commerce/domain/purchase_gateway.dart';
export 'src/features/commerce/providers/commerce_providers.dart'
    show commerceServiceProvider, storefrontsProvider;
