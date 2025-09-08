import 'dart:async';
import 'package:flutter/material.dart';
import '../services/db.dart';
import '../models/activity.dart';
import '../models/progress.dart';
import 'schedule_editor.dart';
import 'history_screen.dart';
import '../widgets/progress_entry_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Activity> todayActivities = [];
  int weekday = DateTime.now().weekday - 1; // DateTime.weekday: Mon=1
  int currentIndex = -1;
  Timer? _timer;
  Duration remaining = Duration.zero;
  DateTime? _startTs;

  bool get isRunning => currentIndex >= 0 && currentIndex < todayActivities.length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await AppDb.instance.activitiesForWeekday(weekday);
    setState(() => todayActivities = list.where((a) => !a.isCompleted).toList());
  }

  String weekdayLabel(int wd) {
    final labels = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return labels[wd % 7];
  }

  void _startActivity(int i) {
    final activity = todayActivities[i];
    setState(() {
      currentIndex = i;
      remaining = Duration(minutes: activity.plannedMinutes);
      _startTs = DateTime.now();
    });
    _timer?.cancel();
    final startTime = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        final elapsed = DateTime.now().difference(startTime);
        if (elapsed.inSeconds < activity.plannedMinutes * 60) {
          remaining = Duration(minutes: activity.plannedMinutes) - elapsed;
        } else {
          // For overtime, calculate positive duration from planned end time
          remaining = Duration(seconds: -(elapsed.inSeconds - activity.plannedMinutes * 60));
        }
      });
    });
  }

  Future<void> _onActivityEnded({bool early = false}) async {
    final activity = todayActivities[currentIndex];
    final actualMinutes = DateTime.now().difference(_startTs!).inMinutes;
    final plannedMinutes = activity.plannedMinutes;
    final extraMinutes = actualMinutes - plannedMinutes;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => ProgressEntryDialog(activity: activity, defaultMinutes: actualMinutes),
    );

    if (result != null) {
      // Update activity's current values
      if (result['currentValues'] != null) {
        Activity updatedActivity = Activity(
          id: activity.id,
          name: activity.name,
          plannedMinutes: activity.plannedMinutes,
          weekdays: activity.weekdays,
          parametersJson: activity.parametersJson,
          isCompleted: activity.isCompleted,
          currentValues: result['currentValues'] as Map<String, dynamic>,
          orderIndex: activity.orderIndex,
        );
        await AppDb.instance.updateActivity(updatedActivity);
      }

      final now = DateTime.now();
      final progress = ActivityProgress(
        activityId: activity.id!,
        date: DateTime(now.year, now.month, now.day),
        startTs: _startTs!.millisecondsSinceEpoch,
        endTs: now.millisecondsSinceEpoch,
        plannedMinutes: plannedMinutes,
        actualMinutes: actualMinutes,
        extraMinutes: extraMinutes,
        paramValuesJson: result['params'],
        notes: result['notes'],
      );
      await AppDb.instance.insertProgress(progress);
      
      // move to next
      if (currentIndex + 1 < todayActivities.length) {
        _startActivity(currentIndex + 1);
      } else {
        setState(() {
          currentIndex = -1;
          _startTs = null;
          remaining = Duration.zero;
        });
        if (mounted) {
          await showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('All done'),
              content: const Text('You finished today\'s schedule.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK')
                )
              ]
            )
          );
        }
      }
    }
  }



  Widget _buildTimer() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(todayActivities[currentIndex].name, 
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(
              '${remaining.inSeconds < 0 ? '+' : ''}${remaining.inMinutes.abs().toString().padLeft(2, '0')}:${remaining.inSeconds.abs().remainder(60).toString().padLeft(2, '0')}',
              style: TextStyle(
                fontSize: 72, 
                fontWeight: FontWeight.bold,
                color: remaining.inSeconds < 0 ? Colors.red : null,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 32),
          ...todayActivities[currentIndex].parameters.map((param) {
            final name = param['name'] as String;
            final currentValue = todayActivities[currentIndex].currentValues[name]?.toString() ?? '0';
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(name, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text(currentValue, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }).toList(),
          const SizedBox(height: 32),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              minimumSize: const Size(200, 50),
            ),
            onPressed: () => _onActivityEnded(early: true),
            child: const Text('End Activity', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityList() {
    if (isRunning) {
      return ListView.builder(
        padding: const EdgeInsets.only(bottom: 8),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: todayActivities.length,
        itemBuilder: (context, index) {
          final a = todayActivities[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                title: Text(a.name),
                subtitle: Text('Planned: ${a.plannedMinutes} min'),
                leading: Icon(
                  index == currentIndex ? Icons.play_arrow :
                  index < currentIndex ? Icons.check :
                  Icons.pending,
                  color: index == currentIndex ? Theme.of(context).primaryColor : null,
                ),
                tileColor: index == currentIndex 
                  ? Theme.of(context).primaryColor.withOpacity(0.1) 
                  : null,
              ),
            ),
          );
        },
      );
    } else {
      return ReorderableListView.builder(
        padding: const EdgeInsets.only(bottom: 8),
        buildDefaultDragHandles: false,
        itemCount: todayActivities.length,
        itemBuilder: (context, index) {
          final a = todayActivities[index];
          return Padding(
            key: Key('activity_${a.id}'),
            padding: const EdgeInsets.only(bottom: 4),
            child: Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                title: Text(a.name),
                subtitle: Text('Planned: ${a.plannedMinutes} min'),
                leading: ReorderableDragStartListener(
                  index: index,
                  child: const Icon(Icons.drag_handle),
                ),
              ),
            ),
          );
        },
        onReorder: (oldIndex, newIndex) async {
          setState(() {
            if (oldIndex < newIndex) {
              newIndex -= 1;
            }
            final item = todayActivities.removeAt(oldIndex);
            todayActivities.insert(newIndex, item);
          });
          
          // Update order indices in database
          final db = AppDb.instance;
          for (int i = 0; i < todayActivities.length; i++) {
            final activity = todayActivities[i];
            activity.orderIndex = i;
            await db.updateActivity(activity);
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TimeMaster'),
        actions: [
          IconButton(icon: const Icon(Icons.bar_chart), onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
          }),
          IconButton(icon: const Icon(Icons.edit_calendar), onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ScheduleEditor())).then((_) => _load());
          }),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Today — ${weekdayLabel(weekday)}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!isRunning) Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ElevatedButton(
                      onPressed: todayActivities.isEmpty ? null : () => _startActivity(0),
                      child: const Text('Start'),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 12),
              if (isRunning) _buildTimer(),
              Expanded(
                child: _buildActivityList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
