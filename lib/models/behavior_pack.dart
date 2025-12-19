import 'package:json_annotation/json_annotation.dart';

part 'behavior_pack.g.dart';

@JsonSerializable()
class BehaviorPack {
  final Manifest manifest;
  final DatabaseInstruction databaseInstruction;
  final List<InterfaceDefinition> interfaces;

  BehaviorPack({
    required this.manifest,
    required this.databaseInstruction,
    this.interfaces = const [],
  });

  factory BehaviorPack.fromJson(Map<String, dynamic> json) =>
      _$BehaviorPackFromJson(json);
  Map<String, dynamic> toJson() => _$BehaviorPackToJson(this);
}

@JsonSerializable()
class Manifest {
  final String name;
  final String version;
  final String description;
  final String author;
  final String iconPath;
  final Map<String, String>
      roles; // e.g., "admin": "behavior/admin_interface.json"

  Manifest({
    required this.name,
    required this.version,
    required this.description,
    required this.author,
    required this.iconPath,
    required this.roles,
  });

  factory Manifest.fromJson(Map<String, dynamic> json) =>
      _$ManifestFromJson(json);
  Map<String, dynamic> toJson() => _$ManifestToJson(this);
}

@JsonSerializable()
class DatabaseInstruction {
  final List<TableDefinition> tables;

  DatabaseInstruction({required this.tables});

  factory DatabaseInstruction.fromJson(Map<String, dynamic> json) =>
      _$DatabaseInstructionFromJson(json);
  Map<String, dynamic> toJson() => _$DatabaseInstructionToJson(this);
}

@JsonSerializable()
class TableDefinition {
  final String name;
  final bool isEssential;
  final String? prefix; // For tables that use the business prefix
  final List<ColumnDefinition> columns;

  TableDefinition({
    required this.name,
    this.isEssential = false,
    this.prefix,
    required this.columns,
  });

  factory TableDefinition.fromJson(Map<String, dynamic> json) =>
      _$TableDefinitionFromJson(json);
  Map<String, dynamic> toJson() => _$TableDefinitionToJson(this);
}

@JsonSerializable()
class ColumnDefinition {
  final String name;
  final String type; // TEXT, INTEGER, REAL, BOOLEAN
  final bool isPrimaryKey;
  final bool isNullable;

  ColumnDefinition({
    required this.name,
    required this.type,
    this.isPrimaryKey = false,
    this.isNullable = true,
  });

  factory ColumnDefinition.fromJson(Map<String, dynamic> json) =>
      _$ColumnDefinitionFromJson(json);
  Map<String, dynamic> toJson() => _$ColumnDefinitionToJson(this);
}

@JsonSerializable()
class InterfaceDefinition {
  final String role;
  // Deprecated: use pages['home'] or similar. Kept for backward compat in JSON for now, but we will migrate to 'pages' primarily.
  // Actually, let's keep it simple: pages matches the structure.
  // If we want to strictly migrate, we can remove miraiJson and do a migration in fromJson.

  final Map<String, Map<String, dynamic>> pages;

  // Helper for backward compatibility or single-page view
  Map<String, dynamic> get miraiJson =>
      pages['home'] ?? (pages.isNotEmpty ? pages.values.first : {});

  InterfaceDefinition({
    required this.role,
    this.pages = const {'home': {}},
  });

  factory InterfaceDefinition.fromJson(Map<String, dynamic> json) {
    if (json['pages'] != null) {
      return _$InterfaceDefinitionFromJson(json);
    } else if (json['miraiJson'] != null) {
      // Migration path
      return InterfaceDefinition(
        role: json['role'] as String,
        pages: {'home': json['miraiJson'] as Map<String, dynamic>},
      );
    }
    return _$InterfaceDefinitionFromJson(json);
  }

  Map<String, dynamic> toJson() => _$InterfaceDefinitionToJson(this);
}
