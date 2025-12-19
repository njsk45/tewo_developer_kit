import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tewo_tdk/ui/interface/simple_mirai.dart';
import 'package:tewo_tdk/ui/widgets/color_picker_dialog.dart';
import 'package:provider/provider.dart';
import 'package:tewo_tdk/core/services/project_service.dart';
import 'package:tewo_tdk/models/behavior_pack.dart';
import 'package:tewo_tdk/models/visual_node.dart';

class InterfaceEditor extends StatefulWidget {
  const InterfaceEditor({super.key});

  @override
  State<InterfaceEditor> createState() => _InterfaceEditorState();
}

class _InterfaceEditorState extends State<InterfaceEditor> {
  InterfaceDefinition? _selectedInterface;

  TextEditingController _jsonController = TextEditingController();

  // REMOVED: Map<String, dynamic>? _previewJson;
  // We now use _rootNode. toJson() is generated on the fly for preview if needed,
  // or we pass the Node directly if SimpleMirai supports it.
  // For now, to keep SimpleMirai compatible without full rewrite,
  // we can generate JSON from _rootNode for passing to SimpleMirai.fromJson.

  final ScrollController _scrollController = ScrollController();
  final ScrollController _lineScrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  bool _isEditMode = false;
  bool _isLayoutMode = false;
  bool _isExpandedPreview = false;
  String _selectedPage = 'home';

  // State refactored to use VisualNode
  VisualNode? _rootNode;

  // Selection State (Node ID based)
  String? _selectedNodeId;
  VisualNode? _clipboardNode;

  Timer? _debounceTimer;
  // We keep _lastValidJson as backup, but _rootNode is the primary visual state
  Map<String, dynamic>? _lastValidJson;
  String? _renderError;

