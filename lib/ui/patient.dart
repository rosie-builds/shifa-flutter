import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'theme.dart';
import 'widgets.dart';

IconData specialtyIcon(String specialty) {
  switch (specialty) {
    case 'باطنة':
      return Icons.monitor_heart_outlined;
    case 'أطفال':
      return Icons.child_care_outlined;
    case 'قلب':
      return Icons.favorite_outline;
    case 'جلدية':
      return Icons.spa_outlined;
    case 'عيون':
      return Icons.remove_red_eye_outlined;
    case 'أنف وأذن':
      return Icons.hearing_outlined;
    case 'نساء وتوليد':
      return Icons.pregnant_woman_outlined;
    case 'عظام':
      return Icons.accessibility_new_outlined;
    case 'أسنان':
      return Icons.mood_outlined;
    case 'مخ وأعصاب':
      return Icons.psychology_outlined;
    case 'مسالك':
      return Icons.water_drop_outlined;
    case 'تغذية':
      return Icons.restaurant_outlined;
  }
  return Icons.medical_services_outlined;
}

class PatientShell extends StatefulWidget {
  const PatientShell({super.key});

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _PatientHomeTab(onGo: (i) => setState(() => _index = i)),
      const _PatientSearchTab(),
      const _PatientAppointmentsTab(),
      const PatientAccountScreen(),
    ];
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: _index, children: tabs)),
      bottomNavigationBar: AppNavBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          (Icons.home_outlined, 'الرئيسية'),
          (Icons.search, 'ابحث'),
          (Icons.event_note_outlined, 'مواعيدي'),
          (Icons.person_outline, 'حسابي'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Home
// ---------------------------------------------------------------------------

class _PatientHomeTab extends StatelessWidget {
  final ValueChanged<int> onGo;
  const _PatientHomeTab({required this.onGo});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final repo = state.repo;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('أهلاً، ${state.patientName.split(' ').first}', style: Txt.display.copyWith(fontSize: 26)),
                  const SizedBox(height: 2),
                  Text(fmtRelativeDay(DateTime.now(), DateTime.now()), style: Txt.small),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => onGo(3),
              child: AvatarInitial(
                state.patientName.substring(0, 1),
                seed: 1,
                size: 46,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => onGo(1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: C.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, size: 20, color: C.inkFaint),
                const SizedBox(width: 10),
                Text('دوّر على دكتور أو تخصص', style: Txt.bodySoft.copyWith(color: C.inkFaint)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: kSpecialties.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final s = kSpecialties[i];
              return GestureDetector(
                onTap: () => onGo(1),
                child: Container(
                  width: 86,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: i == 0 ? C.primary : C.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: i == 0 ? C.primary : C.line),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(specialtyIcon(s), size: 22, color: i == 0 ? Colors.white : C.primary),
                      const SizedBox(height: 8),
                      Text(
                        s,
                        style: Txt.small.copyWith(
                          color: i == 0 ? Colors.white : C.ink,
                          fontWeight: FontWeight.w500,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        DbFuture<List<Appointment>>(
          load: () => repo.appointmentsOfPatient(state.patientPhone),
          builder: (context, appts) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            final upcoming = appts
                .where((a) =>
                    ApptStatus.active(a.status) &&
                    (a.day.isAfter(today) || (a.day == today && a.endMin > now.hour * 60 + now.minute)))
                .toList();
            if (upcoming.isEmpty) return const SizedBox.shrink();
            final next = upcoming.first;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle('موعدك الجاي', action: 'كل المواعيد', onAction: () => onGo(2)),
                _NextAppointmentCard(appt: next),
                const SizedBox(height: 22),
              ],
            );
          },
        ),
        SectionTitle('أطباء مقترحين لك'),
        DbFuture<List<Doctor>>(
          load: () => repo.doctors(limit: 4),
          builder: (context, docs) => Column(
            children: [
              for (final d in docs) ...[
                DoctorListTile(doctor: d),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NextAppointmentCard extends StatelessWidget {
  final Appointment appt;
  const _NextAppointmentCard({required this.appt});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.all(16),
      color: C.primary,
      border: Border.all(color: C.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(9)),
                child: Text(
                  fmtRelativeDay(appt.day, DateTime.now()),
                  style: Txt.small.copyWith(color: C.ink, fontWeight: FontWeight.w600, fontSize: 11.5),
                ),
              ),
              const Spacer(),
              Text(
                fmtTime(appt.startMin),
                style: Txt.h3.copyWith(color: Colors.white, fontSize: 17),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(appt.doctorName, style: Txt.h2.copyWith(color: Colors.white, fontSize: 19)),
          const SizedBox(height: 2),
          Text(
            '${appt.specialty} · ${appt.clinicName}',
            style: Txt.small.copyWith(color: Colors.white.withValues(alpha: 0.82)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.payments_outlined, size: 16, color: Colors.white.withValues(alpha: 0.85)),
              const SizedBox(width: 6),
              Text(
                fmtMoney(appt.fee),
                style: Txt.small.copyWith(color: Colors.white.withValues(alpha: 0.9)),
              ),
              const Spacer(),
              Text(
                ApptStatus.label(appt.status),
                style: Txt.small.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DoctorListTile extends StatelessWidget {
  final Doctor doctor;
  final bool compact;

  const DoctorListTile({super.key, required this.doctor, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DoctorProfileScreen(doctorId: doctor.id)),
      ),
      child: Row(
        children: [
          AvatarInitial(doctor.initial, seed: doctor.id),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doctor.name, style: Txt.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text(
                  '${doctor.specialty} · ${doctor.city}',
                  style: Txt.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 15, color: C.amber),
                    const SizedBox(width: 3),
                    Text(doctor.rating.toStringAsFixed(1),
                        style: Txt.small.copyWith(fontWeight: FontWeight.w600, color: C.ink)),
                    const SizedBox(width: 10),
                    Icon(Icons.workspace_premium_outlined, size: 14, color: C.inkFaint),
                    const SizedBox(width: 3),
                    Text('${doctor.experience} سنة خبرة', style: Txt.small),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fmtMoney(doctor.fee),
                  style: Txt.h3.copyWith(color: C.primary, fontSize: 14.5)),
              const SizedBox(height: 8),
              const Icon(Icons.chevron_right, size: 18, color: C.inkFaint),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Search
// ---------------------------------------------------------------------------

class _PatientSearchTab extends StatefulWidget {
  const _PatientSearchTab();

  @override
  State<_PatientSearchTab> createState() => _PatientSearchTabState();
}

class _PatientSearchTabState extends State<_PatientSearchTab> {
  final _controller = TextEditingController();
  String _query = '';
  String? _city;
  String? _specialty;
  late Future<List<Doctor>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = context.read<AppState>().repo.doctors(q: _query, city: _city, specialty: _specialty);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        Text('ابحث عن دكتور', style: Txt.display.copyWith(fontSize: 25)),
        const SizedBox(height: 14),
        TextField(
          controller: _controller,
          style: Txt.body,
          onChanged: (v) => setState(() {
            _query = v;
            _reload();
          }),
          decoration: InputDecoration(
            hintText: 'اسم الدكتور أو التخصص',
            prefixIcon: const Icon(Icons.search, size: 20, color: C.inkFaint),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() {
                      _controller.clear();
                      _query = '';
                      _reload();
                    }),
                  ),
          ),
        ),
        const SizedBox(height: 14),
        ChoiceRow<String>(
          options: kSpecialties,
          value: _specialty,
          label: (s) => s,
          onChanged: (v) => setState(() {
            _specialty = v;
            _reload();
          }),
        ),
        const SizedBox(height: 8),
        ChoiceRow<String>(
          options: kCities,
          value: _city,
          label: (c) => c,
          onChanged: (v) => setState(() {
            _city = v;
            _reload();
          }),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Doctor>>(
          future: _future,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
              );
            }
            final docs = snap.data!;
            if (docs.isEmpty) {
              return const EmptyState(
                icon: Icons.search_off,
                title: 'مفيش نتايج',
                body: 'جرّب تخصص أو مدينة تانية',
              );
            }
            return Column(
              children: [
                for (final d in docs) ...[
                  DoctorListTile(doctor: d),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// My appointments
// ---------------------------------------------------------------------------

class _PatientAppointmentsTab extends StatelessWidget {
  const _PatientAppointmentsTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('مواعيدي', style: Txt.display.copyWith(fontSize: 25)),
            ),
          ),
          const TabBar(
            labelColor: C.primary,
            unselectedLabelColor: C.inkSoft,
            indicatorColor: C.primary,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: C.line,
            labelStyle: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600, fontSize: 14),
            tabs: [Tab(text: 'القادمة'), Tab(text: 'السابقة')],
          ),
          Expanded(
            child: DbFuture<List<Appointment>>(
              load: () => state.repo.appointmentsOfPatient(state.patientPhone),
              builder: (context, appts) {
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                bool isUpcoming(Appointment a) =>
                    ApptStatus.active(a.status) &&
                    (a.day.isAfter(today) ||
                        (a.day == today && a.endMin > now.hour * 60 + now.minute));
                final upcoming = appts.where(isUpcoming).toList();
                final past = appts.where((a) => !isUpcoming(a)).toList();
                return TabBarView(
                  children: [
                    _apptList(context, upcoming, 'مفيش مواعيد جاية', 'احجز مع دكتور من تاب البحث'),
                    _apptList(context, past.reversed.toList(), 'مفيش مواعيد سابقة', ''),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _apptList(BuildContext context, List<Appointment> items, String emptyTitle, String emptyBody) {
    if (items.isEmpty) {
      return EmptyState(icon: Icons.event_busy_outlined, title: emptyTitle, body: emptyBody);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) => AppointmentCard(appt: items[i]),
    );
  }
}

class AppointmentCard extends StatelessWidget {
  final Appointment appt;
  const AppointmentCard({super.key, required this.appt});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      onTap: () => showAppointmentDetail(context, appt),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarInitial(appt.doctorName.replaceAll('د. ', '').substring(0, 1),
                  seed: appt.doctorId, size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appt.doctorName, style: Txt.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(appt.specialty, style: Txt.small),
                  ],
                ),
              ),
              StatusChip(appt.status),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: C.surfaceAlt, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 15, color: C.inkSoft),
                const SizedBox(width: 6),
                Text(fmtRelativeDay(appt.day, DateTime.now()), style: Txt.small.copyWith(color: C.ink)),
                const SizedBox(width: 14),
                const Icon(Icons.schedule, size: 15, color: C.inkSoft),
                const SizedBox(width: 6),
                Text(fmtTime(appt.startMin), style: Txt.small.copyWith(color: C.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void showAppointmentDetail(BuildContext context, Appointment appt) {
  final state = context.read<AppState>();
  showAppSheet(
    context,
    StatefulBuilder(
      builder: (ctx, setSheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarInitial(appt.doctorName.replaceAll('د. ', '').substring(0, 1),
                  seed: appt.doctorId, size: 54),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appt.doctorName, style: Txt.h2),
                    Text('${appt.specialty} · ${appt.clinicName}', style: Txt.small),
                  ],
                ),
              ),
              StatusChip(appt.status),
            ],
          ),
          const SizedBox(height: 18),
          CardBox(
            child: Column(
              children: [
                KeyValue('التاريخ', fmtDateLong(appt.day)),
                KeyValue('الوقت', fmtRange(appt.startMin, appt.endMin)),
                KeyValue('المريض', appt.patientName),
                KeyValue('الموبايل', appt.patientPhone),
                KeyValue('الكشف', fmtMoney(appt.fee)),
                if (appt.notes.isNotEmpty) KeyValue('ملاحظات', appt.notes),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (ApptStatus.active(appt.status))
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: C.danger,
                side: const BorderSide(color: C.danger),
              ),
              onPressed: () async {
                final ok = await confirmDialog(
                  ctx,
                  title: 'إلغاء الموعد؟',
                  body: 'هيتلغي الموعد نهائي والوقت هيفضل متاح لدكاترة تانيين.',
                  confirmLabel: 'الغي الموعد',
                  danger: true,
                );
                if (!ok) return;
                await state.repo.setAppointmentStatus(appt.id, ApptStatus.cancelled);
                state.bump();
                if (ctx.mounted) Navigator.pop(ctx);
                snack(context, 'الموعد اتلغى');
              },
              child: const Text('إلغاء الموعد'),
            ),
        ],
      ),
    ),
    title: 'تفاصيل الموعد',
  );
}

// ---------------------------------------------------------------------------
// Doctor profile + booking
// ---------------------------------------------------------------------------

class DoctorProfileScreen extends StatefulWidget {
  final int doctorId;
  const DoctorProfileScreen({super.key, required this.doctorId});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  Doctor? _doctor;
  List<WorkingDay> _hours = const [];
  final Map<String, int> _freeCounts = {};
  DateTime? _selectedDate;
  int? _selectedStart;
  List<Slot> _slots = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<AppState>().repo;
    final doctor = await repo.doctor(widget.doctorId);
    if (doctor == null || doctor.clinic == null) {
      setState(() => _loading = false);
      return;
    }
    final hours = await repo.workingHours(doctor.clinic!.id);
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final counts = <String, int>{};
    for (var i = 0; i < 14; i++) {
      final d = start.add(Duration(days: i));
      final slots = await repo.slotsFor(
        clinic: doctor.clinic!,
        day: hours[weekdayIndex(d)],
        date: d,
      );
      counts[dateKey(d)] = slots.where((s) => !s.taken).length;
    }
    final firstFree = counts.entries.where((e) => e.value > 0).map((e) => e.key).firstOrNull;
    final selected = firstFree == null ? null : parseDateKey(firstFree);
    final slots = selected == null
        ? <Slot>[]
        : await repo.slotsFor(clinic: doctor.clinic!, day: hours[weekdayIndex(selected)], date: selected);
    if (!mounted) return;
    setState(() {
      _doctor = doctor;
      _hours = hours;
      _freeCounts
        ..clear()
        ..addAll(counts);
      _selectedDate = selected;
      _slots = slots;
      _selectedStart = null;
      _loading = false;
    });
  }

  Future<void> _pickDate(DateTime d) async {
    final doctor = _doctor!;
    final repo = context.read<AppState>().repo;
    final slots = await repo.slotsFor(
      clinic: doctor.clinic!,
      day: _hours[weekdayIndex(d)],
      date: d,
    );
    setState(() {
      _selectedDate = d;
      _slots = slots;
      _selectedStart = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(strokeWidth: 2.4)));
    }
    final doctor = _doctor;
    if (doctor == null || doctor.clinic == null) {
      return const Scaffold(
        body: EmptyState(icon: Icons.error_outline, title: 'الدكتور مش موجود'),
      );
    }
    final clinic = doctor.clinic!;
    final todayHours = _hours[weekdayIndex(DateTime.now())];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
              child: PageHeader(
                title: 'ملف الدكتور',
                trailing: CircleIconButton(
                  icon: Icons.share_outlined,
                  onTap: () => snack(context, 'مشاركة الملف (قريب)'),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                children: [
                  CardBox(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            AvatarInitial(doctor.initial, seed: doctor.id, size: 62),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(doctor.name, style: Txt.h1.copyWith(fontSize: 21)),
                                  const SizedBox(height: 3),
                                  Text('${doctor.specialty} · ${doctor.city}', style: Txt.small),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Pill('⭐ ${doctor.rating.toStringAsFixed(1)}',
                                          color: C.amber, bg: C.amberSoft),
                                      const SizedBox(width: 6),
                                      Pill('${doctor.experience} سنة خبرة',
                                          color: C.blue, bg: C.blueSoft),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(doctor.bio, style: Txt.bodySoft),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_hospital_outlined, size: 18, color: C.primary),
                            const SizedBox(width: 8),
                            Expanded(child: Text(clinic.name, style: Txt.h3)),
                            Pill(clinic.isOpen ? 'مفتوح' : 'مغلق',
                                color: clinic.isOpen ? C.primary : C.danger,
                                bg: clinic.isOpen ? C.primarySoft : C.dangerSoft),
                          ],
                        ),
                        const SizedBox(height: 8),
                        InfoRow(Icons.place_outlined, '${clinic.address}، ${clinic.city}'),
                        InfoRow(Icons.schedule,
                            'النهاردة: ${todayHours.isActive ? fmtRange(todayHours.startMin, todayHours.endMin) : 'مغلق'}'),
                        InfoRow(Icons.payments_outlined, 'سعر الكشف ${fmtMoney(doctor.fee)}'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SectionTitle('اختار يوم'),
                  SizedBox(
                    height: 78,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 14,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final now = DateTime.now();
                        final d = DateTime(now.year, now.month, now.day).add(Duration(days: i));
                        final free = _freeCounts[dateKey(d)] ?? 0;
                        final closed = !clinic.isOpen || !_hours[weekdayIndex(d)].isActive;
                        final selected = _selectedDate != null && dateKey(_selectedDate!) == dateKey(d);
                        return GestureDetector(
                          onTap: free == 0 ? null : () => _pickDate(d),
                          child: Container(
                            width: 62,
                            decoration: BoxDecoration(
                              color: selected ? C.primary : C.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: selected ? C.primary : C.line),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  kWeekdays[weekdayIndex(d)],
                                  style: Txt.small.copyWith(
                                    fontSize: 11,
                                    color: selected ? Colors.white70 : C.inkFaint,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${d.day}',
                                  style: Txt.h2.copyWith(
                                    color: free == 0
                                        ? C.inkFaint
                                        : (selected ? Colors.white : C.ink),
                                  ),
                                ),
                                Text(
                                  closed ? 'مغلق' : (free == 0 ? 'مكتمل' : '$free متاح'),
                                  style: Txt.small.copyWith(
                                    fontSize: 9.5,
                                    color: selected ? Colors.white70 : C.inkFaint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SectionTitle('المواعيد المتاحة'),
                  if (_slots.isEmpty)
                    const CardBox(
                      child: Text('مفيش مواعيد متاحة في اليوم ده، جرّب يوم تاني.', style: Txt.bodySoft),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in _slots)
                          GestureDetector(
                            onTap: s.taken ? null : () => setState(() => _selectedStart = s.startMin),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: s.taken
                                    ? C.surfaceAlt
                                    : (_selectedStart == s.startMin ? C.primary : C.surface),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: s.taken
                                      ? C.line
                                      : (_selectedStart == s.startMin ? C.primary : C.line),
                                ),
                              ),
                              child: Text(
                                fmtTime(s.startMin),
                                style: Txt.small.copyWith(
                                  color: s.taken
                                      ? C.inkFaint
                                      : (_selectedStart == s.startMin ? Colors.white : C.ink),
                                  fontWeight: FontWeight.w600,
                                  decoration: s.taken ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(18, 12, 18, 12 + MediaQuery.of(context).padding.bottom * 0.4),
              decoration: const BoxDecoration(
                color: C.bg,
                border: Border(top: BorderSide(color: C.line)),
              ),
              child: PrimaryButton(
                label: _selectedStart == null ? 'اختار موعد الأول' : 'احجز ${fmtTime(_selectedStart!)}',
                onPressed: _selectedStart == null
                    ? null
                    : () async {
                        final ok = await showBookingSheet(
                          context,
                          doctor: doctor,
                          clinic: clinic,
                          date: _selectedDate!,
                          startMin: _selectedStart!,
                          endMin: _selectedStart! + clinic.slotMinutes,
                        );
                        if (ok == true) {
                          if (context.mounted) {
                            snack(context,
                                'تم الحجز · ${fmtRelativeDay(_selectedDate!, DateTime.now())} ${fmtTime(_selectedStart!)}');
                          }
                          await _load();
                        }
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool?> showBookingSheet(
  BuildContext context, {
  required Doctor doctor,
  required Clinic clinic,
  required DateTime date,
  required int startMin,
  required int endMin,
}) {
  return showAppSheet<bool>(
    context,
    _BookingSheet(
      doctor: doctor,
      clinic: clinic,
      date: date,
      startMin: startMin,
      endMin: endMin,
    ),
    title: 'تأكيد الحجز',
  );
}

class _BookingSheet extends StatefulWidget {
  final Doctor doctor;
  final Clinic clinic;
  final DateTime date;
  final int startMin;
  final int endMin;

  const _BookingSheet({
    required this.doctor,
    required this.clinic,
    required this.date,
    required this.startMin,
    required this.endMin,
  });

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _notes;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _name = TextEditingController(text: state.patientName);
    _phone = TextEditingController(text: state.patientPhone);
    _notes = TextEditingController();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final doctor = widget.doctor;
    final clinic = widget.clinic;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardBox(
            color: C.primarySoft,
            border: Border.all(color: C.primarySoft),
            child: Column(
              children: [
                Row(
                  children: [
                    AvatarInitial(doctor.initial, seed: doctor.id, size: 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(doctor.name, style: Txt.h3),
                          Text('${doctor.specialty} · ${clinic.name}', style: Txt.small),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 15, color: C.inkSoft),
                    const SizedBox(width: 6),
                    Text(fmtDateLong(widget.date), style: Txt.small.copyWith(color: C.ink)),
                    const SizedBox(width: 14),
                    const Icon(Icons.schedule, size: 15, color: C.inkSoft),
                    const SizedBox(width: 6),
                    Text(fmtRange(widget.startMin, widget.endMin),
                        style: Txt.small.copyWith(color: C.ink)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'اسم المريض',
            controller: _name,
            validator: (v) => (v == null || v.trim().length < 3) ? 'اكتب الاسم بالكامل' : null,
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'رقم الموبايل',
            controller: _phone,
            keyboard: TextInputType.phone,
            validator: (v) => (v == null || v.trim().length < 9) ? 'رقم غير صحيح' : null,
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'ملاحظات (اختياري)',
            controller: _notes,
            hint: 'مثال: متابعة ضغط',
            maxLines: 2,
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'تأكيد الحجز · ${fmtMoney(doctor.fee)}',
            loading: _loading,
            onPressed: () async {
              if (!_formKey.currentState!.validate()) return;
              setState(() => _loading = true);
              try {
                await state.repo.book(
                  doctor: doctor,
                  clinic: clinic,
                  date: widget.date,
                  startMin: widget.startMin,
                  endMin: widget.endMin,
                  name: _name.text,
                  phone: _phone.text,
                  notes: _notes.text,
                );
                state.bump();
                if (mounted) Navigator.pop(context, true);
              } on BookingException catch (e) {
                setState(() => _loading = false);
                if (mounted) snack(context, e.message);
              }
            },
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'الحجز محفوظ على الجهاز · هيظهر عند الدكتور فورًا',
              style: Txt.small.copyWith(fontSize: 11.5, color: C.inkFaint),
            ),
          ),
        ],
      ),
    );
  }
}
