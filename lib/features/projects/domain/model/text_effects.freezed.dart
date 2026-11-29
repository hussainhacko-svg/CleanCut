// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'text_effects.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TextGradient {

 int get startArgb; int get endArgb; double get angleDegrees;
/// Create a copy of TextGradient
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextGradientCopyWith<TextGradient> get copyWith => _$TextGradientCopyWithImpl<TextGradient>(this as TextGradient, _$identity);

  /// Serializes this TextGradient to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextGradient;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextGradient&&(identical(other.startArgb, _this.startArgb) || other.startArgb == _this.startArgb)&&(identical(other.endArgb, _this.endArgb) || other.endArgb == _this.endArgb)&&(identical(other.angleDegrees, _this.angleDegrees) || other.angleDegrees == _this.angleDegrees));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextGradient;
  return Object.hash(runtimeType,_this.startArgb,_this.endArgb,_this.angleDegrees);
}

@override
String toString() {
  final _this = this as TextGradient;
  return 'TextGradient(startArgb: ${_this.startArgb}, endArgb: ${_this.endArgb}, angleDegrees: ${_this.angleDegrees})';
}


}

/// @nodoc
abstract mixin class $TextGradientCopyWith<$Res>  {
  factory $TextGradientCopyWith(TextGradient value, $Res Function(TextGradient) _then) = _$TextGradientCopyWithImpl;
@useResult
$Res call({
 int startArgb, int endArgb, double angleDegrees
});




}
/// @nodoc
class _$TextGradientCopyWithImpl<$Res>
    implements $TextGradientCopyWith<$Res> {
  _$TextGradientCopyWithImpl(this._self, this._then);

  final TextGradient _self;
  final $Res Function(TextGradient) _then;

/// Create a copy of TextGradient
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? startArgb = null,Object? endArgb = null,Object? angleDegrees = null,}) {
  return _then(TextGradient(
startArgb: null == startArgb ? _self.startArgb : startArgb // ignore: cast_nullable_to_non_nullable
as int,endArgb: null == endArgb ? _self.endArgb : endArgb // ignore: cast_nullable_to_non_nullable
as int,angleDegrees: null == angleDegrees ? _self.angleDegrees : angleDegrees // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [TextGradient].
extension TextGradientPatterns on TextGradient {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextGradient value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextGradient() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextGradient value)  $default,){
final _that = this;
switch (_that) {
case _TextGradient():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextGradient value)?  $default,){
final _that = this;
switch (_that) {
case _TextGradient() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int startArgb,  int endArgb,  double angleDegrees)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextGradient() when $default != null:
return $default(_that.startArgb,_that.endArgb,_that.angleDegrees);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int startArgb,  int endArgb,  double angleDegrees)  $default,) {final _that = this;
switch (_that) {
case _TextGradient():
return $default(_that.startArgb,_that.endArgb,_that.angleDegrees);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int startArgb,  int endArgb,  double angleDegrees)?  $default,) {final _that = this;
switch (_that) {
case _TextGradient() when $default != null:
return $default(_that.startArgb,_that.endArgb,_that.angleDegrees);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextGradient extends TextGradient {
  const _TextGradient({this.startArgb = TextEffectLimits.defaultGradientStartArgb, this.endArgb = TextEffectLimits.defaultGradientEndArgb, this.angleDegrees = TextEffectLimits.defaultGradientAngle}): super._();
  factory _TextGradient.fromJson(Map<String, dynamic> json) => _$TextGradientFromJson(json);

@override@JsonKey() final  int startArgb;
@override@JsonKey() final  int endArgb;
@override@JsonKey() final  double angleDegrees;

/// Create a copy of TextGradient
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextGradientCopyWith<_TextGradient> get copyWith => __$TextGradientCopyWithImpl<_TextGradient>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextGradientToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextGradient&&(identical(other.startArgb, startArgb) || other.startArgb == startArgb)&&(identical(other.endArgb, endArgb) || other.endArgb == endArgb)&&(identical(other.angleDegrees, angleDegrees) || other.angleDegrees == angleDegrees));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,startArgb,endArgb,angleDegrees);
}

@override
String toString() {
    return 'TextGradient(startArgb: $startArgb, endArgb: $endArgb, angleDegrees: $angleDegrees)';
}


}

