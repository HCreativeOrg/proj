import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:package/storepak/animpak.dart';
import 'package:package/storepak/asset.dart';
import 'package:package/util/object_model.dart';

enum ControlPoint { linear, quadratic, cubic }

class PathPoint extends SerializableAsset {
  late double x;
  late double y;

  late double tension = 0.0;
  late double continuity = 0.0;
  late double bias = 0.0;

  late List<double> handles = [0.0, 0.0];

  late ControlPoint type = ControlPoint.linear;

  PathPoint(this.x, this.y, {this.type = ControlPoint.linear});

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'x': x,
    'y': y,
    'tension': tension,
    'continuity': continuity,
    'bias': bias,
    'handles': handles,
  };

  PathPoint withTCB(double tension, double continuity, double bias) {
    this.tension = tension;
    this.continuity = continuity;
    this.bias = bias;
    return this;
  }

  PathPoint withHandles(double handleIn, double handleOut) {
    handles = [handleIn, handleOut];
    return this;
  }

  static PathPoint fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<double>('x')
        .withProperty<double>('y')
        .withProperty<double>('tension')
        .withProperty<double>('continuity')
        .withProperty<double>('bias')
        .withProperty<List<double>>('handles')
        .val(values);

    List<Object> selections = obj
        .select('x')
        .select('y')
        .select('tension')
        .select('continuity')
        .select('bias')
        .select('handles')
        .val<Object>();

    return PathPoint(selections[0] as double, selections[1] as double)
        .withTCB(
          selections[2] as double,
          selections[3] as double,
          selections[4] as double,
        )
        .withHandles(
          (selections[5] as List<double>)[0],
          (selections[5] as List<double>)[1],
        );
  }

  @override
  String generateRef() {
    id = utf8.decode(
      sha256
          .convert(
            utf8.encode(
              '$x:$y:$tension:$continuity:$bias:${handles.join(',')}',
            ),
          )
          .bytes,
    );
    return id;
  }
}

class AEPath extends SerializableAsset {
  late List<PathPoint> controlPoints = [];
  late String id;

  AEPath();

  @override
  Map<String, dynamic> toJson() => {'ref': id, 'controlPoints': controlPoints};

  @override
  String generateRef() {
    id = utf8.decode(
      sha256
          .convert(
            utf8.encode(
              controlPoints.map((e) => '${e.x},${e.y},${e.type}').join(';'),
            ),
          )
          .bytes,
    );
    return id;
  }

  AEPath withControlPoint((double, double) controlPoint, ControlPoint type) {
    controlPoints.add(PathPoint(controlPoint.$1, controlPoint.$2, type: type));
    return this;
  }

  (double, double) at(double t) {
    int n = controlPoints.length;
    if (n == 0) {
      return (0, 0);
    }
    if (n == 1 || t <= 0) {
      return (controlPoints[0].x, controlPoints[0].y);
    }
    if (t >= 1) {
      return (controlPoints[n - 1].x, controlPoints[n - 1].y);
    }

    double scaledT = t * (n - 1);
    int segment = scaledT.floor();
    double localT = scaledT - segment;

    for (int i = 0; i < n - 1; i++) {
      if (segment == i) {
        switch (controlPoints[i].type) {
          case ControlPoint.linear:
            double x =
                controlPoints[i].x +
                (controlPoints[i + 1].x - controlPoints[i].x) * localT;
            double y =
                controlPoints[i].y +
                (controlPoints[i + 1].y - controlPoints[i].y) * localT;
            return (x, y);
          case ControlPoint.quadratic:
            double x =
                (1 - localT) * (1 - localT) * controlPoints[i].x +
                2 *
                    (1 - localT) *
                    localT *
                    ((controlPoints[i].x + controlPoints[i + 1].x) / 2) +
                localT * localT * controlPoints[i + 1].x;
            double y =
                (1 - localT) * (1 - localT) * controlPoints[i].y +
                2 *
                    (1 - localT) *
                    localT *
                    ((controlPoints[i].y + controlPoints[i + 1].y) / 2) +
                localT * localT * controlPoints[i + 1].y;
            return (x, y);
          case ControlPoint.cubic:
            double x =
                (1 - localT) *
                    (1 - localT) *
                    (1 - localT) *
                    controlPoints[i].x +
                3 *
                    (1 - localT) *
                    (1 - localT) *
                    localT *
                    (controlPoints[i].x + controlPoints[i].handles[1]) +
                3 *
                    (1 - localT) *
                    localT *
                    localT *
                    (controlPoints[i + 1].x + controlPoints[i + 1].handles[0]) +
                localT * localT * localT * controlPoints[i + 1].x;
            double y =
                (1 - localT) *
                    (1 - localT) *
                    (1 - localT) *
                    controlPoints[i].y +
                3 *
                    (1 - localT) *
                    (1 - localT) *
                    localT *
                    (controlPoints[i].y + controlPoints[i].handles[1]) +
                3 *
                    (1 - localT) *
                    localT *
                    localT *
                    (controlPoints[i + 1].y + controlPoints[i + 1].handles[0]) +
                localT * localT * localT * controlPoints[i + 1].y;
            return (x, y);
        }
      }
    }

    return (0, 0);
  }

