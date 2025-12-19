import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tewo_tdk/core/services/project_service.dart';
import 'package:tewo_tdk/models/behavior_pack.dart';
import 'package:uuid/uuid.dart';

class DatabaseEditor extends StatefulWidget {
  const DatabaseEditor({super.key});

  @override
  State<DatabaseEditor> createState() => _DatabaseEditorState();
}

class _DatabaseEditorState extends State<DatabaseEditor> {
  TableDefinition? _selectedTable;

  @override
  Widget build(BuildContext context) {
    final projectService = context.watch<ProjectService>();
    final project = projectService.currentProject;

    if (project == null) {
      return const Center(child: Text("No Project Loaded"));
    }

    final tables = project.databaseInstruction.tables;

    return Row(
      children: [
        // Table List
        SizedBox(
          width: 250,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Tables",
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () => _addTable(context, projectService),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: tables.length,
                  itemBuilder: (context, index) {
                    final table = tables[index];
                    return ListTile(
                      title: Text(table.name),
                      subtitle: table.isEssential
                          ? const Text(
                              "Essential",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.amber,
                              ),
                            )
                          : null,
                      selected: _selectedTable == table,
                      onTap: () {
                        setState(() {
                          _selectedTable = table;
                        });
                      },
                      trailing: table.isEssential
                          ? const Icon(Icons.lock, size: 16, color: Colors.grey)
                          : IconButton(
                              icon: const Icon(Icons.delete, size: 16),
                              onPressed: () =>
                                  _deleteTable(context, projectService, table),
                            ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        // Table Details
        Expanded(
          child: _selectedTable == null
              ? const Center(child: Text("Select a table to edit"))
              : TableDetailView(
                  table: _selectedTable!,
                  onUpdate: (updatedTable) {
                    // Find index and replace
                    final index = tables.indexOf(_selectedTable!);
                    if (index != -1) {
                      final newTables = List<TableDefinition>.from(tables);
                      newTables[index] = updatedTable;
                      projectService.updateDatabaseInstruction(
                        DatabaseInstruction(tables: newTables),
                      );
                      setState(() {
                        _selectedTable = updatedTable;
                      });
                    }
                  },
                ),
        ),
      ],
    );
  }

  void _addTable(BuildContext context, ProjectService service) {
    // Show dialog to add table
    showDialog(
      context: context,
      builder: (context) => AddTableDialog(
        onAdd: (name, prefix) {
          final newTable = TableDefinition(
            name: name,
            prefix: prefix.isEmpty ? null : prefix,
            columns: [],
          );
          final newTables = List<TableDefinition>.from(
            service.currentProject!.databaseInstruction.tables,
          )..add(newTable);
          service.updateDatabaseInstruction(
            DatabaseInstruction(tables: newTables),
          );
          Navigator.pop(context);
        },
      ),
    );
  }

  void _deleteTable(
    BuildContext context,
    ProjectService service,
    TableDefinition table,
  ) {
    // Confirm delete
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Table"),
        content: Text("Are you sure you want to delete '${table.name}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              final newTables = List<TableDefinition>.from(
                service.currentProject!.databaseInstruction.tables,
              )..remove(table);
              service.updateDatabaseInstruction(
                DatabaseInstruction(tables: newTables),
              );
              setState(() {
                _selectedTable = null;
              });
              Navigator.pop(context);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}

class AddTableDialog extends StatefulWidget {
  final Function(String, String) onAdd;
  const AddTableDialog({super.key, required this.onAdd});

  @override
  State<AddTableDialog> createState() => _AddTableDialogState();
}

class _AddTableDialogState extends State<AddTableDialog> {
  final _nameController = TextEditingController();
  final _prefixController = TextEditingController();
  bool _enablePrefix = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("New Table"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: "Table Name"),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text("Enable Prefix"),
            value: _enablePrefix,
            onChanged: (val) {
              setState(() {
                _enablePrefix = val;
              });
            },
          ),
          if (_enablePrefix)
            TextField(
              controller: _prefixController,
              decoration: const InputDecoration(labelText: "Prefix"),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text;
            final prefix = _enablePrefix ? _prefixController.text : '';
            // Construct name with prefix if enabled
            final finalName =
                _enablePrefix && prefix.isNotEmpty ? "${prefix}_$name" : name;

            widget.onAdd(finalName, prefix);
          },
          child: const Text("Add"),
        ),
      ],
    );
  }
}

class TableDetailView extends StatelessWidget {
  final TableDefinition table;
  final Function(TableDefinition) onUpdate;

  const TableDetailView({
    super.key,
    required this.table,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          title: Text(
            table.name,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          subtitle:
              table.prefix != null ? Text("Prefix: ${table.prefix}") : null,
          trailing: table.isEssential
              ? const Chip(label: Text("Essential Table"))
              : IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () {
                    // Edit table properties if needed
                  },
                ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Text("Columns", style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              if (!table.isEssential)
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text("Add Column"),
                  onPressed: () => _addColumn(context),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: table.columns.length,
            itemBuilder: (context, index) {
              final col = table.columns[index];
              return ListTile(
                leading: const Icon(Icons.view_column),
                title: Text(col.name),
                subtitle: Text("${col.type} ${col.isPrimaryKey ? '(PK)' : ''}"),
                trailing: table.isEssential
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.delete, size: 16),
                        onPressed: () => _deleteColumn(index),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _addColumn(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddColumnDialog(
        onAdd: (name, type, isPk, isNullable) {
          final newCol = ColumnDefinition(
            name: name,
            type: type,
            isPrimaryKey: isPk,
            isNullable: isNullable,
          );
          final newCols = List<ColumnDefinition>.from(table.columns)
            ..add(newCol);
          onUpdate(
            TableDefinition(
              name: table.name,
              prefix: table.prefix,
              isEssential: table.isEssential,
              columns: newCols,
            ),
          );
          Navigator.pop(context);
        },
      ),
    );
  }

  void _deleteColumn(int index) {
    final newCols = List<ColumnDefinition>.from(table.columns)..removeAt(index);
    onUpdate(
      TableDefinition(
        name: table.name,
        prefix: table.prefix,
        isEssential: table.isEssential,
        columns: newCols,
      ),
    );
  }
}

class AddColumnDialog extends StatefulWidget {
  final Function(String, String, bool, bool) onAdd;
  const AddColumnDialog({super.key, required this.onAdd});

  @override
  State<AddColumnDialog> createState() => _AddColumnDialogState();
}

class _AddColumnDialogState extends State<AddColumnDialog> {
  final _nameController = TextEditingController();
  String _selectedType = 'TEXT';
  bool _isPk = false;
  bool _isNullable = true;

  final List<String> _types = ['TEXT', 'INTEGER', 'REAL', 'BOOLEAN', 'BLOB'];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("New Column"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: "Column Name"),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedType,
            decoration: const InputDecoration(labelText: "Type"),
            items: _types
                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                .toList(),
            onChanged: (v) => setState(() => _selectedType = v!),
          ),
          CheckboxListTile(
            title: const Text("Primary Key"),
            value: _isPk,
            onChanged: (v) => setState(() => _isPk = v!),
          ),
          CheckboxListTile(
            title: const Text("Nullable"),
            value: _isNullable,
            onChanged: (v) => setState(() => _isNullable = v!),
            enabled: !_isPk, // PK usually not nullable
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        FilledButton(
          onPressed: () => widget.onAdd(
            _nameController.text,
            _selectedType,
            _isPk,
            _isPk ? false : _isNullable,
          ),
          child: const Text("Add"),
        ),
      ],
    );
  }
}
