import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'doctor.dart';
import 'nurse.dart';
import 'patient.dart';
import 'theme.dart';
import 'widgets.dart';

class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: C.primary,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: C.primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.monitor_heart_outlined, size: size * 0.5, color: Colors.white),
          Positioned(
            right: size * 0.16,
            top: size * 0.16,
            child: Container(
              width: size * 0.16,
              height: size * 0.16,
              decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle),
            ),
          ),
        ],
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  final Widget next;
  const SplashScreen({super.key, required this.next});

  @override
  Widget build(BuildContext context) {
    return _SplashGate(next: next);
  }
}

class _SplashGate extends StatefulWidget {
  final Widget next;
  const _SplashGate({required this.next});

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, __, ___) => widget.next,
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandMark(size: 84),
            const SizedBox(height: 20),
            Text('شفا', style: Txt.display.copyWith(fontSize: 40)),
            const SizedBox(height: 6),
            Text('أطباء وممرضين في مكان واحد', style: Txt.bodySoft),
            const SizedBox(height: 28),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: C.primary.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RolePickerScreen extends StatelessWidget {
  const RolePickerScreen({super.key});

  static Widget shellFor(Role role) => switch (role) {
        Role.patient => const PatientShell(),
        Role.doctor => const DoctorShell(),
        Role.nurse => const NurseShell(),
      };

  Future<void> _enter(BuildContext context, Role role) async {
    final state = context.read<AppState>();
    await state.setRole(role);
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => shellFor(role)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
          children: [
            const Align(alignment: AlignmentDirectional.centerStart, child: BrandMark(size: 52)),
            const SizedBox(height: 18),
            Text('اختار مين انت', style: Txt.display.copyWith(fontSize: 32)),
            const SizedBox(height: 6),
            Text(
              'نفس التطبيق، ثلاث تجارب. البيانات محلية على الجهاز، فالحجز بيظهر عند الدكتور فورًا.',
              style: Txt.bodySoft,
            ),
            const SizedBox(height: 26),
            for (final role in Role.values) ...[
              _RoleCard(
                role: role,
                lastUsed: state.role == role,
                onTap: () => _enter(context, role),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 10),
            Center(
              child: Text('شفا · نسخة 1.0.0', style: Txt.small.copyWith(color: C.inkFaint)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final Role role;
  final bool lastUsed;
  final VoidCallback onTap;

  const _RoleCard({required this.role, required this.lastUsed, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (icon, tint, bg) = switch (role) {
      Role.patient => (Icons.person_outline, C.primary, C.primarySoft),
      Role.doctor => (Icons.health_and_safety_outlined, C.blue, C.blueSoft),
      Role.nurse => (Icons.medical_services_outlined, C.amber, C.amberSoft),
    };
    return CardBox(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: tint, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(role.label, style: Txt.h2),
                    if (lastUsed) ...[
                      const SizedBox(width: 8),
                      Pill('آخر حساب', color: C.primary, bg: C.primarySoft, fontSize: 10),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(role.blurb, style: Txt.small),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 20, color: C.inkFaint),
        ],
      ),
    );
  }
}

/// Bottom sheet used from every account tab to hop between the three roles.
Future<void> showSwitchAccountSheet(BuildContext context) async {
  final state = context.read<AppState>();
  await showAppSheet(
    context,
    Column(
      children: [
        for (final role in Role.values) ...[
          CardBox(
            onTap: () async {
              await state.setRole(role);
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => RolePickerScreen.shellFor(role)),
                (_) => false,
              );
            },
            child: Row(
              children: [
                Icon(
                  role == Role.patient
                      ? Icons.person_outline
                      : role == Role.doctor
                          ? Icons.health_and_safety_outlined
                          : Icons.medical_services_outlined,
                  color: C.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(role.label, style: Txt.h3),
                      Text(role.blurb, style: Txt.small),
                    ],
                  ),
                ),
                if (state.role == role)
                  const Icon(Icons.check_circle, color: C.primary, size: 20),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    ),
    title: 'تبديل الحساب',
  );
}

class PatientAccountScreen extends StatelessWidget {
  const PatientAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      children: [
        Text('حسابي', style: Txt.display.copyWith(fontSize: 25)),
        const SizedBox(height: 16),
        CardBox(
          child: Row(
            children: [
              AvatarInitial(state.patientName.substring(0, 1), seed: 1, size: 58),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(state.patientName, style: Txt.h2),
                    const SizedBox(height: 2),
                    Text(state.patientPhone, style: Txt.small),
                  ],
                ),
              ),
              const Pill('مريض', color: C.primary, bg: C.primarySoft),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'تعديل بياناتي',
          icon: Icons.edit_outlined,
          onPressed: () => showPatientProfileSheet(context),
        ),
        const SizedBox(height: 18),
        AccountTiles(onSwitch: () => showSwitchAccountSheet(context)),
      ],
    );
  }
}

/// Shared account actions: switch role, reset demo data, about.
class AccountTiles extends StatelessWidget {
  final VoidCallback onSwitch;
  const AccountTiles({super.key, required this.onSwitch});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return CardBox(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          _Tile(
            icon: Icons.swap_horiz,
            label: 'تبديل الحساب',
            onTap: onSwitch,
          ),
          _Tile(
            icon: Icons.restart_alt,
            label: 'إعادة ضبط البيانات التجريبية',
            onTap: () async {
              final ok = await confirmDialog(
                context,
                title: 'إعادة الضبط؟',
                body: 'هيتمسح كل اللي عملته وترجع البيانات التجريبية زي الأول.',
                confirmLabel: 'إعادة الضبط',
                danger: true,
              );
              if (!ok) return;
              await state.resetDemo();
              if (context.mounted) snack(context, 'البيانات رجعت زي الأول');
            },
          ),
          _Tile(
            icon: Icons.info_outline,
            label: 'عن شفا',
            onTap: () => showAbout(context),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _Tile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 19, color: C.inkSoft),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: Txt.body)),
            const Icon(Icons.chevron_right, size: 18, color: C.inkFaint),
          ],
        ),
      ),
    );
  }
}