/// @nodoc
abstract mixin class _$TextGradientCopyWith<$Res> implements $TextGradientCopyWith<$Res> {
  factory _$TextGradientCopyWith(_TextGradient value, $Res Function(_TextGradient) _then) = __$TextGradientCopyWithImpl;
@override @useResult
$Res call({
 int startArgb, int endArgb, double angleDegrees
});




}
/// @nodoc
class __$TextGradientCopyWithImpl<$Res>
    implements _$TextGradientCopyWith<$Res> {
  __$TextGradientCopyWithImpl(this._self, this._then);

  final _TextGradient _self;
  final $Res Function(_TextGradient) _then;

/// Create a copy of TextGradient
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? startArgb = null,Object? endArgb = null,Object? angleDegrees = null,}) {
  return _then(_TextGradient(
startArgb: null == startArgb ? _self.startArgb : startArgb // ignore: cast_nullable_to_non_nullable
as int,endArgb: null == endArgb ? _self.endArgb : endArgb // ignore: cast_nullable_to_non_nullable
as int,angleDegrees: null == angleDegrees ? _self.angleDegrees : angleDegrees // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$TextStroke {

 int get colorArgb;/// Ring thickness as a fraction of the font size.
 double get width;
/// Create a copy of TextStroke
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextStrokeCopyWith<TextStroke> get copyWith => _$TextStrokeCopyWithImpl<TextStroke>(this as TextStroke, _$identity);

  /// Serializes this TextStroke to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextStroke;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextStroke&&(identical(other.colorArgb, _this.colorArgb) || other.colorArgb == _this.colorArgb)&&(identical(other.width, _this.width) || other.width == _this.width));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextStroke;
  return Object.hash(runtimeType,_this.colorArgb,_this.width);
}

@override
String toString() {
  final _this = this as TextStroke;
  return 'TextStroke(colorArgb: ${_this.colorArgb}, width: ${_this.width})';
}


}

/// @nodoc
abstract mixin class $TextStrokeCopyWith<$Res>  {
  factory $TextStrokeCopyWith(TextStroke value, $Res Function(TextStroke) _then) = _$TextStrokeCopyWithImpl;
@useResult
$Res call({
 int colorArgb, double width
});




}
/// @nodoc
class _$TextStrokeCopyWithImpl<$Res>
    implements $TextStrokeCopyWith<$Res> {
  _$TextStrokeCopyWithImpl(this._self, this._then);

  final TextStroke _self;
  final $Res Function(TextStroke) _then;

/// Create a copy of TextStroke
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? colorArgb = null,Object? width = null,}) {
  return _then(TextStroke(
colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [TextStroke].
extension TextStrokePatterns on TextStroke {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextStroke value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextStroke() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextStroke value)  $default,){
final _that = this;
switch (_that) {
case _TextStroke():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextStroke value)?  $default,){
final _that = this;
switch (_that) {
case _TextStroke() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int colorArgb,  double width)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextStroke() when $default != null:
return $default(_that.colorArgb,_that.width);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int colorArgb,  double width)  $default,) {final _that = this;
switch (_that) {
case _TextStroke():
return $default(_that.colorArgb,_that.width);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int colorArgb,  double width)?  $default,) {final _that = this;
switch (_that) {
case _TextStroke() when $default != null:
return $default(_that.colorArgb,_that.width);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextStroke extends TextStroke {
  const _TextStroke({this.colorArgb = TextEffectLimits.defaultStrokeArgb, this.width = TextEffectLimits.defaultStrokeWidth}): super._();
  factory _TextStroke.fromJson(Map<String, dynamic> json) => _$TextStrokeFromJson(json);

@override@JsonKey() final  int colorArgb;
/// Ring thickness as a fraction of the font size.
@override@JsonKey() final  double width;

/// Create a copy of TextStroke
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextStrokeCopyWith<_TextStroke> get copyWith => __$TextStrokeCopyWithImpl<_TextStroke>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextStrokeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextStroke&&(identical(other.colorArgb, colorArgb) || other.colorArgb == colorArgb)&&(identical(other.width, width) || other.width == width));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,colorArgb,width);
}

@override
String toString() {
    return 'TextStroke(colorArgb: $colorArgb, width: $width)';
}


}

