/// Rock–Paper–Scissors: the reference game implementation.
///
/// A game package exports its [RpsModule] and its payload types. The module is
/// what `main.dart` hands to `runEigenShell`; the payload types are exported
/// because the game's own tests and bots need to name them.
library;

export 'src/rps_module.dart' show RpsModule;
export 'src/v1/models.dart'
    show
        RpsPreferences,
        RpsV1Action,
        RpsV1Config,
        RpsV1Context,
        RpsV1Move,
        RpsV1MoveRules,
        RpsV1Observation,
        RpsV1ObservationRules,
        RpsV1Round;
export 'src/v1/rules.dart' show RpsRulesV1;
