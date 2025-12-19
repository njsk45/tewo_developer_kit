import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tewo_tdk/core/services/export_service.dart';
import 'package:tewo_tdk/core/services/project_service.dart';
import 'package:tewo_tdk/ui/dashboard/dashboard.dart';
import 'package:tewo_tdk/ui/database/database_editor.dart';
import 'package:tewo_tdk/ui/interface/interface_editor.dart';
import 'package:tewo_tdk/core/utils/app_logger.dart';

class MainInterface extends StatefulWidget {
  const MainInterface({super.key});

  @override
  State<MainInterface> createState() => _MainInterfaceState();
}

class _MainInterfaceState extends State<MainInterface> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final projectService = context.watch<ProjectService>();
    final isProjectLoaded = projectService.isProjectLoaded;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            labelType: NavigationRailLabelType.all,
            backgroundColor: Theme.of(context).colorScheme.surface,
            destinations: [
              const NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.table_chart_outlined),
                selectedIcon: const Icon(Icons.table_chart),
                label: const Text('Database'),
                disabled: !isProjectLoaded,
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.design_services_outlined),
                selectedIcon: const Icon(Icons.design_services),
                label: const Text('Interface'),
                disabled: !isProjectLoaded,
              ),
              NavigationRailDestination(
                icon: const Icon(Icons.download_outlined),
                selectedIcon: const Icon(Icons.download),
                label: const Text('Export'),
                disabled: !isProjectLoaded,
              ),
            ],
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isProjectLoaded)
                        IconButton(
                          icon: const Icon(Icons.save),
                          tooltip: 'Save Project',
                          onPressed: () async {
                            AppLogger.info("Global Save button clicked");
                            await projectService.saveProject();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Project Saved")),
                              );
                            }
                          },
                        ),
                      const SizedBox(height: 16),
                      IconButton(
                        icon: const Icon(Icons.settings),
                        onPressed: () {
                          // Settings
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(
            child: _buildCurrentView(context, isProjectLoaded),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentView(BuildContext context, bool isProjectLoaded) {
    if (_selectedIndex == 0) {
      return const Dashboard();
    }

    if (!isProjectLoaded) {
      return const Center(child: Text("Please load a project first"));
    }

    switch (_selectedIndex) {
      case 1:
        return const DatabaseEditor();
      case 2:
        return const InterfaceEditor();
      case 3:
        return Center(
          child: ElevatedButton(
            onPressed: () =>
                context.read<ProjectService>().currentProject != null
                    ? context.read<ExportService?>()?.exportProject(
                          context.read<ProjectService>().currentProject!,
                        )
                    : null,
            child: const Text("Test Export"),
          ),
        );
      default:
        return const Dashboard();
    }
  }
          ),
        ],
      ),
    );
  }
}
