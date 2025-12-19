// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

typedef MiraiTapCallback = Function(Map<String, dynamic> json, Offset position,
    {List<dynamic>? parentList,
    int? index,
    Map<String, dynamic>? parentJson,
    String? propertyKey});
typedef MiraiContextMenuCallback = Function(
    Map<String, dynamic> json, Offset position,
    {List<dynamic>? parentList,
    int? index,
    Map<String, dynamic>? parentJson,
    String? propertyKey});

class SimpleMirai {
  static Widget fromJson(
    Map<String, dynamic>? json,
    BuildContext context, {
    bool isEditMode = false,
    bool isLayoutMode = false,
    MiraiTapCallback? onTap,
    Function(List<dynamic> source, int fromIndex, List<dynamic> target,
            int toIndex)?
        onMove,
    MiraiContextMenuCallback? onContextMenu,
    Function(String target)? onNavigate,
    // Internal parameters for context
    List<dynamic>? parentList,
    int? indexInParent,
    Map<String, dynamic>? parentJson,
    String? propertyKey,
  }) {
    if (json == null) return const SizedBox();

    final type = json['type'];
    if (type == null) return const Center(child: Text("Unknown Type"));

    Widget widget;
    // print("DEBUG: SimpleMirai.fromJson type=${json['type']} isEditMode=$isEditMode");

    switch (type) {
      case 'scaffold':
        widget = Scaffold(
          appBar: json['appBar'] != null
              ? _parseAppBar(json['appBar'], context, isEditMode, onTap, onMove,
                  onContextMenu, onNavigate,
                  parentJson: json, propertyKey: 'appBar')
              : null,
          backgroundColor:
              _parseColor(json['backgroundColor'], context: context),
          body: fromJson(json['body'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'body'),
        );
        break;
      case 'appBar':
        widget = _parseAppBar(
            json, context, isEditMode, onTap, onMove, onContextMenu, onNavigate,
            parentJson: parentJson, propertyKey: propertyKey);
        break;
      case 'singleChildScrollView':
        widget = SingleChildScrollView(
          child: fromJson(json['child'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'child'),
        );
        break;
      case 'column':
        final children = json['children'] as List<dynamic>? ?? [];
        widget = Column(
          mainAxisAlignment: _parseMainAxisAlignment(json['mainAxisAlignment']),
          crossAxisAlignment:
              _parseCrossAxisAlignment(json['crossAxisAlignment']),
          children: children.asMap().entries.map((entry) {
            return fromJson(entry.value, context,
                isEditMode: isEditMode,
                isLayoutMode: isLayoutMode,
                onTap: onTap,
                onMove: onMove,
                onContextMenu: onContextMenu,
                onNavigate: onNavigate,
                parentList: children,
                indexInParent: entry.key,
                parentJson: json,
                propertyKey: 'children');
          }).toList(),
        );
        break;
      case 'row':
        final children = json['children'] as List<dynamic>? ?? [];
        widget = Row(
          mainAxisAlignment: _parseMainAxisAlignment(json['mainAxisAlignment']),
          crossAxisAlignment:
              _parseCrossAxisAlignment(json['crossAxisAlignment']),
          mainAxisSize: _parseMainAxisSize(json['mainAxisSize']),
          children: children.asMap().entries.map((entry) {
            return fromJson(entry.value, context,
                isEditMode: isEditMode,
                isLayoutMode: isLayoutMode,
                onTap: onTap,
                onMove: onMove,
                onContextMenu: onContextMenu,
                onNavigate: onNavigate,
                parentList: children,
                indexInParent: entry.key,
                parentJson: json,
                propertyKey: 'children');
          }).toList(),
        );
        break;
      case 'wrap':
        final children = json['children'] as List<dynamic>? ?? [];
        widget = Wrap(
          spacing: _parseDouble(json['spacing']) ?? 0.0,
          runSpacing: _parseDouble(json['runSpacing']) ?? 0.0,
          alignment: _parseWrapAlignment(json['alignment']),
          children: children.asMap().entries.map((entry) {
            return fromJson(entry.value, context,
                isEditMode: isEditMode,
                isLayoutMode: isLayoutMode,
                onTap: onTap,
                onMove: onMove,
                onContextMenu: onContextMenu,
                onNavigate: onNavigate,
                parentList: children,
                indexInParent: entry.key,
                parentJson: json,
                propertyKey: 'children');
          }).toList(),
        );
        break;
      case 'padding':
        widget = Padding(
          padding: _parseEdgeInsets(json['padding']) ?? EdgeInsets.zero,
          child: fromJson(json['child'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'child'),
        );
        break;
      case 'text':
        widget = Text(
          json['data'] ?? '',
          style: _parseTextStyle(json['style'], context),
        );
        break;
      case 'sizedBox':
        widget = SizedBox(
          width: _parseDouble(json['width']),
          height: _parseDouble(json['height']),
          child: json['child'] != null
              ? fromJson(json['child'], context,
                  isEditMode: isEditMode,
                  isLayoutMode: isLayoutMode,
                  onTap: onTap,
                  onMove: onMove,
                  onContextMenu: onContextMenu,
                  onNavigate: onNavigate,
                  parentJson: json,
                  propertyKey: 'child')
              : null,
        );
        break;
      case 'container':
        final decoration = _parseBoxDecoration(json['decoration'], context);
        final color = decoration == null
            ? _parseColor(json['color'], context: context)
            : null;

        widget = Container(
          padding: _parseEdgeInsets(json['padding']),
          color: color,
          decoration: decoration,
          child: json['child'] != null
              ? fromJson(json['child'], context,
                  isEditMode: isEditMode,
                  isLayoutMode: isLayoutMode,
                  onTap: onTap,
                  onMove: onMove,
                  onContextMenu: onContextMenu,
                  onNavigate: onNavigate,
                  parentJson: json,
                  propertyKey: 'child')
              : null,
        );
        break;
      case 'expanded':
        final childContent = fromJson(json['child'], context,
            isEditMode: isEditMode,
            isLayoutMode: isLayoutMode,
            onTap: onTap,
            onMove: onMove,
            onContextMenu: onContextMenu,
            onNavigate: onNavigate,
            parentJson: json,
            propertyKey: 'child');

        // SPECIAL CASE: Expanded is a ParentDataWidget.
        // It must NOT be wrapped by _SelectableWrapper externally.
        // Instead, we wrap its CHILD internally with a wrapper that points to the Expanded's JSON.
        if (isEditMode) {
          widget = Expanded(
            flex: json['flex'] ?? 1,
            child: _SelectableWrapper(
              json: json,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              parentList: parentList,
              indexInParent: indexInParent,
              parentJson: parentJson,
              propertyKey: propertyKey,
              child: childContent,
            ),
          );
          return widget; // Return immediately to avoid double wrapping
        }

        widget = Expanded(
          flex: json['flex'] ?? 1,
          child: childContent,
        );
        break;
      case 'center':
        widget = Center(
          child: fromJson(json['child'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'child'),
        );
        break;
      case 'elevatedButton':
      case 'filledButton':
        widget = ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _parseColor(json['style']?['backgroundColor'],
                context: context),
            foregroundColor: _parseColor(json['style']?['foregroundColor'],
                context: context),
            padding: _parseEdgeInsets(json['style']?['padding']),
          ),
          onPressed: () =>
              _handleAction(json['onPressed'], context, onNavigate),
          child: fromJson(json['child'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'child'),
        );
        break;
      case 'outlinedButton':
        widget = OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: _parseColor(json['style']?['foregroundColor'],
                context: context),
            padding: _parseEdgeInsets(json['style']?['padding']),
          ),
          onPressed: () =>
              _handleAction(json['onPressed'], context, onNavigate),
          child: fromJson(json['child'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'child'),
        );
        break;
      case 'textButton':
        widget = TextButton(
          style: TextButton.styleFrom(
            foregroundColor: _parseColor(json['style']?['foregroundColor'],
                context: context),
            padding: _parseEdgeInsets(json['style']?['padding']),
          ),
          onPressed: () =>
              _handleAction(json['onPressed'], context, onNavigate),
          child: fromJson(json['child'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'child'),
        );
        break;
      case 'iconButton':
        widget = IconButton(
            icon: fromJson(json['icon'] ?? json['child'], context,
                isEditMode: isEditMode,
                isLayoutMode: isLayoutMode,
                onContextMenu: onContextMenu,
                onNavigate: onNavigate,
                parentJson: json,
                propertyKey: 'child'),
            onPressed: () =>
                _handleAction(json['onPressed'], context, onNavigate),
            style: IconButton.styleFrom(
              foregroundColor: _parseColor(json['style']?['foregroundColor'],
                  context: context),
              backgroundColor: _parseColor(json['style']?['backgroundColor'],
                  context: context),
            ));
        break;
      case 'textField':
        final bool expands = json['expands'] ?? false;
        final int? maxLines = expands ? null : (json['maxLines'] ?? 1);
        widget = TextField(
          decoration: _parseInputDecoration(json['decoration'], context,
              isEditMode, onTap, onMove, onContextMenu),
          obscureText: json['obscureText'] ?? false,
          maxLines: maxLines,
          style: _parseTextStyle(json['style'], context),
          cursorColor: _parseColor(json['cursorColor'], context: context),
          textAlign: _parseTextAlign(json['textAlign']),
          expands: expands,
          enabled: !isEditMode,
        );
        break;
      case 'icon':
        widget = _parseIcon(json);
        break;
      case 'defaultTabController':
        widget = DefaultTabController(
          length: json['length'] ?? 1,
          child: fromJson(json['child'], context,
              isEditMode: isEditMode,
              isLayoutMode: isLayoutMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate,
              parentJson: json,
              propertyKey: 'child'),
        );
        break;
      case 'tabBar':
        final tabs = (json['tabs'] as List<dynamic>? ?? [])
            .map<Widget>((t) => Tab(
                  text: t['text'],
                  icon: t['icon'] != null
                      ? _parseIcon(t['icon'] is Map<String, dynamic>
                          ? t['icon']
                          : {'icon': t['icon']})
                      : null,
                ))
            .toList();

        widget = _SafeTabBarWrapper(
          tabs: tabs,
          json: json,
          context: context,
        );
        break;
      case 'tabBarView':
        final children = json['children'] as List<dynamic>? ?? [];
        widget = Builder(builder: (context) {
          final controller = DefaultTabController.of(context);
          if (controller != null && controller.length != children.length) {
            return Center(
              child: Text(
                "TabBarView Mismatch: Configured for ${controller.length} pages, but found ${children.length}.",
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          return TabBarView(
            children: children.map((c) {
              return fromJson(c, context,
                  isEditMode: isEditMode,
                  isLayoutMode: isLayoutMode,
                  onContextMenu: onContextMenu,
                  onNavigate: onNavigate,
                  parentList: children,
                  indexInParent: children.indexOf(c),
                  parentJson: json,
                  propertyKey: 'children');
            }).toList(),
          );
        });
        break;
      default:
        widget = Card(
          color: Colors.red[100],
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text("Unknown Widget: $type"),
          ),
        );
    }

    if (isEditMode) {
      // print("DEBUG: Wrapping ${json['type']} in _SelectableWrapper");
      return _SelectableWrapper(
        json: json,
        isLayoutMode: isLayoutMode,
        onTap: onTap,
        onContextMenu: onContextMenu,
        onMove: onMove,
        parentList: parentList,
        indexInParent: indexInParent,
        parentJson: parentJson,
        propertyKey: propertyKey,
        child: widget,
      );
    }
    return widget;
  }

  static PreferredSizeWidget _parseAppBar(
      Map<String, dynamic> json,
      BuildContext context,
      bool isEditMode,
      MiraiTapCallback? onTap,
      Function(List<dynamic> source, int fromIndex, List<dynamic> target,
              int toIndex)?
          onMove,
      MiraiContextMenuCallback? onContextMenu,
      Function(String)? onNavigate,
      {Map<String, dynamic>? parentJson,
      String? propertyKey}) {
    return AppBar(
      title: json['title'] != null
          ? fromJson(json['title'], context,
              isEditMode: isEditMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate)
          : null,
      leading: json['leading'] != null
          ? fromJson(json['leading'], context,
              isEditMode: isEditMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate)
          : null,
      backgroundColor: _parseColor(json['backgroundColor'], context: context),
      iconTheme: _parseIconTheme(json['iconTheme'], context),
      actions: (json['actions'] as List<dynamic>?)
          ?.map((e) => fromJson(e, context,
              isEditMode: isEditMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate))
          .toList(),
      bottom: json['bottom'] != null
          ? fromJson(json['bottom'], context,
              isEditMode: isEditMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu,
              onNavigate: onNavigate) as PreferredSizeWidget
          : null,
    );
  }

  static IconThemeData? _parseIconTheme(
      Map<String, dynamic>? json, BuildContext context) {
    if (json == null) return null;
    return IconThemeData(color: _parseColor(json['color'], context: context));
  }

  static BoxDecoration? _parseBoxDecoration(
      Map<String, dynamic>? json, BuildContext context) {
    if (json == null) return null;
    return BoxDecoration(
      color: _parseColor(json['color'], context: context),
      borderRadius: json['borderRadius'] is num
          ? BorderRadius.circular((json['borderRadius'] as num).toDouble())
          : null,
      border: json['border'] != null
          ? Border.all(
              color: _parseColor(json['border']['color'], context: context) ??
                  Colors.black,
              width: _parseDouble(json['border']['width']) ?? 1.0,
            )
          : null,
    );
  }

  static Color? _parseColor(String? colorString, {BuildContext? context}) {
    if (colorString == null) return null;
    try {
      if (colorString.startsWith("#")) {
        final hex = colorString.replaceAll("#", "");
        if (hex.length == 6) {
          return Color(int.parse("FF$hex", radix: 16));
        } else if (hex.length == 8) {
          return Color(int.parse(hex, radix: 16));
        }
      }
    } catch (e) {
      if (context != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Se autocorrigio un codigo de color invalido"),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        });
      }
      return Colors.white;
    }
    return null;
  }

  static EdgeInsets? _parseEdgeInsets(Map<String, dynamic>? json) {
    if (json == null) return null;
    if (json.containsKey('all')) {
      return EdgeInsets.all(_parseDouble(json['all']) ?? 0);
    }
    if (json.containsKey('horizontal') || json.containsKey('vertical')) {
      return EdgeInsets.symmetric(
        horizontal: _parseDouble(json['horizontal']) ?? 0,
        vertical: _parseDouble(json['vertical']) ?? 0,
      );
    }
    return EdgeInsets.only(
      left: _parseDouble(json['left']) ?? 0,
      right: _parseDouble(json['right']) ?? 0,
      top: _parseDouble(json['top']) ?? 0,
      bottom: _parseDouble(json['bottom']) ?? 0,
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value);
    return null;
  }

  static MainAxisAlignment _parseMainAxisAlignment(String? value) {
    switch (value) {
      case 'center':
        return MainAxisAlignment.center;
      case 'start':
        return MainAxisAlignment.start;
      case 'end':
        return MainAxisAlignment.end;
      case 'spaceBetween':
        return MainAxisAlignment.spaceBetween;
      case 'spaceAround':
        return MainAxisAlignment.spaceAround;
      case 'spaceEvenly':
        return MainAxisAlignment.spaceEvenly;
      default:
        return MainAxisAlignment.start;
    }
  }

  static CrossAxisAlignment _parseCrossAxisAlignment(String? value) {
    switch (value) {
      case 'center':
        return CrossAxisAlignment.center;
      case 'start':
        return CrossAxisAlignment.start;
      case 'end':
        return CrossAxisAlignment.end;
      case 'stretch':
        return CrossAxisAlignment.stretch;
      default:
        return CrossAxisAlignment.center;
    }
  }

  static TextAlign _parseTextAlign(String? value) {
    switch (value) {
      case 'center':
        return TextAlign.center;
      case 'end':
        return TextAlign.end;
      case 'justify':
        return TextAlign.justify;
      default:
        return TextAlign.start;
    }
  }

  static TextStyle? _parseTextStyle(
      Map<String, dynamic>? json, BuildContext context) {
    if (json == null) return null;
    return TextStyle(
      color: _parseColor(json['color'], context: context),
      fontSize: _parseDouble(json['fontSize']),
      fontWeight: _parseFontWeight(json['fontWeight']),
    );
  }

  static FontWeight? _parseFontWeight(String? value) {
    if (value == 'bold') return FontWeight.bold;
    if (value == 'w500') return FontWeight.w500;
    return FontWeight.normal;
  }

  static InputDecoration _parseInputDecoration(
    Map<String, dynamic>? json,
    BuildContext context,
    bool isEditMode,
    MiraiTapCallback? onTap,
    Function(List<dynamic> source, int fromIndex, List<dynamic> target,
            int toIndex)?
        onMove,
    MiraiContextMenuCallback? onContextMenu,
  ) {
    if (json == null) return const InputDecoration();
    return InputDecoration(
      filled: json['filled'],
      fillColor: _parseColor(json['fillColor'], context: context),
      hintText: json['hintText'],
      hintStyle: _parseTextStyle(json['hintStyle'], context),
      labelText: json['labelText'],
      prefixIcon: json['icon'] != null
          ? fromJson(json['icon'], context,
              isEditMode: isEditMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu)
          : null,
      suffixIcon: json['suffixIcon'] != null
          ? fromJson(json['suffixIcon'], context,
              isEditMode: isEditMode,
              onTap: onTap,
              onMove: onMove,
              onContextMenu: onContextMenu)
          : null,
      border: const OutlineInputBorder(),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
    );
  }

  static Widget _parseIcon(Map<String, dynamic> json) {
    final iconName = json['icon'];
    IconData? iconData;
    final isCupertino = json['iconType'] == 'cupertino';
    final double? size = _parseDouble(json['size']);

    if (isCupertino) {
      switch (iconName) {
        case 'person_solid':
          iconData = CupertinoIcons.person_solid;
          break;
        case 'phone_solid':
          iconData = CupertinoIcons.phone_fill;
          break;
        case 'eye':
          iconData = CupertinoIcons.eye;
          break;
        default:
          iconData = CupertinoIcons.question;
      }
    } else {
      switch (iconName) {
        case 'email':
          iconData = Icons.email;
          break;
        case 'arrow_back':
          iconData = Icons.arrow_back;
          break;
        case 'menu':
          iconData = Icons.menu;
          break;
        case 'work':
          iconData = Icons.work;
          break;
        case 'inventory':
          iconData = Icons.inventory;
          break;
        case 'adminPanelSettings':
          iconData = Icons.admin_panel_settings;
          break;
        case 'logout':
          iconData = Icons.logout;
          break;
        case 'fullscreen':
          iconData = Icons.fullscreen;
          break;
        case 'update':
          iconData = Icons.update;
          break;
        case 'settings':
          iconData = Icons.settings;
          break;
        case 'infoOutline':
          iconData = Icons.info_outline;
          break;
        case 'person':
          iconData = Icons.person;
          break;
        case 'timerOff':
          iconData = Icons.timer_off;
          break;
        case 'people':
          iconData = Icons.people;
          break;
        case 'business':
          iconData = Icons.business;
          break;
        case 'category':
          iconData = Icons.category;
          break;
        case 'supportAgent':
          iconData = Icons.support_agent;
          break;
        case 'backup':
          iconData = Icons.backup;
          break;
        case 'build':
          iconData = Icons.build;
          break;
        case 'chat':
          iconData = Icons.chat;
          break;
        case 'chatVector': // Alias
        case 'chat_bubble':
          iconData = Icons.chat_bubble;
          break;
        case 'home':
          iconData = Icons.home;
          break;
        case 'search':
          iconData = Icons.search;
          break;
        case 'add':
          iconData = Icons.add;
          break;
        case 'create':
        case 'edit':
          iconData = Icons.edit;
          break;
        case 'delete':
          iconData = Icons.delete;
          break;
        case 'save':
          iconData = Icons.save;
          break;
        case 'close':
          iconData = Icons.close;
          break;
        case 'done':
        case 'check':
          iconData = Icons.check;
          break;
        case 'image':
          iconData = Icons.image;
          break;
        case 'camera':
          iconData = Icons.camera_alt;
          break;
        case 'favorite':
          iconData = Icons.favorite;
          break;
        case 'star':
          iconData = Icons.star;
          break;
        case 'notifications':
          iconData = Icons.notifications;
          break;
        case 'account_circle':
          iconData = Icons.account_circle;
          break;
        case 'arrow_forward':
          iconData = Icons.arrow_forward;
          break;
        case 'arrow_upward':
          iconData = Icons.arrow_upward;
          break;
        case 'arrow_downward':
          iconData = Icons.arrow_downward;
          break;
        case 'check_circle':
          iconData = Icons.check_circle;
          break;
        case 'warning':
          iconData = Icons.warning;
          break;
        case 'error':
          iconData = Icons.error;
          break;
        case 'info':
          iconData = Icons.info;
          break;
        case 'help':
          iconData = Icons.help;
          break;
        case 'calendar_today':
          iconData = Icons.calendar_today;
          break;
        case 'map':
          iconData = Icons.map;
          break;
        case 'lock':
          iconData = Icons.lock;
          break;
        case 'visibility':
          iconData = Icons.visibility;
          break;
        case 'visibility_off':
          iconData = Icons.visibility_off;
          break;
        case 'dashboard':
          iconData = Icons.dashboard;
          break;
        default:
          iconData = Icons.help;
      }
    }
    return Icon(iconData, size: size);
  }

  static MainAxisSize _parseMainAxisSize(String? value) {
    if (value == 'min') return MainAxisSize.min;
    return MainAxisSize.max;
  }

  static WrapAlignment _parseWrapAlignment(String? value) {
    switch (value) {
      case 'center':
        return WrapAlignment.center;
      case 'end':
        return WrapAlignment.end;
      case 'spaceBetween':
        return WrapAlignment.spaceBetween;
      case 'spaceAround':
        return WrapAlignment.spaceAround;
      case 'spaceEvenly':
        return WrapAlignment.spaceEvenly;
      default:
        return WrapAlignment.start;
    }
  }

  static void _handleAction(
      dynamic action, BuildContext context, Function(String)? onNavigate) {
    if (action == null) return;
    if (action is Map<String, dynamic>) {
      if (action['action'] == 'navigate' && action['target'] != null) {
        if (onNavigate != null) {
          onNavigate(action['target']);
        } else {
          print(
              "Navigation action triggered but no onNavigate callback provided.");
        }
      }
    }
  }
}

class _SelectableWrapper extends StatefulWidget implements PreferredSizeWidget {
  final Map<String, dynamic> json;
  final Widget child;
  final MiraiTapCallback? onTap;
  final Function(List<dynamic> source, int fromIndex, List<dynamic> target,
      int toIndex)? onMove;
  final MiraiContextMenuCallback? onContextMenu;
  final bool isLayoutMode;
  final List<dynamic>? parentList;
  final int? indexInParent;
  final Map<String, dynamic>? parentJson;
  final String? propertyKey;

  const _SelectableWrapper({
    required this.json,
    required this.child,
    this.onTap,
    this.onMove,
    this.onContextMenu,
    this.isLayoutMode = false,
    this.parentList,
    this.indexInParent,
    this.parentJson,
    this.propertyKey,
  });

  @override
  Size get preferredSize {
    if (child is PreferredSizeWidget) {
      return (child as PreferredSizeWidget).preferredSize;
    }
    return const Size.fromHeight(kToolbarHeight);
  }

  @override
  State<_SelectableWrapper> createState() => _SelectableWrapperState();
}

class _SelectableWrapperState extends State<_SelectableWrapper> {
  bool _isHovering = false;
  bool _isTargeted = false; // Being dragged over
  bool _isSelected = false; // Local selection for Drag & Drop activation

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    Widget content = MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTapUp: (details) {
          setState(() => _isSelected = !_isSelected); // Toggle selection
          if (widget.onTap != null) {
            widget.onTap!(widget.json, details.localPosition,
                parentList: widget.parentList,
                index: widget.indexInParent,
                parentJson: widget.parentJson,
                propertyKey: widget.propertyKey);
          }
        },
        onSecondaryTapUp: (details) {
          if (widget.onContextMenu != null) {
            widget.onContextMenu!(widget.json, details.globalPosition,
                parentList: widget.parentList,
                index: widget.indexInParent,
                parentJson: widget.parentJson,
                propertyKey: widget.propertyKey);
          }
        },
        behavior: HitTestBehavior.translucent,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: _isTargeted
                  ? Colors.green
                  : (_isSelected
                      ? Colors.blue // Selected = Solid Blue
                      : (_isHovering
                          ? Colors.blue.withOpacity(0.5)
                          : Colors.transparent)),
              width:
                  _isTargeted ? 3 : (_isSelected ? 2 : (_isHovering ? 1 : 0)),
            ),
          ),
          child: widget.child,
        ),
      ),
    );

