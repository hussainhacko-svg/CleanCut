// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'text_clip.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TextStyleSpec {

/// Bundled font id from [TextFont.all].
 String get fontId;/// Font size as a fraction of the canvas short side (`0.02..0.35`).
 double get fontSize;/// Text fill color (`0xAARRGGBB`).
 int get colorArgb;/// Bold weight toggle.
 bool get bold;/// Italic slant toggle.
 bool get italic;/// Underline decoration toggle.
 bool get underline;/// Horizontal alignment of lines within the text box.
 TextAlignment get alignment;/// Extra tracking in em units (`-0.1..0.5`; 0 = font default).
 double get letterSpacing;/// Line-height multiplier (`0.8..2.5`).
 double get lineHeight;
/// Create a copy of TextStyleSpec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextStyleSpecCopyWith<TextStyleSpec> get copyWith => _$TextStyleSpecCopyWithImpl<TextStyleSpec>(this as TextStyleSpec, _$identity);

  /// Serializes this TextStyleSpec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextStyleSpec;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextStyleSpec&&(identical(other.fontId, _this.fontId) || other.fontId == _this.fontId)&&(identical(other.fontSize, _this.fontSize) || other.fontSize == _this.fontSize)&&(identical(other.colorArgb, _this.colorArgb) || other.colorArgb == _this.colorArgb)&&(identical(other.bold, _this.bold) || other.bold == _this.bold)&&(identical(other.italic, _this.italic) || other.italic == _this.italic)&&(identical(other.underline, _this.underline) || other.underline == _this.underline)&&(identical(other.alignment, _this.alignment) || other.alignment == _this.alignment)&&(identical(other.letterSpacing, _this.letterSpacing) || other.letterSpacing == _this.letterSpacing)&&(identical(other.lineHeight, _this.lineHeight) || other.lineHeight == _this.lineHeight));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextStyleSpec;
  return Object.hash(runtimeType,_this.fontId,_this.fontSize,_this.colorArgb,_this.bold,_this.italic,_this.underline,_this.alignment,_this.letterSpacing,_this.lineHeight);
}

@override
String toString() {
  final _this = this as TextStyleSpec;
  return 'TextStyleSpec(fontId: ${_this.fontId}, fontSize: ${_this.fontSize}, colorArgb: ${_this.colorArgb}, bold: ${_this.bold}, italic: ${_this.italic}, underline: ${_this.underline}, alignment: ${_this.alignment}, letterSpacing: ${_this.letterSpacing}, lineHeight: ${_this.lineHeight})';
}


}

