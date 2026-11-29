// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'text_style_preset.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TextLook {

 String? get fontId; int get colorArgb; bool get bold; bool get italic; bool get underline; TextGradient? get gradient; List<TextStroke> get strokes; List<TextShadow> get shadows; TextBackground? get background;
/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextLookCopyWith<TextLook> get copyWith => _$TextLookCopyWithImpl<TextLook>(this as TextLook, _$identity);

  /// Serializes this TextLook to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextLook;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextLook&&(identical(other.fontId, _this.fontId) || other.fontId == _this.fontId)&&(identical(other.colorArgb, _this.colorArgb) || other.colorArgb == _this.colorArgb)&&(identical(other.bold, _this.bold) || other.bold == _this.bold)&&(identical(other.italic, _this.italic) || other.italic == _this.italic)&&(identical(other.underline, _this.underline) || other.underline == _this.underline)&&(identical(other.gradient, _this.gradient) || other.gradient == _this.gradient)&&const DeepCollectionEquality().equals(other.strokes, _this.strokes)&&const DeepCollectionEquality().equals(other.shadows, _this.shadows)&&(identical(other.background, _this.background) || other.background == _this.background));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextLook;
  return Object.hash(runtimeType,_this.fontId,_this.colorArgb,_this.bold,_this.italic,_this.underline,_this.gradient,const DeepCollectionEquality().hash(_this.strokes),const DeepCollectionEquality().hash(_this.shadows),_this.background);
}

@override
String toString() {
  final _this = this as TextLook;
  return 'TextLook(fontId: ${_this.fontId}, colorArgb: ${_this.colorArgb}, bold: ${_this.bold}, italic: ${_this.italic}, underline: ${_this.underline}, gradient: ${_this.gradient}, strokes: ${_this.strokes}, shadows: ${_this.shadows}, background: ${_this.background})';
}


}

/// @nodoc
abstract mixin class $TextLookCopyWith<$Res>  {
  factory $TextLookCopyWith(TextLook value, $Res Function(TextLook) _then) = _$TextLookCopyWithImpl;
@useResult
$Res call({
 String? fontId, int colorArgb, bool bold, bool italic, bool underline, TextGradient? gradient, List<TextStroke> strokes, List<TextShadow> shadows, TextBackground? background
});


$TextGradientCopyWith<$Res>? get gradient;$TextBackgroundCopyWith<$Res>? get background;

}
/// @nodoc
class _$TextLookCopyWithImpl<$Res>
    implements $TextLookCopyWith<$Res> {
  _$TextLookCopyWithImpl(this._self, this._then);

  final TextLook _self;
  final $Res Function(TextLook) _then;

/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fontId = freezed,Object? colorArgb = null,Object? bold = null,Object? italic = null,Object? underline = null,Object? gradient = freezed,Object? strokes = null,Object? shadows = null,Object? background = freezed,}) {
  return _then(TextLook(
fontId: freezed == fontId ? _self.fontId : fontId // ignore: cast_nullable_to_non_nullable
as String?,colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,bold: null == bold ? _self.bold : bold // ignore: cast_nullable_to_non_nullable
as bool,italic: null == italic ? _self.italic : italic // ignore: cast_nullable_to_non_nullable
as bool,underline: null == underline ? _self.underline : underline // ignore: cast_nullable_to_non_nullable
as bool,gradient: freezed == gradient ? _self.gradient : gradient // ignore: cast_nullable_to_non_nullable
as TextGradient?,strokes: null == strokes ? _self.strokes : strokes // ignore: cast_nullable_to_non_nullable
as List<TextStroke>,shadows: null == shadows ? _self.shadows : shadows // ignore: cast_nullable_to_non_nullable
as List<TextShadow>,background: freezed == background ? _self.background : background // ignore: cast_nullable_to_non_nullable
as TextBackground?,
  ));
}
/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextGradientCopyWith<$Res>? get gradient {
    if (_self.gradient == null) {
    return null;
  }

  return $TextGradientCopyWith<$Res>(_self.gradient!, (value) {
    return _then(_self.copyWith(gradient: value));
  });
}/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextBackgroundCopyWith<$Res>? get background {
    if (_self.background == null) {
    return null;
  }

  return $TextBackgroundCopyWith<$Res>(_self.background!, (value) {
    return _then(_self.copyWith(background: value));
  });
}
}


