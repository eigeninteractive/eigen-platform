//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:eigen_api/src/model/frame.dart';
import 'package:json_annotation/json_annotation.dart';

part 'frames.g.dart';

@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class Frames {
  /// Returns a new [Frames] instance.
  Frames({
    required this.frames,

    required this.latestVersion,

    required this.finalized,
  });

  @JsonKey(name: r'frames', required: true, includeIfNull: false)
  final List<Frame> frames;

  @JsonKey(name: r'latestVersion', required: true, includeIfNull: true)
  final int? latestVersion;

  @JsonKey(name: r'finalized', required: true, includeIfNull: false)
  final bool finalized;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Frames &&
          other.frames == frames &&
          other.latestVersion == latestVersion &&
          other.finalized == finalized;

  @override
  int get hashCode =>
      frames.hashCode +
      (latestVersion == null ? 0 : latestVersion.hashCode) +
      finalized.hashCode;

  factory Frames.fromJson(Map<String, dynamic> json) => _$FramesFromJson(json);

  Map<String, dynamic> toJson() => _$FramesToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
