// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clip_animation.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TimedMotion _$TimedMotionFromJson(Map<String, dynamic> json) => _TimedMotion(
  motion: $enumDecode(_$ClipMotionEnumMap, json['motion']),
  durationUs:
      (json['durationUs'] as num?)?.toInt() ??
      AnimationLimits.defaultDurationUs,
);

Map<String, dynamic> _$TimedMotionToJson(_TimedMotion instance) =>
    <String, dynamic>{
      'motion': _$ClipMotionEnumMap[instance.motion]!,
      'durationUs': instance.durationUs,
    };

const _$ClipMotionEnumMap = {
  ClipMotion.fade: 'fade',
  ClipMotion.zoomIn: 'zoomIn',
  ClipMotion.zoomOut: 'zoomOut',
  ClipMotion.slideLeft: 'slideLeft',
  ClipMotion.slideRight: 'slideRight',
  ClipMotion.slideUp: 'slideUp',
  ClipMotion.slideDown: 'slideDown',
  ClipMotion.spin: 'spin',
};

_ClipAnimation _$ClipAnimationFromJson(Map<String, dynamic> json) =>
    _ClipAnimation(
      intro: json['intro'] == null
          ? null
          : TimedMotion.fromJson(json['intro'] as Map<String, dynamic>),
      outro: json['outro'] == null
          ? null
          : TimedMotion.fromJson(json['outro'] as Map<String, dynamic>),
      combo: $enumDecodeNullable(_$ComboMotionEnumMap, json['combo']),
    );

Map<String, dynamic> _$ClipAnimationToJson(_ClipAnimation instance) =>
    <String, dynamic>{
      'intro': instance.intro?.toJson(),
      'outro': instance.outro?.toJson(),
      'combo': _$ComboMotionEnumMap[instance.combo],
    };

const _$ComboMotionEnumMap = {
  ComboMotion.kenBurnsIn: 'kenBurnsIn',
  ComboMotion.kenBurnsOut: 'kenBurnsOut',
  ComboMotion.panLeft: 'panLeft',
  ComboMotion.panRight: 'panRight',
  ComboMotion.panUp: 'panUp',
  ComboMotion.panDown: 'panDown',
  ComboMotion.rotateDrift: 'rotateDrift',
};
