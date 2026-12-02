// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'text_animation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TextTimedMotion {

 TextMotion get motion; int get durationUs;
/// Create a copy of TextTimedMotion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextTimedMotionCopyWith<TextTimedMotion> get copyWith => _$TextTimedMotionCopyWithImpl<TextTimedMotion>(this as TextTimedMotion, _$identity);

  /// Serializes this TextTimedMotion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextTimedMotion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextTimedMotion&&(identical(other.motion, _this.motion) || other.motion == _this.motion)&&(identical(other.durationUs, _this.durationUs) || other.durationUs == _this.durationUs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextTimedMotion;
  return Object.hash(runtimeType,_this.motion,_this.durationUs);
}

@override
String toString() {
  final _this = this as TextTimedMotion;
  return 'TextTimedMotion(motion: ${_this.motion}, durationUs: ${_this.durationUs})';
}


}

/// @nodoc
abstract mixin class $TextTimedMotionCopyWith<$Res>  {
  factory $TextTimedMotionCopyWith(TextTimedMotion value, $Res Function(TextTimedMotion) _then) = _$TextTimedMotionCopyWithImpl;
@useResult
$Res call({
 TextMotion motion, int durationUs
});




}
/// @nodoc
class _$TextTimedMotionCopyWithImpl<$Res>
    implements $TextTimedMotionCopyWith<$Res> {
  _$TextTimedMotionCopyWithImpl(this._self, this._then);

  final TextTimedMotion _self;
  final $Res Function(TextTimedMotion) _then;

/// Create a copy of TextTimedMotion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? motion = null,Object? durationUs = null,}) {
  return _then(TextTimedMotion(
motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as TextMotion,durationUs: null == durationUs ? _self.durationUs : durationUs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TextTimedMotion].
extension TextTimedMotionPatterns on TextTimedMotion {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextTimedMotion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextTimedMotion() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextTimedMotion value)  $default,){
final _that = this;
switch (_that) {
case _TextTimedMotion():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextTimedMotion value)?  $default,){
final _that = this;
switch (_that) {
case _TextTimedMotion() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TextMotion motion,  int durationUs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextTimedMotion() when $default != null:
return $default(_that.motion,_that.durationUs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TextMotion motion,  int durationUs)  $default,) {final _that = this;
switch (_that) {
case _TextTimedMotion():
return $default(_that.motion,_that.durationUs);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TextMotion motion,  int durationUs)?  $default,) {final _that = this;
switch (_that) {
case _TextTimedMotion() when $default != null:
return $default(_that.motion,_that.durationUs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextTimedMotion extends TextTimedMotion {
  const _TextTimedMotion({required this.motion, this.durationUs = AnimationLimits.defaultDurationUs}): super._();
  factory _TextTimedMotion.fromJson(Map<String, dynamic> json) => _$TextTimedMotionFromJson(json);

@override final  TextMotion motion;
@override@JsonKey() final  int durationUs;

/// Create a copy of TextTimedMotion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextTimedMotionCopyWith<_TextTimedMotion> get copyWith => __$TextTimedMotionCopyWithImpl<_TextTimedMotion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextTimedMotionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextTimedMotion&&(identical(other.motion, motion) || other.motion == motion)&&(identical(other.durationUs, durationUs) || other.durationUs == durationUs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,motion,durationUs);
}

@override
String toString() {
    return 'TextTimedMotion(motion: $motion, durationUs: $durationUs)';
}


}

/// @nodoc
abstract mixin class _$TextTimedMotionCopyWith<$Res> implements $TextTimedMotionCopyWith<$Res> {
  factory _$TextTimedMotionCopyWith(_TextTimedMotion value, $Res Function(_TextTimedMotion) _then) = __$TextTimedMotionCopyWithImpl;
@override @useResult
$Res call({
 TextMotion motion, int durationUs
});




}
/// @nodoc
class __$TextTimedMotionCopyWithImpl<$Res>
    implements _$TextTimedMotionCopyWith<$Res> {
  __$TextTimedMotionCopyWithImpl(this._self, this._then);

  final _TextTimedMotion _self;
  final $Res Function(_TextTimedMotion) _then;

/// Create a copy of TextTimedMotion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? motion = null,Object? durationUs = null,}) {
  return _then(_TextTimedMotion(
motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as TextMotion,durationUs: null == durationUs ? _self.durationUs : durationUs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$TextLoopMotion {

 TextLoop get motion; int get periodUs;
/// Create a copy of TextLoopMotion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextLoopMotionCopyWith<TextLoopMotion> get copyWith => _$TextLoopMotionCopyWithImpl<TextLoopMotion>(this as TextLoopMotion, _$identity);

  /// Serializes this TextLoopMotion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextLoopMotion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextLoopMotion&&(identical(other.motion, _this.motion) || other.motion == _this.motion)&&(identical(other.periodUs, _this.periodUs) || other.periodUs == _this.periodUs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextLoopMotion;
  return Object.hash(runtimeType,_this.motion,_this.periodUs);
}

@override
String toString() {
  final _this = this as TextLoopMotion;
  return 'TextLoopMotion(motion: ${_this.motion}, periodUs: ${_this.periodUs})';
}


}

/// @nodoc
abstract mixin class $TextLoopMotionCopyWith<$Res>  {
  factory $TextLoopMotionCopyWith(TextLoopMotion value, $Res Function(TextLoopMotion) _then) = _$TextLoopMotionCopyWithImpl;
@useResult
$Res call({
 TextLoop motion, int periodUs
});




}
/// @nodoc
class _$TextLoopMotionCopyWithImpl<$Res>
    implements $TextLoopMotionCopyWith<$Res> {
  _$TextLoopMotionCopyWithImpl(this._self, this._then);

  final TextLoopMotion _self;
  final $Res Function(TextLoopMotion) _then;

/// Create a copy of TextLoopMotion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? motion = null,Object? periodUs = null,}) {
  return _then(TextLoopMotion(
motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as TextLoop,periodUs: null == periodUs ? _self.periodUs : periodUs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TextLoopMotion].
extension TextLoopMotionPatterns on TextLoopMotion {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextLoopMotion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextLoopMotion() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextLoopMotion value)  $default,){
final _that = this;
switch (_that) {
case _TextLoopMotion():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextLoopMotion value)?  $default,){
final _that = this;
switch (_that) {
case _TextLoopMotion() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TextLoop motion,  int periodUs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextLoopMotion() when $default != null:
return $default(_that.motion,_that.periodUs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TextLoop motion,  int periodUs)  $default,) {final _that = this;
switch (_that) {
case _TextLoopMotion():
return $default(_that.motion,_that.periodUs);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TextLoop motion,  int periodUs)?  $default,) {final _that = this;
switch (_that) {
case _TextLoopMotion() when $default != null:
return $default(_that.motion,_that.periodUs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextLoopMotion extends TextLoopMotion {
  const _TextLoopMotion({required this.motion, this.periodUs = TextAnimationLimits.defaultLoopPeriodUs}): super._();
  factory _TextLoopMotion.fromJson(Map<String, dynamic> json) => _$TextLoopMotionFromJson(json);

@override final  TextLoop motion;
@override@JsonKey() final  int periodUs;

/// Create a copy of TextLoopMotion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextLoopMotionCopyWith<_TextLoopMotion> get copyWith => __$TextLoopMotionCopyWithImpl<_TextLoopMotion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextLoopMotionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextLoopMotion&&(identical(other.motion, motion) || other.motion == motion)&&(identical(other.periodUs, periodUs) || other.periodUs == periodUs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,motion,periodUs);
}

@override
String toString() {
    return 'TextLoopMotion(motion: $motion, periodUs: $periodUs)';
}


}

/// @nodoc
abstract mixin class _$TextLoopMotionCopyWith<$Res> implements $TextLoopMotionCopyWith<$Res> {
  factory _$TextLoopMotionCopyWith(_TextLoopMotion value, $Res Function(_TextLoopMotion) _then) = __$TextLoopMotionCopyWithImpl;
@override @useResult
$Res call({
 TextLoop motion, int periodUs
});




}
/// @nodoc
class __$TextLoopMotionCopyWithImpl<$Res>
    implements _$TextLoopMotionCopyWith<$Res> {
  __$TextLoopMotionCopyWithImpl(this._self, this._then);

  final _TextLoopMotion _self;
  final $Res Function(_TextLoopMotion) _then;

/// Create a copy of TextLoopMotion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? motion = null,Object? periodUs = null,}) {
  return _then(_TextLoopMotion(
motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as TextLoop,periodUs: null == periodUs ? _self.periodUs : periodUs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$TextAnimation {

 TextTimedMotion? get intro; TextTimedMotion? get outro; TextLoopMotion? get loop;
/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TextAnimationCopyWith<TextAnimation> get copyWith => _$TextAnimationCopyWithImpl<TextAnimation>(this as TextAnimation, _$identity);

  /// Serializes this TextAnimation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TextAnimation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TextAnimation&&(identical(other.intro, _this.intro) || other.intro == _this.intro)&&(identical(other.outro, _this.outro) || other.outro == _this.outro)&&(identical(other.loop, _this.loop) || other.loop == _this.loop));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TextAnimation;
  return Object.hash(runtimeType,_this.intro,_this.outro,_this.loop);
}

@override
String toString() {
  final _this = this as TextAnimation;
  return 'TextAnimation(intro: ${_this.intro}, outro: ${_this.outro}, loop: ${_this.loop})';
}


}

/// @nodoc
abstract mixin class $TextAnimationCopyWith<$Res>  {
  factory $TextAnimationCopyWith(TextAnimation value, $Res Function(TextAnimation) _then) = _$TextAnimationCopyWithImpl;
@useResult
$Res call({
 TextTimedMotion? intro, TextTimedMotion? outro, TextLoopMotion? loop
});


$TextTimedMotionCopyWith<$Res>? get intro;$TextTimedMotionCopyWith<$Res>? get outro;$TextLoopMotionCopyWith<$Res>? get loop;

}
/// @nodoc
class _$TextAnimationCopyWithImpl<$Res>
    implements $TextAnimationCopyWith<$Res> {
  _$TextAnimationCopyWithImpl(this._self, this._then);

  final TextAnimation _self;
  final $Res Function(TextAnimation) _then;

/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? intro = freezed,Object? outro = freezed,Object? loop = freezed,}) {
  return _then(TextAnimation(
intro: freezed == intro ? _self.intro : intro // ignore: cast_nullable_to_non_nullable
as TextTimedMotion?,outro: freezed == outro ? _self.outro : outro // ignore: cast_nullable_to_non_nullable
as TextTimedMotion?,loop: freezed == loop ? _self.loop : loop // ignore: cast_nullable_to_non_nullable
as TextLoopMotion?,
  ));
}
/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextTimedMotionCopyWith<$Res>? get intro {
    if (_self.intro == null) {
    return null;
  }

  return $TextTimedMotionCopyWith<$Res>(_self.intro!, (value) {
    return _then(_self.copyWith(intro: value));
  });
}/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextTimedMotionCopyWith<$Res>? get outro {
    if (_self.outro == null) {
    return null;
  }

  return $TextTimedMotionCopyWith<$Res>(_self.outro!, (value) {
    return _then(_self.copyWith(outro: value));
  });
}/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextLoopMotionCopyWith<$Res>? get loop {
    if (_self.loop == null) {
    return null;
  }

  return $TextLoopMotionCopyWith<$Res>(_self.loop!, (value) {
    return _then(_self.copyWith(loop: value));
  });
}
}


/// Adds pattern-matching-related methods to [TextAnimation].
extension TextAnimationPatterns on TextAnimation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TextAnimation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TextAnimation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TextAnimation value)  $default,){
final _that = this;
switch (_that) {
case _TextAnimation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TextAnimation value)?  $default,){
final _that = this;
switch (_that) {
case _TextAnimation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TextTimedMotion? intro,  TextTimedMotion? outro,  TextLoopMotion? loop)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TextAnimation() when $default != null:
return $default(_that.intro,_that.outro,_that.loop);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TextTimedMotion? intro,  TextTimedMotion? outro,  TextLoopMotion? loop)  $default,) {final _that = this;
switch (_that) {
case _TextAnimation():
return $default(_that.intro,_that.outro,_that.loop);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TextTimedMotion? intro,  TextTimedMotion? outro,  TextLoopMotion? loop)?  $default,) {final _that = this;
switch (_that) {
case _TextAnimation() when $default != null:
return $default(_that.intro,_that.outro,_that.loop);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TextAnimation extends TextAnimation {
  const _TextAnimation({this.intro, this.outro, this.loop}): super._();
  factory _TextAnimation.fromJson(Map<String, dynamic> json) => _$TextAnimationFromJson(json);

@override final  TextTimedMotion? intro;
@override final  TextTimedMotion? outro;
@override final  TextLoopMotion? loop;

/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TextAnimationCopyWith<_TextAnimation> get copyWith => __$TextAnimationCopyWithImpl<_TextAnimation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TextAnimationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TextAnimation&&(identical(other.intro, intro) || other.intro == intro)&&(identical(other.outro, outro) || other.outro == outro)&&(identical(other.loop, loop) || other.loop == loop));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,intro,outro,loop);
}

@override
String toString() {
    return 'TextAnimation(intro: $intro, outro: $outro, loop: $loop)';
}


}

/// @nodoc
abstract mixin class _$TextAnimationCopyWith<$Res> implements $TextAnimationCopyWith<$Res> {
  factory _$TextAnimationCopyWith(_TextAnimation value, $Res Function(_TextAnimation) _then) = __$TextAnimationCopyWithImpl;
@override @useResult
$Res call({
 TextTimedMotion? intro, TextTimedMotion? outro, TextLoopMotion? loop
});


@override $TextTimedMotionCopyWith<$Res>? get intro;@override $TextTimedMotionCopyWith<$Res>? get outro;@override $TextLoopMotionCopyWith<$Res>? get loop;

}
/// @nodoc
class __$TextAnimationCopyWithImpl<$Res>
    implements _$TextAnimationCopyWith<$Res> {
  __$TextAnimationCopyWithImpl(this._self, this._then);

  final _TextAnimation _self;
  final $Res Function(_TextAnimation) _then;

/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? intro = freezed,Object? outro = freezed,Object? loop = freezed,}) {
  return _then(_TextAnimation(
intro: freezed == intro ? _self.intro : intro // ignore: cast_nullable_to_non_nullable
as TextTimedMotion?,outro: freezed == outro ? _self.outro : outro // ignore: cast_nullable_to_non_nullable
as TextTimedMotion?,loop: freezed == loop ? _self.loop : loop // ignore: cast_nullable_to_non_nullable
as TextLoopMotion?,
  ));
}

/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextTimedMotionCopyWith<$Res>? get intro {
    if (_self.intro == null) {
    return null;
  }

  return $TextTimedMotionCopyWith<$Res>(_self.intro!, (value) {
    return _then(_self.copyWith(intro: value));
  });
}/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextTimedMotionCopyWith<$Res>? get outro {
    if (_self.outro == null) {
    return null;
  }

  return $TextTimedMotionCopyWith<$Res>(_self.outro!, (value) {
    return _then(_self.copyWith(outro: value));
  });
}/// Create a copy of TextAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TextLoopMotionCopyWith<$Res>? get loop {
    if (_self.loop == null) {
    return null;
  }

  return $TextLoopMotionCopyWith<$Res>(_self.loop!, (value) {
    return _then(_self.copyWith(loop: value));
  });
}
}

// dart format on
