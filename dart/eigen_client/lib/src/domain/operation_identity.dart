import 'package:uuid/uuid.dart';

/// Creates an identity for one game-creation operation.
///
/// Keep the returned value with the pending UI operation and reuse it after an
/// ambiguous transport failure. A deliberate second game must use a new value.
String newGameCreationId() => const Uuid().v4();

/// Creates an identity for one hosted-checkout operation.
///
/// Reuse it the same way: a retry under the same identity returns the checkout
/// the server already opened rather than opening a second one, and reusing it
/// for a different offer or return URL is refused.
String newCheckoutOperationId() => const Uuid().v4();
