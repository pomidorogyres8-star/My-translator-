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

void showQuickPhrasesSheet({
  required BuildContext context,
  required Function(String text, bool isEn) onSelect,
}) {
  final phrases = [
    {'ru': 'Повторите, пожалуйста, помедленнее', 'en': 'Could you please repeat that more slowly?'},
    {'ru': 'Я не совсем понял, что вы имеете в виду', 'en': 'I did not quite understand what you mean'},
    {'ru': 'Напишите это текстом, пожалуйста', 'en': 'Please write it down in text'},
    {'ru': 'Сколько это стоит?', 'en': 'How much does this cost?'},
    {'ru': 'Где находится ближайший выход / метро?', 'en': 'Where is the nearest exit or subway?'},
    {'ru': 'Большое спасибо за помощь!', 'en': 'Thank you very much for your help!'},
  ];

  showModalBottomSheet(
    context: context,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Быстрые фразы 💬', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...phrases.map((p) => ListTile(
                dense: true,
                title: Text(p['ru']!, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(p['en']!),
                trailing: const Icon(Icons.send, size: 18),
                onTap: () {
                  Navigator.pop(ctx);
                  onSelect(p['ru']!, false);
                },
              )),
        ],
      ),
    ),
  );
}
