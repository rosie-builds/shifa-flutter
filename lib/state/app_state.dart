import 'package:flutter/material.dart';

import '../data/db.dart' as dbx;
import '../data/models.dart';
import '../data/repo.dart';

/// App-wide state: which role is signed in, the demo profiles, and a revision
/// counter that screens listen to so every mutation refreshes the UI.
class AppState extends ChangeNotifier {
  final Repo repo;
  AppState(this.repo);

  Role _role = Role.patient;
  Doctor? _doctor;
  Nurse? _nurse;
  String _patientName = 'محمود سيد';
  String _patientPhone = '01000000001';
  int _revision = 0;

  Role get role => _role;
  Doctor? get doctor => _doctor;
  Nurse? get nurse => _nurse;
  String get patientName => _patientName;
  String get patientPhone => _patientPhone;
  int get revision => _revision;

  Future<void> load() async {
    _doctor = await repo.myDoctor();
    _nurse = await repo.myNurse();
    final savedRole = await repo.setting('role');
    _role = Role.values.firstWhere((r) => r.name == savedRole, orElse: () => Role.patient);
    _patientName = await repo.setting('patient_name') ?? _patientName;
    _patientPhone = await repo.setting('patient_phone') ?? _patientPhone;
    notifyListeners();
  }

  Future<void> setRole(Role role) async {
    _role = role;
    await repo.setSetting('role', role.name);
    notifyListeners();
  }

  /// Call after any write so dependent screens reload.
  void bump() {
    _revision++;
    notifyListeners();
  }

  Future<void> refreshProfiles() async {
    _doctor = await repo.myDoctor();
    _nurse = await repo.myNurse();
    bump();
  }

  Future<void> resetDemo() async {
    await dbx.resetDemo(repo.db);
    await load();
    bump();
  }
}