/// Adds pattern-matching-related methods to [TextLook].
extension TextLookPatterns on TextLook {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextLook value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextLook() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextLook value)  $default,){
final _that = this;
switch (_that) {
case _TextLook():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextLook value)?  $default,){
final _that = this;
switch (_that) {
case _TextLook() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? fontId,  int colorArgb,  bool bold,  bool italic,  bool underline,  TextGradient? gradient,  List<TextStroke> strokes,  List<TextShadow> shadows,  TextBackground? background)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextLook() when $default != null:
return $default(_that.fontId,_that.colorArgb,_that.bold,_that.italic,_that.underline,_that.gradient,_that.strokes,_that.shadows,_that.background);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? fontId,  int colorArgb,  bool bold,  bool italic,  bool underline,  TextGradient? gradient,  List<TextStroke> strokes,  List<TextShadow> shadows,  TextBackground? background)  $default,) {final _that = this;
switch (_that) {
case _TextLook():
return $default(_that.fontId,_that.colorArgb,_that.bold,_that.italic,_that.underline,_that.gradient,_that.strokes,_that.shadows,_that.background);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? fontId,  int colorArgb,  bool bold,  bool italic,  bool underline,  TextGradient? gradient,  List<TextStroke> strokes,  List<TextShadow> shadows,  TextBackground? background)?  $default,) {final _that = this;
switch (_that) {
case _TextLook() when $default != null:
return $default(_that.fontId,_that.colorArgb,_that.bold,_that.italic,_that.underline,_that.gradient,_that.strokes,_that.shadows,_that.background);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextLook extends TextLook {
  const _TextLook({this.fontId, this.colorArgb = TextStyleLimits.defaultColorArgb, this.bold = false, this.italic = false, this.underline = false, this.gradient,  List<TextStroke> strokes = const <TextStroke>[],  List<TextShadow> shadows = const <TextShadow>[], this.background}): _strokes = strokes,_shadows = shadows,super._();
  factory _TextLook.fromJson(Map<String, dynamic> json) => _$TextLookFromJson(json);

@override final  String? fontId;
@override@JsonKey() final  int colorArgb;
@override@JsonKey() final  bool bold;
@override@JsonKey() final  bool italic;
@override@JsonKey() final  bool underline;
@override final  TextGradient? gradient;
 final  List<TextStroke> _strokes;
@override@JsonKey() List<TextStroke> get strokes {
  if (_strokes is EqualUnmodifiableListView) return _strokes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_strokes);
}

 final  List<TextShadow> _shadows;
@override@JsonKey() List<TextShadow> get shadows {
  if (_shadows is EqualUnmodifiableListView) return _shadows;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_shadows);
}

@override final  TextBackground? background;

/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextLookCopyWith<_TextLook> get copyWith => __$TextLookCopyWithImpl<_TextLook>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextLookToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextLook&&(identical(other.fontId, fontId) || other.fontId == fontId)&&(identical(other.colorArgb, colorArgb) || other.colorArgb == colorArgb)&&(identical(other.bold, bold) || other.bold == bold)&&(identical(other.italic, italic) || other.italic == italic)&&(identical(other.underline, underline) || other.underline == underline)&&(identical(other.gradient, gradient) || other.gradient == gradient)&&const DeepCollectionEquality().equals(other.strokes, _strokes)&&const DeepCollectionEquality().equals(other.shadows, _shadows)&&(identical(other.background, background) || other.background == background));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,fontId,colorArgb,bold,italic,underline,gradient,const DeepCollectionEquality().hash(_strokes),const DeepCollectionEquality().hash(_shadows),background);
}

@override
String toString() {
    return 'TextLook(fontId: $fontId, colorArgb: $colorArgb, bold: $bold, italic: $italic, underline: $underline, gradient: $gradient, strokes: $strokes, shadows: $shadows, background: $background)';
}


}

/// @nodoc
abstract mixin class _$TextLookCopyWith<$Res> implements $TextLookCopyWith<$Res> {
  factory _$TextLookCopyWith(_TextLook value, $Res Function(_TextLook) _then) = __$TextLookCopyWithImpl;
@override @useResult
$Res call({
 String? fontId, int colorArgb, bool bold, bool italic, bool underline, TextGradient? gradient, List<TextStroke> strokes, List<TextShadow> shadows, TextBackground? background
});


@override $TextGradientCopyWith<$Res>? get gradient;@override $TextBackgroundCopyWith<$Res>? get background;

}
/// @nodoc
class __$TextLookCopyWithImpl<$Res>
    implements _$TextLookCopyWith<$Res> {
  __$TextLookCopyWithImpl(this._self, this._then);

  final _TextLook _self;
  final $Res Function(_TextLook) _then;

/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fontId = freezed,Object? colorArgb = null,Object? bold = null,Object? italic = null,Object? underline = null,Object? gradient = freezed,Object? strokes = null,Object? shadows = null,Object? background = freezed,}) {
  return _then(_TextLook(
fontId: freezed == fontId ? _self.fontId : fontId // ignore: cast_nullable_to_non_nullable
as String?,colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,bold: null == bold ? _self.bold : bold // ignore: cast_nullable_to_non_nullable
as bool,italic: null == italic ? _self.italic : italic // ignore: cast_nullable_to_non_nullable
as bool,underline: null == underline ? _self.underline : underline // ignore: cast_nullable_to_non_nullable
as bool,gradient: freezed == gradient ? _self.gradient : gradient // ignore: cast_nullable_to_non_nullable
as TextGradient?,strokes: null == strokes ? _self._strokes : strokes // ignore: cast_nullable_to_non_nullable
as List<TextStroke>,shadows: null == shadows ? _self._shadows : shadows // ignore: cast_nullable_to_non_nullable
as List<TextShadow>,background: freezed == background ? _self.background : background // ignore: cast_nullable_to_non_nullable
as TextBackground?,
  ));
}

