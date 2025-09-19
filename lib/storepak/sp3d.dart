import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:package/storepak/animpak.dart';
import 'package:package/storepak/asset.dart';
import 'package:package/util/object_model.dart';

enum Interpolation { linear, easeIn, easeOut, easeInOut }

class Transform3D {
  late double x = 0.0;
  late double y = 0.0;
  late double z = 0.0;
  late double rotX = 0.0;
  late double rotY = 0.0;
  late double rotZ = 0.0;
  late double scaleX = 1.0;
  late double scaleY = 1.0;
  late double scaleZ = 1.0;

  Transform3D();

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'z': z,
    'rotX': rotX,
    'rotY': rotY,
    'rotZ': rotZ,
    'scaleX': scaleX,
    'scaleY': scaleY,
    'scaleZ': scaleZ,
  };

  static Transform3D fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<double>('x')
        .withProperty<double>('y')
        .withProperty<double>('z')
        .withProperty<double>('rotX')
        .withProperty<double>('rotY')
        .withProperty<double>('rotZ')
        .withProperty<double>('scaleX')
        .withProperty<double>('scaleY')
        .withProperty<double>('scaleZ')
        .val(values);

    List<Object> s = obj
        .select('x')
        .select('y')
        .select('z')
        .select('rotX')
        .select('rotY')
        .select('rotZ')
        .select('scaleX')
        .select('scaleY')
        .select('scaleZ')
        .val<Object>();

    Transform3D t = Transform3D();
    t.x = s[0] as double;
    t.y = s[1] as double;
    t.z = s[2] as double;
    t.rotX = s[3] as double;
    t.rotY = s[4] as double;
    t.rotZ = s[5] as double;
    t.scaleX = s[6] as double;
    t.scaleY = s[7] as double;
    t.scaleZ = s[8] as double;
    return t;
  }
}

class Keyframe<T> {
  late double time = 0.0;
  late T value;
  late Interpolation interpolation = Interpolation.linear;

  Keyframe(this.time, this.value, {this.interpolation = Interpolation.linear});

  Map<String, dynamic> toJson() => {
    'time': time,
    'value': value is Transform3D ? (value as Transform3D).toJson() : value,
    'interpolation': interpolation.toString().split('.').last,
  };
}

class Part3D extends SerializableAsset {
  late String name;
  late String? groupRef;

  late String? meshRef;
  late String? extrudeFrom2DPathRef;

  late double extrusionDepth = 1.0;
  late double bevel = 0.0;
  late bool closed = true;

  late String? materialRef;

  late List<Keyframe<Transform3D>> transformKeyframes = [];

  Part3D(this.name);

  Part3D withGroup(String groupRef) {
    this.groupRef = groupRef;
    return this;
  }

  Part3D withMeshRef(String meshRef) {
    this.meshRef = meshRef;
    return this;
  }

  Part3D withExtrudeFrom2DPath(
    String pathRef, {
    double depth = 1.0,
    double bevel = 0.0,
    bool closed = true,
  }) {
    this.extrudeFrom2DPathRef = pathRef;
    this.extrusionDepth = depth;
    this.bevel = bevel;
    this.closed = closed;
    return this;
  }

  Part3D withMaterial(String materialRef) {
    this.materialRef = materialRef;
    return this;
  }

  Part3D addTransformKeyframe(
    double time,
    Transform3D transform, {
    Interpolation interpolation = Interpolation.linear,
  }) {
    transformKeyframes.add(
      Keyframe<Transform3D>(time, transform, interpolation: interpolation),
    );
    transformKeyframes.sort((a, b) => a.time.compareTo(b.time));
    return this;
  }

  Transform3D evaluateTransform(double time) {
    if (transformKeyframes.isEmpty) return Transform3D();
    if (time <= transformKeyframes.first.time)
      return transformKeyframes.first.value;
    if (time >= transformKeyframes.last.time)
      return transformKeyframes.last.value;

    Keyframe<Transform3D> left = transformKeyframes.first;
    Keyframe<Transform3D> right = transformKeyframes.last;
    for (int i = 0; i < transformKeyframes.length - 1; i++) {
      if (time >= transformKeyframes[i].time &&
          time <= transformKeyframes[i + 1].time) {
        left = transformKeyframes[i];
        right = transformKeyframes[i + 1];
        break;
      }
    }

    double span = right.time - left.time;
    double t = (time - left.time) / (span == 0 ? 1 : span);

    switch (left.interpolation) {
      case Interpolation.linear:
        break;
      case Interpolation.easeIn:
        t = t * t;
        break;
      case Interpolation.easeOut:
        t = 1 - (1 - t) * (1 - t);
        break;
      case Interpolation.easeInOut:
        t = t < 0.5 ? 2 * t * t : -1 + (4 - 2 * t) * t;
        break;
    }

    Transform3D out = Transform3D();
    out.x = left.value.x + (right.value.x - left.value.x) * t;
    out.y = left.value.y + (right.value.y - left.value.y) * t;
    out.z = left.value.z + (right.value.z - left.value.z) * t;
    out.rotX = left.value.rotX + (right.value.rotX - left.value.rotX) * t;
    out.rotY = left.value.rotY + (right.value.rotY - left.value.rotY) * t;
    out.rotZ = left.value.rotZ + (right.value.rotZ - left.value.rotZ) * t;
    out.scaleX =
        left.value.scaleX + (right.value.scaleX - left.value.scaleX) * t;
    out.scaleY =
        left.value.scaleY + (right.value.scaleY - left.value.scaleY) * t;
    out.scaleZ =
        left.value.scaleZ + (right.value.scaleZ - left.value.scaleZ) * t;
    return out;
  }

