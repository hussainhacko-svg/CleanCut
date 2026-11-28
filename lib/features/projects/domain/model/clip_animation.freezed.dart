// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'clip_animation.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TimedMotion {

 ClipMotion get motion; int get durationUs;
/// Create a copy of TimedMotion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TimedMotionCopyWith<TimedMotion> get copyWith => _$TimedMotionCopyWithImpl<TimedMotion>(this as TimedMotion, _$identity);

  /// Serializes this TimedMotion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TimedMotion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TimedMotion&&(identical(other.motion, _this.motion) || other.motion == _this.motion)&&(identical(other.durationUs, _this.durationUs) || other.durationUs == _this.durationUs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TimedMotion;
  return Object.hash(runtimeType,_this.motion,_this.durationUs);
}

@override
String toString() {
  final _this = this as TimedMotion;
  return 'TimedMotion(motion: ${_this.motion}, durationUs: ${_this.durationUs})';
}


}

/// @nodoc
abstract mixin class $TimedMotionCopyWith<$Res>  {
  factory $TimedMotionCopyWith(TimedMotion value, $Res Function(TimedMotion) _then) = _$TimedMotionCopyWithImpl;
@useResult
$Res call({
 ClipMotion motion, int durationUs
});




}
/// @nodoc
class _$TimedMotionCopyWithImpl<$Res>
    implements $TimedMotionCopyWith<$Res> {
  _$TimedMotionCopyWithImpl(this._self, this._then);

  final TimedMotion _self;
  final $Res Function(TimedMotion) _then;

/// Create a copy of TimedMotion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? motion = null,Object? durationUs = null,}) {
  return _then(TimedMotion(
motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as ClipMotion,durationUs: null == durationUs ? _self.durationUs : durationUs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TimedMotion].
extension TimedMotionPatterns on TimedMotion {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TimedMotion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TimedMotion() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TimedMotion value)  $default,){
final _that = this;
switch (_that) {
case _TimedMotion():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TimedMotion value)?  $default,){
final _that = this;
switch (_that) {
case _TimedMotion() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ClipMotion motion,  int durationUs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TimedMotion() when $default != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ClipMotion motion,  int durationUs)  $default,) {final _that = this;
switch (_that) {
case _TimedMotion():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ClipMotion motion,  int durationUs)?  $default,) {final _that = this;
switch (_that) {
case _TimedMotion() when $default != null:
return $default(_that.motion,_that.durationUs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TimedMotion extends TimedMotion {
  const _TimedMotion({required this.motion, this.durationUs = AnimationLimits.defaultDurationUs}): super._();
  factory _TimedMotion.fromJson(Map<String, dynamic> json) => _$TimedMotionFromJson(json);

@override final  ClipMotion motion;
@override@JsonKey() final  int durationUs;

/// Create a copy of TimedMotion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TimedMotionCopyWith<_TimedMotion> get copyWith => __$TimedMotionCopyWithImpl<_TimedMotion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TimedMotionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TimedMotion&&(identical(other.motion, motion) || other.motion == motion)&&(identical(other.durationUs, durationUs) || other.durationUs == durationUs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,motion,durationUs);
}

@override
String toString() {
    return 'TimedMotion(motion: $motion, durationUs: $durationUs)';
}


}

/// @nodoc
abstract mixin class _$TimedMotionCopyWith<$Res> implements $TimedMotionCopyWith<$Res> {
  factory _$TimedMotionCopyWith(_TimedMotion value, $Res Function(_TimedMotion) _then) = __$TimedMotionCopyWithImpl;
@override @useResult
$Res call({
 ClipMotion motion, int durationUs
});




}
/// @nodoc
class __$TimedMotionCopyWithImpl<$Res>
    implements _$TimedMotionCopyWith<$Res> {
  __$TimedMotionCopyWithImpl(this._self, this._then);

  final _TimedMotion _self;
  final $Res Function(_TimedMotion) _then;

/// Create a copy of TimedMotion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? motion = null,Object? durationUs = null,}) {
  return _then(_TimedMotion(
motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as ClipMotion,durationUs: null == durationUs ? _self.durationUs : durationUs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$ClipAnimation {

 TimedMotion? get intro; TimedMotion? get outro; ComboMotion? get combo;
/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClipAnimationCopyWith<ClipAnimation> get copyWith => _$ClipAnimationCopyWithImpl<ClipAnimation>(this as ClipAnimation, _$identity);

  /// Serializes this ClipAnimation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ClipAnimation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClipAnimation&&(identical(other.intro, _this.intro) || other.intro == _this.intro)&&(identical(other.outro, _this.outro) || other.outro == _this.outro)&&(identical(other.combo, _this.combo) || other.combo == _this.combo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClipAnimation;
  return Object.hash(runtimeType,_this.intro,_this.outro,_this.combo);
}

@override
String toString() {
  final _this = this as ClipAnimation;
  return 'ClipAnimation(intro: ${_this.intro}, outro: ${_this.outro}, combo: ${_this.combo})';
}


}

/// @nodoc
abstract mixin class $ClipAnimationCopyWith<$Res>  {
  factory $ClipAnimationCopyWith(ClipAnimation value, $Res Function(ClipAnimation) _then) = _$ClipAnimationCopyWithImpl;
@useResult
$Res call({
 TimedMotion? intro, TimedMotion? outro, ComboMotion? combo
});


$TimedMotionCopyWith<$Res>? get intro;$TimedMotionCopyWith<$Res>? get outro;

}
/// @nodoc
class _$ClipAnimationCopyWithImpl<$Res>
    implements $ClipAnimationCopyWith<$Res> {
  _$ClipAnimationCopyWithImpl(this._self, this._then);

  final ClipAnimation _self;
  final $Res Function(ClipAnimation) _then;

/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? intro = freezed,Object? outro = freezed,Object? combo = freezed,}) {
  return _then(ClipAnimation(
intro: freezed == intro ? _self.intro : intro // ignore: cast_nullable_to_non_nullable
as TimedMotion?,outro: freezed == outro ? _self.outro : outro // ignore: cast_nullable_to_non_nullable
as TimedMotion?,combo: freezed == combo ? _self.combo : combo // ignore: cast_nullable_to_non_nullable
as ComboMotion?,
  ));
}
/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TimedMotionCopyWith<$Res>? get intro {
    if (_self.intro == null) {
    return null;
  }

  return $TimedMotionCopyWith<$Res>(_self.intro!, (value) {
    return _then(_self.copyWith(intro: value));
  });
}/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TimedMotionCopyWith<$Res>? get outro {
    if (_self.outro == null) {
    return null;
  }

  return $TimedMotionCopyWith<$Res>(_self.outro!, (value) {
    return _then(_self.copyWith(outro: value));
  });
}
}


/// Adds pattern-matching-related methods to [ClipAnimation].
extension ClipAnimationPatterns on ClipAnimation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClipAnimation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClipAnimation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClipAnimation value)  $default,){
final _that = this;
switch (_that) {
case _ClipAnimation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClipAnimation value)?  $default,){
final _that = this;
switch (_that) {
case _ClipAnimation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TimedMotion? intro,  TimedMotion? outro,  ComboMotion? combo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClipAnimation() when $default != null:
return $default(_that.intro,_that.outro,_that.combo);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TimedMotion? intro,  TimedMotion? outro,  ComboMotion? combo)  $default,) {final _that = this;
switch (_that) {
case _ClipAnimation():
return $default(_that.intro,_that.outro,_that.combo);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TimedMotion? intro,  TimedMotion? outro,  ComboMotion? combo)?  $default,) {final _that = this;
switch (_that) {
case _ClipAnimation() when $default != null:
return $default(_that.intro,_that.outro,_that.combo);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ClipAnimation extends ClipAnimation {
  const _ClipAnimation({this.intro, this.outro, this.combo}): super._();
  factory _ClipAnimation.fromJson(Map<String, dynamic> json) => _$ClipAnimationFromJson(json);

@override final  TimedMotion? intro;
@override final  TimedMotion? outro;
@override final  ComboMotion? combo;

/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClipAnimationCopyWith<_ClipAnimation> get copyWith => __$ClipAnimationCopyWithImpl<_ClipAnimation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClipAnimationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClipAnimation&&(identical(other.intro, intro) || other.intro == intro)&&(identical(other.outro, outro) || other.outro == outro)&&(identical(other.combo, combo) || other.combo == combo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,intro,outro,combo);
}

@override
String toString() {
    return 'ClipAnimation(intro: $intro, outro: $outro, combo: $combo)';
}


}

/// @nodoc
abstract mixin class _$ClipAnimationCopyWith<$Res> implements $ClipAnimationCopyWith<$Res> {
  factory _$ClipAnimationCopyWith(_ClipAnimation value, $Res Function(_ClipAnimation) _then) = __$ClipAnimationCopyWithImpl;
@override @useResult
$Res call({
 TimedMotion? intro, TimedMotion? outro, ComboMotion? combo
});


@override $TimedMotionCopyWith<$Res>? get intro;@override $TimedMotionCopyWith<$Res>? get outro;

}
/// @nodoc
class __$ClipAnimationCopyWithImpl<$Res>
    implements _$ClipAnimationCopyWith<$Res> {
  __$ClipAnimationCopyWithImpl(this._self, this._then);

  final _ClipAnimation _self;
  final $Res Function(_ClipAnimation) _then;

/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? intro = freezed,Object? outro = freezed,Object? combo = freezed,}) {
  return _then(_ClipAnimation(
intro: freezed == intro ? _self.intro : intro // ignore: cast_nullable_to_non_nullable
as TimedMotion?,outro: freezed == outro ? _self.outro : outro // ignore: cast_nullable_to_non_nullable
as TimedMotion?,combo: freezed == combo ? _self.combo : combo // ignore: cast_nullable_to_non_nullable
as ComboMotion?,
  ));
}

/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TimedMotionCopyWith<$Res>? get intro {
    if (_self.intro == null) {
    return null;
  }

  return $TimedMotionCopyWith<$Res>(_self.intro!, (value) {
    return _then(_self.copyWith(intro: value));
  });
}/// Create a copy of ClipAnimation
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TimedMotionCopyWith<$Res>? get outro {
    if (_self.outro == null) {
    return null;
  }

  return $TimedMotionCopyWith<$Res>(_self.outro!, (value) {
    return _then(_self.copyWith(outro: value));
  });
}
}

// dart format on
