import 'dart:convert';

import 'package:package/storepak/asset.dart';
import 'package:package/util/object_model.dart';
import 'package:crypto/crypto.dart';

enum Easing {
  linear,
  easeIn,
  easeOut,
  ease,
  bounce,
  bounceIn,
  bounceOut,
  elastic,
  elasticIn,
  elasticOut,
  back,
  backIn,
  backOut,
  circ,
  circIn,
  circOut,
  quad,
  quadIn,
  quadOut,
  cubic,
  cubicIn,
  cubicOut,
  quart,
  quartIn,
  quartOut,
  quint,
  quintIn,
  quintOut,
  sine,
  sineIn,
  sineOut,
  expo,
  expoIn,
  expoOut,
}

enum AEProperty {
  x,
  y,
  z,
  sizeX,
  sizeY,
  sizeZ,
  w,
  h,
  d,
  rotationX,
  rotationY,
  rotationZ,
  opacity,
  color,
  backgroundColor,
  borderColor,
  borderWidth,
  borderRadius,
  shadowColor,
  shadowOffsetX,
  shadowOffsetY,
  shadowBlur,
  clipX,
  clipY,
  bezierCurve,
}

enum ObjectType { pathNode, path, shape, text, sp3dPart, sp3dGroup, sp3dModel }

class AEAnimStep extends SerializableAsset {
  late double duration;
  late String oRef;
  late Easing easing;
  late Map<AEProperty, dynamic> props;

  AEAnimStep();

  AEAnimStep withDuration(double duration) {
    this.duration = duration;
    return this;
  }

  AEAnimStep withEasing(Easing easing) {
    this.easing = easing;
    return this;
  }

  AEAnimStep withProps(Map<AEProperty, dynamic> props) {
    this.props = props;
    return this;
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'duration': duration,
      'easing': easing.toString().split('.').last,
      'props': props.map(
        (key, value) => MapEntry(key.toString().split('.').last, value),
      ),
    };
  }

  @override
  String generateRef() {
    id = utf8.decode(
      sha256.convert(utf8.encode('$duration:$easing:$props')).bytes,
    );
    return id;
  }

  AEAnimStep withObjectRef(String oRef) {
    this.oRef = oRef;
    return this;
  }

  AEAnimStep withRef(String ref) {
    id = ref;
    return this;
  }

  static AEAnimStep fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('ref')
        .withProperty<ObjectType>('object')
        .withProperty<String>('objectRef')
        .withProperty<double>('duration')
        .withProperty<Easing>('easing')
        .withProperty<Map<AEProperty, dynamic>>('props')
        .val(values);

    List<Object> selections = obj
        .select('ref')
        .select('object')
        .select('objectRef')
        .select('duration')
        .select('easing')
        .select('props')
        .val<Object>();

    return AEAnimStep()
        .withDuration(selections[2] as double)
        .withRef(selections[0] as String)
        .withObjectRef(selections[1] as String)
        .withEasing(
          Easing.values.firstWhere(
            (e) => e.toString().split('.').last == selections[3],
          ),
        )
        .withProps(Map<AEProperty, dynamic>.from(selections[4] as Map));
  }
}

class AEAnimPak extends SerializableAsset {
  late List<(double, AEAnimStep)> steps;

  AEAnimPak();

  AEAnimPak withStep(AEAnimStep step, {double? offset = 0.0}) {
    steps.add((offset ?? 0.0, step));
    return this;
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'ref': id,
      'steps': steps
          .map((e) => {'offset': e.$1, 'step': e.$2.toJson()})
          .toList(),
    };
  }

  @override
  String generateRef() {
    id = utf8.decode(
      sha256
          .convert(
            utf8.encode(steps.map((e) => '${e.$1}:${e.$2.id}').join(',')),
          )
          .bytes,
    );
    return id;
  }

  static AEAnimPak fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<List<Map<String, dynamic>>>('steps')
        .val(values);

    List<Map<String, dynamic>> selections = obj
        .select('steps')
        .val<Map<String, dynamic>>();

    AEAnimPak pak = AEAnimPak();
    for (var step in selections) {
      pak.withStep(
        AEAnimStep.fromValues(step['step'] as Map<String, dynamic>),
        offset: (step['offset'] as double?) ?? 0.0,
      );
    }
    return pak;
  }
}