  @override
  void initState() {
    super.initState();
    _jsonController.addListener(_onJsonChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _jsonController.removeListener(_onJsonChanged);
    _jsonController.dispose();
    _scrollController.dispose();
    _lineScrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onJsonChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      try {
        final jsonText = _jsonController.text;
        // Optimization: Don't re-parse if empty
        if (jsonText.isEmpty) return;

        final json = jsonDecode(jsonText);

        // Parse into VisualNode Tree
        final node = VisualNode.fromJson(json);

        if (mounted) {
          setState(() {
            _rootNode = node;
            _lastValidJson = json; // Capture valid state
            _renderError = null; // Clear error
          });

          _syncProjectData(json);
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            // Keep showing the last valid state to prevent crash
            // But update the error message
            _renderError = "Validation Error: ${e.toString()}";
          });
        }
      }
    });
  }

  void _syncProjectData(Map<String, dynamic> json) {
    if (_selectedInterface != null) {
      // Clone pages map to ensure immutability
      final updatedPages =
          Map<String, Map<String, dynamic>>.from(_selectedInterface!.pages);
      updatedPages[_selectedPage] = json;

      // If not found, add it
      if (!updatedPages.containsKey(_selectedPage)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Current page lost sync? Reverting.")),
        );
        return;
      }

      final updatedInterface = InterfaceDefinition(
        role: _selectedInterface!.role,
        pages: updatedPages,
      );

      final service = context.read<ProjectService>();
      final newInterfaces =
          List<InterfaceDefinition>.from(service.currentProject!.interfaces);
      final index =
          newInterfaces.indexWhere((i) => i.role == _selectedInterface!.role);
      if (index != -1) {
        newInterfaces[index] = updatedInterface;
        service.updateInterfaces(newInterfaces);
        _selectedInterface = updatedInterface;
      }
    }
  }

  void _updateJsonText() {
    if (_rootNode != null) {
      final json = _rootNode!.toJson();
      _jsonController.text = _prettyPrint(json);
      _lastValidJson = json; // Keep sync for rendering and dnd
      _syncProjectData(json);
    }
  }

  void _updateJsonFromMap(Map<String, dynamic> json) {
    try {
      _rootNode = VisualNode.fromJson(json);
      _updateJsonText();
    } catch (e) {
      debugPrint("Error updating from map: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch for project changes
    final projectService = context.watch<ProjectService>();
    final project = projectService.currentProject;

    if (project == null) return const SizedBox();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyC, control: true):
            _copyWidget,
        const SingleActivator(LogicalKeyboardKey.keyX, control: true):
            _cutWidget,
        const SingleActivator(LogicalKeyboardKey.keyV, control: true):
            _pasteWidget,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true):
            _showSearchDialog,
      },
      child: Row(
        children: [
          // Sidebar
          NavigationRail(
            selectedIndex: _selectedInterface == null
                ? null
                : project.interfaces.indexOf(_selectedInterface!),
            onDestinationSelected: (index) {
              setState(() {
                _selectedInterface = project.interfaces[index];
                if (_selectedInterface!.pages.isNotEmpty) {
                  _selectedPage = _selectedInterface!.pages.keys.first;
                  final json = _selectedInterface!.pages[_selectedPage]!;
                  _jsonController.text = _prettyPrint(json);
                  try {
                    _rootNode = VisualNode.fromJson(json);
                  } catch (e) {
                    debugPrint("Error parsing node: $e");
                    _rootNode = null;
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error loading page: $e")));
                  }
                } else {
                  _jsonController.clear();
                  _rootNode = null;
                }
              });
            },
            labelType: NavigationRailLabelType.all,
            destinations: project.interfaces
                .map((iface) => NavigationRailDestination(
                      icon: const Icon(Icons.web),
                      label: Text(iface.role),
                    ))
                .toList(),
            trailing: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: "Add Interface",
                onPressed: () => _addInterface(context, projectService),
              ),
            ),
          ),
          const VerticalDivider(width: 1),

          // Main Content
          Expanded(
            child: _selectedInterface == null
                ? const Center(child: Text("Select an Interface"))
                : Column(
                    children: [
                      // Page Tabs
                      Container(
                        height: 40,
                        color: Theme.of(context).colorScheme.surface,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            ..._selectedInterface!.pages.keys.map((pageName) {
                              final isSelected = pageName == _selectedPage;
                              return InkWell(
                                onTap: () {
                                  setState(() {
                                    _selectedPage = pageName;
                                    _jsonController.text = _prettyPrint(
                                        _selectedInterface!.pages[pageName]!);
                                    try {
                                      _rootNode = VisualNode.fromJson(
                                          _selectedInterface!.pages[pageName]!);
                                    } catch (e) {
                                      debugPrint("Error parsing node: $e");
                                      _rootNode = null;
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  color: isSelected
                                      ? Theme.of(context)
                                          .colorScheme
                                          .primaryContainer
                                      : null,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(pageName,
                                          style: TextStyle(
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.normal)),
                                      if (isSelected &&
                                          _selectedInterface!.pages.length > 1)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(left: 8.0),
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            onTap: () =>
                                                _deletePage(context, pageName),
                                            child: const Icon(Icons.close,
                                                size: 14),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            IconButton(
                              icon: const Icon(Icons.add, size: 18),
                              onPressed: () => _addPage(context),
                            )
                          ],
                        ),
                      ),
                      const Divider(height: 1),

                      // Split View: Editor | Preview
                      Expanded(
                        child: Row(
                          children: [
                            // Editor Pane (Hidden if Expanded Preview is active)
                            if (!_isExpandedPreview)
                              Expanded(
                                flex: 1,
                                child: Column(
                                  children: [
                                    // Toolbar
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceVariant,
                                      height: 40,
                                      child: Row(
                                        children: [
                                          const Text("Editor"),
                                          const Spacer(),
                                          PopupMenuButton<String>(
                                            icon: const Icon(
                                                Icons.add_circle_outline,
                                                size: 20),
                                            tooltip: "Insert Widget",
                                            onSelected: (value) =>
                                                _insertSnippet(value),
                                            itemBuilder: (context) => [
                                              const PopupMenuItem(
                                                  value: 'text',
                                                  child: Text('Text')),
                                              const PopupMenuItem(
                                                  value: 'button',
                                                  child: Text('Button')),
                                              const PopupMenuItem(
                                                  value: 'column',
                                                  child: Text('Column')),
                                              const PopupMenuItem(
                                                  value: 'row',
                                                  child: Text('Row')),
                                              const PopupMenuItem(
                                                  value: 'container',
                                                  child: Text('Container')),
                                              const PopupMenuItem(
                                                  value: 'padding',
                                                  child: Text('Padding')),
                                              const PopupMenuItem(
                                                  value: 'dialog_action',
                                                  child:
                                                      Text('Action: Dialog')),
                                              const PopupMenuItem(
                                                  value: 'snackbar_action',
                                                  child:
                                                      Text('Action: Snackbar')),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_renderError != null)
                                      Container(
                                        color: Colors.red.withOpacity(0.1),
                                        padding: const EdgeInsets.all(8),
                                        width: double.infinity,
                                        child: Text(
                                          _renderError!,
                                          style: const TextStyle(
                                              color: Colors.red),
                                        ),
                                      ),

                                    // Code Editor Area
                                    Expanded(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Line Numbers / Gutter (Simplified)
                                          Container(
                                            width: 50,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHighest
                                                .withOpacity(0.3),
                                            child: ListView.builder(
                                              controller: _lineScrollController,
                                              itemCount: _jsonController.text
                                                      .split('\n')
                                                      .length +
                                                  50,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 16),
                                              itemBuilder: (context, index) {
                                                return Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(horizontal: 4),
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.end,
                                                    children: [
                                                      Text('${index + 1}',
                                                          style:
                                                              const TextStyle(
                                                                  color: Colors
                                                                      .grey,
                                                                  fontSize:
                                                                      12)),
                                                    ],
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                          // Text Field
                                          Expanded(
                                            child: CallbackShortcuts(
                                              bindings: {
                                                const SingleActivator(
                                                        LogicalKeyboardKey.tab):
                                                    _insertTab,
                                                const SingleActivator(
                                                    LogicalKeyboardKey.tab,
                                                    shift: true): _removeTab,
                                              },
                                              child: TextField(
                                                focusNode: _focusNode,
                                                controller: _jsonController,
                                                scrollController:
                                                    _scrollController,
                                                maxLines: null,
                                                expands: true,
                                                style: GoogleFonts.firaCode(
                                                    fontSize: 14, height: 1.35),
                                                decoration:
                                                    const InputDecoration(
                                                  contentPadding:
                                                      EdgeInsets.all(16),
                                                  border: InputBorder.none,
                                                ),
                                                onTap: () {
                                                  // Auto-disable Edit Mode when user wants to type
                                                  if (_isEditMode) {
                                                    setState(() {
                                                      _isEditMode = false;
                                                    });
                                                  }
                                                },
                                                onChanged: (_) {
                                                  // Sync logic if needed
                                                },
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            if (!_isExpandedPreview)
                              const VerticalDivider(width: 1),

                            // Preview Pane
                            Expanded(
                              flex: 1,
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceVariant,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text("Preview",
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold)),
                                        if (_renderError != null)
                                          Container(
                                            margin:
                                                const EdgeInsets.only(left: 8),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.orangeAccent,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              "Draft Mode (Error)",
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black),
                                            ),
                                          ),
                                        Row(
                                          children: [
                                            const Text("Edit Mode"),
                                            Switch(
                                              value: _isEditMode,
                                              onChanged: (val) {
                                                print(
                                                    "DEBUG: Toggling Edit Mode to $val");
                                                try {
                                                  setState(
                                                      () => _isEditMode = val);
                                                } catch (e, stack) {
                                                  print(
                                                      "DEBUG: Error processing Edit Mode toggle: $e");
                                                  print(stack);
                                                }
                                              },
                                            ),
                                            const SizedBox(width: 8),
                                            const SizedBox(width: 8),
                                            const SizedBox(width: 8),
                                            if (_isEditMode)
                                              PopupMenuButton<String>(
                                                tooltip: "Add Widget",
                                                icon: const Icon(
                                                    Icons.add_circle,
                                                    color: Colors.greenAccent),
                                                onSelected: (value) =>
                                                    _insertWidgetSmart(value),
                                                itemBuilder: (context) => [
                                                  const PopupMenuItem(
                                                      enabled: false,
                                                      child: Text("LAYOUT",
                                                          style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: Colors
                                                                  .grey))),
                                                  const PopupMenuItem(
                                                      value: 'column',
                                                      child: Text("Column")),
                                                  const PopupMenuItem(
                                                      value: 'row',
                                                      child: Text("Row")),
                                                  const PopupMenuItem(
                                                      value: 'stack',
                                                      child: Text("Stack")),
                                                  const PopupMenuItem(
                                                      value: 'container',
                                                      child: Text("Container")),
                                                  const PopupMenuItem(
                                                      value: 'padding',
                                                      child: Text("Padding")),
                                                  const PopupMenuItem(
                                                      value: 'tabbed_view',
                                                      child:
                                                          Text("Tabbed View")),
                                                  const PopupMenuDivider(),
                                                  const PopupMenuItem(
                                                      enabled: false,
                                                      child: Text("BUTTONS",
                                                          style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: Colors
                                                                  .grey))),
                                                  const PopupMenuItem(
                                                      value: 'elevatedButton',
                                                      child: Text(
                                                          "Elevated Button")),
                                                  const PopupMenuItem(
                                                      value: 'filledButton',
                                                      child: Text(
                                                          "Filled Button")),
                                                  const PopupMenuItem(
                                                      value: 'outlinedButton',
                                                      child: Text(
                                                          "Outlined Button")),
                                                  const PopupMenuItem(
                                                      value: 'textButton',
                                                      child:
                                                          Text("Text Button")),
                                                  const PopupMenuItem(
                                                      value: 'iconButton',
                                                      child:
                                                          Text("Icon Button")),
                                                  const PopupMenuDivider(),
                                                  const PopupMenuItem(
                                                      enabled: false,
                                                      child: Text("BASIC",
                                                          style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: Colors
                                                                  .grey))),
                                                  const PopupMenuItem(
                                                      value: 'text',
                                                      child: Text("Text")),
                                                  const PopupMenuItem(
                                                      value: 'textField',
                                                      child:
                                                          Text("Text Field")),
                                                  const PopupMenuItem(
                                                      value: 'checkbox',
                                                      child: Text("Checkbox")),
                                                ],
                                              ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              icon: Icon(_isExpandedPreview
                                                  ? Icons.fullscreen_exit
                                                  : Icons.fullscreen),
                                              tooltip: _isExpandedPreview
                                                  ? "Collapse"
                                                  : "Expand",
                                              onPressed: () {
                                                setState(() {
                                                  _isExpandedPreview =
                                                      !_isExpandedPreview;
                                                });
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Container(
                                      width: double.infinity,
                                      color: Colors.grey[900],
                                      child: Center(
                                        child: SingleChildScrollView(
                                          child: SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 300),
                                                width: _isExpandedPreview
                                                    ? 1000
                                                    : 375,
                                                height: _isExpandedPreview
                                                    ? 750
                                                    : 812,
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          _isExpandedPreview
                                                              ? 8
                                                              : 24),
                                                  border: Border.all(
                                                      color: Colors.grey[700]!,
                                                      width: 4),
                                                ),
                                                clipBehavior: Clip.antiAlias,
                                                child: _lastValidJson !=
                                                        null // Use _lastValidJson as bridge
                                                    ? Builder(
                                                        builder: (context) {
                                                        try {
                                                          return MaterialApp(
                                                            debugShowCheckedModeBanner:
                                                                false,
                                                            home: SimpleMirai
                                                                .fromJson(
                                                              _lastValidJson!,
                                                              context,
                                                              isEditMode:
                                                                  _isEditMode,
                                                              isLayoutMode:
                                                                  _isLayoutMode,
                                                              onTap:
                                                                  _onWidgetSelected,
                                                              onMove:
                                                                  _onWidgetMoved,
                                                              onContextMenu:
                                                                  _onWidgetContext,
                                                              onNavigate:
                                                                  _onNavigate, // Pass navigation callback
                                                            ),
                                                          );
                                                        } catch (e) {
                                                          return Center(
                                                              child: Text(
                                                                  "Preview Error: $e",
                                                                  style: const TextStyle(
                                                                      color: Colors
                                                                          .red)));
                                                        }
                                                      })
                                                    : const Center(
                                                        child: Text(
                                                            "Invalid JSON"))),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // For Cut/Paste/Copy

  // --- Editor Core Actions ---

  void _onWidgetSelected(Map<String, dynamic> json, Offset position,
      {List<dynamic>? parentList,
      int? index,
      Map<String, dynamic>? parentJson,
      String? propertyKey}) {
    // Only update ID selection
    if (json.containsKey('id')) {
      setState(() {
        _selectedNodeId = json['id'];
      });
    }
  }

  void _copyWidget() {
    if (_selectedNodeId == null || _rootNode == null) return;

    final node = _rootNode!.findNode(_selectedNodeId!);
    if (node != null) {
      setState(() {
        _clipboardNode = node.copyWith();
        // Ensure deep copy via JSON roundtrip
        _clipboardNode = VisualNode.fromJson(node.toJson());
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Copied ${node.type}")),
      );
    }
  }

  void _cutWidget() {
    if (_selectedNodeId == null || _rootNode == null) return;

    _copyWidget(); // Copy first

    setState(() {
      final success = _deleteNodeById(_selectedNodeId!);
      if (success) {
        _selectedNodeId = null;
        _updateJsonText(); // Update editor & render
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Cut widget")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to cut widget")),
        );
      }
    });
  }

  void _pasteWidget() {
    if (_clipboardNode == null || _rootNode == null) return;

    String? targetId = _selectedNodeId;
    VisualNode? targetNode;

    if (targetId != null) {
      targetNode = _rootNode!.findNode(targetId);
    }

    setState(() {
      // Create fresh node with new ID
      final map = _clipboardNode!.toJson();
      _recursivelyRemoveIds(map);
      final newNode = VisualNode.fromJson(map);

      if (targetNode != null) {
        final acceptsChildren = [
          'column',
          'row',
          'stack',
          'listView',
          'wrap',
          'grid',
          'tabBarView'
        ].contains(targetNode.type);
        final acceptsChild = [
          'container',
          'sizedBox',
          'padding',
          'center',
          'expanded',
          'singleChildScrollView',
          'safeArea',
          'align',
          'defaultTabController'
        ].contains(targetNode.type);

        if (acceptsChildren) {
          targetNode.children.add(newNode);
          _updateJsonText();
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Pasted inside.")));
          return;
        } else if (acceptsChild) {
          if (targetNode.children.isEmpty) {
            // Add to children list AND ensure properties map is correct if needed
            targetNode.children.add(newNode);

            // For Property-based children (like container.child), we must also set the property
            // because VisualNode.toJson uses properties map for non-children list fields?
            // Actually VisualNode.toJson() dumps properties + "children": [...].
            // But Mirai parser for 'container' looks for "child": {...}.
            // So we MUST set properties['child'].
            targetNode.properties['child'] = newNode.toJson();

            _updateJsonText();
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Pasted as child.")));
            return;
          } else {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text("Target is full.")));
            return;
          }
        }
      }

      // Fallback
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Cannot paste here.")));
    });
  }

  void _recursivelyRemoveIds(Map<String, dynamic> json) {
    json.remove('id');
    json.forEach((key, value) {
      if (value is Map<String, dynamic>) _recursivelyRemoveIds(value);
      if (value is List) {
        for (var item in value) {
          if (item is Map<String, dynamic>) _recursivelyRemoveIds(item);
        }
      }
    });
  }

  void _insertWidgetSmart(String type) {
    if (_rootNode == null) return;

    // If we are strictly inserting a string snippet, we can defer to legacy.
    // But we want to insert objects into the tree.
    // Let's reuse _insertSnippet logic for generating the MAP, then insert it.
    // Or define map generation here.

    // We'll reuse _insertSnippet logic by generating the MAP but not stringifying it?
    // No, _insertSnippet defines the map internally.
    // Let's duplicate the map definitions or extract them.
    // For speed, I'll rely on _insertSnippet if no node is selected (text insert).
    // If node selected, I'll generate the map here.

    if (_selectedNodeId == null) {
      _insertSnippet(type);
      return;
    }

    // Determine snippet
    Map<String, dynamic> snippetMap = _generateSnippet(type);
    if (snippetMap.isEmpty) return;

    // Use logic similar to Paste
    final targetNode = _rootNode!.findNode(_selectedNodeId!);
    if (targetNode == null) return;

    setState(() {
      final newNode = VisualNode.fromJson(snippetMap);
      // Insert
      final acceptsChildren = [
        'column',
        'row',
        'stack',
        'listView',
        'wrap',
        'grid',
        'tabBarView'
      ].contains(targetNode.type);
      final acceptsChild = [
        'container',
        'sizedBox',
        'padding',
        'center',
        'expanded',
        'singleChildScrollView',
        'safeArea',
        'align',
        'defaultTabController'
      ].contains(targetNode.type);

      bool added = false;

      if (acceptsChildren) {
        targetNode.children.add(newNode);
        added = true;
      } else if (acceptsChild) {
        if (targetNode.children.isEmpty) {
          targetNode.children.add(newNode);
          targetNode.properties['child'] = newNode.toJson();
          added = true;
        }
      } else if (targetNode.type == 'scaffold') {
        if (type == 'appBar') {
          targetNode.properties['appBar'] = newNode.toJson();
          // VisualNode doesn't track appBar in children usually?
          // It's a property.
          added = true;
        } else {
          // Assume body
          if (targetNode.properties['body'] == null) {
            targetNode.properties['body'] = newNode.toJson();
            targetNode.children.add(newNode); // Add to graph for traversal
            added = true;
          }
        }
      }

      if (added) {
        _updateJsonText();
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Inserted $type")));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Cannot insert here")));
      }
    });
  }

  Map<String, dynamic> _generateSnippet(String type) {
    // Concise version of Snippet Generation
    switch (type) {
      case 'column':
        return {"type": "column", "children": []};
      case 'row':
        return {"type": "row", "children": []};
      case 'stack':
        return {"type": "stack", "children": []};
      case 'container':
        return {
          "type": "container",
          "padding": {"all": 8},
          "child": {"type": "text", "data": "Container"}
        };
      case 'padding':
        return {
          "type": "padding",
          "padding": {"all": 8},
          "child": {"type": "text", "data": "Child"}
        };
      case 'center':
        return {
          "type": "center",
          "child": {"type": "text", "data": "Center"}
        };
      case 'expanded':
        return {
          "type": "expanded",
          "child": {"type": "text", "data": "Expanded"}
        };
      case 'sizedBox':
        return {"type": "sizedBox", "width": 100, "height": 100};
      case 'text':
        return {"type": "text", "data": "Hello World"};
      case 'elevatedButton':
        return {
          "type": "elevatedButton",
          "child": {"type": "text", "data": "Button"},
          "onPressed": {}
        };
      case 'filledButton':
        return {
          "type": "filledButton",
          "child": {"type": "text", "data": "Filled"},
          "onPressed": {}
        };
      case 'outlinedButton':
        return {
          "type": "outlinedButton",
          "child": {"type": "text", "data": "Outlined"},
          "onPressed": {}
        };
      case 'textButton':
        return {
          "type": "textButton",
          "child": {"type": "text", "data": "Text"},
          "onPressed": {}
        };
      case 'iconButton':
        return {
          "type": "iconButton",
          "icon": {"type": "icon", "icon": "add"},
          "onPressed": {}
        };
      case 'textField':
        return {
          "type": "textField",
          "decoration": {"labelText": "Label"}
        };
      case 'checkbox':
        return {"type": "checkbox", "value": false, "onChanged": {}};
      case 'tabbed_view':
        return {
          "type": "defaultTabController",
          "length": 2,
          "child": {
            "type": "column",
            "children": [
              {
                "type": "tabBar",
                "tabs": [
                  {"text": "1"},
                  {"text": "2"}
                ]
              },
              {
                "type": "expanded",
                "child": {
                  "type": "tabBarView",
                  "children": [
                    {
                      "type": "center",
                      "child": {"type": "text", "data": "1"}
                    },
                    {
                      "type": "center",
                      "child": {"type": "text", "data": "2"}
                    }
                  ]
                }
              }
            ]
          }
        };
      default:
        return {};
    }
  }

  void _onWidgetMoved(
      List<dynamic> source, int fromIndex, List<dynamic> target, int toIndex) {
    setState(() {
      final item = source.removeAt(fromIndex);
      int effectiveDest = toIndex;
      if (source == target && fromIndex < toIndex) {
        effectiveDest -= 1;
      }
      if (effectiveDest < 0) effectiveDest = 0;
      if (effectiveDest > target.length) effectiveDest = target.length;
      target.insert(effectiveDest, item);

      // Sync changes back to VisualNode via _lastValidJson bridge
      if (_lastValidJson != null) {
        _rootNode = VisualNode.fromJson(_lastValidJson!);
        _jsonController.text = _prettyPrint(_lastValidJson!);
        _syncProjectData(_lastValidJson!);
      }
    });
  }

  void _onWidgetContext(Map<String, dynamic> json, Offset position,
      {List<dynamic>? parentList,
      int? index,
      Map<String, dynamic>? parentJson,
      String? propertyKey}) {
    // Select the widget on right click too
    _onWidgetSelected(json, position,
        parentList: parentList,
        index: index,
        parentJson: parentJson,
        propertyKey: propertyKey);
    // Determine editable properties
    // Color: color, backgroundColor, style.color, style.backgroundColor, fillColor
    // Text Color (buttons): style.foregroundColor

    final type = json['type'];
    final isButton = [
      'elevatedButton',
      'filledButton',
      'outlinedButton',
      'textButton',
      'iconButton'
    ].contains(type);

    String? mainColorKey; // Background/Main color
    Map<String, dynamic>? mainColorMap = json;

    // Heuristic for Main Color
    if (json.containsKey('color'))
      mainColorKey = 'color';
    else if (json.containsKey('backgroundColor'))
      mainColorKey = 'backgroundColor';
    else if (json.containsKey('style') && json['style'] is Map) {
      final style = json['style'] as Map<String, dynamic>;
      if (style.containsKey('backgroundColor')) {
        mainColorKey = 'backgroundColor';
        mainColorMap = style;
      } else if (style.containsKey('color')) {
        mainColorKey = 'color';
        mainColorMap = style;
      }
    } else if (json.containsKey('fillColor')) mainColorKey = 'fillColor';

    // Heuristic for Text Color (on buttons)
    String? textColorKey;
    Map<String, dynamic>? textColorMap;
    if (isButton && json.containsKey('style') && json['style'] is Map) {
      textColorKey = 'foregroundColor';
      textColorMap = json['style'];
    }

    final RelativeRect positionRect = RelativeRect.fromLTRB(
      position.dx,
      position.dy,
      position.dx,
      position.dy,
    );

    final List<PopupMenuEntry<String>> menuItems = [];

    if (mainColorKey != null) {
      menuItems.add(const PopupMenuItem(
        value: 'change_color',
        child: Row(
          children: [
            Icon(Icons.color_lens, size: 20),
            SizedBox(width: 8),
            Text("Change Color"),
          ],
        ),
      ));
    }

    if (textColorKey != null) {
      menuItems.add(const PopupMenuItem(
        value: 'change_text_color',
        child: Row(
          children: [
            Icon(Icons.format_color_text, size: 20),
            SizedBox(width: 8),
            Text("Change Text Color"),
          ],
        ),
      ));
    }

    if (isButton) {
      menuItems.add(const PopupMenuItem(
        value: 'bind_onpressed',
        child: Row(
          children: [
            Icon(Icons.link, size: 20),
            SizedBox(width: 8),
            Text("Bind OnPressed (Navigate)"),
          ],
        ),
      ));
    }

    // Add delete option
    menuItems.add(const PopupMenuItem(
      value: 'delete',
      child: Row(
        children: [
          Icon(Icons.delete, size: 20),
          SizedBox(width: 8),
          Text("Delete Widget"),
        ],
      ),
    ));

    // Layout Alignment Options for Row/Column
    if (type == 'row' || type == 'column') {
      menuItems.add(const PopupMenuItem(
        value: 'alignment',
        child: Row(
          children: [
            Icon(Icons.align_horizontal_center, size: 20),
            SizedBox(width: 8),
            Text("Set Layout Alignment"),
          ],
        ),
      ));
    }

    // Smart Move Options
    menuItems.add(const PopupMenuItem(
        value: 'copy',
        child: Row(children: [
          Icon(Icons.copy, size: 20),
          SizedBox(width: 8),
          Text("Copy"),
        ])));

    if ((parentList != null && index != null) ||
        (parentJson != null && propertyKey != null)) {
      menuItems.add(const PopupMenuItem(
        value: 'cut_move',
        child: Row(children: [
          Icon(Icons.content_cut, size: 20, color: Colors.orange),
          SizedBox(width: 8),
          Text("Cut / Move"),
        ]),
      ));
    }

    if (_clipboardNode != null) {
      menuItems.add(const PopupMenuItem(
        value: 'paste_here',
        child: Row(children: [
          Icon(Icons.content_paste, size: 20, color: Colors.green),
          SizedBox(width: 8),
          Text("Paste Here"),
        ]),
      ));
    }

    if (menuItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("No editable properties found"),
            duration: Duration(milliseconds: 500)),
      );
      return;
    }

    showMenu(
      context: context,
      position: positionRect,
      items: menuItems,
    ).then((value) {
      if (value == 'change_color' && mainColorKey != null) {
        _openColorPicker(mainColorMap!, mainColorKey);
      } else if (value == 'change_text_color' && textColorKey != null) {
        _openColorPicker(textColorMap!, textColorKey);
      } else if (value == 'bind_onpressed') {
        _bindOnPressed(json);
      } else if (value == 'delete') {
        setState(() {
          // Context-aware delete
          if (json.containsKey('id')) {
            final success = _deleteNodeById(json['id']);
            if (!success) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Could not find node to delete.")),
              );
            }
          } else {
            // Fallback if ID invalid (shouldn't happen with new VisualNode)
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Error: Widget ID missing.")),
            );
          }
          _updateJsonText();
        });
      } else if (value == 'cut_move') {
        _cutWidget();
      } else if (value == 'paste_here') {
        _pasteWidget();
      } else if (value == 'copy') {
        _copyWidget();
      } else if (value == 'alignment') {
        _showAlignmentDialog(json);
      }
    });
  }

  bool _deleteNodeById(String targetId) {
    if (_rootNode == null) return false;

    // Check root
    if (_rootNode!.id == targetId) {
      // Cannot delete root? Or clear it?
      _rootNode = null;
      return true;
    }

    // Recursive remove
    return _rootNode!.removeNode(targetId);
  }

  void _onNavigate(String targetPage) {
    if (targetPage.isEmpty) return;

    // Check if page exists
    if (_selectedInterface?.pages.containsKey(targetPage) ?? false) {
      setState(() {
        _selectedPage = targetPage;
        final json = _selectedInterface!.pages[_selectedPage]!;
        _jsonController.text = _prettyPrint(json);
        _rootNode = VisualNode.fromJson(json);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Navigated to page: $targetPage")),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Page '$targetPage' not found")),
      );
    }
  }

  void _bindOnPressed(Map<String, dynamic> widgetJson) {
    if (_selectedInterface == null) return;

    // NOTE: widgetJson here is a COPY from the render.
    // We must find the actual node in _rootNode to update it.
    final targetId = widgetJson['id'];
    if (targetId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Cannot bind: Widget has no ID in view.")),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Bind Navigation Action"),
          content: SizedBox(
            width: 300,
            height: 300,
            child: Column(
              children: [
                const Text("Select a page to navigate to:"),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    children: _selectedInterface!.pages.keys.map((pageName) {
                      final isCurrent = pageName == _selectedPage;
                      return ListTile(
                        leading: Icon(
                            isCurrent ? Icons.circle : Icons.circle_outlined,
                            size: 12),
                        title: Text(pageName),
                        onTap: () {
                          // Update JSON
                          setState(() {
                            final node = _rootNode?.findNode(targetId);
                            if (node != null) {
                              node.properties['onPressed'] = {
                                'action': 'navigate',
                                'target': pageName
                              };
                              _updateJsonText(); // Refresh text and project
                            }
                          });
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text("Bound navigation to '$pageName'")),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
          ],
        );
      },
    );
  }

  void _openColorPicker(Map<String, dynamic> targetMap, String key) {
    Color initialColor = Colors.white;
    final currentHex = targetMap[key];
    if (currentHex != null && currentHex is String) {
      try {
        final hex = currentHex.replaceAll('#', '');
        if (hex.length == 6)
          initialColor = Color(int.parse('FF$hex', radix: 16));
        else if (hex.length == 8)
          initialColor = Color(int.parse(hex, radix: 16));
      } catch (_) {}
    }

    showDialog(
      context: context,
      builder: (context) => ColorPickerDialog(
        initialColor: initialColor,
        onColorChanged: (newColor) {
          final hex =
              '#${newColor.value.toRadixString(16).padLeft(8, '0').toUpperCase().substring(2)}';
          setState(() {
            targetMap[key] = hex;
            if (_lastValidJson != null) {
              _updateJsonFromMap(_lastValidJson!);
            }
          });
        },
      ),
    );
  }

  void _showAlignmentDialog(Map<String, dynamic> json) {
    final isRow = json['type'] == 'row';
    String? mainAxis = json['mainAxisAlignment'] ?? 'start';
    String? crossAxis = json['crossAxisAlignment'] ?? 'center';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text("Align ${isRow ? 'Row' : 'Column'}"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Main Axis
                Text(
                  isRow
                      ? "Horizontal Alignment (Main)"
                      : "Vertical Alignment (Main)",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                DropdownButton<String>(
                  value: mainAxis,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                        value: 'start', child: Text("Start (Left/Top)")),
                    DropdownMenuItem(value: 'center', child: Text("Center")),
                    DropdownMenuItem(
                        value: 'end', child: Text("End (Right/Bottom)")),
                    DropdownMenuItem(
                        value: 'spaceBetween', child: Text("Space Between")),
                    DropdownMenuItem(
                        value: 'spaceAround', child: Text("Space Around")),
                    DropdownMenuItem(
                        value: 'spaceEvenly', child: Text("Space Evenly")),
                  ],
                  onChanged: (val) {
                    setStateDialog(() => mainAxis = val);
                  },
                ),
                const SizedBox(height: 16),
                // Cross Axis
                Text(
                  isRow
                      ? "Vertical Alignment (Cross)"
                      : "Horizontal Alignment (Cross)",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                DropdownButton<String>(
                  value: crossAxis,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                        value: 'start', child: Text("Start (Top/Left)")),
                    DropdownMenuItem(value: 'center', child: Text("Center")),
                    DropdownMenuItem(
                        value: 'end', child: Text("End (Bottom/Right)")),
                    DropdownMenuItem(value: 'stretch', child: Text("Stretch")),
                  ],
                  onChanged: (val) {
                    setStateDialog(() => crossAxis = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel")),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    json['mainAxisAlignment'] = mainAxis;
                    json['crossAxisAlignment'] = crossAxis;
                    _updateJsonText();
                  });
                  Navigator.pop(context);
                },
                child: const Text("Apply"),
              ),
            ],
          );
        });
      },
    );
  }

  void _showSearchDialog() {
    String searchTerm = "";
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Find in JSON"),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              hintText: "Search...",
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (val) => searchTerm = val,
            onSubmitted: (val) {
              Navigator.pop(context);
              _findNext(val);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                _findNext(searchTerm);
              },
              child: const Text("Find Next"),
            ),
          ],
        );
      },
    );
  }

  void _findNext(String term) {
    if (term.isEmpty) return;
    final text = _jsonController.text;
    final currentPos = _jsonController.selection.baseOffset;
    // Start searching after current position, wrapping around if needed
    int index = text.toLowerCase().indexOf(term.toLowerCase(), currentPos + 1);

    if (index == -1) {
      // Wrap around
      index = text.toLowerCase().indexOf(term.toLowerCase());
    }

    if (index != -1) {
      _jsonController.selection = TextSelection(
        baseOffset: index,
        extentOffset: index + term.length,
      );
      // Scroll to show selection (simple approximation)
      // Ideally we calculate offset, but scrolling to bottom/top is dumb.
      // Let's at least focus it.
      _focusNode.requestFocus();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Text not found"),
            duration: Duration(milliseconds: 500)),
      );
    }
  }

  void _addInterface(BuildContext context, ProjectService service) {
    showDialog(
      context: context,
      builder: (context) => AddInterfaceDialog(
        onAdd: (role) {
          final newInterface = InterfaceDefinition(role: role, pages: {
            'home': {
              "id": "363fac1c-c7df-490c-bd41-43393de8b416",
              "type": "defaultTabController",
              "length": 4,
              "child": {
                "id": "06335319-c27b-4e19-b494-18075fe00a1b",
                "type": "scaffold",
                "backgroundColor": "#141118",
                "appBar": {
                  "id": "0b8b9142-0a35-4947-a2c7-9ef3e281ce60",
                  "type": "appBar",
                  "backgroundColor": "#211F26",
                  "title": {
                    "id": "7e4b9a9a-34dc-4214-8129-1d68b0fe617a",
                    "type": "row",
                    "children": [
                      {
                        "id": "7ad45c13-abc7-496a-bd17-7179e4f28377",
                        "type": "text",
                        "data": "Admin UI",
                        "style": {
                          "color": "#E6E1E5",
                          "fontSize": 18,
                          "fontWeight": "bold"
                        }
                      },
                      {
                        "id": "c55412bc-83d3-498e-a9ff-5d31e0309321",
                        "type": "sizedBox",
                        "width": 16
                      },
                      {
                        "id": "081e2c88-a45a-4000-ad5e-0902142a5e79",
                        "type": "container",
                        "padding": {
                          "left": 8,
                          "top": 4,
                          "right": 8,
                          "bottom": 4
                        },
                        "decoration": {
                          "color": "#334CAF50",
                          "borderRadius": 12,
                          "border": {"color": "#4CAF50", "width": 1}
                        },
                        "child": {
                          "id": "6556bf61-75e4-41ac-aae1-7e01b8a0bfeb",
                          "type": "text",
                          "data": "Active",
                          "style": {"color": "#4CAF50", "fontSize": 10}
                        }
                      }
                    ]
                  },
                  "bottom": {
                    "id": "3658306a-1679-4ff9-9e47-ab4479e7e43e",
                    "type": "tabBar",
                    "labelColor": "#D0BCFF",
                    "unselectedLabelColor": "#939094",
                    "indicatorColor": "#D0BCFF",
                    "tabs": [
                      {
                        "id": "57774ff0-b54b-4be0-ad1f-a4ecb0c5e481",
                        "type": "tab",
                        "text": "Menu",
                        "icon": {
                          "id": "d21e93fa-e247-43f4-90d2-5fe322e01af5",
                          "type": "icon",
                          "icon": "menu"
                        }
                      },
                      {
                        "id": "c451e23d-fdab-4306-a65a-2b7844a18296",
                        "type": "tab",
                        "text": "Operations",
                        "icon": {
                          "id": "7f1618d5-8200-4e52-9630-33988f019a0b",
                          "type": "icon",
                          "icon": "work"
                        }
                      },
                      {
                        "id": "d2d94283-b5de-4aed-884b-87fa97b993ad",
                        "type": "tab",
                        "text": "Items",
                        "icon": {
                          "id": "e4891391-8062-47b0-afe3-32f259cfa5aa",
                          "type": "icon",
                          "icon": "inventory"
                        }
                      },
                      {
                        "id": "bf9273e6-4606-4d48-86dc-4c403447823a",
                        "type": "tab",
                        "text": "Tools",
                        "icon": {
                          "id": "65942bed-0240-46a9-85d5-997324efa674",
                          "type": "icon",
                          "icon": "build"
                        }
                      }
                    ]
                  },
                  "actions": [
                    {
                      "id": "eec0ab89-6c78-4b82-b196-d8bfdf452ae9",
                      "type": "iconButton",
                      "icon": {
                        "id": "1a145870-c4e3-46a7-8a29-d5a58481af31",
                        "type": "icon",
                        "icon": "logout",
                        "color": "#E6E1E5"
                      },
                      "onPressed": {}
                    },
                    {
                      "id": "d887bcbb-8ade-4a71-b937-3e94f223582c",
                      "type": "iconButton",
                      "icon": {
                        "id": "0f71602e-d404-4564-b664-1fbf8381289a",
                        "type": "icon",
                        "icon": "settings",
                        "color": "#E6E1E5"
                      },
                      "onPressed": {}
                    },
                    {
                      "id": "8c589787-c0c1-4817-a189-c87c5d184a28",
                      "type": "iconButton",
                      "icon": {
                        "id": "b5de4e6d-1f72-4d7f-aee1-e02fa4987378",
                        "type": "icon",
                        "icon": "infoOutline",
                        "color": "#E6E1E5"
                      },
                      "onPressed": {}
                    },
                    {
                      "id": "969b78c5-c819-416e-8535-378e49ca8d23",
                      "type": "sizedBox",
                      "width": 8
                    }
                  ]
                },
                "body": {
                  "id": "cbac491f-5c2f-4746-89bc-837e43cddc85",
                  "type": "tabBarView",
                  "children": [
                    {
                      "id": "a40cbc63-e58c-4823-891a-2f4abb31e0b4",
                      "type": "center",
                      "child": {
                        "id": "42e91c09-9f41-4313-8306-beb7ff5e6fa4",
                        "type": "column",
                        "mainAxisAlignment": "center",
                        "children": [
                          {
                            "id": "c2b66149-04e8-452d-a6f6-a1f0a8348f63",
                            "type": "expanded",
                            "child": {
                              "id": "5bda0e1f-9a7e-4b5d-9299-4d881eec85b8",
                              "type": "center",
                              "child": {
                                "id": "8e8a4656-2a33-48f6-946e-0a2562699a3c",
                                "type": "padding",
                                "padding": {"all": 16},
                                "child": {
                                  "id": "da1ab2d9-5cfc-4bfb-ba30-0bd97770ba26",
                                  "type": "wrap",
                                  "spacing": 16,
                                  "runSpacing": 16,
                                  "alignment": "center",
                                  "children": [
                                    {
                                      "id":
                                          "a5c079bc-c3b9-42b8-b2d3-6b3779d724dc",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "ebb4f2c3-bd3a-4c0c-bac1-0550b5d92415",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "6fce9df2-f907-475d-a057-19dac7c0fe32",
                                            "type": "icon",
                                            "icon": "settings",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "c2934d0f-6fa0-4ce5-ad21-fd2239b9f056",
                                            "type": "sizedBox",
                                            "width": 8
                                          },
                                          {
                                            "id":
                                                "5d108427-8dd2-4927-8542-11187723f4ec",
                                            "type": "text",
                                            "data": "Parameters",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        },
                                        "backgroundColor": "#2B2930",
                                        "foregroundColor": "#E6E1E5"
                                      },
                                      "onPressed": {}
                                    },
                                    {
                                      "id":
                                          "31da911c-7bb7-47f5-8998-f21867e4ebb3",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "8af61626-f3e8-4a17-b542-6d6bd060fc69",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "a5190459-201c-4766-bdca-163d06e5f36e",
                                            "type": "icon",
                                            "icon": "person",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "3101570c-d08e-4db0-8f75-3d5f008cefc9",
                                            "type": "sizedBox",
                                            "width": 20
                                          },
                                          {
                                            "id":
                                                "ea236ab8-6aab-47d2-be04-9b95e81f5268",
                                            "type": "text",
                                            "data": "My Profile      ",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        },
                                        "backgroundColor": "#2B2930",
                                        "foregroundColor": "#E6E1E5"
                                      },
                                      "onPressed": {}
                                    },
                                    {
                                      "id":
                                          "8a76ddbd-9d25-4fc6-ad0e-8f9b01ffa5c3",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "1d253d40-e4ca-43a9-beb7-8d19b37324ae",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "778f6ada-77f3-45c5-8ce1-e76c659f791c",
                                            "type": "icon",
                                            "icon": "chat_bubble",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "c5a35b8b-f56d-4681-868c-4cc8edaea346",
                                            "type": "sizedBox",
                                            "width": 8
                                          },
                                          {
                                            "id":
                                                "dcac63bc-e96f-4c1c-b94b-c84f7d1a4161",
                                            "type": "text",
                                            "data": "Business Chat",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        },
                                        "backgroundColor": "#2B2930",
                                        "foregroundColor": "#E6E1E5"
                                      },
                                      "onPressed": {}
                                    },
                                    {
                                      "id":
                                          "ee5fec50-091b-45fc-a740-f6f10adae5b9",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "1df6c605-09b2-47ab-87be-0030829bc62f",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "79ccab05-af2f-4460-a3e1-dce74dc55006",
                                            "type": "icon",
                                            "icon": "logout",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "b9f701e0-3977-4618-9afb-474c8b983247",
                                            "type": "sizedBox",
                                            "width": 8
                                          },
                                          {
                                            "id":
                                                "2f1cc1df-dded-4fd0-9e9c-0d46c423d80f",
                                            "type": "text",
                                            "data": "Logout",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "backgroundColor": "#F44336",
                                        "foregroundColor": "#FFFFFF",
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        }
                                      },
                                      "onPressed": {}
                                    }
                                  ]
                                }
                              }
                            },
                            "children": [
                              {
                                "id": "8e8a4656-2a33-48f6-946e-0a2562699a3c",
                                "type": "padding",
                                "padding": {"all": 16},
                                "child": {
                                  "id": "da1ab2d9-5cfc-4bfb-ba30-0bd97770ba26",
                                  "type": "wrap",
                                  "spacing": 16,
                                  "runSpacing": 16,
                                  "alignment": "center",
                                  "children": [
                                    {
                                      "id":
                                          "a5c079bc-c3b9-42b8-b2d3-6b3779d724dc",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "ebb4f2c3-bd3a-4c0c-bac1-0550b5d92415",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "6fce9df2-f907-475d-a057-19dac7c0fe32",
                                            "type": "icon",
                                            "icon": "settings",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "c2934d0f-6fa0-4ce5-ad21-fd2239b9f056",
                                            "type": "sizedBox",
                                            "width": 8
                                          },
                                          {
                                            "id":
                                                "5d108427-8dd2-4927-8542-11187723f4ec",
                                            "type": "text",
                                            "data": "Parameters",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        },
                                        "backgroundColor": "#2B2930",
                                        "foregroundColor": "#E6E1E5"
                                      },
                                      "onPressed": {}
                                    },
                                    {
                                      "id":
                                          "31da911c-7bb7-47f5-8998-f21867e4ebb3",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "8af61626-f3e8-4a17-b542-6d6bd060fc69",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "a5190459-201c-4766-bdca-163d06e5f36e",
                                            "type": "icon",
                                            "icon": "person",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "3101570c-d08e-4db0-8f75-3d5f008cefc9",
                                            "type": "sizedBox",
                                            "width": 8
                                          },
                                          {
                                            "id":
                                                "ea236ab8-6aab-47d2-be04-9b95e81f5268",
                                            "type": "text",
                                            "data": "My Profile",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        },
                                        "backgroundColor": "#2B2930",
                                        "foregroundColor": "#E6E1E5"
                                      },
                                      "onPressed": {}
                                    },
                                    {
                                      "id":
                                          "8a76ddbd-9d25-4fc6-ad0e-8f9b01ffa5c3",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "1d253d40-e4ca-43a9-beb7-8d19b37324ae",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "778f6ada-77f3-45c5-8ce1-e76c659f791c",
                                            "type": "icon",
                                            "icon": "timerOff",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "c5a35b8b-f56d-4681-868c-4cc8edaea346",
                                            "type": "sizedBox",
                                            "width": 8
                                          },
                                          {
                                            "id":
                                                "dcac63bc-e96f-4c1c-b94b-c84f7d1a4161",
                                            "type": "text",
                                            "data": "Set Idle",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        },
                                        "backgroundColor": "#2B2930",
                                        "foregroundColor": "#E6E1E5"
                                      },
                                      "onPressed": {}
                                    },
                                    {
                                      "id":
                                          "ee5fec50-091b-45fc-a740-f6f10adae5b9",
                                      "type": "elevatedButton",
                                      "child": {
                                        "id":
                                            "1df6c605-09b2-47ab-87be-0030829bc62f",
                                        "type": "row",
                                        "mainAxisSize": "min",
                                        "children": [
                                          {
                                            "id":
                                                "79ccab05-af2f-4460-a3e1-dce74dc55006",
                                            "type": "icon",
                                            "icon": "logout",
                                            "size": 32
                                          },
                                          {
                                            "id":
                                                "b9f701e0-3977-4618-9afb-474c8b983247",
                                            "type": "sizedBox",
                                            "width": 8
                                          },
                                          {
                                            "id":
                                                "2f1cc1df-dded-4fd0-9e9c-0d46c423d80f",
                                            "type": "text",
                                            "data": "Logout",
                                            "style": {"fontWeight": "bold"}
                                          }
                                        ]
                                      },
                                      "style": {
                                        "backgroundColor": "#F44336",
                                        "foregroundColor": "#FFFFFF",
                                        "padding": {
                                          "horizontal": 32,
                                          "vertical": 24
                                        }
                                      },
                                      "onPressed": {}
                                    }
                                  ]
                                }
                              }
                            ]
                          }
                        ]
                      }
                    },
                    {
                      "id": "22dd8ac5-febf-4991-9b1b-f9ecfd106be9",
                      "type": "center",
                      "child": {
                        "id": "5123e572-938f-421a-b4d7-4d82aabaa9f6",
                        "type": "text",
                        "data": "Actions Module",
                        "style": {"color": "#E6E1E5"}
                      }
                    },
                    {
                      "id": "818a44d5-652b-4c80-b944-7c713e38dabc",
                      "type": "center",
                      "child": {
                        "id": "f90e3745-1e57-46f5-aa39-0a1dd5ec71e7",
                        "type": "text",
                        "data": "Items Module",
                        "style": {"color": "#E6E1E5"}
                      }
                    },
                    {
                      "id": "e7b963a8-7217-47fb-b01e-e12b229c2b64",
                      "type": "center",
                      "child": {
                        "id": "80bd61b0-416c-49b7-9359-aaa99eed2b6e",
                        "type": "wrap",
                        "spacing": 16,
                        "children": [
                          {
                            "id": "9bba897b-40d3-4213-8e61-7ed889a9205b",
                            "type": "text",
                            "data": "Tools",
                            "style": {"color": "white"}
                          }
                        ]
                      }
                    }
                  ]
                }
              }
            }
          });
          final newInterfaces = List<InterfaceDefinition>.from(
            service.currentProject!.interfaces,
          )..add(newInterface);
          service.updateInterfaces(newInterfaces);
          Navigator.pop(context);
        },
      ),
    );
  }

  String _prettyPrint(Map<String, dynamic> json) {
    return const JsonEncoder.withIndent('  ').convert(json);
  }

  // Refactored to use Core Methods

  void _insertSnippet(String type) {
    Map<String, dynamic> snippetMap;
    // Define snippet objects instead of raw strings
    switch (type) {
      case 'text':
        snippetMap = {"type": "text", "data": "Hello World"};
        break;
      case 'button':
        snippetMap = {
          "type": "elevatedButton",
          "child": {"type": "text", "data": "Click Me"},
          "onPressed": {}
        };
        break;
      case 'column':
        snippetMap = {"type": "column", "children": []};
        break;
      case 'row':
        snippetMap = {"type": "row", "children": []};
        break;
      case 'container':
        snippetMap = {
          "type": "container",
          "padding": {"all": 8},
          "child": {"type": "text", "data": "Container"}
        };
        break;
      case 'padding':
        snippetMap = {
          "type": "padding",
          "padding": {"all": 8},
          "child": {"type": "text", "data": "Child"}
        };
        break;
      case 'dialog_action':
        // These are partial objects usually for properties, treating them as map entries is tricky
        // For now, let's just insert them as objects that might need manual key fixing if used as value
        snippetMap = {
          "actionType": "showDialog",
          "widget": {
            "type": "alertDialog",
            "title": {"type": "text", "data": "Title"}
          }
        };
        break;
      case 'snackbar_action':
        snippetMap = {
          "actionType": "showSnackBar",
          "snackBar": {
            "content": {"type": "text", "data": "Message"}
          }
        };
        break;
      case 'stack':
        snippetMap = {"type": "stack", "children": []};
        break;
      case 'elevatedButton':
        snippetMap = {
          "type": "elevatedButton",
          "child": {"type": "text", "data": "Button"},
          "onPressed": {}
        };
        break;
      case 'filledButton':
        snippetMap = {
          "type": "filledButton",
          "child": {"type": "text", "data": "Filled"},
          "onPressed": {}
        };
        break;
      case 'outlinedButton':
        snippetMap = {
          "type": "outlinedButton",
          "child": {"type": "text", "data": "Outlined"},
          "onPressed": {}
        };
        break;
      case 'textButton':
        snippetMap = {
          "type": "textButton",
          "child": {"type": "text", "data": "Text Button"},
          "onPressed": {}
        };
        break;
      case 'iconButton':
        snippetMap = {
          "type": "iconButton",
          "icon": {
            "type": "icon",
            "icon": "person_solid",
            "iconType": "cupertino"
          },
          "onPressed": {}
        };
        break;
      case 'textField':
        snippetMap = {
          "type": "textField",
          "decoration": {"labelText": "Label", "hintText": "Hint"}
        };
        break;
      case 'checkbox':
        snippetMap = {"type": "checkbox", "value": false, "onChanged": {}};
        break;
      case 'tabbed_view':
        snippetMap = {
          "type": "defaultTabController",
          "length": 3,
          "child": {
            "type": "column",
            "children": [
              {
                "type": "tabBar",
                "labelColor": "#D0BCFF",
                "unselectedLabelColor": "#49454F",
                "indicatorColor": "#D0BCFF",
                "tabs": [
                  {
                    "text": "Tab 1",
                    "icon": "person_solid",
                    "iconType": "cupertino"
                  },
                  {"text": "Tab 2", "icon": "email"},
                  {"text": "Tab 3", "icon": "arrow_back"}
                ]
              },
              {
                "type": "expanded",
                "child": {
                  "type": "tabBarView",
                  "children": [
                    {
                      "type": "center",
                      "child": {"type": "text", "data": "Content 1"}
                    },
                    {
                      "type": "center",
                      "child": {"type": "text", "data": "Content 2"}
                    },
                    {
                      "type": "center",
                      "child": {"type": "text", "data": "Content 3"}
                    }
                  ]
                }
              }
            ]
          }
        };
        break;
      default:
        return;
    }

    final text = _jsonController.text;
    final selection = _jsonController.selection;
    if (selection.start < 0) return;

    // 1. Detect Indentation of current line
    int lineStart = text.lastIndexOf('\n', selection.start - 1);
    if (lineStart == -1)
      lineStart = 0;
    else
      lineStart += 1; // skip \n

    final String linePrefix = text.substring(lineStart, selection.start);
    final String indent = linePrefix.replaceAll(
        RegExp(r'[^\s]'), ''); // simple whitespace extraction

    // 2. Format Snippet
    // We use a custom encoder or just default and split
    String formattedSnippet =
        const JsonEncoder.withIndent('  ').convert(snippetMap);

    // Indent subsequent lines
    final lines = formattedSnippet.split('\n');
    formattedSnippet =
        lines.map((l) => l == lines.first ? l : '$indent$l').join('\n');

    // 3. Smart Comma Detection
    // Check backwards from cursor to see if we need a comma
    // Ignorning whitespace, if the char is }, ], " then we likely need a comma IF we are in a list/object
    // This is heuristic.
    bool needsComma = false;
    for (int i = selection.start - 1; i >= 0; i--) {
      final char = text[i];
      if (char.trim().isEmpty) continue;
      if (char == '}' ||
          char == ']' ||
          char == '"' ||
          char == 'e' /* truc */ ||
          char == 'l' /* null */ ||
          char == '0-9') {
        needsComma = true;
      }
      break;
    }

    if (needsComma) {
      formattedSnippet = ', $formattedSnippet';
    }

    final newText =
        text.replaceRange(selection.start, selection.end, formattedSnippet);

    setState(() {
      _jsonController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: selection.start + formattedSnippet.length,
        ),
      );
      // Trigger update manually since we programmatically changed text (listener might not fire? usually it does for .value change? No, ValueNotifier listeners fire.)
    });
  }

  void _deleteInterface(BuildContext context, ProjectService service,
      InterfaceDefinition iface) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Interface"),
        content: Text("Are you sure you want to delete '${iface.role}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final newInterfaces = List<InterfaceDefinition>.from(
        service.currentProject!.interfaces,
      )..remove(iface);

      service.updateInterfaces(newInterfaces);

      if (_selectedInterface == iface) {
        setState(() {
          _selectedInterface = null;
          _jsonController.clear();
        });
      }
    }
  }

  void _addPage(BuildContext context) {
    if (_selectedInterface == null) return;

    // Simple prompt for now
    showDialog(
        context: context,
        builder: (context) {
          final controller = TextEditingController();
          return AlertDialog(
            title: const Text("New Page Name"),
            content: TextField(
              controller: controller,
              autofocus: true,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () {
                  final name = controller.text.trim();
                  if (name.isNotEmpty &&
                      !_selectedInterface!.pages.containsKey(name)) {
                    setState(() {
                      // Update model with new page
                      final currentPages =
                          Map<String, Map<String, dynamic>>.from(
                              _selectedInterface!.pages);
                      currentPages[name] = {
                        'type': 'scaffold',
                        'backgroundColor': '#141118', // Deep Dark Purple
                        'appBar': {
                          'type': 'appBar',
                          'title': {
                            'type': 'text',
                            'data': name,
                            'style': {'color': '#E6E1E5', 'fontWeight': 'bold'}
                          },
                          'backgroundColor': '#211F26',
                          'leading': {
                            'type': 'iconButton',
                            'icon': {
                              'type': 'icon',
                              'icon': 'arrow_back',
                              'color': '#E6E1E5'
                            },
                            'onPressed':
                                {} // User must bind this manually via context menu
                          },
                          'actions': []
                        },
                        'body': {
                          'type': 'container',
                          'padding': {'all': 16},
                          'child': {
                            'type': 'text',
                            'data': 'New Template Page',
                            'style': {'color': 'white'}
                          }
                        }
                      };

                      final service = context.read<ProjectService>();
                      final interfaces = List<InterfaceDefinition>.from(
                          service.currentProject!.interfaces);
                      final index = interfaces.indexOf(_selectedInterface!);

                      interfaces[index] = InterfaceDefinition(
                        role: _selectedInterface!.role,
                        pages: currentPages,
                      );

                      service.updateInterfaces(interfaces);
                      _selectedInterface = interfaces[index];
                      _selectedPage = name; // Switch to new page
                      _jsonController.text = _prettyPrint(currentPages[name]!);
                    });
                    Navigator.pop(context);
                  }
                },
                child: const Text("Create"),
              ),
            ],
          );
        });
  }

  void _deletePage(BuildContext context, String pageName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Page"),
        content: Text("Are you sure you want to delete '$pageName'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed == true && _selectedInterface != null) {
      if (_selectedInterface!.pages.length <= 1)
        return; // Should be handled by UI check but good safety

      setState(() {
        final currentPages =
            Map<String, Map<String, dynamic>>.from(_selectedInterface!.pages);
        currentPages.remove(pageName);

        final service = context.read<ProjectService>();
        final interfaces =
            List<InterfaceDefinition>.from(service.currentProject!.interfaces);
        final index = interfaces.indexOf(_selectedInterface!);

        if (index != -1) {
          interfaces[index] = InterfaceDefinition(
            role: _selectedInterface!.role,
            pages: currentPages,
          );

          service.updateInterfaces(interfaces);
          _selectedInterface = interfaces[index];

          // Switch to another page if we deleted the selected one (which we did)
          _selectedPage = currentPages.keys.first;
          _jsonController.text = _prettyPrint(currentPages[_selectedPage]!);
        }
      });
    }
  }

  void _insertTab() {
    final text = _jsonController.text;
    final selection = _jsonController.selection;
    if (!selection.isValid) return;

    final newText = text.replaceRange(selection.start, selection.end, "  ");
    _jsonController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
        offset: selection.start + 2,
      ),
    );
  }

  void _removeTab() {
    final text = _jsonController.text;
    final selection = _jsonController.selection;
    if (!selection.isValid || selection.start < 2) return;

    final start = selection.start;
    final precede = text.substring(start - 2, start);
    if (precede == "  ") {
      final newText = text.replaceRange(start - 2, start, "");
      _jsonController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: start - 2,
        ),
      );
    }
  }
}