  @override
  Map<String, dynamic> toJson() => {
    'ref': id,
    'name': name,
    'groupRef': groupRef,
    'meshRef': meshRef,
    'extrudeFrom2DPathRef': extrudeFrom2DPathRef,
    'extrusionDepth': extrusionDepth,
    'bevel': bevel,
    'closed': closed,
    'materialRef': materialRef,
    'transformKeyframes': transformKeyframes.map((k) => k.toJson()).toList(),
  };

  @override
  String generateRef() {
    id = utf8.decode(
      sha256
          .convert(
            utf8.encode(
              '$name:$meshRef:$extrudeFrom2DPathRef:$extrusionDepth:$bevel:$groupRef',
            ),
          )
          .bytes,
    );
    return id;
  }

  static Part3D fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('name')
        .withProperty<String>('groupRef')
        .withProperty<String>('meshRef')
        .withProperty<String>('extrudeFrom2DPathRef')
        .withProperty<double>('extrusionDepth')
        .withProperty<double>('bevel')
        .withProperty<bool>('closed')
        .withProperty<String>('materialRef')
        .withProperty<List<Map<String, dynamic>>>('transformKeyframes')
        .val(values);

    List<Object> s = obj
        .select('name')
        .select('groupRef')
        .select('meshRef')
        .select('extrudeFrom2DPathRef')
        .select('extrusionDepth')
        .select('bevel')
        .select('closed')
        .select('materialRef')
        .select('transformKeyframes')
        .val<Object>();

    Part3D p = Part3D(s[0] as String);
    p.groupRef = s[1] as String;
    p.meshRef = s[2] as String;
    p.extrudeFrom2DPathRef = s[3] as String;
    p.extrusionDepth = s[4] as double;
    p.bevel = s[5] as double;
    p.closed = s[6] as bool;
    p.materialRef = s[7] as String;

    for (var k in s[8] as List<Map<String, dynamic>>) {
      ObjectAccessor ko = ObjectModel()
          .withProperty<double>('time')
          .withProperty<Map<String, dynamic>>('value')
          .withProperty<String>('interpolation')
          .val(k);

      List<Object> kv = ko
          .select('time')
          .select('value')
          .select('interpolation')
          .val<Object>();

      Transform3D t = Transform3D.fromValues(kv[1] as Map<String, dynamic>);
      Interpolation interp = Interpolation.values.firstWhere(
        (e) => e.toString().split('.').last == (kv[2] as String),
      );
      p.addTransformKeyframe(kv[0] as double, t, interpolation: interp);
    }

    return p;
  }
}

class PartGroup3D extends SerializableAsset {
  late String name;
  late List<String> partRefs = [];
  late bool visible = true;

  PartGroup3D(this.name);

  PartGroup3D withPartRef(String ref) {
    partRefs.add(ref);
    return this;
  }

  PartGroup3D withVisibility(bool visible) {
    this.visible = visible;
    return this;
  }

  @override
  Map<String, dynamic> toJson() => {
    'ref': id,
    'name': name,
    'partRefs': partRefs,
    'visible': visible,
  };

  @override
  String generateRef() {
    id = utf8.decode(
      sha256.convert(utf8.encode('$name:${partRefs.join(',')}:$visible')).bytes,
    );
    return id;
  }

  static PartGroup3D fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('name')
        .withProperty<List<String>>('partRefs')
        .withProperty<bool>('visible')
        .val(values);

    List<Object> s = obj
        .select('name')
        .select('partRefs')
        .select('visible')
        .val<Object>();

    PartGroup3D g = PartGroup3D(s[0] as String).withVisibility(s[2] as bool);

    for (var pr in s[1] as List<String>) {
      g.withPartRef(pr);
    }
    return g;
  }
}

class SP3DObject extends SerializableAsset {
  late String id;
  late String name;
  late List<Part3D> parts = [];
  late List<PartGroup3D> groups = [];
  late AEAnimPak animation;

  SP3DObject(this.name);

  SP3DObject withPart(Part3D part) {
    parts.add(part);
    return this;
  }

  SP3DObject withGroup(PartGroup3D group) {
    groups.add(group);
    return this;
  }

  SP3DObject withAnimation(AEAnimPak animation) {
    this.animation = animation;
    return this;
  }

  @override
  Map<String, dynamic> toJson() => {
    'ref': id,
    'name': name,
    'parts': parts.map((p) => p.toJson()).toList(),
    'groups': groups.map((g) => g.toJson()).toList(),
    'animation': animation.toJson(),
  };

  @override
  String generateRef() {
    id = utf8.decode(
      sha256
          .convert(
            utf8.encode(
              '$name:${parts.map((p) => p.id).join(',')}:${groups.map((g) => g.id).join(',')}',
            ),
          )
          .bytes,
    );
    return id;
  }

  static SP3DObject fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('name')
        .withProperty<List<Map<String, dynamic>>>('parts')
        .withProperty<List<Map<String, dynamic>>>('groups')
        .withProperty<Map<String, dynamic>>('animation')
        .val(values);

    List<Object> s = obj
        .select('name')
        .select('parts')
        .select('groups')
        .select('animation')
        .val<Object>();

    SP3DObject o = SP3DObject(
      s[0] as String,
    ).withAnimation(AEAnimPak.fromValues(s[3] as Map<String, dynamic>));

    for (var p in s[1] as List<Map<String, dynamic>>) {
      o.withPart(Part3D.fromValues(p));
    }
    for (var g in s[2] as List<Map<String, dynamic>>) {
      o.withGroup(PartGroup3D.fromValues(g));
    }

    return o;
  }
}