/// @nodoc
abstract mixin class $TextStyleSpecCopyWith<$Res>  {
  factory $TextStyleSpecCopyWith(TextStyleSpec value, $Res Function(TextStyleSpec) _then) = _$TextStyleSpecCopyWithImpl;
@useResult
$Res call({
 String fontId, double fontSize, int colorArgb, bool bold, bool italic, bool underline, TextAlignment alignment, double letterSpacing, double lineHeight
});




}
/// @nodoc
class _$TextStyleSpecCopyWithImpl<$Res>
    implements $TextStyleSpecCopyWith<$Res> {
  _$TextStyleSpecCopyWithImpl(this._self, this._then);

  final TextStyleSpec _self;
  final $Res Function(TextStyleSpec) _then;

/// Create a copy of TextStyleSpec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fontId = null,Object? fontSize = null,Object? colorArgb = null,Object? bold = null,Object? italic = null,Object? underline = null,Object? alignment = null,Object? letterSpacing = null,Object? lineHeight = null,}) {
  return _then(TextStyleSpec(
fontId: null == fontId ? _self.fontId : fontId // ignore: cast_nullable_to_non_nullable
as String,fontSize: null == fontSize ? _self.fontSize : fontSize // ignore: cast_nullable_to_non_nullable
as double,colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,bold: null == bold ? _self.bold : bold // ignore: cast_nullable_to_non_nullable
as bool,italic: null == italic ? _self.italic : italic // ignore: cast_nullable_to_non_nullable
as bool,underline: null == underline ? _self.underline : underline // ignore: cast_nullable_to_non_nullable
as bool,alignment: null == alignment ? _self.alignment : alignment // ignore: cast_nullable_to_non_nullable
as TextAlignment,letterSpacing: null == letterSpacing ? _self.letterSpacing : letterSpacing // ignore: cast_nullable_to_non_nullable
as double,lineHeight: null == lineHeight ? _self.lineHeight : lineHeight // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [TextStyleSpec].
extension TextStyleSpecPatterns on TextStyleSpec {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextStyleSpec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextStyleSpec() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextStyleSpec value)  $default,){
final _that = this;
switch (_that) {
case _TextStyleSpec():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextStyleSpec value)?  $default,){
final _that = this;
switch (_that) {
case _TextStyleSpec() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String fontId,  double fontSize,  int colorArgb,  bool bold,  bool italic,  bool underline,  TextAlignment alignment,  double letterSpacing,  double lineHeight)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextStyleSpec() when $default != null:
return $default(_that.fontId,_that.fontSize,_that.colorArgb,_that.bold,_that.italic,_that.underline,_that.alignment,_that.letterSpacing,_that.lineHeight);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String fontId,  double fontSize,  int colorArgb,  bool bold,  bool italic,  bool underline,  TextAlignment alignment,  double letterSpacing,  double lineHeight)  $default,) {final _that = this;
switch (_that) {
case _TextStyleSpec():
return $default(_that.fontId,_that.fontSize,_that.colorArgb,_that.bold,_that.italic,_that.underline,_that.alignment,_that.letterSpacing,_that.lineHeight);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String fontId,  double fontSize,  int colorArgb,  bool bold,  bool italic,  bool underline,  TextAlignment alignment,  double letterSpacing,  double lineHeight)?  $default,) {final _that = this;
switch (_that) {
case _TextStyleSpec() when $default != null:
return $default(_that.fontId,_that.fontSize,_that.colorArgb,_that.bold,_that.italic,_that.underline,_that.alignment,_that.letterSpacing,_that.lineHeight);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextStyleSpec extends TextStyleSpec {
  const _TextStyleSpec({this.fontId = TextFont.defaultId, this.fontSize = TextStyleLimits.defaultFontSize, this.colorArgb = TextStyleLimits.defaultColorArgb, this.bold = false, this.italic = false, this.underline = false, this.alignment = TextAlignment.center, this.letterSpacing = 0.0, this.lineHeight = TextStyleLimits.defaultLineHeight}): super._();
  factory _TextStyleSpec.fromJson(Map<String, dynamic> json) => _$TextStyleSpecFromJson(json);

/// Bundled font id from [TextFont.all].
@override@JsonKey() final  String fontId;
/// Font size as a fraction of the canvas short side (`0.02..0.35`).
@override@JsonKey() final  double fontSize;
/// Text fill color (`0xAARRGGBB`).
@override@JsonKey() final  int colorArgb;
/// Bold weight toggle.
@override@JsonKey() final  bool bold;
/// Italic slant toggle.
@override@JsonKey() final  bool italic;
/// Underline decoration toggle.
@override@JsonKey() final  bool underline;
/// Horizontal alignment of lines within the text box.
@override@JsonKey() final  TextAlignment alignment;
/// Extra tracking in em units (`-0.1..0.5`; 0 = font default).
@override@JsonKey() final  double letterSpacing;
/// Line-height multiplier (`0.8..2.5`).
@override@JsonKey() final  double lineHeight;

/// Create a copy of TextStyleSpec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextStyleSpecCopyWith<_TextStyleSpec> get copyWith => __$TextStyleSpecCopyWithImpl<_TextStyleSpec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextStyleSpecToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextStyleSpec&&(identical(other.fontId, fontId) || other.fontId == fontId)&&(identical(other.fontSize, fontSize) || other.fontSize == fontSize)&&(identical(other.colorArgb, colorArgb) || other.colorArgb == colorArgb)&&(identical(other.bold, bold) || other.bold == bold)&&(identical(other.italic, italic) || other.italic == italic)&&(identical(other.underline, underline) || other.underline == underline)&&(identical(other.alignment, alignment) || other.alignment == alignment)&&(identical(other.letterSpacing, letterSpacing) || other.letterSpacing == letterSpacing)&&(identical(other.lineHeight, lineHeight) || other.lineHeight == lineHeight));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,fontId,fontSize,colorArgb,bold,italic,underline,alignment,letterSpacing,lineHeight);
}

@override
String toString() {
    return 'TextStyleSpec(fontId: $fontId, fontSize: $fontSize, colorArgb: $colorArgb, bold: $bold, italic: $italic, underline: $underline, alignment: $alignment, letterSpacing: $letterSpacing, lineHeight: $lineHeight)';
}


}

/// @nodoc
abstract mixin class _$TextStyleSpecCopyWith<$Res> implements $TextStyleSpecCopyWith<$Res> {
  factory _$TextStyleSpecCopyWith(_TextStyleSpec value, $Res Function(_TextStyleSpec) _then) = __$TextStyleSpecCopyWithImpl;
@override @useResult
$Res call({
 String fontId, double fontSize, int colorArgb, bool bold, bool italic, bool underline, TextAlignment alignment, double letterSpacing, double lineHeight
});




}
/// @nodoc
class __$TextStyleSpecCopyWithImpl<$Res>
    implements _$TextStyleSpecCopyWith<$Res> {
  __$TextStyleSpecCopyWithImpl(this._self, this._then);

  final _TextStyleSpec _self;
  final $Res Function(_TextStyleSpec) _then;

/// Create a copy of TextStyleSpec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fontId = null,Object? fontSize = null,Object? colorArgb = null,Object? bold = null,Object? italic = null,Object? underline = null,Object? alignment = null,Object? letterSpacing = null,Object? lineHeight = null,}) {
  return _then(_TextStyleSpec(
fontId: null == fontId ? _self.fontId : fontId // ignore: cast_nullable_to_non_nullable
as String,fontSize: null == fontSize ? _self.fontSize : fontSize // ignore: cast_nullable_to_non_nullable
as double,colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,bold: null == bold ? _self.bold : bold // ignore: cast_nullable_to_non_nullable
as bool,italic: null == italic ? _self.italic : italic // ignore: cast_nullable_to_non_nullable
as bool,underline: null == underline ? _self.underline : underline // ignore: cast_nullable_to_non_nullable
as bool,alignment: null == alignment ? _self.alignment : alignment // ignore: cast_nullable_to_non_nullable
as TextAlignment,letterSpacing: null == letterSpacing ? _self.letterSpacing : letterSpacing // ignore: cast_nullable_to_non_nullable
as double,lineHeight: null == lineHeight ? _self.lineHeight : lineHeight // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$TextClip {

 String get id; String get text; int get durationUs; TextStyleSpec get style; ClipTransform get transform;
/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextClipCopyWith<TextClip> get copyWith => _$TextClipCopyWithImpl<TextClip>(this as TextClip, _$identity);

  /// Serializes this TextClip to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextClip;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextClip&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.durationUs, _this.durationUs) || other.durationUs == _this.durationUs)&&(identical(other.style, _this.style) || other.style == _this.style)&&(identical(other.transform, _this.transform) || other.transform == _this.transform));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextClip;
  return Object.hash(runtimeType,_this.id,_this.text,_this.durationUs,_this.style,_this.transform);
}

@override
String toString() {
  final _this = this as TextClip;
  return 'TextClip(id: ${_this.id}, text: ${_this.text}, durationUs: ${_this.durationUs}, style: ${_this.style}, transform: ${_this.transform})';
}


}

/// @nodoc
abstract mixin class $TextClipCopyWith<$Res>  {
  factory $TextClipCopyWith(TextClip value, $Res Function(TextClip) _then) = _$TextClipCopyWithImpl;
@useResult
$Res call({
 String id, String text, int durationUs, TextStyleSpec style, ClipTransform transform
});


$TextStyleSpecCopyWith<$Res> get style;$ClipTransformCopyWith<$Res> get transform;

}
/// @nodoc
class _$TextClipCopyWithImpl<$Res>
    implements $TextClipCopyWith<$Res> {
  _$TextClipCopyWithImpl(this._self, this._then);

  final TextClip _self;
  final $Res Function(TextClip) _then;

/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? text = null,Object? durationUs = null,Object? style = null,Object? transform = null,}) {
  return _then(TextClip(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,durationUs: null == durationUs ? _self.durationUs : durationUs // ignore: cast_nullable_to_non_nullable
as int,style: null == style ? _self.style : style // ignore: cast_nullable_to_non_nullable
as TextStyleSpec,transform: null == transform ? _self.transform : transform // ignore: cast_nullable_to_non_nullable
as ClipTransform,
  ));
}
/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextStyleSpecCopyWith<$Res> get style {
  
  return $TextStyleSpecCopyWith<$Res>(_self.style, (value) {
    return _then(_self.copyWith(style: value));
  });
}/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClipTransformCopyWith<$Res> get transform {
  
  return $ClipTransformCopyWith<$Res>(_self.transform, (value) {
    return _then(_self.copyWith(transform: value));
  });
}
}


/// Adds pattern-matching-related methods to [TextClip].
extension TextClipPatterns on TextClip {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextClip value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextClip() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextClip value)  $default,){
final _that = this;
switch (_that) {
case _TextClip():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextClip value)?  $default,){
final _that = this;
switch (_that) {
case _TextClip() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String text,  int durationUs,  TextStyleSpec style,  ClipTransform transform)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextClip() when $default != null:
return $default(_that.id,_that.text,_that.durationUs,_that.style,_that.transform);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String text,  int durationUs,  TextStyleSpec style,  ClipTransform transform)  $default,) {final _that = this;
switch (_that) {
case _TextClip():
return $default(_that.id,_that.text,_that.durationUs,_that.style,_that.transform);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String text,  int durationUs,  TextStyleSpec style,  ClipTransform transform)?  $default,) {final _that = this;
switch (_that) {
case _TextClip() when $default != null:
return $default(_that.id,_that.text,_that.durationUs,_that.style,_that.transform);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextClip extends TextClip {
  const _TextClip({required this.id, required this.text, required this.durationUs, this.style = const TextStyleSpec(), this.transform = const ClipTransform()}): super._();
  factory _TextClip.fromJson(Map<String, dynamic> json) => _$TextClipFromJson(json);

@override final  String id;
@override final  String text;
@override final  int durationUs;
@override@JsonKey() final  TextStyleSpec style;
@override@JsonKey() final  ClipTransform transform;

/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextClipCopyWith<_TextClip> get copyWith => __$TextClipCopyWithImpl<_TextClip>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextClipToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextClip&&(identical(other.id, id) || other.id == id)&&(identical(other.text, text) || other.text == text)&&(identical(other.durationUs, durationUs) || other.durationUs == durationUs)&&(identical(other.style, style) || other.style == style)&&(identical(other.transform, transform) || other.transform == transform));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,text,durationUs,style,transform);
}

