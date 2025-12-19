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
    // Extract children safely
    List<VisualNode> childrenNodes = [];
    if (json.containsKey('children') && json['children'] is List) {
      childrenNodes = (json['children'] as List)
          .map((c) {
            if (c is Map<String, dynamic>) {
              return VisualNode.fromJson(c);
            }
            return null;
          })
          .whereType<VisualNode>()
          .toList();
    }
    // Handle single child properties that are also nodes (e.g. child, body, appBar, leading, etc.)
    // For the list of children, we usually treat them as a "children" property.
    // However, some widgets like Scaffold have "body", "appBar".
    // VisualNode simplifies this by treating EVERYTHING as properties, except explicit "children" lists?
    // OR we recursively parse known widget-pointer properties.
    // user request: "List<VisualNode> children" implies a tree structure.
    // But for "child": {...} properties, we might keep them in properties as Maps OR pars them too?
    // Let's stick to the User's example:
    // "properties" map containing generic data, and "children" list.
    // But wait, if type='scaffold', 'body' is a child node.

    // Modification: To allow full reconstruction, we must keep non-list children in properties
    // OR recursively parse them into a generic structure.
    // The simplest way to start is to parse the standard JSON map, keeping "properties" as the map WITHOUT children,
    // and "children" as the list of children.

    final Map<String, dynamic> props = Map.from(json);
    props.remove('type');
    props.remove('children');

    // Recursive search for other nested widgets in properties?
    // For now, let's strictly follow the provided example which implies "children" list usage.
    // If a widget has a "child" property, we will treat it as a property storage for now
    // UNLESS we decide to traverse it.
    // User Example:
    /*
      class VisualNode {
        String type;
        Map<String, dynamic> properties;
        List<VisualNode> children;
        ...
        Map<String, dynamic> toJson() {
           return { "type": type, ...properties, "children": children... };
        }
      }
    */

    return VisualNode(
      type: json['type'] ?? 'unknown',
      properties: props,
      children: childrenNodes,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id, // Include ID for Editor tracking
      'type': type,
      ...properties,
    };

    if (children.isNotEmpty) {
      map['children'] = children.map((c) => c.toJson()).toList();
    }

    return map;
  }

  /// Helper to find a node by ID recursively
  VisualNode? findNode(String targetId) {
    if (id == targetId) return this;
    for (var child in children) {
      final found = child.findNode(targetId);
      if (found != null) return found;
    }
    return null;
  }

  /// Helper to remove a node by ID recursively
  bool removeNode(String targetId) {
    // Check if any direct child has the ID
    final initialLength = children.length;
    children.removeWhere((c) => c.id == targetId);
    if (children.length < initialLength) return true;

    // Recurse
    for (var child in children) {
      if (child.removeNode(targetId)) return true;
    }
    return false;
  }

  VisualNode copyWith({
    String? type,
    Map<String, dynamic>? properties,
    List<VisualNode>? children,
  }) {
    return VisualNode(
      id: id, // Keep ID
      type: type ?? this.type,
      properties: properties ?? Map.from(this.properties),
      children: children ?? List.from(this.children),
    );
  }
}