class AddInterfaceDialog extends StatefulWidget {
  final Function(String) onAdd;
  const AddInterfaceDialog({super.key, required this.onAdd});

  @override
  State<AddInterfaceDialog> createState() => _AddInterfaceDialogState();
}

class _AddInterfaceDialogState extends State<AddInterfaceDialog> {
  final _roleController = TextEditingController();
  String _selectedRole = 'ADMIN';

  final List<String> _roleOptions = [
    'ADMIN',
    'MODERATOR',
    'EMPLOYEE',
    'Custom Role',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("New Interface"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            value: _selectedRole,
            decoration: const InputDecoration(labelText: "Select Role"),
            items: _roleOptions.map((role) {
              return DropdownMenuItem(
                value: role,
                child: Text(role),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedRole = value;
                });
              }
            },
          ),
          if (_selectedRole == 'Custom Role')
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: TextField(
                controller: _roleController,
                decoration: const InputDecoration(
                  labelText: "Custom Role Name",
                  hintText: "e.g. SUPER_USER",
                ),
              ),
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
            final role = _selectedRole == 'Custom Role'
                ? _roleController.text.trim()
                : _selectedRole;
            if (role.isNotEmpty) {
              widget.onAdd(role);
            }
          },
          child: const Text("Add"),
        ),
      ],
    );
  }
}
