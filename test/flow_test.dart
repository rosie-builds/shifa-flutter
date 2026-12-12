import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shifa/data/models.dart';
import 'package:shifa/main.dart';
import 'package:shifa/ui/doctor.dart';
import 'package:shifa/ui/nurse.dart';
import 'package:shifa/ui/patient.dart';

import 'helpers.dart';

void main() {
  initSqlite();
  setUpAll(() async {
    await loadAppFonts();
  });

  Future<void> pumpApp(WidgetTester tester, dynamic state, Widget home) async {
    tester.view.physicalSize = const Size(800, 1730);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ShifaApp(state: state, home: home));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('patient books a slot and it appears on the doctor side', (tester) async {
    final state = await freshState();
    final repo = state.repo;
    final before = (await repo.appointmentsOfPatient('01000000001')).length;

    await pumpApp(tester, state, const DoctorProfileScreen(doctorId: 2));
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
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('تأكيد الحجز'), findsOneWidget);
    await tester.tap(find.textContaining('تأكيد الحجز ·'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final after = await repo.appointmentsOfPatient('01000000001');
    expect(after.length, before + 1);
    final booked = after.firstWhere((a) => a.doctorId == 2);
    expect(booked.status, ApptStatus.pending);
    expect(booked.startMin, free.startMin);

    // The same booking is visible from the doctor's side.
    final doctorAppts = await repo.appointmentsOfDoctor(2, date: dateKey(day));
    expect(doctorAppts.any((a) => a.patientPhone == '01000000001'), isTrue);
  });

  testWidgets('doctor confirms an appointment from the dashboard', (tester) async {
    final state = await freshState();
    final repo = state.repo;
    await pumpApp(tester, state, const DoctorShell());
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('تأكيد'), findsWidgets);
    await tester.tap(find.text('تأكيد').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final today = await repo.appointmentsOfDoctor(1, date: dateKey(DateTime.now()));
    expect(today.where((a) => a.status == ApptStatus.confirmed).length, greaterThanOrEqualTo(2));
  });

  testWidgets('nurse applies to a job from the feed', (tester) async {
    final state = await freshState();
    final repo = state.repo;
    final nurse = await repo.myNurse();
    final before = (await repo.applicationsOfNurse(nurse!.id)).length;

    await pumpApp(tester, state, const NurseShell());
    await tester.tap(find.text('ممرض/ة عناية مركزة').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('انت قدمت على الوظيفة دي'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_forward).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Open a job the demo nurse has not applied to yet and apply.
    await tester.tap(find.text('فني أشعة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('قدّم على الوظيفة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final after = await repo.applicationsOfNurse(nurse.id);
    expect(after.length, before + 1);
    expect(after.first.status, AppStatus.fresh);
  });

  testWidgets('doctor publishes a job and it reaches the nurse feed', (tester) async {
    final state = await freshState();
    final repo = state.repo;
    final before = (await repo.jobs()).length;

    await pumpApp(tester, state, const JobFormScreen());
    await tester.enterText(find.byType(TextFormField).at(0), 'ممرض/ة عمليات');
    await tester.enterText(find.byType(TextFormField).at(1), '9000');
    await tester.enterText(find.byType(TextFormField).at(2), '11000');
    await tester.pump();
    await tester.tap(find.text('انشر الوظيفة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));

    final after = await repo.jobs();
    expect(after.length, before + 1);
    expect(after.any((j) => j.title == 'ممرض/ة عمليات'), isTrue);
  });
}
