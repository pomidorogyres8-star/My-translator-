import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

void showColorWheelDialog({
  required BuildContext context,
  required String title,
  required Color current,
  required Function(Color) onApply,
}) {
  Color temp = current;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: ColorPicker(
          pickerColor: current,
          onColorChanged: (c) => temp = c,
          enableAlpha: false,
          labelTypes: const [],
          pickerAreaHeightPercent: 0.7,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        ElevatedButton(
          onPressed: () {
            onApply(temp);
            Navigator.pop(ctx);
          },
          child: const Text('Выбрать'),
        ),
      ],
    ),
  );
}
