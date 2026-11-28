// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_clip.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TextStyleSpec _$TextStyleSpecFromJson(
  Map<String, dynamic> json,
) => _TextStyleSpec(
  fontId: json['fontId'] as String? ?? TextFont.defaultId,
  fontSize:
      (json['fontSize'] as num?)?.toDouble() ?? TextStyleLimits.defaultFontSize,
  colorArgb:
      (json['colorArgb'] as num?)?.toInt() ?? TextStyleLimits.defaultColorArgb,
  bold: json['bold'] as bool? ?? false,
  italic: json['italic'] as bool? ?? false,
  underline: json['underline'] as bool? ?? false,
  alignment:
      $enumDecodeNullable(_$TextAlignmentEnumMap, json['alignment']) ??
      TextAlignment.center,
  letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.0,
  lineHeight:
      (json['lineHeight'] as num?)?.toDouble() ??
      TextStyleLimits.defaultLineHeight,
);

Map<String, dynamic> _$TextStyleSpecToJson(_TextStyleSpec instance) =>
    <String, dynamic>{
      'fontId': instance.fontId,
      'fontSize': instance.fontSize,
      'colorArgb': instance.colorArgb,
      'bold': instance.bold,
      'italic': instance.italic,
      'underline': instance.underline,
      'alignment': _$TextAlignmentEnumMap[instance.alignment]!,
      'letterSpacing': instance.letterSpacing,
      'lineHeight': instance.lineHeight,
    };

const _$TextAlignmentEnumMap = {
  TextAlignment.left: 'left',
  TextAlignment.center: 'center',
  TextAlignment.right: 'right',
};

_TextClip _$TextClipFromJson(Map<String, dynamic> json) => _TextClip(
  id: json['id'] as String,
  text: json['text'] as String,
  durationUs: (json['durationUs'] as num).toInt(),
  style: json['style'] == null
      ? const TextStyleSpec()
      : TextStyleSpec.fromJson(json['style'] as Map<String, dynamic>),
  transform: json['transform'] == null
      ? const ClipTransform()
      : ClipTransform.fromJson(json['transform'] as Map<String, dynamic>),
);

Map<String, dynamic> _$TextClipToJson(_TextClip instance) => <String, dynamic>{
  'id': instance.id,
  'text': instance.text,
  'durationUs': instance.durationUs,
  'style': instance.style.toJson(),
  'transform': instance.transform.toJson(),
};
