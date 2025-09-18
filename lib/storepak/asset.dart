import 'package:package/util/object_model.dart';

enum FileType {
  sp3DObject,
  sp2DObject,
  spKeyframeTimeline,
  litNodeComposition
}

class Asset {
  final String id;
  final String name;
  final String type;
  final String fref;

  Asset(this.id, this.name, this.type, this.fref);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'fref': fref,
  };

  static Asset fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
      .withProperty<String>('id')
      .withProperty<String>('name')
      .withProperty<FileType>('type')
      .withProperty<String>('fref')
      .val(values);

    List<String> selections = obj
      .select('id')
      .select('name')
      .select('type')
      .select('fref')
      .val<String>();

    return Asset(
      selections[0],
      selections[1],
      selections[2],
      selections[3]
    );
  }
}
