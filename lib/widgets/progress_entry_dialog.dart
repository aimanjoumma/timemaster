import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/activity.dart';
import '../services/db.dart';

class ProgressEntryDialog extends StatefulWidget {
  final Activity activity;
  final int defaultMinutes;
  const ProgressEntryDialog({super.key, required this.activity, required this.defaultMinutes});
  @override
  _ProgressEntryDialogState createState() => _ProgressEntryDialogState();
}

class _ProgressEntryDialogState extends State<ProgressEntryDialog> {
  Map<String, TextEditingController> controllers = {};
  TextEditingController notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final params = widget.activity.parameters;
    for (var p in params) {
      if (p is Map && p['name'] != null) {
        final name = p['name'] as String;
        final currentValue = widget.activity.currentValues[name]?.toString() ?? p['initialValue']?.toString() ?? '';
        controllers[name] = TextEditingController(text: currentValue);
      }
    }
  }

  @override
  void dispose() {
    for (var c in controllers.values) {
      c.dispose();
    }
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Log progress — ${widget.activity.name}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controllers.isEmpty) 
              const Text('No parameters defined for this activity.'),
            ...widget.activity.parameters.map((p) {
              if (p is! Map || p['name'] == null) return const SizedBox();
              final name = p['name'] as String;
              final type = p['type'] as String? ?? 'text';
              final controller = controllers[name]!;
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: name,
                    helperText: 'Type: $type',
                  ),
                  keyboardType: type == 'number' ? TextInputType.number : TextInputType.text,
                ),
              );
            }),
            TextField(
              controller: notesController, 
              decoration: const InputDecoration(labelText: 'Notes'),
              minLines: 2,
              maxLines: 5,
            ),
          ],
        ),
      ),
      actions: [
        if (!widget.activity.isCompleted)
          TextButton(
            onPressed: () async {
              final result = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Mark as Completed?'),
                  content: Text('Do you want to mark "${widget.activity.name}" as completed?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('No'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Yes'),
                    ),
                  ],
                ),
              );
              if (result == true) {
                Activity updatedActivity = Activity(
                  id: widget.activity.id,
                  name: widget.activity.name,
                  plannedMinutes: widget.activity.plannedMinutes,
                  weekdays: widget.activity.weekdays,
                  parametersJson: widget.activity.parametersJson,
                  isCompleted: true,
                  currentValues: widget.activity.currentValues,
                );
                await AppDb.instance.updateActivity(updatedActivity);
              }
            },
            child: const Text('Mark Complete'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context), 
          child: const Text('Cancel')
        ),
        ElevatedButton(
          onPressed: () {
            final values = <String, dynamic>{};
            controllers.forEach((name, controller) {
              final paramDef = widget.activity.parameters.firstWhere(
                (p) => p is Map && p['name'] == name,
                orElse: () => {'type': 'text'},
              );
              final type = paramDef['type'] as String? ?? 'text';
              final text = controller.text.trim();
              
              if (text.isNotEmpty) {
                values[name] = type == 'number' ? num.tryParse(text) ?? text : text;
              }
            });
            
            Navigator.pop(context, {
              'params': json.encode(values), 
              'notes': notesController.text.trim(),
              'currentValues': values,
            });
          }, 
          child: const Text('Save'),
        ),
      ],
    );
  }
}