/// @nodoc
abstract mixin class _$TextStrokeCopyWith<$Res> implements $TextStrokeCopyWith<$Res> {
  factory _$TextStrokeCopyWith(_TextStroke value, $Res Function(_TextStroke) _then) = __$TextStrokeCopyWithImpl;
@override @useResult
$Res call({
 int colorArgb, double width
});




}
/// @nodoc
class __$TextStrokeCopyWithImpl<$Res>
    implements _$TextStrokeCopyWith<$Res> {
  __$TextStrokeCopyWithImpl(this._self, this._then);

  final _TextStroke _self;
  final $Res Function(_TextStroke) _then;

/// Create a copy of TextStroke
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? colorArgb = null,Object? width = null,}) {
  return _then(_TextStroke(
colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,width: null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$TextShadow {

 int get colorArgb;/// Offset length as a fraction of the font size.
 double get distance;/// Offset direction in degrees (0 = right, 90 = down).
 double get angleDegrees;/// Blur radius as a fraction of the font size (0 = hard edge).
 double get blur;
/// Create a copy of TextShadow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextShadowCopyWith<TextShadow> get copyWith => _$TextShadowCopyWithImpl<TextShadow>(this as TextShadow, _$identity);

  /// Serializes this TextShadow to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextShadow;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextShadow&&(identical(other.colorArgb, _this.colorArgb) || other.colorArgb == _this.colorArgb)&&(identical(other.distance, _this.distance) || other.distance == _this.distance)&&(identical(other.angleDegrees, _this.angleDegrees) || other.angleDegrees == _this.angleDegrees)&&(identical(other.blur, _this.blur) || other.blur == _this.blur));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextShadow;
  return Object.hash(runtimeType,_this.colorArgb,_this.distance,_this.angleDegrees,_this.blur);
}

@override
String toString() {
  final _this = this as TextShadow;
  return 'TextShadow(colorArgb: ${_this.colorArgb}, distance: ${_this.distance}, angleDegrees: ${_this.angleDegrees}, blur: ${_this.blur})';
}


}

/// @nodoc
abstract mixin class $TextShadowCopyWith<$Res>  {
  factory $TextShadowCopyWith(TextShadow value, $Res Function(TextShadow) _then) = _$TextShadowCopyWithImpl;
@useResult
$Res call({
 int colorArgb, double distance, double angleDegrees, double blur
});




}
/// @nodoc
class _$TextShadowCopyWithImpl<$Res>
    implements $TextShadowCopyWith<$Res> {
  _$TextShadowCopyWithImpl(this._self, this._then);

  final TextShadow _self;
  final $Res Function(TextShadow) _then;

/// Create a copy of TextShadow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? colorArgb = null,Object? distance = null,Object? angleDegrees = null,Object? blur = null,}) {
  return _then(TextShadow(
colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,distance: null == distance ? _self.distance : distance // ignore: cast_nullable_to_non_nullable
as double,angleDegrees: null == angleDegrees ? _self.angleDegrees : angleDegrees // ignore: cast_nullable_to_non_nullable
as double,blur: null == blur ? _self.blur : blur // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [TextShadow].
extension TextShadowPatterns on TextShadow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextShadow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextShadow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextShadow value)  $default,){
final _that = this;
switch (_that) {
case _TextShadow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextShadow value)?  $default,){
final _that = this;
switch (_that) {
case _TextShadow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int colorArgb,  double distance,  double angleDegrees,  double blur)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextShadow() when $default != null:
return $default(_that.colorArgb,_that.distance,_that.angleDegrees,_that.blur);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int colorArgb,  double distance,  double angleDegrees,  double blur)  $default,) {final _that = this;
switch (_that) {
case _TextShadow():
return $default(_that.colorArgb,_that.distance,_that.angleDegrees,_that.blur);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int colorArgb,  double distance,  double angleDegrees,  double blur)?  $default,) {final _that = this;
switch (_that) {
case _TextShadow() when $default != null:
return $default(_that.colorArgb,_that.distance,_that.angleDegrees,_that.blur);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextShadow extends TextShadow {
  const _TextShadow({this.colorArgb = TextEffectLimits.defaultShadowArgb, this.distance = TextEffectLimits.defaultShadowDistance, this.angleDegrees = TextEffectLimits.defaultShadowAngle, this.blur = TextEffectLimits.defaultShadowBlur}): super._();
  factory _TextShadow.fromJson(Map<String, dynamic> json) => _$TextShadowFromJson(json);

@override@JsonKey() final  int colorArgb;
/// Offset length as a fraction of the font size.
@override@JsonKey() final  double distance;
/// Offset direction in degrees (0 = right, 90 = down).
@override@JsonKey() final  double angleDegrees;
/// Blur radius as a fraction of the font size (0 = hard edge).
@override@JsonKey() final  double blur;

/// Create a copy of TextShadow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextShadowCopyWith<_TextShadow> get copyWith => __$TextShadowCopyWithImpl<_TextShadow>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextShadowToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextShadow&&(identical(other.colorArgb, colorArgb) || other.colorArgb == colorArgb)&&(identical(other.distance, distance) || other.distance == distance)&&(identical(other.angleDegrees, angleDegrees) || other.angleDegrees == angleDegrees)&&(identical(other.blur, blur) || other.blur == blur));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,colorArgb,distance,angleDegrees,blur);
}

@override
String toString() {
    return 'TextShadow(colorArgb: $colorArgb, distance: $distance, angleDegrees: $angleDegrees, blur: $blur)';
}


}

/// @nodoc
abstract mixin class _$TextShadowCopyWith<$Res> implements $TextShadowCopyWith<$Res> {
  factory _$TextShadowCopyWith(_TextShadow value, $Res Function(_TextShadow) _then) = __$TextShadowCopyWithImpl;
@override @useResult
$Res call({
 int colorArgb, double distance, double angleDegrees, double blur
});




}
/// @nodoc
class __$TextShadowCopyWithImpl<$Res>
    implements _$TextShadowCopyWith<$Res> {
  __$TextShadowCopyWithImpl(this._self, this._then);

  final _TextShadow _self;
  final $Res Function(_TextShadow) _then;

/// Create a copy of TextShadow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? colorArgb = null,Object? distance = null,Object? angleDegrees = null,Object? blur = null,}) {
  return _then(_TextShadow(
colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,distance: null == distance ? _self.distance : distance // ignore: cast_nullable_to_non_nullable
as double,angleDegrees: null == angleDegrees ? _self.angleDegrees : angleDegrees // ignore: cast_nullable_to_non_nullable
as double,blur: null == blur ? _self.blur : blur // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$TextBackground {

/// Box color; its alpha is the box opacity.
 int get colorArgb;/// Space between the text and the box edge, as a fraction of the font
/// size.
 double get padding;/// Corner radius as a fraction of the font size.
 double get cornerRadius;
/// Create a copy of TextBackground
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextBackgroundCopyWith<TextBackground> get copyWith => _$TextBackgroundCopyWithImpl<TextBackground>(this as TextBackground, _$identity);

  /// Serializes this TextBackground to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextBackground;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextBackground&&(identical(other.colorArgb, _this.colorArgb) || other.colorArgb == _this.colorArgb)&&(identical(other.padding, _this.padding) || other.padding == _this.padding)&&(identical(other.cornerRadius, _this.cornerRadius) || other.cornerRadius == _this.cornerRadius));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextBackground;
  return Object.hash(runtimeType,_this.colorArgb,_this.padding,_this.cornerRadius);
}

@override
String toString() {
  final _this = this as TextBackground;
  return 'TextBackground(colorArgb: ${_this.colorArgb}, padding: ${_this.padding}, cornerRadius: ${_this.cornerRadius})';
}


}

/// @nodoc
abstract mixin class $TextBackgroundCopyWith<$Res>  {
  factory $TextBackgroundCopyWith(TextBackground value, $Res Function(TextBackground) _then) = _$TextBackgroundCopyWithImpl;
@useResult
$Res call({
 int colorArgb, double padding, double cornerRadius
});




}
/// @nodoc
class _$TextBackgroundCopyWithImpl<$Res>
    implements $TextBackgroundCopyWith<$Res> {
  _$TextBackgroundCopyWithImpl(this._self, this._then);

  final TextBackground _self;
  final $Res Function(TextBackground) _then;

/// Create a copy of TextBackground
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? colorArgb = null,Object? padding = null,Object? cornerRadius = null,}) {
  return _then(TextBackground(
colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,padding: null == padding ? _self.padding : padding // ignore: cast_nullable_to_non_nullable
as double,cornerRadius: null == cornerRadius ? _self.cornerRadius : cornerRadius // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [TextBackground].
extension TextBackgroundPatterns on TextBackground {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextBackground value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextBackground() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextBackground value)  $default,){
final _that = this;
switch (_that) {
case _TextBackground():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextBackground value)?  $default,){
final _that = this;
switch (_that) {
case _TextBackground() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int colorArgb,  double padding,  double cornerRadius)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextBackground() when $default != null:
return $default(_that.colorArgb,_that.padding,_that.cornerRadius);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int colorArgb,  double padding,  double cornerRadius)  $default,) {final _that = this;
switch (_that) {
case _TextBackground():
return $default(_that.colorArgb,_that.padding,_that.cornerRadius);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int colorArgb,  double padding,  double cornerRadius)?  $default,) {final _that = this;
switch (_that) {
case _TextBackground() when $default != null:
return $default(_that.colorArgb,_that.padding,_that.cornerRadius);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextBackground extends TextBackground {
  const _TextBackground({this.colorArgb = TextEffectLimits.defaultBoxArgb, this.padding = TextEffectLimits.defaultBoxPadding, this.cornerRadius = TextEffectLimits.defaultBoxRadius}): super._();
  factory _TextBackground.fromJson(Map<String, dynamic> json) => _$TextBackgroundFromJson(json);

/// Box color; its alpha is the box opacity.
@override@JsonKey() final  int colorArgb;
/// Space between the text and the box edge, as a fraction of the font
/// size.
@override@JsonKey() final  double padding;
/// Corner radius as a fraction of the font size.
@override@JsonKey() final  double cornerRadius;

/// Create a copy of TextBackground
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextBackgroundCopyWith<_TextBackground> get copyWith => __$TextBackgroundCopyWithImpl<_TextBackground>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextBackgroundToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextBackground&&(identical(other.colorArgb, colorArgb) || other.colorArgb == colorArgb)&&(identical(other.padding, padding) || other.padding == padding)&&(identical(other.cornerRadius, cornerRadius) || other.cornerRadius == cornerRadius));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,colorArgb,padding,cornerRadius);
}

@override
String toString() {
    return 'TextBackground(colorArgb: $colorArgb, padding: $padding, cornerRadius: $cornerRadius)';
}


}

/// @nodoc
abstract mixin class _$TextBackgroundCopyWith<$Res> implements $TextBackgroundCopyWith<$Res> {
  factory _$TextBackgroundCopyWith(_TextBackground value, $Res Function(_TextBackground) _then) = __$TextBackgroundCopyWithImpl;
@override @useResult
$Res call({
 int colorArgb, double padding, double cornerRadius
});




}
/// @nodoc
class __$TextBackgroundCopyWithImpl<$Res>
    implements _$TextBackgroundCopyWith<$Res> {
  __$TextBackgroundCopyWithImpl(this._self, this._then);

  final _TextBackground _self;
  final $Res Function(_TextBackground) _then;

/// Create a copy of TextBackground
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? colorArgb = null,Object? padding = null,Object? cornerRadius = null,}) {
  return _then(_TextBackground(
colorArgb: null == colorArgb ? _self.colorArgb : colorArgb // ignore: cast_nullable_to_non_nullable
as int,padding: null == padding ? _self.padding : padding // ignore: cast_nullable_to_non_nullable
as double,cornerRadius: null == cornerRadius ? _self.cornerRadius : cornerRadius // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
