// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inventory_item_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InventoryItemDto {

 String get id; String get barcode; String get productName; String? get brand; String? get batchNumber; DateTime get expiryAt; int get quantity; double get confidence; bool get requiresConfirmation; String get source; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of InventoryItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InventoryItemDtoCopyWith<InventoryItemDto> get copyWith => _$InventoryItemDtoCopyWithImpl<InventoryItemDto>(this as InventoryItemDto, _$identity);

  /// Serializes this InventoryItemDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InventoryItemDto&&(identical(other.id, id) || other.id == id)&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.productName, productName) || other.productName == productName)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.batchNumber, batchNumber) || other.batchNumber == batchNumber)&&(identical(other.expiryAt, expiryAt) || other.expiryAt == expiryAt)&&(identical(other.quantity, quantity) || other.quantity == quantity)&&(identical(other.confidence, confidence) || other.confidence == confidence)&&(identical(other.requiresConfirmation, requiresConfirmation) || other.requiresConfirmation == requiresConfirmation)&&(identical(other.source, source) || other.source == source)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,barcode,productName,brand,batchNumber,expiryAt,quantity,confidence,requiresConfirmation,source,createdAt,updatedAt);

@override
String toString() {
  return 'InventoryItemDto(id: $id, barcode: $barcode, productName: $productName, brand: $brand, batchNumber: $batchNumber, expiryAt: $expiryAt, quantity: $quantity, confidence: $confidence, requiresConfirmation: $requiresConfirmation, source: $source, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $InventoryItemDtoCopyWith<$Res>  {
  factory $InventoryItemDtoCopyWith(InventoryItemDto value, $Res Function(InventoryItemDto) _then) = _$InventoryItemDtoCopyWithImpl;
@useResult
$Res call({
 String id, String barcode, String productName, String? brand, String? batchNumber, DateTime expiryAt, int quantity, double confidence, bool requiresConfirmation, String source, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$InventoryItemDtoCopyWithImpl<$Res>
    implements $InventoryItemDtoCopyWith<$Res> {
  _$InventoryItemDtoCopyWithImpl(this._self, this._then);

  final InventoryItemDto _self;
  final $Res Function(InventoryItemDto) _then;

/// Create a copy of InventoryItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? barcode = null,Object? productName = null,Object? brand = freezed,Object? batchNumber = freezed,Object? expiryAt = null,Object? quantity = null,Object? confidence = null,Object? requiresConfirmation = null,Object? source = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,barcode: null == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String,productName: null == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,batchNumber: freezed == batchNumber ? _self.batchNumber : batchNumber // ignore: cast_nullable_to_non_nullable
as String?,expiryAt: null == expiryAt ? _self.expiryAt : expiryAt // ignore: cast_nullable_to_non_nullable
as DateTime,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as double,requiresConfirmation: null == requiresConfirmation ? _self.requiresConfirmation : requiresConfirmation // ignore: cast_nullable_to_non_nullable
as bool,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [InventoryItemDto].
extension InventoryItemDtoPatterns on InventoryItemDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InventoryItemDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InventoryItemDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InventoryItemDto value)  $default,){
final _that = this;
switch (_that) {
case _InventoryItemDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InventoryItemDto value)?  $default,){
final _that = this;
switch (_that) {
case _InventoryItemDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String barcode,  String productName,  String? brand,  String? batchNumber,  DateTime expiryAt,  int quantity,  double confidence,  bool requiresConfirmation,  String source,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InventoryItemDto() when $default != null:
return $default(_that.id,_that.barcode,_that.productName,_that.brand,_that.batchNumber,_that.expiryAt,_that.quantity,_that.confidence,_that.requiresConfirmation,_that.source,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String barcode,  String productName,  String? brand,  String? batchNumber,  DateTime expiryAt,  int quantity,  double confidence,  bool requiresConfirmation,  String source,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _InventoryItemDto():
return $default(_that.id,_that.barcode,_that.productName,_that.brand,_that.batchNumber,_that.expiryAt,_that.quantity,_that.confidence,_that.requiresConfirmation,_that.source,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String barcode,  String productName,  String? brand,  String? batchNumber,  DateTime expiryAt,  int quantity,  double confidence,  bool requiresConfirmation,  String source,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _InventoryItemDto() when $default != null:
return $default(_that.id,_that.barcode,_that.productName,_that.brand,_that.batchNumber,_that.expiryAt,_that.quantity,_that.confidence,_that.requiresConfirmation,_that.source,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InventoryItemDto implements InventoryItemDto {
  const _InventoryItemDto({required this.id, required this.barcode, required this.productName, this.brand, this.batchNumber, required this.expiryAt, required this.quantity, required this.confidence, required this.requiresConfirmation, required this.source, required this.createdAt, required this.updatedAt});
  factory _InventoryItemDto.fromJson(Map<String, dynamic> json) => _$InventoryItemDtoFromJson(json);

@override final  String id;
@override final  String barcode;
@override final  String productName;
@override final  String? brand;
@override final  String? batchNumber;
@override final  DateTime expiryAt;
@override final  int quantity;
@override final  double confidence;
@override final  bool requiresConfirmation;
@override final  String source;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of InventoryItemDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InventoryItemDtoCopyWith<_InventoryItemDto> get copyWith => __$InventoryItemDtoCopyWithImpl<_InventoryItemDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InventoryItemDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InventoryItemDto&&(identical(other.id, id) || other.id == id)&&(identical(other.barcode, barcode) || other.barcode == barcode)&&(identical(other.productName, productName) || other.productName == productName)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.batchNumber, batchNumber) || other.batchNumber == batchNumber)&&(identical(other.expiryAt, expiryAt) || other.expiryAt == expiryAt)&&(identical(other.quantity, quantity) || other.quantity == quantity)&&(identical(other.confidence, confidence) || other.confidence == confidence)&&(identical(other.requiresConfirmation, requiresConfirmation) || other.requiresConfirmation == requiresConfirmation)&&(identical(other.source, source) || other.source == source)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,barcode,productName,brand,batchNumber,expiryAt,quantity,confidence,requiresConfirmation,source,createdAt,updatedAt);

@override
String toString() {
  return 'InventoryItemDto(id: $id, barcode: $barcode, productName: $productName, brand: $brand, batchNumber: $batchNumber, expiryAt: $expiryAt, quantity: $quantity, confidence: $confidence, requiresConfirmation: $requiresConfirmation, source: $source, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$InventoryItemDtoCopyWith<$Res> implements $InventoryItemDtoCopyWith<$Res> {
  factory _$InventoryItemDtoCopyWith(_InventoryItemDto value, $Res Function(_InventoryItemDto) _then) = __$InventoryItemDtoCopyWithImpl;
@override @useResult
$Res call({
 String id, String barcode, String productName, String? brand, String? batchNumber, DateTime expiryAt, int quantity, double confidence, bool requiresConfirmation, String source, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$InventoryItemDtoCopyWithImpl<$Res>
    implements _$InventoryItemDtoCopyWith<$Res> {
  __$InventoryItemDtoCopyWithImpl(this._self, this._then);

  final _InventoryItemDto _self;
  final $Res Function(_InventoryItemDto) _then;

/// Create a copy of InventoryItemDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? barcode = null,Object? productName = null,Object? brand = freezed,Object? batchNumber = freezed,Object? expiryAt = null,Object? quantity = null,Object? confidence = null,Object? requiresConfirmation = null,Object? source = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_InventoryItemDto(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,barcode: null == barcode ? _self.barcode : barcode // ignore: cast_nullable_to_non_nullable
as String,productName: null == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,batchNumber: freezed == batchNumber ? _self.batchNumber : batchNumber // ignore: cast_nullable_to_non_nullable
as String?,expiryAt: null == expiryAt ? _self.expiryAt : expiryAt // ignore: cast_nullable_to_non_nullable
as DateTime,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as double,requiresConfirmation: null == requiresConfirmation ? _self.requiresConfirmation : requiresConfirmation // ignore: cast_nullable_to_non_nullable
as bool,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
