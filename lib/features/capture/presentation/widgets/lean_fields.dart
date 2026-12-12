import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/result.dart';
import 'package:mapskart_capture/core/widgets/labeled_field.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/number_field.dart';
import 'package:mapskart_capture/features/capture/services/tilt_service.dart';
import 'package:material_ui/material_ui.dart';

/// Lean angle (typed or read with the phone on the trunk) and direction.
class LeanFields extends ConsumerStatefulWidget {
  const LeanFields({super.key});

  @override
  ConsumerState<LeanFields> createState() => _LeanFieldsState();
}

class _LeanFieldsState extends ConsumerState<LeanFields> {
  late final TextEditingController _toward = TextEditingController(
    text: ref.read(captureProvider)?.leanToward ?? '',
  );
  bool _reading = false;

  @override
  void dispose() {
    _toward.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    setState(() => _reading = true);
    final result = await ref
        .read(tiltServiceProvider)
        .readTiltFromVerticalDegrees();
    if (!mounted) return;
    setState(() => _reading = false);
    switch (result) {
      case Ok(:final value):
        final rounded = value.roundToDouble();
        ref
            .read(captureProvider.notifier)
            .edit((r) => r.copyWith(leanDegrees: rounded));
      case Err():
        showMessage(context, context.l10n.tiltUnavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notifier = ref.read(captureProvider.notifier);
    final lean = ref.watch(captureProvider.select((r) => r?.leanDegrees));
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: NumberField(
            label: l10n.leanAngle,
            hint: l10n.leanAngleHint,
            value: lean,
            onChanged: (v) => notifier.edit((r) => r.copyWith(leanDegrees: v)),
            trailing: IconButton(
              tooltip: l10n.readLeanFromPhone,
              onPressed: _reading ? null : _read,
              icon: const Icon(Icons.screen_rotation_alt, size: 20),
            ),
          ),
        ),
        Expanded(
          child: LabeledField(
            label: l10n.leansTowards,
            hint: l10n.leansTowardsHint,
            controller: _toward,
            onChanged: (t) => notifier.edit(
              (r) => r.copyWith(leanToward: t.trim().isEmpty ? null : t.trim()),
            ),
          ),
        ),
      ],
    );
  }
}
