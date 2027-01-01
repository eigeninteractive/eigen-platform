// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'preference_snapshot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PreferenceSnapshot _$PreferenceSnapshotFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PreferenceSnapshot', json, ($checkedConvert) {
      $checkKeys(json, requiredKeys: const ['preferences']);
      final val = PreferenceSnapshot(
        preferences: $checkedConvert('preferences', (v) => v as Object),
      );
      return val;
    });

Map<String, dynamic> _$PreferenceSnapshotToJson(PreferenceSnapshot instance) =>
    <String, dynamic>{'preferences': instance.preferences};