    // Option A: Select-to-Drag Implementation
    // Drag & Drop DISABLED by user request to prevent crashes.
    // Logic was here (Select-to-Drag and Layout Mode Safe Drop).

    return content;
  }
}

class _SafeTabBarWrapper extends StatelessWidget
    implements PreferredSizeWidget {
  final List<Widget> tabs;
  final Map<String, dynamic> json;
  final BuildContext context;

  const _SafeTabBarWrapper({
    required this.tabs,
    required this.json,
    required this.context,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kTextTabBarHeight);

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    if (controller != null && controller.length != tabs.length) {
      return Container(
        height: preferredSize.height,
        color: Colors.red.withOpacity(0.1),
        alignment: Alignment.center,
        child: Text(
          "Tab Mismatch: ${controller.length} vs ${tabs.length}",
          style: const TextStyle(color: Colors.red, fontSize: 12),
        ),
      );
    }

    // We can access private static method provided it's in the same file.
    // If Dart complains about accessibility, we will make _parseColor public.
    return TabBar(
      tabs: tabs,
      labelColor:
          SimpleMirai._parseColor(json['labelColor'], context: context) ??
              Colors.white,
      unselectedLabelColor: SimpleMirai._parseColor(
              json['unselectedLabelColor'],
              context: context) ??
          Colors.grey,
      indicatorColor:
          SimpleMirai._parseColor(json['indicatorColor'], context: context) ??
              Colors.blue,
    );
  }
}