  static double lerp2d(
    (double, double) a,
    (double, double) b,
    double t,
    bool clamp,
  ) {
    if (clamp) {
      if (t < 0) t = 0;
      if (t > 1) t = 1;
    }
    return a.$1 + (b.$1 - a.$1) * t;
  }

  static AEPath fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<List<double>>('controlPoints')
        .withProperty<List<String>>('controlPointTypes')
        .val(values);

    List<Object> selections = obj
        .select('controlPoints')
        .select('controlPointTypes')
        .val<Object>();

    AEPath bezier = AEPath();
    List<double> cps = selections[0] as List<double>;
    List<String> cptStrs = selections[1] as List<String>;
    for (int i = 0; i < cps.length; i++) {
      ControlPoint type = ControlPoint.values.firstWhere(
        (e) => e.toString().split('.').last == cptStrs[i],
      );
      bezier.withControlPoint((cps[i * 2], cps[i * 2 + 1]), type);
    }
    return bezier;
  }
}

class PathGroup extends SerializableAsset {
  late String name;
  late List<String> pathRefs = [];
  late bool visible = true;

  PathGroup(this.name);

  PathGroup withPathRef(String ref) {
    pathRefs.add(ref);
    return this;
  }

  PathGroup withVisibility(bool visible) {
    this.visible = visible;
    return this;
  }

  @override
  Map<String, dynamic> toJson() => {
    'ref': id,
    'name': name,
    'pathRefs': pathRefs,
    'visible': visible,
  };

  @override
  String generateRef() {
    id = utf8.decode(
      sha256.convert(utf8.encode('$name:${pathRefs.join(',')}:$visible')).bytes,
    );
    return id;
  }

  static PathGroup fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('name')
        .withProperty<List<String>>('pathRefs')
        .withProperty<bool>('visible')
        .val(values);

    List<Object> selections = obj
        .select('name')
        .select('pathRefs')
        .select('visible')
        .val<Object>();

    PathGroup pg = PathGroup(
      selections[0] as String,
    ).withVisibility(selections[2] as bool);

    for (var pr in selections[1] as List<String>) {
      pg.withPathRef(pr);
    }

    return pg;
  }
}

class AERasterShape {
  late String assetRef;
  late double x = 0.0;
  late double y = 0.0;
  late double scaleX = 1.0;
  late double scaleY = 1.0;
  late double rotation = 0.0;
  late double opacity = 1.0;

  AERasterShape(this.assetRef);

  Map<String, dynamic> toJson() => {
    'assetRef': assetRef,
    'x': x,
    'y': y,
    'scaleX': scaleX,
    'scaleY': scaleY,
    'rotation': rotation,
    'opacity': opacity,
  };

  AERasterShape withPosition(double x, double y) {
    this.x = x;
    this.y = y;
    return this;
  }

  AERasterShape withScale(double scaleX, double scaleY) {
    this.scaleX = scaleX;
    this.scaleY = scaleY;
    return this;
  }

  AERasterShape withRotation(double rotation) {
    this.rotation = rotation;
    return this;
  }

  AERasterShape withOpacity(double opacity) {
    this.opacity = opacity;
    return this;
  }
}

enum BlendMode {
  normal,
  multiply,
  screen,
  overlay,
  darken,
  lighten,
  colorDodge,
  colorBurn,
  hardLight,
  softLight,
  difference,
  exclusion,
  hue,
  saturation,
  color,
  luminosity,
}

class PositionedAsset extends SerializableAsset {
  late String assetRef;
  late double x = 0.0;
  late double y = 0.0;
  late double scaleX = 1.0;
  late double scaleY = 1.0;
  late double rotation = 0.0;
  late double opacity = 1.0;
  late BlendMode blendMode = BlendMode.normal;

  PositionedAsset(this.assetRef);

  @override
  Map<String, dynamic> toJson() => {
    'assetRef': assetRef,
    'x': x,
    'y': y,
    'scaleX': scaleX,
    'scaleY': scaleY,
    'rotation': rotation,
    'opacity': opacity,
    'blendMode': blendMode.toString().split('.').last,
  };

  PositionedAsset withPosition(double x, double y) {
    this.x = x;
    this.y = y;
    return this;
  }

  PositionedAsset withScale(double scaleX, double scaleY) {
    this.scaleX = scaleX;
    this.scaleY = scaleY;
    return this;
  }

  PositionedAsset withRotation(double rotation) {
    this.rotation = rotation;
    return this;
  }

  PositionedAsset withOpacity(double opacity) {
    this.opacity = opacity;
    return this;
  }

  PositionedAsset withBlendMode(BlendMode blendMode) {
    this.blendMode = blendMode;
    return this;
  }

  @override
  String generateRef() {
    return utf8.decode(
      sha256
          .convert(
            utf8.encode(
              '$assetRef:$x:$y:$scaleX:$scaleY:$rotation:$opacity:$blendMode',
            ),
          )
          .bytes,
    );
  }

