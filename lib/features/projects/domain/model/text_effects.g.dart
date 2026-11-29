// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_effects.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TextGradient _$TextGradientFromJson(Map<String, dynamic> json) =>
    _TextGradient(
      startArgb:
          (json['startArgb'] as num?)?.toInt() ??
          TextEffectLimits.defaultGradientStartArgb,
      endArgb:
          (json['endArgb'] as num?)?.toInt() ??
          TextEffectLimits.defaultGradientEndArgb,
      angleDegrees:
          (json['angleDegrees'] as num?)?.toDouble() ??
          TextEffectLimits.defaultGradientAngle,
    );

Map<String, dynamic> _$TextGradientToJson(_TextGradient instance) =>
    <String, dynamic>{
      'startArgb': instance.startArgb,
      'endArgb': instance.endArgb,
      'angleDegrees': instance.angleDegrees,
    };

_TextStroke _$TextStrokeFromJson(Map<String, dynamic> json) => _TextStroke(
  colorArgb:
      (json['colorArgb'] as num?)?.toInt() ??
      TextEffectLimits.defaultStrokeArgb,
  width:
      (json['width'] as num?)?.toDouble() ??
      TextEffectLimits.defaultStrokeWidth,
);

Map<String, dynamic> _$TextStrokeToJson(_TextStroke instance) =>
    <String, dynamic>{'colorArgb': instance.colorArgb, 'width': instance.width};

_TextShadow _$TextShadowFromJson(Map<String, dynamic> json) => _TextShadow(
  colorArgb:
      (json['colorArgb'] as num?)?.toInt() ??
      TextEffectLimits.defaultShadowArgb,
  distance:
      (json['distance'] as num?)?.toDouble() ??
      TextEffectLimits.defaultShadowDistance,
  angleDegrees:
      (json['angleDegrees'] as num?)?.toDouble() ??
      TextEffectLimits.defaultShadowAngle,
  blur:
      (json['blur'] as num?)?.toDouble() ?? TextEffectLimits.defaultShadowBlur,
);

Map<String, dynamic> _$TextShadowToJson(_TextShadow instance) =>
    <String, dynamic>{
      'colorArgb': instance.colorArgb,
      'distance': instance.distance,
      'angleDegrees': instance.angleDegrees,
      'blur': instance.blur,
    };

_TextBackground _$TextBackgroundFromJson(Map<String, dynamic> json) =>
    _TextBackground(
      colorArgb:
          (json['colorArgb'] as num?)?.toInt() ??
          TextEffectLimits.defaultBoxArgb,
      padding:
          (json['padding'] as num?)?.toDouble() ??
          TextEffectLimits.defaultBoxPadding,
      cornerRadius:
          (json['cornerRadius'] as num?)?.toDouble() ??
          TextEffectLimits.defaultBoxRadius,
    );

Map<String, dynamic> _$TextBackgroundToJson(_TextBackground instance) =>
    <String, dynamic>{
      'colorArgb': instance.colorArgb,
      'padding': instance.padding,
      'cornerRadius': instance.cornerRadius,
    };
