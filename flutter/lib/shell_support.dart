/// Supported integration surface used by the optional first-party shell.
///
/// Game implementations should normally import `eigen_flutter.dart`. This
/// barrel exists so `eigen_shell` can consume reusable state and presentation
/// without deep-importing another package's implementation layout.
library;

export 'src/composition.dart' show EigenFlutterScope;
export 'src/core/adaptive/adaptive_layout.dart';
export 'src/core/analytics/analytics_provider.dart';
export 'src/core/analytics/analytics_service.dart';
export 'src/core/api/engine_api_providers.dart';
export 'src/core/config/app_config.dart';
export 'src/core/connectivity/connectivity_provider.dart';
export 'src/core/errors/error_messages.dart';
export 'src/core/game/game_module.dart';
export 'src/core/game/timing_constants.dart';
export 'src/core/licenses/bundled_font_licenses.dart';
export 'src/core/navigation/navigation_ports.dart';
export 'src/core/notifications/notification_provider.dart';
export 'src/core/notifications/notification_service.dart';
export 'src/core/storage/shared_preferences_provider.dart';
export 'src/core/replica/replica_host.dart'
    show ReplicaStorage, StoragePersistence;
export 'src/core/replica/replica_providers.dart';
export 'src/core/theme/app_theme.dart';
export 'src/features/account/providers/account_providers.dart';
export 'src/features/auth/domain/auth_gateway.dart';
export 'src/features/auth/domain/auth_user.dart';
export 'src/features/auth/providers/auth_providers.dart';
export 'src/features/commerce/data/commerce_service.dart';
export 'src/features/commerce/data/hosted_storefront.dart';
export 'src/features/commerce/data/razorpay_storefront.dart';
export 'src/features/commerce/data/stripe_storefront.dart';
export 'src/features/commerce/domain/platform_storefronts.dart';
export 'src/features/commerce/domain/purchase_gateway.dart';
export 'src/features/commerce/providers/commerce_providers.dart';
export 'src/features/game/presentation/widgets/match_controls.dart';
export 'src/features/game/presentation/widgets/timer_builders.dart';
export 'src/features/game/providers/game_frame_provider.dart';
export 'src/features/game/providers/game_providers.dart';
export 'src/features/game/providers/keep_local_games.dart';
export 'src/features/game/providers/local_game_providers.dart';
export 'src/features/game/utils/bot_compatibility.dart';
export 'src/features/game/utils/game_timing.dart';
export 'src/features/sync/providers/sync_providers.dart';
export 'src/shared/providers/player_providers.dart';
export 'src/shared/widgets/adaptive_single_choice.dart';
export 'src/shared/widgets/empty_state_view.dart';
export 'src/shared/widgets/overlapping_avatars.dart';
export 'src/shared/widgets/player_avatar.dart';
export 'src/shared/widgets/player_tags.dart';
export 'src/shared/widgets/status_banner.dart';
