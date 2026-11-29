// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_style_preset.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TextLook _$TextLookFromJson(Map<String, dynamic> json) => _TextLook(
  fontId: json['fontId'] as String?,
  colorArgb:
      (json['colorArgb'] as num?)?.toInt() ?? TextStyleLimits.defaultColorArgb,
  bold: json['bold'] as bool? ?? false,
  italic: json['italic'] as bool? ?? false,
  underline: json['underline'] as bool? ?? false,
  gradient: json['gradient'] == null
      ? null
      : TextGradient.fromJson(json['gradient'] as Map<String, dynamic>),
  strokes:
      (json['strokes'] as List<dynamic>?)
          ?.map((e) => TextStroke.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <TextStroke>[],
  shadows:
      (json['shadows'] as List<dynamic>?)
          ?.map((e) => TextShadow.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <TextShadow>[],
  background: json['background'] == null
      ? null
      : TextBackground.fromJson(json['background'] as Map<String, dynamic>),
);

Map<String, dynamic> _$TextLookToJson(_TextLook instance) => <String, dynamic>{
  'fontId': instance.fontId,
  'colorArgb': instance.colorArgb,
  'bold': instance.bold,
  'italic': instance.italic,
  'underline': instance.underline,
  'gradient': instance.gradient?.toJson(),
  'strokes': instance.strokes.map((e) => e.toJson()).toList(),
  'shadows': instance.shadows.map((e) => e.toJson()).toList(),
  'background': instance.background?.toJson(),
};

_TextStylePreset _$TextStylePresetFromJson(Map<String, dynamic> json) =>
    _TextStylePreset(
      id: json['id'] as String,
      look: TextLook.fromJson(json['look'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$TextStylePresetToJson(_TextStylePreset instance) =>
    <String, dynamic>{'id': instance.id, 'look': instance.look.toJson()};
