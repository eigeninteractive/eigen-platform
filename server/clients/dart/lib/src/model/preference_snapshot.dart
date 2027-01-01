//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:json_annotation/json_annotation.dart';

part 'preference_snapshot.g.dart';

@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class PreferenceSnapshot {
  /// Returns a new [PreferenceSnapshot] instance.
  PreferenceSnapshot({required this.preferences});

  @JsonKey(name: r'preferences', required: true, includeIfNull: false)
  final Object preferences;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreferenceSnapshot && other.preferences == preferences;

  @override
  int get hashCode => preferences.hashCode;

  factory PreferenceSnapshot.fromJson(Map<String, dynamic> json) =>
      _$PreferenceSnapshotFromJson(json);

  Map<String, dynamic> toJson() => _$PreferenceSnapshotToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
