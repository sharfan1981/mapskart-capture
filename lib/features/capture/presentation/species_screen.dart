import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/species_id_notifier.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/capture_scaffold.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/species_search.dart';
import 'package:mapskart_capture/features/capture/presentation/widgets/species_suggestions.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';
import 'package:material_ui/material_ui.dart';

/// Step 3: genus and species, from a leaf photo or the offline list.
class SpeciesScreen extends ConsumerWidget {
  const SpeciesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final species = ref.watch(captureProvider.select((r) => r?.species));
    final id = ref.watch(speciesIdProvider);
    final notifier = ref.read(captureProvider.notifier);
    void choose(SpeciesChoice s) =>
        notifier.edit((r) => r.copyWith(species: s));
    return CaptureScaffold(
      step: 3,
      stepName: l10n.stepSpecies,
      backRoute: Routes.captureMeasure,
      nextLabel: l10n.nextCondition,
      nextRoute: Routes.captureCondition,
      children: [
        SecondaryButton(
          height: 52,
          label: id.busy
              ? l10n.identifying
              : id.suggestions == null
              ? l10n.identifyFromLeaf
              : l10n.retakeLeaf,
          icon: Icons.eco_outlined,
          foreground: PulseColors.pulseGreen,
          border: PulseColors.pulseGreen,
          onPressed: id.busy
              ? null
              : () => ref.read(speciesIdProvider.notifier).identify(),
        ),
        if (id.errorCode case final code?) _IdError(code: code),
        if (id.suggestions case final list?)
          SpeciesSuggestions(
            suggestions: list,
            leafPhotoKey: id.leafPhotoKey,
            selected: species?.scientificName,
            onPick: choose,
          ),
        SpeciesSearch(onPick: choose),
        _GenusSpecies(species: species),
        if (species != null)
          _ConfirmToggle(
            confirmed: species.confirmed,
            onToggle: () =>
                choose(species.withConfirmed(confirmed: !species.confirmed)),
          ),
        Text(
          l10n.plantNetCredit,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: PulseColors.inkMuted),
        ),
      ],
    );
  }
}

class _IdError extends StatelessWidget {
  const _IdError({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = switch (code) {
      'not_configured' => l10n.identifyNotConfigured,
      'offline' => l10n.identifyOffline,
      'quota' => l10n.identifyQuota,
      'bad_key' => l10n.identifyBadKey,
      'domain_not_allowed' => l10n.identifyDomainNotAllowed,
      'camera' => l10n.cameraFailed,
      _ => l10n.identifyFailed(code),
    };
    return Text(
      text,
      style: const TextStyle(fontSize: 13, color: PulseColors.warning),
    );
  }
}

class _GenusSpecies extends StatelessWidget {
  const _GenusSpecies({required this.species});
  final SpeciesChoice? species;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget box(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: PulseColors.surfaceRaised,
          border: Border.all(color: PulseColors.line),
          borderRadius: BorderRadius.circular(PulseRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      spacing: 10,
      children: [
        box(l10n.genus, species?.genus ?? l10n.dash),
        box(l10n.species, species == null ? l10n.dash : species!.epithet),
      ],
    );
  }
}

class _ConfirmToggle extends StatelessWidget {
  const _ConfirmToggle({required this.confirmed, required this.onToggle});
  final bool confirmed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = confirmed ? PulseColors.pulseGreen : PulseColors.warning;
    return Semantics(
      toggled: confirmed,
      child: SecondaryButton(
        label: confirmed ? l10n.confirmedByCollector : l10n.unconfirmedFlagged,
        icon: confirmed ? Icons.verified_outlined : Icons.flag_outlined,
        foreground: color,
        border: color,
        onPressed: onToggle,
      ),
    );
  }
}
