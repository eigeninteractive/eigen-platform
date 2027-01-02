// ignore_for_file: unnecessary_library_name

/// Provider integration points for optional EigenInteractive adapters.
library eigen_flutter.adapters;

export 'src/core/analytics/analytics_provider.dart'
    show analyticsServiceProvider;
export 'src/core/analytics/analytics_service.dart'
    show AnalyticsService, NoopAnalyticsService;
export 'src/core/api/engine_api_providers.dart' show engineAccessTokenProvider;
export 'src/core/navigation/navigation_ports.dart'
    show
        ActiveGameIdResolver,
        activeGameIdResolverProvider,
        navigationObserversProvider;
export 'src/core/notifications/notification_provider.dart'
    show notificationServiceProvider;
export 'src/core/notifications/notification_service.dart';
export 'src/features/auth/domain/auth_gateway.dart';
export 'src/features/auth/domain/auth_user.dart';
export 'src/features/auth/providers/auth_providers.dart'
    show authServiceProvider;
export 'src/shared/data/device_installation_repository.dart'
    show DeviceInstallationRepository;
export 'src/shared/providers/device_installation_providers.dart'
    show deviceInstallationRepositoryProvider;
