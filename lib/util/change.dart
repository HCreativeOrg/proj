import 'dart:convert';

import 'package:package/util/object_model.dart';

import 'package:crypto/crypto.dart';

class Change<T extends Enum, V extends ObjectModel> {
  final String reference;
  final T value;
  final V object;
  Change(this.value, this.object) : reference = utf8.decode(sha256.convert(utf8.encode('$object:$value')).bytes);

  Map<String, dynamic> toJson() => {
    'ref': reference,
    'type': value.toString(),
    'values': object.toJson(),
  };

  static Change<T, V> fromJson<T extends Enum, V extends ObjectModel>(
    Map<String, dynamic> json,
    T Function(String) enumParser,
    V Function(Map<String, dynamic>) objectParser,
  ) {
    final typeString = json['type'] as String;
    final value = enumParser(typeString);
    final valuesMap = json['values'] as Map<String, dynamic>;
    final object = objectParser(valuesMap);
    return Change<T, V>(value, object);
  }
}