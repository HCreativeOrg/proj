import 'package:package/util/either.dart';

class ObjectModel {
  late Map<String, Either<ObjectModel, Type>> properties = {};

  ObjectModel();

  Map<String, dynamic> toJson() => properties;

  static ObjectModel fromJson(Map<String, dynamic> json) {
    final obj = ObjectModel();
    obj.properties = json.map((k, v) => MapEntry(k, v));
    return obj;
  }

  ObjectModel withObject(String name, ObjectModel obj) {
    properties[name] = Either.first(obj);
    return this;
  }

  ObjectModel withProperty<T>(String name) {
    properties[name] = Either.second(T);
    return this;
  }

  bool verify(Map<String, dynamic> json) {
    for (final entry in properties.entries) {
      final key = entry.key;
      final value = entry.value;
      if (!json.containsKey(key)) return false;
      final jsonValue = json[key];
      if (value.isFirst) {
        if (jsonValue is! Map<String, dynamic>) return false;
        if (!value.first.verify(jsonValue)) return false;
      } else if (value.isSecond) {
        if (jsonValue.runtimeType != value.second) return false;
      }
    }
    return true;
  }

  ObjectAccessor val(Map<String, dynamic> values) {
    return ObjectAccessor(properties, values);
  }
}

class ObjectAccessor {
  final Map<String, Either<ObjectModel, Type>> types;
  final Map<String, dynamic> values;

  late List<String> path = ["."];
  late List<String> selections = [];

  ObjectAccessor(this.types, this.values, {path = const ["."], selections = const []});

  ObjectAccessor at(String pathSeg) {
    path.add(pathSeg);
    return this;
  }

  ObjectAccessor select(String property) {
    selections.add(property);
    return this;
  }

  List<T> val<T>() {
    dynamic current = values;

    for (final seg in path.skip(1)) {
      if (current is! Map<String, dynamic>) {
        throw StateError('Path segment "$seg" cannot be applied to non-object: $current');
      }
      if (!current.containsKey(seg)) {
        throw StateError('Path segment "$seg" not found in object');
      }
      current = current[seg];
    }

    if (current is! Map<String, dynamic>) {
      if (selections.isEmpty) {
        final casted = current as T?;
        return casted == null ? <T>[] : <T>[casted];
      }
      throw StateError('Selected properties require an object at path, found: ${current.runtimeType}');
    }

    Either<ObjectModel, Type>? lookupType(String propName, Map<String, Either<ObjectModel, Type>> typesMap) {
      return typesMap.containsKey(propName) ? typesMap[propName] : null;
    }

    final props = selections.isNotEmpty ? selections : types.keys.toList();

    final List<T> results = [];

    for (final prop in props) {
      if (!current.containsKey(prop)) continue;

      final val = current[prop];

      final expected = lookupType(prop, types);

      if (expected == null) {
        final casted = val as T?;
        if (casted != null) results.add(casted);
        continue;
      }

      if (expected.isFirst) {
        if (val is! Map<String, dynamic>) continue;
        if (T == Map || T == dynamic || T == Object) {
          results.add(val as T);
          continue;
        }
        final casted = val as T?;
        if (casted != null) results.add(casted);
      } else if (expected.isSecond) {
        final expectedType = expected.second;
        if (val.runtimeType != expectedType) continue;
        final casted = val as T?;
        if (casted != null) results.add(casted);
      }
    }

    return results;
  }
}