//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:json_annotation/json_annotation.dart';

part 'preference_update.g.dart';

@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class PreferenceUpdate {
  /// Returns a new [PreferenceUpdate] instance.
  PreferenceUpdate({required this.changes});

  @JsonKey(name: r'changes', required: true, includeIfNull: false)
  final Object changes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreferenceUpdate && other.changes == changes;

  @override
  int get hashCode => changes.hashCode;

  factory PreferenceUpdate.fromJson(Map<String, dynamic> json) =>
      _$PreferenceUpdateFromJson(json);

  Map<String, dynamic> toJson() => _$PreferenceUpdateToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
