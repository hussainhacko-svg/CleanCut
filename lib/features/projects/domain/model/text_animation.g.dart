// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_animation.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TextTimedMotion _$TextTimedMotionFromJson(Map<String, dynamic> json) =>
    _TextTimedMotion(
      motion: $enumDecode(_$TextMotionEnumMap, json['motion']),
      durationUs:
          (json['durationUs'] as num?)?.toInt() ??
          AnimationLimits.defaultDurationUs,
    );

Map<String, dynamic> _$TextTimedMotionToJson(_TextTimedMotion instance) =>
    <String, dynamic>{
      'motion': _$TextMotionEnumMap[instance.motion]!,
      'durationUs': instance.durationUs,
    };

const _$TextMotionEnumMap = {
  TextMotion.fade: 'fade',
  TextMotion.zoomIn: 'zoomIn',
  TextMotion.zoomOut: 'zoomOut',
  TextMotion.slideLeft: 'slideLeft',
  TextMotion.slideRight: 'slideRight',
  TextMotion.slideUp: 'slideUp',
  TextMotion.slideDown: 'slideDown',
  TextMotion.spin: 'spin',
  TextMotion.bounce: 'bounce',
  TextMotion.pop: 'pop',
  TextMotion.typewriter: 'typewriter',
  TextMotion.letterFade: 'letterFade',
  TextMotion.wordByWord: 'wordByWord',
  TextMotion.wipe: 'wipe',
};

_TextLoopMotion _$TextLoopMotionFromJson(Map<String, dynamic> json) =>
    _TextLoopMotion(
      motion: $enumDecode(_$TextLoopEnumMap, json['motion']),
      periodUs:
          (json['periodUs'] as num?)?.toInt() ??
          TextAnimationLimits.defaultLoopPeriodUs,
    );

Map<String, dynamic> _$TextLoopMotionToJson(_TextLoopMotion instance) =>
    <String, dynamic>{
      'motion': _$TextLoopEnumMap[instance.motion]!,
      'periodUs': instance.periodUs,
    };

const _$TextLoopEnumMap = {
  TextLoop.pulse: 'pulse',
  TextLoop.swing: 'swing',
  TextLoop.float: 'float',
  TextLoop.shake: 'shake',
  TextLoop.flicker: 'flicker',
  TextLoop.heartbeat: 'heartbeat',
};

_TextAnimation _$TextAnimationFromJson(Map<String, dynamic> json) =>
    _TextAnimation(
      intro: json['intro'] == null
          ? null
          : TextTimedMotion.fromJson(json['intro'] as Map<String, dynamic>),
      outro: json['outro'] == null
          ? null
          : TextTimedMotion.fromJson(json['outro'] as Map<String, dynamic>),
      loop: json['loop'] == null
          ? null
          : TextLoopMotion.fromJson(json['loop'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$TextAnimationToJson(_TextAnimation instance) =>
    <String, dynamic>{
      'intro': instance.intro?.toJson(),
      'outro': instance.outro?.toJson(),
      'loop': instance.loop?.toJson(),
    };
