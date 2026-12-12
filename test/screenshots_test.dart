import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shifa/data/models.dart';
import 'package:shifa/main.dart';
import 'package:shifa/state/app_state.dart';
import 'package:shifa/ui/common.dart';
import 'package:shifa/ui/doctor.dart';
import 'package:shifa/ui/nurse.dart';
import 'package:shifa/ui/patient.dart';

import 'helpers.dart';

void main() {
  initSqlite();
  setUpAll(() async {
    await loadAppFonts();
  });

  Future<void> pumpApp(WidgetTester tester, AppState state, Widget home) async {
    tester.view.physicalSize = const Size(800, 1730);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ShifaApp(state: state, home: home));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> shot(String name) async {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('01 role picker', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const RolePickerScreen());
    await shot('01_role_picker');
  });

  testWidgets('02 patient home', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const PatientShell());
    await shot('02_patient_home');
  });

  testWidgets('03 doctor profile', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const DoctorProfileScreen(doctorId: 1));
    await shot('03_doctor_profile');
  });

  testWidgets('04 booking sheet', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const DoctorProfileScreen(doctorId: 2));
    final repo = state.repo;
    final doctor = await repo.doctor(2);
    final hours = await repo.workingHours(2);
    final day = await repo.firstFreeDay(clinic: doctor!.clinic!, hours: hours);
    final slots = await repo.slotsFor(
      clinic: doctor.clinic!,
      day: hours[weekdayIndex(day!)],
      date: day,
    );
    final free = slots.firstWhere((s) => !s.taken);
    await tester.tap(find.text(fmtTime(free.startMin)));
    await tester.pump();
    await tester.tap(find.textContaining('احجز'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await shot('04_booking_sheet');
  });

  testWidgets('05 my appointments', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const PatientShell());
    await tester.tap(find.text('مواعيدي').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('05_my_appointments');
  });

  testWidgets('06 doctor dashboard', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const DoctorShell());
    await shot('06_doctor_dashboard');
  });

  testWidgets('07 doctor appointments', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const DoctorShell());
    await tester.tap(find.text('المواعيد'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('07_doctor_appointments');
  });

  testWidgets('08 doctor jobs', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const DoctorShell());
    await tester.tap(find.text('الوظائف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('08_doctor_jobs');
  });

  testWidgets('09 job applicants', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const JobApplicantsScreen(jobId: 1));
    await shot('09_job_applicants');
  });

  testWidgets('10 clinic settings', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const DoctorShell());
    await tester.tap(find.text('عيادتي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('10_clinic_settings');
  });

  testWidgets('11 nurse jobs', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const NurseShell());
    await shot('11_nurse_jobs');
  });

  testWidgets('12 job detail', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const NurseShell());
    await tester.tap(find.text('ممرض/ة عناية مركزة').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    await shot('12_job_detail');
  });

  testWidgets('13 nurse applications', (tester) async {
    final state = await freshState();
    await pumpApp(tester, state, const NurseShell());
    await tester.tap(find.text('طلباتي').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await shot('13_nurse_applications');
  });
}
