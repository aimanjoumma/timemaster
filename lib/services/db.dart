import 'dart:async';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/activity.dart';
import '../models/progress.dart';

class AppDb {
  AppDb._privateConstructor();
  static final AppDb instance = AppDb._privateConstructor();

  Database? _db;
  Future<void> init() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'timemaster.db');
    _db = await openDatabase(
      path, 
      version: 3,  // Increased version number for order_index
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Back up old data
      final List<Map<String, dynamic>> oldActivities = await db.query('activities');
      
      // Drop old table
      await db.execute('DROP TABLE IF EXISTS activities');
      
      // Create new table with version 2 schema
      await db.execute('''
        CREATE TABLE activities(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          planned_minutes INTEGER NOT NULL,
          weekdays_json TEXT NOT NULL,
          parameters_json TEXT NOT NULL,
          is_completed INTEGER NOT NULL DEFAULT 0,
          current_values_json TEXT NOT NULL,
          order_index INTEGER NOT NULL DEFAULT 0
        );
      ''');
      
      // Migrate old data
      for (var i = 0; i < oldActivities.length; i++) {
        var old = oldActivities[i];
        await db.insert('activities', {
          'name': old['name'],
          'planned_minutes': old['planned_minutes'],
          'weekdays_json': json.encode([old['weekday']]),
          'parameters_json': old['parameters_json'] ?? '[]',
          'is_completed': 0,
          'current_values_json': '{}',
          'order_index': i
        });
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE activities(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        planned_minutes INTEGER NOT NULL,
        weekdays_json TEXT NOT NULL,
        parameters_json TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        current_values_json TEXT NOT NULL,
        order_index INTEGER NOT NULL DEFAULT 0,
        order_index INTEGER NOT NULL DEFAULT 0
      );
    ''');
    await db.execute('''
      CREATE TABLE activity_progress(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        activity_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        start_ts INTEGER NOT NULL,
        end_ts INTEGER NOT NULL,
        planned_minutes INTEGER NOT NULL,
        actual_minutes INTEGER NOT NULL,
        extra_minutes INTEGER NOT NULL,
        param_values_json TEXT,
        notes TEXT
      );
    ''');
  }

  Future<int> insertActivity(Activity a) async {
    // Get max order_index and add 1 for new activity
    final maxOrder = await _db!.rawQuery('SELECT MAX(order_index) as max_order FROM activities');
    final nextOrder = (maxOrder.first['max_order'] as int? ?? -1) + 1;
    a.orderIndex = nextOrder;
    return await _db!.insert('activities', a.toMap());
  }

  Future<int> updateActivity(Activity a) async {
    return await _db!.update('activities', a.toMap(), where: 'id = ?', whereArgs: [a.id]);
  }

  Future<int> deleteActivity(int id) async {
    return await _db!.delete('activities', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Activity>> activitiesForWeekday(int weekday) async {
    final rows = await _db!.query('activities', orderBy: 'order_index ASC');
    return rows
      .map((r) => Activity.fromMap(r))
      .where((a) => a.weekdays.contains(weekday))
      .toList();
  }

  Future<List<Activity>> allActivities() async {
    final rows = await _db!.query('activities', orderBy: 'order_index ASC');
    return rows.map((r) => Activity.fromMap(r)).toList();
  }

  Future<List<Activity>> activeActivities() async {
    final rows = await _db!.query('activities', 
      where: 'is_completed = ?', 
      whereArgs: [0], 
      orderBy: 'order_index ASC'
    );
    return rows.map((r) => Activity.fromMap(r)).toList();
  }

  Future<int> insertProgress(ActivityProgress p) async {
    return await _db!.insert('activity_progress', p.toMap());
  }

  Future<List<ActivityProgress>> progressForActivity(int activityId) async {
    final rows = await _db!.query('activity_progress', where: 'activity_id = ?', whereArgs: [activityId], orderBy: 'date ASC');
    return rows.map((r) => ActivityProgress.fromMap(r)).toList();
  }

  Future<List<Map<String,dynamic>>> raw(String sql) async {
    return await _db!.rawQuery(sql);
  }
}
