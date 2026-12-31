// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'frames.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Frames _$FramesFromJson(Map<String, dynamic> json) =>
    $checkedCreate('Frames', json, ($checkedConvert) {
      $checkKeys(
        json,
        requiredKeys: const ['frames', 'latestVersion', 'finalized'],
      );
      final val = Frames(
        frames: $checkedConvert(
          'frames',
          (v) => (v as List<dynamic>)
              .map((e) => Frame.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
        latestVersion: $checkedConvert(
          'latestVersion',
          (v) => (v as num?)?.toInt(),
        ),
        finalized: $checkedConvert('finalized', (v) => v as bool),
      );
      return val;
    });

Map<String, dynamic> _$FramesToJson(Frames instance) => <String, dynamic>{
  'frames': instance.frames.map((e) => e.toJson()).toList(),
  'latestVersion': instance.latestVersion,
  'finalized': instance.finalized,
};
