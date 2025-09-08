import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/db.dart';
import '../models/activity.dart';

class ScheduleEditor extends StatefulWidget {
  const ScheduleEditor({super.key});

  @override
  _ScheduleEditorState createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends State<ScheduleEditor> {
  List<Activity> activities = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AppDb.instance.allActivities();
    setState(() => activities = list);
  }

  Future<void> _showEditDialog({Activity? activity}) async {
    final nameController = TextEditingController(text: activity?.name ?? '');
    final minutesController = TextEditingController(text: activity?.plannedMinutes.toString() ?? '30');
    List<int> selectedDays = List.from(activity?.weekdays ?? [0]);
    List<Map<String, dynamic>> parameters = List.from(activity?.parameters ?? []);
    Map<String, dynamic> parameterValues = Map.from(activity?.currentValues ?? {});
    bool isCompleted = activity?.isCompleted ?? false;

    void addParameter() {
      parameters.add({
        'name': '',
        'type': 'number',
        'initialValue': '0'
      });
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(activity == null ? 'Add Activity' : 'Edit Activity'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name')
                  ),
                  TextField(
                    controller: minutesController,
                    decoration: const InputDecoration(labelText: 'Planned minutes'),
                    keyboardType: TextInputType.number
                  ),
                  const SizedBox(height: 16),
                  const Text('Days:', style: TextStyle(fontSize: 16)),
                  Wrap(
                    spacing: 8,
                    children: List.generate(7, (i) => FilterChip(
                      label: Text(['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][i]),
                      selected: selectedDays.contains(i),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            selectedDays.add(i);
                            selectedDays.sort();
                          } else {
                            selectedDays.remove(i);
                          }
                        });
                      },
                    )),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Parameters:', style: TextStyle(fontSize: 16)),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () => setState(addParameter),
                      ),
                    ],
                  ),
                  ...parameters.asMap().entries.map((entry) {
                    int index = entry.key;
                    Map<String, dynamic> param = entry.value;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    decoration: const InputDecoration(labelText: 'Parameter Name'),
                                    onChanged: (value) => param['name'] = value,
                                    controller: TextEditingController(text: param['name']?.toString()),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => setState(() => parameters.removeAt(index)),
                                ),
                              ],
                            ),

                            TextField(
                              decoration: const InputDecoration(labelText: 'Initial Value'),
                              onChanged: (value) => param['initialValue'] = value,
                              controller: TextEditingController(text: param['initialValue']?.toString()),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                  if (activity != null) CheckboxListTile(
                    title: const Text('Mark as Completed'),
                    value: isCompleted,
                    onChanged: (value) => setState(() => isCompleted = value ?? false),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Validate input
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a name'))
                    );
                    return;
                  }

                  if (selectedDays.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please select at least one day'))
                    );
                    return;
                  }

                  final minutes = int.tryParse(minutesController.text);
                  if (minutes == null || minutes <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please enter a valid number of minutes'))
                    );
                    return;
                  }

                  try {
                    // Initialize parameter values
                    for (var param in parameters) {
                      if (param['name'].toString().trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please fill in all parameter names'))
                        );
                        return;
                      }
                      if (!parameterValues.containsKey(param['name'])) {
                        parameterValues[param['name']] = param['initialValue'];
                      }
                    }

                    final act = Activity(
                      id: activity?.id,
                      name: name,
                      plannedMinutes: minutes,
                      weekdays: selectedDays,
                      parametersJson: json.encode(parameters),
                      isCompleted: isCompleted,
                      currentValues: parameterValues,
                    );

                    if (activity == null) {
                      await AppDb.instance.insertActivity(act);
                    } else {
                      await AppDb.instance.updateActivity(act);
                    }
                    
                    if (!mounted) return;
                    Navigator.of(context).pop();
                    _load();
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error saving activity: ${e.toString()}'))
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule Editor'),
      ),
      body: ListView.builder(
        itemCount: activities.length,
        itemBuilder: (context, i) {
          final activity = activities[i];
          return ListTile(
            title: Text(activity.name),
            subtitle: Text(
              '${activity.plannedMinutes} minutes | ' +
              activity.weekdays.map((d) => ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][d])
                .join(', ') +
              (activity.isCompleted ? ' | Completed' : '')
            ),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
              onSelected: (v) async {
                if (v == 'edit') {
                  await _showEditDialog(activity: activity);
                }
                if (v == 'delete') {
                  await AppDb.instance.deleteActivity(activity.id!);
                  await _load();
                }
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
