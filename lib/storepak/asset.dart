import 'dart:convert';

import 'package:package/util/object_model.dart';
import 'package:crypto/crypto.dart';

enum FileType { sp3DObject, sp2DObject, spKeyframeTimeline, litNodeComposition }

class Asset extends SerializableAsset {
  final String name;
  final String type;
  final String fref;
  late String? aref;

  Asset(this.name, this.type, this.fref);

  @override
  Map<String, dynamic> toJson() => {
    'ref': id,
    'name': name,
    'type': type,
    'fref': fref,
    'aref': aref,
  };

  @override
  String generateRef() {
    id = utf8.decode(sha256.convert(utf8.encode('$name:$type:$fref')).bytes);
    return id;
  }

  Asset withAnimation(String aref) {
    this.aref = aref;
    return this;
  }

  static Asset fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('ref')
        .withProperty<String>('name')
        .withProperty<FileType>('type')
        .withProperty<String>('fref')
        .val(values);

    List<String> selections = obj
        .select('ref')
        .select('name')
        .select('type')
        .select('fref')
        .val<String>();

    return Asset(selections[0], selections[1], selections[2]);
  }
}

abstract class SerializableAsset {
  late String id;
  Map<String, dynamic> toJson();
  String generateRef();
  static SerializableAsset fromValues(Map<String, dynamic> values) {
    throw UnimplementedError();
  }
}
