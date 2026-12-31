import 'package:eigen_api/eigen_api.dart';

/// An HTTP failure, malformed response or local rules refusal.
/// Check [isRejection] before treating a failed command as rejected.
///
/// Dispatch on [code], never on [message]: the message is display copy the
/// server may reword at any time, while the code is a stable machine value.
class EngineException implements Exception {
  const EngineException(this.message, {this.code, this.statusCode});

  /// HTTP status when this failure came from a server response.
  final int? statusCode;

  /// Client errors (except timeouts) and explicit local rule refusals
  /// establish that the command failed. A gateway can fail after commit.
  bool get isRejection => switch (statusCode) {
    null => code != null,
    >= 400 && < 500 && != 408 => true,
    _ => false,
  };

  /// The server's human-readable text. Used as display copy only when [code] is
  /// null; a coded failure is phrased by `humanize` instead.
  final String message;

  /// The stable machine code, or null for failures that carry none: request
  /// validation and unexpected 500s.
  ///
  /// Values introduced by a newer server decode to
  /// [ErrorCode.unknownDefaultOpenApi], preserving the coded-failure path until
  /// this app learns their specific meaning.
  final ErrorCode? code;

  @override
  String toString() => message;
}