Future<void> showPatientProfileSheet(BuildContext context) async {
  final state = context.read<AppState>();
  final name = TextEditingController(text: state.patientName);
  final phone = TextEditingController(text: state.patientPhone);
  final formKey = GlobalKey<FormState>();
  await showAppSheet(
    context,
    Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'الاسم',
            controller: name,
            validator: (v) => (v == null || v.trim().length < 3) ? 'اكتب اسمك' : null,
          ),
          const SizedBox(height: 12),
          AppTextField(label: 'الموبايل', controller: phone, keyboard: TextInputType.phone),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'حفظ',
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await state.repo.setSetting('patient_name', name.text.trim());
              await state.repo.setSetting('patient_phone', phone.text.trim());
              await state.load();
              if (context.mounted) {
                Navigator.pop(context);
                snack(context, 'البيانات اتحفظت');
              }
            },
          ),
        ],
      ),
    ),
    title: 'بياناتي',
  );
}

Future<void> showAbout(BuildContext context) async {
  await showAppSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const BrandMark(size: 46),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('شفا', style: Txt.h1),
                Text('نسخة 1.0.0', style: Txt.small),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'شفا تطبيق واحد لثلاث تجارب: المريض بيحجز، الدكتور بيدير عيادته ومواعيده، '
          'والممرض بيدوّر على شغل ويقدم عليه.',
          style: Txt.body,
        ),
        const SizedBox(height: 14),
        CardBox(
          child: Column(
            children: const [
              InfoRow(Icons.storage_outlined, 'قاعدة بيانات SQLite على الجهاز، شغالة بدون نت'),
              InfoRow(Icons.event_available_outlined, 'المواعيد بتتولد من مواعيد عمل العيادة'),
              InfoRow(Icons.work_outline, 'نشر وظائف التمريض والترشح لها'),
              InfoRow(Icons.lock_outline, 'مفيش سيرفر ومفيش بيانات بتطلع من الجهاز'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('الخطوط: El Messiri و IBM Plex Sans Arabic.', style: Txt.small),
      ],
    ),
    title: 'عن التطبيق',
  );
}
