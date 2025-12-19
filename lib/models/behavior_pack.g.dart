// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'behavior_pack.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BehaviorPack _$BehaviorPackFromJson(Map<String, dynamic> json) => BehaviorPack(
      manifest: Manifest.fromJson(json['manifest'] as Map<String, dynamic>),
      databaseInstruction: DatabaseInstruction.fromJson(
          json['databaseInstruction'] as Map<String, dynamic>),
      interfaces: (json['interfaces'] as List<dynamic>?)
              ?.map((e) =>
                  InterfaceDefinition.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$BehaviorPackToJson(BehaviorPack instance) =>
    <String, dynamic>{
      'manifest': instance.manifest,
      'databaseInstruction': instance.databaseInstruction,
      'interfaces': instance.interfaces,
    };

Manifest _$ManifestFromJson(Map<String, dynamic> json) => Manifest(
      name: json['name'] as String,
      version: json['version'] as String,
      description: json['description'] as String,
      author: json['author'] as String,
      iconPath: json['iconPath'] as String,
      roles: Map<String, String>.from(json['roles'] as Map),
    );

Map<String, dynamic> _$ManifestToJson(Manifest instance) => <String, dynamic>{
      'name': instance.name,
      'version': instance.version,
      'description': instance.description,
      'author': instance.author,
      'iconPath': instance.iconPath,
      'roles': instance.roles,
    };

DatabaseInstruction _$DatabaseInstructionFromJson(Map<String, dynamic> json) =>
    DatabaseInstruction(
      tables: (json['tables'] as List<dynamic>)
          .map((e) => TableDefinition.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$DatabaseInstructionToJson(
        DatabaseInstruction instance) =>
    <String, dynamic>{
      'tables': instance.tables,
    };

TableDefinition _$TableDefinitionFromJson(Map<String, dynamic> json) =>
    TableDefinition(
      name: json['name'] as String,
      isEssential: json['isEssential'] as bool? ?? false,
      prefix: json['prefix'] as String?,
      columns: (json['columns'] as List<dynamic>)
          .map((e) => ColumnDefinition.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$TableDefinitionToJson(TableDefinition instance) =>
    <String, dynamic>{
      'name': instance.name,
      'isEssential': instance.isEssential,
      'prefix': instance.prefix,
      'columns': instance.columns,
    };

ColumnDefinition _$ColumnDefinitionFromJson(Map<String, dynamic> json) =>
    ColumnDefinition(
      name: json['name'] as String,
      type: json['type'] as String,
      isPrimaryKey: json['isPrimaryKey'] as bool? ?? false,
      isNullable: json['isNullable'] as bool? ?? true,
    );

Map<String, dynamic> _$ColumnDefinitionToJson(ColumnDefinition instance) =>
    <String, dynamic>{
      'name': instance.name,
      'type': instance.type,
      'isPrimaryKey': instance.isPrimaryKey,
      'isNullable': instance.isNullable,
    };

InterfaceDefinition _$InterfaceDefinitionFromJson(Map<String, dynamic> json) =>
    InterfaceDefinition(
      role: json['role'] as String,
      pages: (json['pages'] as Map<String, dynamic>?)?.map(
            (k, e) => MapEntry(k, e as Map<String, dynamic>),
          ) ??
          const {'home': {}},
    );

Map<String, dynamic> _$InterfaceDefinitionToJson(
        InterfaceDefinition instance) =>
    <String, dynamic>{
      'role': instance.role,
      'pages': instance.pages,
    };
