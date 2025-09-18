class Parser {
  final List<String> _tokens;
  int _pos = 0;

  Parser._(this._tokens);

  static List<String> tokenize(String src) {
    final tokens = <String>[];
    final buffer = StringBuffer();
    bool inString = false;
    for (int i = 0; i < src.length; i++) {
      final c = src[i];
      if (c == '"') {
        buffer.write(c);
        inString = !inString;
        continue;
      }
      if (inString) {
        buffer.write(c);
        continue;
      }
      if (c == '[' || c == ']') {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString().trim());
          buffer.clear();
        }
        tokens.add(c);
        continue;
      }
      if (c == ':' || c == '\n' || c == '\r') {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString().trim());
          buffer.clear();
        }
        if (c == ':') tokens.add(':');
        continue;
      }
      if (c == ' ' || c == '\t') {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString());
          buffer.clear();
        }
        continue;
      }
      buffer.write(c);
    }
    if (buffer.isNotEmpty) tokens.add(buffer.toString());
    return tokens.where((t) => t.isNotEmpty).toList();
  }

  static dynamic parse(String src) {
    final tokens = tokenize(src);
    final p = Parser._(tokens);
    return p._parseNode();
  }

  String? _peek() => _pos < _tokens.length ? _tokens[_pos] : null;
  String? _next() => _pos < _tokens.length ? _tokens[_pos++] : null;

  dynamic _parseNode() {
    final t = _peek();
    if (t == '[') {
      _next();
      final Map<String, dynamic> map = {};
      while (_peek() != null && _peek() != ']') {
        final key = _next();
        if (key == null) break;
        if (_peek() == ':') _next();
        final val = _parseValue();
        map[key] = val;
      }
      if (_peek() == ']') _next();
      return map;
    }
    return {};
  }

  dynamic _parseValue() {
    final t = _peek();
    if (t == '[') {
      _next();
      final items = <dynamic>[];
      while (_peek() != null && _peek() != ']') {
        if (_peek() == '[') {
          items.add(_parseNode());
        } else {
          final token = _next();
          if (token != null) items.add(_parsePrimitive(token));
        }
      }
      if (_peek() == ']') _next();
      return items;
    }
    final token = _next();
    return token == null ? null : _parsePrimitive(token);
  }

  dynamic _parsePrimitive(String t) {
    if (t.startsWith('"') && t.endsWith('"')) return t.substring(1, t.length - 1).replaceAll('\"', '"');
    if (t == 'null') return null;
    if (t == 'true') return true;
    if (t == 'false') return false;
    final n = int.tryParse(t) ?? double.tryParse(t);
    if (n != null) return n;
    return t;
  }
}