  static PositionedAsset fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('assetRef')
        .withProperty<double>('x')
        .withProperty<double>('y')
        .withProperty<double>('scaleX')
        .withProperty<double>('scaleY')
        .withProperty<double>('rotation')
        .withProperty<double>('opacity')
        .withProperty<String>('blendMode')
        .val(values);

    List<Object> selections = obj
        .select('assetRef')
        .select('x')
        .select('y')
        .select('scaleX')
        .select('scaleY')
        .select('rotation')
        .select('opacity')
        .select('blendMode')
        .val<Object>();

    PositionedAsset pa = PositionedAsset(selections[0] as String)
        .withPosition(selections[1] as double, selections[2] as double)
        .withScale(selections[3] as double, selections[4] as double)
        .withRotation(selections[5] as double)
        .withOpacity(selections[6] as double)
        .withBlendMode(
          BlendMode.values.firstWhere(
            (e) => e.toString().split('.').last == (selections[7] as String),
          ),
        );

    return pa;
  }
}

class Layer extends SerializableAsset {
  late String name;
  late List<PositionedAsset> interpolatedAssets = [];
  late List<String> pathRefs = [];
  late bool visible = true;

  Layer(this.name);

  @override
  Map<String, dynamic> toJson() => {
    'ref': id,
    'name': name,
    'interpolatedAssets': interpolatedAssets.map((e) => e.toJson()).toList(),
    'pathRefs': pathRefs,
    'visible': visible,
  };

  Layer withAsset(PositionedAsset asset) {
    interpolatedAssets.add(asset);
    return this;
  }

  Layer withPathRef(String pathRef) {
    pathRefs.add(pathRef);
    return this;
  }

  Layer withVisibility(bool visible) {
    this.visible = visible;
    return this;
  }

  @override
  String generateRef() {
    id = utf8.decode(
      sha256
          .convert(
            utf8.encode(
              '$name:${interpolatedAssets.map((e) => e.id).join(',')}:${pathRefs.join(',')}:$visible',
            ),
          )
          .bytes,
    );
    return id;
  }

  static Layer fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<String>('name')
        .withProperty<List<Map<String, dynamic>>>('interpolatedAssets')
        .withProperty<List<String>>('pathRefs')
        .withProperty<bool>('visible')
        .val(values);

    List<Object> selections = obj
        .select('name')
        .select('interpolatedAssets')
        .select('pathRefs')
        .select('visible')
        .val<Object>();

    Layer layer = Layer(
      selections[0] as String,
    ).withVisibility(selections[3] as bool);

    for (var pa in selections[1] as List<Map<String, dynamic>>) {
      layer.withAsset(PositionedAsset.fromValues(pa));
    }
    for (var pr in selections[2] as List<String>) {
      layer.withPathRef(pr);
    }
    return layer;
  }
}

class SP2DObject extends SerializableAsset {
  late List<Layer> layers = [];
  late List<PathGroup> groups = [];
  late AEAnimPak animation;

  SP2DObject();

  @override
  Map<String, dynamic> toJson() => {
    'ref': id,
    'layers': layers.map((e) => e.toJson()).toList(),
    'groups': groups.map((e) => e.toJson()).toList(),
    'animation': animation.toJson(),
  };

  SP2DObject withLayer(Layer layer) {
    layers.add(layer);
    return this;
  }

  SP2DObject withGroup(PathGroup group) {
    groups.add(group);
    return this;
  }

  SP2DObject withAnimation(AEAnimPak animation) {
    this.animation = animation;
    return this;
  }

  @override
  String generateRef() {
    id = utf8.decode(
      sha256
          .convert(
            utf8.encode('${layers.map((e) => e.id).join(',')}:${animation.id}'),
          )
          .bytes,
    );
    return id;
  }

  static SP2DObject fromValues(Map<String, dynamic> values) {
    ObjectAccessor obj = ObjectModel()
        .withProperty<List<Map<String, dynamic>>>('layers')
        .withProperty<List<Map<String, dynamic>>>('groups')
        .withProperty<Map<String, dynamic>>('animation')
        .val(values);

    List<Object> selections = obj
        .select('layers')
        .select('groups')
        .select('animation')
        .val<Object>();

    SP2DObject sp2d = SP2DObject().withAnimation(
      AEAnimPak.fromValues(selections[2] as Map<String, dynamic>),
    );

    for (var layer in selections[0] as List<Map<String, dynamic>>) {
      sp2d.withLayer(Layer.fromValues(layer));
    }
    for (var group in selections[1] as List<Map<String, dynamic>>) {
      sp2d.withGroup(PathGroup.fromValues(group));
    }
    return sp2d;
  }
}

enum SP2DSteps {
  pathStart,
  pathPoint,
  curvePoint,
  pathEnd,

  assetImport,
  assetPlace,
  assetTransform,
  assetStyle,

  layerCreate,
  layerVisibility,
  layerOrder,
  layerDelete,

  animationCreate,
  animationKeyframe,
  animationDelete,
}
