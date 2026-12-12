import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'theme.dart';

AppState app(BuildContext context) => context.read<AppState>();

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  String confirmLabel = 'تأكيد',
  String cancelLabel = 'إلغاء',
  bool danger = false,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel, style: Txt.bodySoft.copyWith(fontWeight: FontWeight.w600)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: danger ? C.danger : C.primary,
            minimumSize: const Size(110, 44),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return res ?? false;
}

/// A white rounded card used for almost every block in the app.
class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;
  final Border? border;

  const CardBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = C.surface,
    this.onTap,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: border ?? Border.all(color: C.line),
        boxShadow: [
          BoxShadow(
            color: C.ink.withValues(alpha: 0.035),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Txt.h2)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
              child: Text(action!, style: Txt.small.copyWith(color: C.primary, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;
  final IconData? icon;
  final double fontSize;

  const Pill(this.text, {
    super.key,
    this.color = C.primary,
    this.bg = C.primarySoft,
    this.icon,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(9)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              fontFamily: 'PlexArabic',
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  final bool isJob;

  const StatusChip(this.status, {super.key, this.isJob = false});

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (status) {
      ApptStatus.pending => ('في الانتظار', C.amber, C.amberSoft),
      ApptStatus.confirmed => ('مؤكد', C.primary, C.primarySoft),
      ApptStatus.completed => ('تم', C.blue, C.blueSoft),
      ApptStatus.cancelled => ('ملغي', C.danger, C.dangerSoft),
      AppStatus.fresh => ('جديد', C.amber, C.amberSoft),
      AppStatus.accepted => ('مقبول', C.primary, C.primarySoft),
      AppStatus.rejected => ('مرفوض', C.danger, C.dangerSoft),
      _ => (status, C.inkSoft, C.surfaceAlt),
    };
    return Pill(label, color: color, bg: bg);
  }
}

class AvatarInitial extends StatelessWidget {
  final String text;
  final int seed;
  final double size;

  const AvatarInitial(this.text, {super.key, this.seed = 0, this.size = 48});

  static const _tints = [
    (Color(0xFF0B6B4F), Color(0xFFE3F0E9)),
    (Color(0xFF2B6CB0), Color(0xFFE4EDF7)),
    (Color(0xFF8A5A2B), Color(0xFFF4EADF)),
    (Color(0xFF6B4E9E), Color(0xFFEDE7F7)),
    (Color(0xFF9B3D5A), Color(0xFFF7E4EA)),
    (Color(0xFF3E6B4F), Color(0xFFE7F0E9)),
  ];

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _tints[seed % _tints.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.34)),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'ElMessiri',
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
          fontVariations: const [FontVariation('wght', 700)],
          color: fg,
          height: 1.1,
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color tint;
  final Color bg;

  const StatTile({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    this.tint = C.primary,
    this.bg = C.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tint),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'ElMessiri',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                fontVariations: const [FontVariation('wght', 700)],
                color: C.ink,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: Txt.small.copyWith(fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const EmptyState({super.key, required this.icon, required this.title, this.body = ''});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: C.surfaceAlt, borderRadius: BorderRadius.circular(22)),
              child: Icon(icon, color: C.inkFaint, size: 28),
            ),
            const SizedBox(height: 14),
            Text(title, style: Txt.h3, textAlign: TextAlign.center),
            if (body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(body, style: Txt.small, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}

/// Reloads [load] whenever [AppState.revision] changes.
class DbFuture<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;

  const DbFuture({super.key, required this.load, required this.builder});

  @override
  State<DbFuture<T>> createState() => _DbFutureState<T>();
}

class _DbFutureState<T> extends State<DbFuture<T>> {
  late Future<T> _future;
  int _revision = -1;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  @override
  Widget build(BuildContext context) {
    final rev = context.select<AppState, int>((s) => s.revision);
    if (rev != _revision) {
      _revision = rev;
      _future = widget.load();
    }
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
          );
        }
        if (snap.hasError) {
          return EmptyState(
            icon: Icons.error_outline,
            title: 'حصلت مشكلة في تحميل البيانات',
            body: '${snap.error}',
          );
        }
        return widget.builder(context, snap.data as T);
      },
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color color;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.color = C.primary,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        disabledBackgroundColor: C.line,
        disabledForegroundColor: C.inkSoft,
      ),
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Text(label),
              ],
            ),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _CircleIconButton(
          icon: Icons.arrow_forward,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Txt.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (subtitle != null) Text(subtitle!, style: Txt.small),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  const _CircleIconButton({required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: C.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: C.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 19, color: color ?? C.ink),
        ),
      ),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  const CircleIconButton({super.key, required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) => _CircleIconButton(icon: icon, onTap: onTap, color: color);
}

class AppTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboard;
  final IconData? icon;
  final String? Function(String?)? validator;
  final bool enabled;

  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.keyboard,
    this.icon,
    this.validator,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Txt.label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          enabled: enabled,
          keyboardType: keyboard,
          validator: validator,
          style: Txt.body,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon == null ? null : Icon(icon, size: 19, color: C.inkFaint),
          ),
        ),
      ],
    );
  }
}

/// Horizontal single-choice chips.
class ChoiceRow<T> extends StatelessWidget {
  final List<T> options;
  final T? value;
  final String Function(T) label;
  final ValueChanged<T?> onChanged;
  final bool allowClear;

  const ChoiceRow({
    super.key,
    required this.options,
    required this.value,
    required this.label,
    required this.onChanged,
    this.allowClear = true,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final o in options) ...[
            _Chip(
              text: label(o),
              selected: o == value,
              onTap: () => onChanged(o == value && allowClear ? null : o),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({required this.text, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? C.primary : C.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? C.primary : C.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            text,
            style: Txt.small.copyWith(
              color: selected ? Colors.white : C.ink,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const InfoRow(this.icon, this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color ?? C.inkFaint),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Txt.bodySoft)),
        ],
      ),
    );
  }
}

/// Bottom navigation used by the three role shells.
class AppNavBar extends StatelessWidget {
  final int index;
  final List<(IconData, String)> items;
  final ValueChanged<int> onTap;

  const AppNavBar({super.key, required this.index, required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: C.bg,
        border: Border(top: BorderSide(color: C.line)),
      ),
      padding: EdgeInsets.only(
        top: 8,
        bottom: 8 + MediaQuery.of(context).padding.bottom * 0.2,
        left: 10,
        right: 10,
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: i == index ? C.primarySoft : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        items[i].$1,
                        size: 21,
                        color: i == index ? C.primary : C.inkFaint,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      items[i].$2,
                      style: Txt.small.copyWith(
                        fontSize: 10.5,
                        color: i == index ? C.primary : C.inkFaint,
                        fontWeight: i == index ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Standard bottom sheet wrapper with a title and a grab handle.
Future<T?> showAppSheet<T>(BuildContext context, Widget child, {String? title}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.bg,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.35,
        maxChildSize: 0.94,
        builder: (ctx2, scrollController) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(4)),
            ),
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Align(alignment: AlignmentDirectional.centerStart, child: Text(title, style: Txt.h2)),
              ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                child: child,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Small labeled row used inside detail cards.
class KeyValue extends StatelessWidget {
  final String k;
  final String v;

  const KeyValue(this.k, this.v, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 92, child: Text(k, style: Txt.label)),
          Expanded(child: Text(v, style: Txt.body)),
        ],
      ),
    );
  }
}