@override
String toString() {
    return 'TextClip(id: $id, text: $text, durationUs: $durationUs, style: $style, transform: $transform)';
}


}

/// @nodoc
abstract mixin class _$TextClipCopyWith<$Res> implements $TextClipCopyWith<$Res> {
  factory _$TextClipCopyWith(_TextClip value, $Res Function(_TextClip) _then) = __$TextClipCopyWithImpl;
@override @useResult
$Res call({
 String id, String text, int durationUs, TextStyleSpec style, ClipTransform transform
});


@override $TextStyleSpecCopyWith<$Res> get style;@override $ClipTransformCopyWith<$Res> get transform;

}
/// @nodoc
class __$TextClipCopyWithImpl<$Res>
    implements _$TextClipCopyWith<$Res> {
  __$TextClipCopyWithImpl(this._self, this._then);

  final _TextClip _self;
  final $Res Function(_TextClip) _then;

/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? text = null,Object? durationUs = null,Object? style = null,Object? transform = null,}) {
  return _then(_TextClip(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,durationUs: null == durationUs ? _self.durationUs : durationUs // ignore: cast_nullable_to_non_nullable
as int,style: null == style ? _self.style : style // ignore: cast_nullable_to_non_nullable
as TextStyleSpec,transform: null == transform ? _self.transform : transform // ignore: cast_nullable_to_non_nullable
as ClipTransform,
  ));
}

/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextStyleSpecCopyWith<$Res> get style {
  
  return $TextStyleSpecCopyWith<$Res>(_self.style, (value) {
    return _then(_self.copyWith(style: value));
  });
}/// Create a copy of TextClip
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClipTransformCopyWith<$Res> get transform {
  
  return $ClipTransformCopyWith<$Res>(_self.transform, (value) {
    return _then(_self.copyWith(transform: value));
  });
}
}

// dart format on
