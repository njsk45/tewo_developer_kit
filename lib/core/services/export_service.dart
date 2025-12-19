import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tewo_tdk/models/behavior_pack.dart';

class ExportService {
  Future<void> exportProject(BehaviorPack project) async {
    // 1. Get save location
    String? outputFile = await FilePicker.platform.saveFile(
      dialogTitle: 'Export Behavior Pack',
      fileName: '${project.manifest.name}.twbp',
      allowedExtensions: ['twbp'],
    );

    if (outputFile == null) return;

    // 2. Create temporary directory
    final tempDir = await getTemporaryDirectory();
    final buildDir = Directory(
      p.join(tempDir.path, 'build_${DateTime.now().millisecondsSinceEpoch}'),
    );
    await buildDir.create();

    try {
      // 3. Generate manifest.json (in root or specific structure?)
      // Request says: "manifest dice: logo de la empresa en assets/visual/logo.png..."
      // Request says: "el paquete una vez creado debe comprimirse... y al lado del archivo comprimido dejar el archivo db_creation_instructions.json"
      // Wait, "al lado del archivo comprimido" means OUTSIDE the zip?
      // "el paquete una vez creado debe comprimirse como .zip ... y al lado del archivo comprimido dejar el archivo db_creation_instructions.json"
      // Yes, DB instructions are OUTSIDE the zip for the initial DB creation.
      // But inside the zip we need the manifest and behaviors.

      // 3a. Create db_creation_instructions.json strictly for the sidecar file
      final dbInstructionsJson = jsonEncode(
        project.databaseInstruction.toJson(),
      );
      final dbInstructionsFile = File(
        p.join(p.dirname(outputFile), 'db_creation_instructions.json'),
      );
      await dbInstructionsFile.writeAsString(dbInstructionsJson);

      // 3b. Prepare Zip Content
      // Structure:
      // manifest.json
      // assets/visual/logo.png (if exists)
      // behavior/admin_interface.json
      // ...

      final manifestJson = jsonEncode(project.manifest.toJson());
      await File(
        p.join(buildDir.path, 'manifest.json'),
      ).writeAsString(manifestJson);

      // Create directories
      await Directory(
        p.join(buildDir.path, 'assets', 'visual'),
      ).create(recursive: true);
      await Directory(
        p.join(buildDir.path, 'behavior'),
      ).create(recursive: true);

      // Copy Logo if exists
      if (project.manifest.iconPath.isNotEmpty) {
        final logoFile = File(project.manifest.iconPath);
        if (await logoFile.exists()) {
          await logoFile.copy(
            p.join(buildDir.path, 'assets', 'visual', 'logo.png'),
          );
        }
      }

      // Generate Behavior Files
      for (var interface in project.interfaces) {
        // Filename based on role??
        // user request: "admin: behavior/admin_interface.json"

        // We need to map role to filename, or store the filename in the manifest.
        // For now, let's derive it or use what's in the manifest roles map if possible.
        // But the manifest roles map is populated by the project service.
        // Let's assume the Manifest object has the correct paths.

        // If we want to be dynamic:
        final fileName = '${interface.role}_interface.json';
        final jsonContent = jsonEncode(interface.miraiJson);
        await File(
          p.join(buildDir.path, 'behavior', fileName),
        ).writeAsString(jsonContent);
      }

      // Also "db_reading_instructions.json" inside?
      // User said: "y finalmente un archivo: db_reading_instructions.json" INSIDE the manifest list?
      // "nucleo del programa: ... buscca manifest ... manifest dice: ... y finalmente un archivo: db_reading_instructions.json"
      // It seems db_reading_instructions might be needed inside too?
      // "posteriormente fuera de esa carpeta crear un: db_creation_instructions.json"
      // It seems there are two files: reading instructions (inside) and creation instructions (outside).
      // Let's assume reading instructions is similar to creation but for the app to read?
      // or maybe it's the same content.
      // I'll put a copy of db instructions inside as db_reading_instructions.json just in case.
      await File(
        p.join(buildDir.path, 'db_reading_instructions.json'),
      ).writeAsString(dbInstructionsJson);

      // 4. Zip it
      var encoder = ZipFileEncoder();
      encoder.create(outputFile);
      encoder.addDirectory(buildDir);
      encoder.close();
    } finally {
      // Cleanup
      await buildDir.delete(recursive: true);
    }
  }
}
