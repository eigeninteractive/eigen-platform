// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_frame_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [GameRules] version unit for a specific game, resolved once from the
/// game's immutable schema version.
///
/// This is the single version-dispatch point on the client: everything
/// downstream (engine, content, bots, seatability) consumes the resolved unit
/// and never branches on version.

@ProviderFor(gameRules)
final gameRulesProvider = GameRulesFamily._();

/// The [GameRules] version unit for a specific game, resolved once from the
/// game's immutable schema version.
///
/// This is the single version-dispatch point on the client: everything
/// downstream (engine, content, bots, seatability) consumes the resolved unit
/// and never branches on version.

final class GameRulesProvider
    extends
        $FunctionalProvider<
          AsyncValue<GameRules<dynamic, dynamic, dynamic>>,
          GameRules<dynamic, dynamic, dynamic>,
          FutureOr<GameRules<dynamic, dynamic, dynamic>>
        >
    with
        $FutureModifier<GameRules<dynamic, dynamic, dynamic>>,
        $FutureProvider<GameRules<dynamic, dynamic, dynamic>> {
  /// The [GameRules] version unit for a specific game, resolved once from the
  /// game's immutable schema version.
  ///
  /// This is the single version-dispatch point on the client: everything
  /// downstream (engine, content, bots, seatability) consumes the resolved unit
  /// and never branches on version.
  GameRulesProvider._({
    required GameRulesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'gameRulesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$gameRulesHash();

  @override
  String toString() {
    return r'gameRulesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<GameRules<dynamic, dynamic, dynamic>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<GameRules<dynamic, dynamic, dynamic>> create(Ref ref) {
    final argument = this.argument as String;
    return gameRules(ref, gameId: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GameRulesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$gameRulesHash() => r'edff788cc12ce8f245935aa140a22273380941d2';

/// The [GameRules] version unit for a specific game, resolved once from the
/// game's immutable schema version.
///
/// This is the single version-dispatch point on the client: everything
/// downstream (engine, content, bots, seatability) consumes the resolved unit
/// and never branches on version.

final class GameRulesFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<GameRules<dynamic, dynamic, dynamic>>,
          String
        > {
  GameRulesFamily._()
    : super(
        retry: null,
        name: r'gameRulesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The [GameRules] version unit for a specific game, resolved once from the
  /// game's immutable schema version.
  ///
  /// This is the single version-dispatch point on the client: everything
  /// downstream (engine, content, bots, seatability) consumes the resolved unit
  /// and never branches on version.

  GameRulesProvider call({required String gameId}) =>
      GameRulesProvider._(argument: gameId, from: this);

  @override
  String toString() => r'gameRulesProvider';
}

/// The parsed game config, produced once from the immutable config payload.
///
/// The resolved rules unit restores its concrete type when rendering.

@ProviderFor(gameConfig)
final gameConfigProvider = GameConfigFamily._();

/// The parsed game config, produced once from the immutable config payload.
///
/// The resolved rules unit restores its concrete type when rendering.

final class GameConfigProvider
    extends $FunctionalProvider<AsyncValue<Object>, Object, FutureOr<Object>>
    with $FutureModifier<Object>, $FutureProvider<Object> {
  /// The parsed game config, produced once from the immutable config payload.
  ///
  /// The resolved rules unit restores its concrete type when rendering.
  GameConfigProvider._({
    required GameConfigFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'gameConfigProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$gameConfigHash();

  @override
  String toString() {
    return r'gameConfigProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Object> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Object> create(Ref ref) {
    final argument = this.argument as String;
    return gameConfig(ref, gameId: argument);
  }

  @override
  bool operator ==(Object other) {
    return other is GameConfigProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$gameConfigHash() => r'6be246f6f929069813046eaa21c2730502538a23';

/// The parsed game config, produced once from the immutable config payload.
///
/// The resolved rules unit restores its concrete type when rendering.

final class GameConfigFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Object>, String> {
  GameConfigFamily._()
    : super(
        retry: null,
        name: r'gameConfigProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The parsed game config, produced once from the immutable config payload.
  ///
  /// The resolved rules unit restores its concrete type when rendering.

  GameConfigProvider call({required String gameId}) =>
      GameConfigProvider._(argument: gameId, from: this);

  @override
  String toString() => r'gameConfigProvider';
}

/// Decode each version's current and previous frames once for rendering.

@ProviderFor(gameFrame)
final gameFrameProvider = GameFrameFamily._();

/// Decode each version's current and previous frames once for rendering.

final class GameFrameProvider
    extends
        $FunctionalProvider<
          GameFrame<dynamic>?,
          GameFrame<dynamic>?,
          GameFrame<dynamic>?
        >
    with $Provider<GameFrame<dynamic>?> {
  /// Decode each version's current and previous frames once for rendering.
  GameFrameProvider._({
    required GameFrameFamily super.from,
    required ({String gameId, bool previous}) super.argument,
  }) : super(
         retry: null,
         name: r'gameFrameProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$gameFrameHash();

  @override
  String toString() {
    return r'gameFrameProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $ProviderElement<GameFrame<dynamic>?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GameFrame<dynamic>? create(Ref ref) {
    final argument = this.argument as ({String gameId, bool previous});
    return gameFrame(ref, gameId: argument.gameId, previous: argument.previous);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GameFrame<dynamic>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GameFrame<dynamic>?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is GameFrameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$gameFrameHash() => r'f8c851d63f8d7bd2aa7a73574b6973f74c6cb4db';

/// Decode each version's current and previous frames once for rendering.

final class GameFrameFamily extends $Family
    with
        $FunctionalFamilyOverride<
          GameFrame<dynamic>?,
          ({String gameId, bool previous})
        > {
  GameFrameFamily._()
    : super(
        retry: null,
        name: r'gameFrameProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Decode each version's current and previous frames once for rendering.

  GameFrameProvider call({required String gameId, bool previous = false}) =>
      GameFrameProvider._(
        argument: (gameId: gameId, previous: previous),
        from: this,
      );

  @override
  String toString() => r'gameFrameProvider';
}
