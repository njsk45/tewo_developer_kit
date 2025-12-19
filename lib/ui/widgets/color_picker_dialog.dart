import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ColorPickerDialog extends StatefulWidget {
  final Color initialColor;
  final Function(Color) onColorChanged;

  const ColorPickerDialog({
    super.key,
    required this.initialColor,
    required this.onColorChanged,
  });

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late Color _currentColor;
  late TextEditingController _hexController;

  final List<Color> _presetColors = [
    Colors.black,
    Colors.white,
    Colors.red,
    Colors.pink,
    Colors.purple,
    Colors.deepPurple,
    Colors.indigo,
    Colors.blue,
    Colors.lightBlue,
    Colors.cyan,
    Colors.teal,
    Colors.green,
    Colors.lightGreen,
    Colors.lime,
    Colors.yellow,
    Colors.amber,
    Colors.orange,
    Colors.deepOrange,
    Colors.brown,
    Colors.grey,
    const Color(0xFF4D00E9), // Project primary
    // User custom colors
    const Color(0xFF2B2930),
    const Color(0xFFE6E1E5),
    const Color(0xFF141118),
    const Color(0xFF211F26),
  ];

  @override
  void initState() {
    super.initState();
    _currentColor = widget.initialColor;
    _hexController = TextEditingController(
      text: _colorToHex(_currentColor),
    );
  }

  String _colorToHex(Color color) {
    return '#${color.value.toRadixString(16).padLeft(8, '0').toUpperCase().substring(2)}';
  }

  void _onHexChanged(String value) {
    if (value.startsWith('#') && (value.length == 7 || value.length == 9)) {
      try {
        final hex = value.replaceFirst('#', '');
        if (hex.length == 6) {
          setState(() {
            _currentColor = Color(int.parse('FF$hex', radix: 16));
          });
        } else if (hex.length == 8) {
          setState(() {
            _currentColor = Color(int.parse(hex, radix: 16));
          });
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Pick Color"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview and Hex Input
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _currentColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.withOpacity(0.5)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _hexController,
                    decoration: const InputDecoration(
                      labelText: "Hex Code",
                      hintText: "#RRGGBB",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _onHexChanged,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'[#a-fA-F0-9]')),
                      LengthLimitingTextInputFormatter(9),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text("Presets"),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presetColors.map((color) {
                return InkWell(
                  onTap: () {
                    setState(() {
                      _currentColor = color;
                      _hexController.text = _colorToHex(color);
                    });
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _currentColor == color
                            ? Colors.blue
                            : Colors.grey.withOpacity(0.3),
                        width: _currentColor == color ? 2 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        FilledButton(
          onPressed: () {
            widget.onColorChanged(_currentColor);
            Navigator.pop(context);
          },
          child: const Text("Select"),
        ),
      ],
    );
  }
}
