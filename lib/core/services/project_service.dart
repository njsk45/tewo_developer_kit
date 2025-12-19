import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
// import 'package:path_provider/path_provider.dart';
import 'package:tewo_tdk/models/behavior_pack.dart';
import 'package:tewo_tdk/core/utils/app_logger.dart';

class ProjectService extends ChangeNotifier {
  BehaviorPack? _currentProject;
  String? _projectPath;

  BehaviorPack? get currentProject => _currentProject;
  String? get projectPath => _projectPath;

  bool get isProjectLoaded => _currentProject != null;

  Future<void> createProject({
    required String name,
    required String author,
    required String description,
    required String iconPath,
  }) async {
    AppLogger.info("Creating project: $name by $author");
    try {
      final manifest = Manifest(
        name: name,
        version: '1.0.0',
        description: description,
        author: author,
        iconPath: iconPath,
        roles: {},
      );

      final essentialTables = [
        TableDefinition(
          name: 'business_data',
          isEssential: true,
          columns: [
            ColumnDefinition(name: 'business_name', type: 'TEXT'),
            ColumnDefinition(name: 'business_owner', type: 'TEXT'),
            ColumnDefinition(name: 'business_email', type: 'TEXT'),
            ColumnDefinition(name: 'business_prefix', type: 'TEXT'),
            ColumnDefinition(name: 'business_location', type: 'TEXT'),
            ColumnDefinition(name: 'business_creation_date', type: 'TEXT'),
            ColumnDefinition(name: 'business_phone', type: 'TEXT'),
            ColumnDefinition(name: 'is_enabled', type: 'BOOLEAN'),
            ColumnDefinition(name: 'business_target', type: 'TEXT'),
          ],
        ),
        TableDefinition(
          name: 'users',
          isEssential: true,
          prefix: 'business_prefix',
          columns: [
            ColumnDefinition(
                name: 'user_id', type: 'INTEGER', isPrimaryKey: true),
            ColumnDefinition(name: 'user_full_name', type: 'TEXT'),
            ColumnDefinition(name: 'user_alias', type: 'TEXT'),
            ColumnDefinition(name: 'user_password', type: 'TEXT'),
            ColumnDefinition(name: 'user_role', type: 'TEXT'),
            ColumnDefinition(name: 'user_email', type: 'TEXT'),
            ColumnDefinition(name: 'user_phone', type: 'TEXT'),
            ColumnDefinition(name: 'user_creation_date', type: 'TEXT'),
          ],
        ),
      ];

      final dbInstruction = DatabaseInstruction(tables: essentialTables);

      // We assume Linux environment per user context
      final userHome = Platform.environment['HOME'] ?? '/home/dannie_chanmin';
      final projectDir = Directory(
          p.join(userHome, 'Documents', 'TeWo-TDK', 'Projects', name));
      AppLogger.info("Project directory: ${projectDir.path}");

      if (!projectDir.existsSync()) {
        await projectDir.create(recursive: true);
      }

      _currentProject = BehaviorPack(
        manifest: manifest,
        databaseInstruction: dbInstruction,
        interfaces: [],
      );
      _projectPath = p.join(projectDir.path, '$name.json');

      await saveProject();
      AppLogger.info("Project created successfully at $_projectPath");

      notifyListeners();
    } catch (e, stack) {
      AppLogger.error("Failed to create project", e, stack);
      rethrow;
    }
  }

  Future<void> saveProject() async {
    if (_currentProject == null) return;
    AppLogger.info("Saving project...");

    // If path is somehow null (shouldn't be for new projects, but for loaded ones maybe?)
    if (_projectPath == null) {
      // logic to ask for save if not set, but we want to enforce the folders now?
      // For now, if no path, we just return or error.
      // But createProject sets it.
      AppLogger.error("Project path is null, cannot save");
      return;
    }

    try {
      final file = File(_projectPath!);
      final jsonString = jsonEncode(_currentProject!.toJson());
      await file.writeAsString(jsonString);
      AppLogger.info("Project saved to $_projectPath");
    } catch (e, stack) {
      AppLogger.error("Failed to save project", e, stack);
      rethrow;
    }
  }

  Future<void> loadProject() async {
    AppLogger.info("Loading project...");
    try {
      // User requested "Open Project Folder"
      String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
      AppLogger.info("Selected directory: $selectedDirectory");

      if (selectedDirectory != null) {
        final dirName = p.basename(selectedDirectory);
        // We expect the project file to be named {dirName}.json inside that directory
        final projectFilePath = p.join(selectedDirectory, '$dirName.json');
        final file = File(projectFilePath);

        if (await file.exists()) {
          try {
            final content = await file.readAsString();
            final json = jsonDecode(content);
            _currentProject = BehaviorPack.fromJson(json);
            _projectPath = projectFilePath;
            AppLogger.info("Project loaded from $projectFilePath");
            notifyListeners();
          } catch (e) {
            // TODO: handle error (show dialog/snackbar via a service or callback)
            print("Error loading project: $e");
          }
        } else {
          // Fallback: try finding ANY json file? Or just fail?
          // For now, fail silently or print.
          AppLogger.error("Project file not found: $projectFilePath");
        }
      } else {
        AppLogger.info("Load project cancelled (no directory selected)");
      }
    } catch (e, stack) {
      AppLogger.error("Failed to load project", e, stack);
    }
  }

  void updateManifest(Manifest newManifest) {
    if (_currentProject != null) {
      _currentProject = BehaviorPack(
        manifest: newManifest,
        databaseInstruction: _currentProject!.databaseInstruction,
        interfaces: _currentProject!.interfaces,
      );
      notifyListeners();
    }
  }

  void updateDatabaseInstruction(DatabaseInstruction newInstruction) {
    if (_currentProject != null) {
      _currentProject = BehaviorPack(
        manifest: _currentProject!.manifest,
        databaseInstruction: newInstruction,
        interfaces: _currentProject!.interfaces,
      );
      notifyListeners();
    }
  }

  void updateInterfaces(List<InterfaceDefinition> newInterfaces) {
    if (_currentProject != null) {
      _currentProject = BehaviorPack(
        manifest: _currentProject!.manifest,
        databaseInstruction: _currentProject!.databaseInstruction,
        interfaces: newInterfaces,
      );
      notifyListeners();
    }
  }
}
