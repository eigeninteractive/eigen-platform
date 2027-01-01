// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'preference_update.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PreferenceUpdate _$PreferenceUpdateFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PreferenceUpdate', json, ($checkedConvert) {
      $checkKeys(json, requiredKeys: const ['changes']);
      final val = PreferenceUpdate(
        changes: $checkedConvert('changes', (v) => v as Object),
      );
      return val;
    });

Map<String, dynamic> _$PreferenceUpdateToJson(PreferenceUpdate instance) =>
    <String, dynamic>{'changes': instance.changes};