/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextGradientCopyWith<$Res>? get gradient {
    if (_self.gradient == null) {
    return null;
  }

  return $TextGradientCopyWith<$Res>(_self.gradient!, (value) {
    return _then(_self.copyWith(gradient: value));
  });
}/// Create a copy of TextLook
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextBackgroundCopyWith<$Res>? get background {
    if (_self.background == null) {
    return null;
  }

  return $TextBackgroundCopyWith<$Res>(_self.background!, (value) {
    return _then(_self.copyWith(background: value));
  });
}
}


/// @nodoc
mixin _$TextStylePreset {

 String get id; TextLook get look;
/// Create a copy of TextStylePreset
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextStylePresetCopyWith<TextStylePreset> get copyWith => _$TextStylePresetCopyWithImpl<TextStylePreset>(this as TextStylePreset, _$identity);

  /// Serializes this TextStylePreset to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextStylePreset;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextStylePreset&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.look, _this.look) || other.look == _this.look));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextStylePreset;
  return Object.hash(runtimeType,_this.id,_this.look);
}

@override
String toString() {
  final _this = this as TextStylePreset;
  return 'TextStylePreset(id: ${_this.id}, look: ${_this.look})';
}


}

/// @nodoc
abstract mixin class $TextStylePresetCopyWith<$Res>  {
  factory $TextStylePresetCopyWith(TextStylePreset value, $Res Function(TextStylePreset) _then) = _$TextStylePresetCopyWithImpl;
@useResult
$Res call({
 String id, TextLook look
});


$TextLookCopyWith<$Res> get look;

}
/// @nodoc
class _$TextStylePresetCopyWithImpl<$Res>
    implements $TextStylePresetCopyWith<$Res> {
  _$TextStylePresetCopyWithImpl(this._self, this._then);

  final TextStylePreset _self;
  final $Res Function(TextStylePreset) _then;

/// Create a copy of TextStylePreset
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? look = null,}) {
  return _then(TextStylePreset(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,look: null == look ? _self.look : look // ignore: cast_nullable_to_non_nullable
as TextLook,
  ));
}
/// Create a copy of TextStylePreset
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextLookCopyWith<$Res> get look {
  
  return $TextLookCopyWith<$Res>(_self.look, (value) {
    return _then(_self.copyWith(look: value));
  });
}
}


/// Adds pattern-matching-related methods to [TextStylePreset].
extension TextStylePresetPatterns on TextStylePreset {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextStylePreset value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextStylePreset() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextStylePreset value)  $default,){
final _that = this;
switch (_that) {
case _TextStylePreset():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextStylePreset value)?  $default,){
final _that = this;
switch (_that) {
case _TextStylePreset() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  TextLook look)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextStylePreset() when $default != null:
return $default(_that.id,_that.look);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  TextLook look)  $default,) {final _that = this;
switch (_that) {
case _TextStylePreset():
return $default(_that.id,_that.look);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  TextLook look)?  $default,) {final _that = this;
switch (_that) {
case _TextStylePreset() when $default != null:
return $default(_that.id,_that.look);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextStylePreset extends TextStylePreset {
  const _TextStylePreset({required this.id, required this.look}): super._();
  factory _TextStylePreset.fromJson(Map<String, dynamic> json) => _$TextStylePresetFromJson(json);

@override final  String id;
@override final  TextLook look;

/// Create a copy of TextStylePreset
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextStylePresetCopyWith<_TextStylePreset> get copyWith => __$TextStylePresetCopyWithImpl<_TextStylePreset>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextStylePresetToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextStylePreset&&(identical(other.id, id) || other.id == id)&&(identical(other.look, look) || other.look == look));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,look);
}

@override
String toString() {
    return 'TextStylePreset(id: $id, look: $look)';
}


}

/// @nodoc
abstract mixin class _$TextStylePresetCopyWith<$Res> implements $TextStylePresetCopyWith<$Res> {
  factory _$TextStylePresetCopyWith(_TextStylePreset value, $Res Function(_TextStylePreset) _then) = __$TextStylePresetCopyWithImpl;
@override @useResult
$Res call({
 String id, TextLook look
});


@override $TextLookCopyWith<$Res> get look;

}
/// @nodoc
class __$TextStylePresetCopyWithImpl<$Res>
    implements _$TextStylePresetCopyWith<$Res> {
  __$TextStylePresetCopyWithImpl(this._self, this._then);

  final _TextStylePreset _self;
  final $Res Function(_TextStylePreset) _then;

/// Create a copy of TextStylePreset
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? look = null,}) {
  return _then(_TextStylePreset(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,look: null == look ? _self.look : look // ignore: cast_nullable_to_non_nullable
as TextLook,
  ));
}

/// Create a copy of TextStylePreset
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextLookCopyWith<$Res> get look {
  
  return $TextLookCopyWith<$Res>(_self.look, (value) {
    return _then(_self.copyWith(look: value));
  });
}
}

// dart format on
