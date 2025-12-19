import 'package:uuid/uuid.dart';

class VisualNode {
  final String id;
  String type;
  Map<String, dynamic> properties;
  List<VisualNode> children;

  VisualNode({
    String? id,
    required this.type,
    this.properties = const {},
    this.children = const [],
  }) : id = id ?? const Uuid().v4();

  factory VisualNode.fromJson(Map<String, dynamic> json) {
    // 1. Extract ID correctly
    final String? id = json['id'];

    // 2. Identify and separate properties
    final Map<String, dynamic> finalProps = {};
    final List<VisualNode> finalChildren = [];

    json.forEach((key, value) {
      if (key == 'id') return; // Handled
      if (key == 'type') return; // Handled
      if (key == 'children') {
        // Main children list
        if (value is List) {
          finalChildren.addAll(value
              .map((c) {
                if (c is Map<String, dynamic>) return VisualNode.fromJson(c);
                return null;
              })
              .whereType<VisualNode>()
              .toList());
        }
        return;
      }

      // Check for nested widgets in properties
      if (value is Map<String, dynamic> && value.containsKey('type')) {
        // Nested single widget (e.g. body, child, appBar)
        finalProps[key] = VisualNode.fromJson(value);
      } else if (value is List && value.isNotEmpty) {
        // Check if list of widgets (e.g. actions)
        bool isWidgetList = value
            .any((e) => e is Map<String, dynamic> && e.containsKey('type'));

        if (isWidgetList) {
          finalProps[key] = value.map((e) {
            if (e is Map<String, dynamic> && e.containsKey('type')) {
              return VisualNode.fromJson(e);
            }
            return e; // Keep primitives mixed in
          }).toList();
        } else {
          finalProps[key] = value;
        }
      } else {
        // Primitive or unknown property
        finalProps[key] = value;
      }
    });

    return VisualNode(
      id: id,
      type: json['type'] ?? 'unknown',
      properties: finalProps,
      children: finalChildren,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'type': type,
    };

    // Serialize properties
    properties.forEach((key, value) {
      if (value is VisualNode) {
        map[key] = value.toJson();
      } else if (value is List) {
        map[key] = value.map((e) {
          if (e is VisualNode) return e.toJson();
          return e;
        }).toList();
      } else {
        map[key] = value;
      }
    });

    if (children.isNotEmpty) {
      map['children'] = children.map((c) => c.toJson()).toList();
    }

    return map;
  }

  /// Helper to find a node by ID recursively
  VisualNode? findNode(String targetId) {
    if (id == targetId) return this;

    // Search children
    for (var child in children) {
      final found = child.findNode(targetId);
      if (found != null) return found;
    }

    // Search properties (nested widgets)
    for (var value in properties.values) {
      if (value is VisualNode) {
        final found = value.findNode(targetId);
        if (found != null) return found;
      } else if (value is List) {
        for (var item in value) {
          if (item is VisualNode) {
            final found = item.findNode(targetId);
            if (found != null) return found;
          }
        }
      }
    }
    return null;
  }

  /// Helper to remove a node by ID recursively
  bool removeNode(String targetId) {
    // 1. Check main children
    final initialLength = children.length;
    children.removeWhere((c) => c.id == targetId);
    if (children.length < initialLength) return true;

    // 2. Main children recurse
    for (var child in children) {
      if (child.removeNode(targetId)) return true;
    }

    // 3. Properties check (and recurse)
    bool removedStart = false;
    properties.forEach((key, value) {
      if (removedStart) return;

      if (value is VisualNode) {
        if (value.id == targetId) {
          // Flag for removal ( handled below )
        } else {
          if (value.removeNode(targetId)) removedStart = true;
        }
      } else if (value is List) {
        // List of widgets (e.g. actions)
        final list = value;
        final startLen = list.length;
        list.removeWhere((e) => e is VisualNode && e.id == targetId);
        if (list.length < startLen) {
          removedStart = true;
        } else {
          // Recurse inside list items
          for (var item in list) {
            if (item is VisualNode && item.removeNode(targetId)) {
              removedStart = true;
              break;
            }
          }
        }
      }
    });

    // Handle property removal (keys)
    final keysToRemove = <String>[];
    properties.forEach((key, value) {
      if (value is VisualNode && value.id == targetId) {
        keysToRemove.add(key);
      }
    });

    if (keysToRemove.isNotEmpty) {
      for (var k in keysToRemove) properties.remove(k);
      return true;
    }

    return removedStart;
  }

  VisualNode copyWith({
    String? type,
    Map<String, dynamic>? properties,
    List<VisualNode>? children,
  }) {
    return VisualNode(
      id: id,
      type: type ?? this.type,
      properties: properties ?? Map.from(this.properties),
      children: children ?? List.from(this.children),
    );
  }
}
