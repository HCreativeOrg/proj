import 'dart:convert';

import 'package:package/util/change.dart';
import 'package:package/util/object_model.dart';
import 'package:crypto/crypto.dart';

class VersionReference {
  late int revisionReference;
  late List<Change<Enum, ObjectModel>> changes = <Change<Enum, ObjectModel>>[];

  VersionReference(this.revisionReference);

  static VersionReference fromString(String revisionString) {
    final parts = revisionString.split(":");
    if (parts.isEmpty) throw FormatException('Invalid revision string');
    final revisionReference =
        int.tryParse(parts.first) ??
        (throw FormatException('Invalid revision number'));
    return VersionReference(revisionReference);
  }

  VersionReference withChange<T extends Enum, V extends ObjectModel>(
    Change<T, V> change,
  ) {
    changes.add(change);
    return this;
  }

  String generate() {
    final bytes = utf8.encode(
      jsonEncode({
        'revision': revisionReference,
        'changes': changes
            .map(
              (c) => {'type': c.value.toString(), 'values': c.object.toJson()},
            )
            .toList(),
      }),
    );
    final digest = sha256.convert(bytes);
    return '$revisionReference:${digest.toString().substring(0, 8)}';
  }
}