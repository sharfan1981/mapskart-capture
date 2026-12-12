import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/format.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/core/widgets/pulse_card.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/type_coordinates_dialog.dart';
import 'package:mapskart_capture/features/capture/services/location_service.dart';
import 'package:mapskart_capture/features/settings/data/settings_repository.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:material_ui/material_ui.dart';

/// Location: current fix, its accuracy against the target, and actions.
class GpsCard extends ConsumerStatefulWidget {
  const GpsCard({super.key});

  @override
  ConsumerState<GpsCard> createState() => _GpsCardState();
}

class _GpsCardState extends ConsumerState<GpsCard> {
  bool _locating = false;

  Future<void> _takeFix() async {
    setState(() => _locating = true);
    final failure = await ref.read(captureProvider.notifier).takeGpsFix();
    if (!mounted) return;
    setState(() => _locating = false);
    if (failure != null) showMessage(context, _message(failure));
  }

  String _message(LocationFailure f) {
    final l10n = context.l10n;
    return switch (f.code) {
      'service_disabled' => l10n.gpsServiceDisabled,
      'permission_denied' => l10n.gpsPermissionDenied,
      _ => l10n.gpsNoFix,
    };
  }

  Future<void> _typeIn() async {
    final fix = await showTypeCoordinatesDialog(context);
    if (fix != null) {
      ref.read(captureProvider.notifier).edit((r) => r.copyWith(gps: fix));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final gps = ref.watch(captureProvider.select((r) => r?.gps));
    final required = ref.watch(
      settingsProvider.select((s) => s.requiredGpsAccuracyMeters),
    );
    final acc = gps?.accuracyMeters;
    final accurate = acc != null && acc <= required;
    final requiredText = formatWhole(required);
    return PulseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 18,
                color: PulseColors.pulseGreen,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.gpsLocation,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (gps != null)
                _SourceTag(
                  text: gps.source == GpsSource.typed
                      ? l10n.gpsTypedIn
                      : l10n.gpsFromDevice,
                  color: accurate
                      ? PulseColors.pulseGreen
                      : PulseColors.warning,
                ),
            ],
          ),
          Text(
            gps == null
                ? l10n.gpsNone
                : formatLatLng(gps.latitude, gps.longitude),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          Text(
            acc == null
                ? l10n.gpsAccuracyUnknown(requiredText)
                : l10n.gpsAccuracy(formatOneDecimal(acc), requiredText),
            style: TextStyle(
              fontSize: 12,
              color: acc != null && !accurate
                  ? PulseColors.warning
                  : PulseColors.inkMuted,
            ),
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                flex: 3,
                child: SecondaryButton(
                  label: _locating ? l10n.takingGpsFix : l10n.takeGpsFix,
                  icon: Icons.my_location,
                  foreground: PulseColors.pulseGreen,
                  border: PulseColors.pulseGreen,
                  onPressed: _locating ? null : _takeFix,
                ),
              ),
              Expanded(
                flex: 2,
                child: SecondaryButton(
                  label: l10n.typeCoordinates,
                  onPressed: _locating ? null : _typeIn,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SourceTag extends StatelessWidget {
  const _SourceTag({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(PulseRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: PulseColors.onGreen,
          ),
        ),
      ),
    );
  }
}
