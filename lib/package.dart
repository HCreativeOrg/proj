import 'package:package/storepak/asset.dart';
import 'package:package/storepak/sp2d.dart';
import 'package:package/util/change.dart';
import 'dart:convert';

import 'package:package/util/object_model.dart';
import 'package:package/util/parser.dart';
import 'package:package/util/vers.dart';

class AEProj {
  late String name;
  late VersionReference currentRevision;
  late List<VersionReference> revisions = <VersionReference>[];
  late List<Asset> assets = <Asset>[];
  late List<SP2DObject> twoDTimelines = <SP2DObject>[];
  late List<(Enum?, ObjectModel)> changeTypes = <(Enum?, ObjectModel)>[];
  late Map<String, dynamic> attrs = <String, dynamic>{};

  AEProj();

  AEProj withName(String name) {
    this.name = name;
    return this;
  }

  AEProj withCurrentRevision(int revision) {
    currentRevision = revisions.firstWhere(
      (v) => v.revisionReference == revision,
      orElse: () => VersionReference(revision),
    );
    return this;
  }

  AEProj withRevision(VersionReference revision) {
    revisions.add(revision);
    return this;
  }

  AEProj withAsset(Asset asset) {
    assets.add(asset);
    return this;
  }

  AEProj withAttr(String key, dynamic value) {
    attrs[key] = value;
    return this;
  }

  AEProj withChangeType<T extends Enum, V extends ObjectModel>(
    T type,
    V object,
  ) {
    changeTypes.add((type, object));
    return this;
  }

  String build() {
    String serializeValue(dynamic v) {
      if (v == null) return 'null';
      if (v is String) return '"${v.replaceAll('"', '\\"')}"';
      if (v is num || v is bool) return v.toString();
      if (v is Map) {
        final parts = <String>[];
        v.forEach((k, val) {
          parts.add('$k:${serializeValue(val)}');
        });
        return '[${parts.join(' ')}]';
      }
      if (v is Iterable) {
        final parts = v.map((e) => serializeValue(e)).toList();
        return '[${parts.join(' ')}]';
      }
      return '"${jsonEncode(v)}"';
    }

    final parts = <String>[];
    parts.add('name:${serializeValue(name)}');
    parts.add('rev:${serializeValue(currentRevision.generate())}');

    if (attrs.isNotEmpty) {
      parts.add('attrs:${serializeValue(attrs).replaceAll('"', '')}');
      parts.removeWhere(
        (p) => p.startsWith('attrs:') && p.endsWith(']') == false,
      );
      parts.add('attrs:${serializeValue(attrs)}');
    }

    final rootParts = <String>[];
    rootParts.add('name:${serializeValue(name)}');
    rootParts.add('rev:${serializeValue(currentRevision.generate())}');
    if (attrs.isNotEmpty) rootParts.add('attrs:${serializeValue(attrs)}');
    if (revisions.isNotEmpty) {
      rootParts.add(
        'revisions:${serializeValue(revisions.map((r) => revisionToMap(r)).toList())}',
      );
    }
    if (assets.isNotEmpty) {
      rootParts.add(
        'assets:${serializeValue(assets.map((a) => a.toJson()).toList())}',
      );
    }
    if (changeTypes.isNotEmpty) {
      rootParts.add(
        'changeTypes:${serializeValue(changeTypes.map((e) => {
              'type': e.$1.toString(),
              'schema': e.$2.toJson(),
            }).toList())}',
      );
    }
    if (twoDTimelines.isNotEmpty) {
      rootParts.add(
        'twoDTimelines:${serializeValue(twoDTimelines.map((t) => t.toJson()).toList())}',
      );
    }

    return '[${rootParts.join(' ')}]';
  }

  List<dynamic> revChangesToList(VersionReference r) {
    return r.changes.map((c) => c.toJson()).toList();
  }

  Map<String, dynamic> revisionToMap(VersionReference r) {
    return {
      'revision': r.revisionReference,
      'ref': r.generate(),
      'changes': r.changes.map((c) => c.toJson()).toList(),
    };
  }

  static AEProj fromString(String encoded, {ObjectModel? schema}) {
    final node = Parser.parse(encoded);

    if (schema != null && node is Map<String, dynamic>) {
      if (!schema.verify(node)) {
        throw FormatException(
          'Input does not match the provided ObjectModel schema',
        );
      }
    }

    AEProj encoder = AEProj();
    if (node is Map<String, dynamic>) {
      encoder.name = node['name']?.toString() ?? '';
      if (node.containsKey('attrs') && node['attrs'] is Map) {
        encoder.attrs = Map<String, dynamic>.from(node['attrs'] as Map);
      }

      encoder.revisions = <VersionReference>[];
      if (node.containsKey('revisions') && node['revisions'] is List) {
        for (final r in node['revisions'] as List) {
          if (r is Map<String, dynamic>) {
            final revision = r['revision'] is int
                ? r['revision'] as int
                : int.tryParse(r['revision']?.toString() ?? '') ?? 0;
            VersionReference vr = VersionReference(revision);
            final changes = r['changes'] as List? ?? [];
            for (final ch in changes) {
              if (ch is Map<String, dynamic>) {
                final typeStr = ch['type']?.toString() ?? '';
                final type = encoder.changeTypes
                    .map((e) => e.$1)
                    .firstWhere(
                      (t) => t.toString() == typeStr,
                      orElse: () => null,
                    );
                final object = ch['values'] is Map
                    ? ObjectModel.fromJson(ch['values'] as Map<String, dynamic>)
                    : ObjectModel();
                if (type != null) vr = vr.withChange(Change(type, object));
              }
            }
            encoder.revisions.add(vr);
          }
        }
      }

      if (node.containsKey('rev')) {
        final refStr = node['rev']?.toString();
        if (refStr != null && encoder.revisions.isNotEmpty) {
          final found = encoder.revisions.firstWhere(
            (v) =>
                v.generate() == refStr ||
                v.revisionReference.toString() == refStr.split(':').first,
            orElse: () => encoder.revisions.last,
          );
          encoder.currentRevision = found;
        }
      } else if (encoder.revisions.isNotEmpty) {
        encoder.currentRevision = encoder.revisions.last;
      }

      encoder.assets = <Asset>[];
      if (node.containsKey('assets') && node['assets'] is List) {
        for (final a in node['assets'] as List) {
          if (a is Map<String, dynamic>) {
            encoder.assets.add(Asset.fromValues(a));
          }
        }
      }

      return encoder;
    }
    throw FormatException('Input string could not be parsed into an AEProj');
  }
}
