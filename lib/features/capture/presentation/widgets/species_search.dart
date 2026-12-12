import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/trees/domain/species_catalog.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_values.dart';
import 'package:material_ui/material_ui.dart';

/// Search the offline species list by scientific or local name.
class SpeciesSearch extends StatefulWidget {
  const SpeciesSearch({required this.onPick, super.key});
  final ValueChanged<SpeciesChoice> onPick;

  @override
  State<SpeciesSearch> createState() => _SpeciesSearchState();
}

class _SpeciesSearchState extends State<SpeciesSearch> {
  final _controller = TextEditingController();
  List<SpeciesEntry> _results = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pick(SpeciesEntry e) {
    widget.onPick(
      SpeciesChoice(
        scientificName: e.scientificName,
        localName: e.localName,
        source: SpeciesSource.search,
      ),
    );
    _controller.clear();
    setState(() => _results = const []);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _controller.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          l10n.searchSpecies,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: PulseColors.inkMuted,
          ),
        ),
        SizedBox(
          height: 52,
          child: TextField(
            controller: _controller,
            onChanged: (q) => setState(() => _results = searchSpecies(q)),
            decoration: InputDecoration(
              hintText: l10n.searchSpeciesHint,
              prefixIcon: const Icon(Icons.search, color: PulseColors.inkMuted),
              fillColor: PulseColors.surfaceRaised,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(PulseRadius.md),
              ),
            ),
          ),
        ),
        if (query.isNotEmpty && _results.isEmpty)
          Text(
            l10n.noSearchResults,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
        for (final e in _results)
          ListTile(
            onTap: () => _pick(e),
            dense: true,
            tileColor: PulseColors.surfaceRaised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PulseRadius.sm),
            ),
            title: Text(
              e.scientificName,
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              e.localName,
              style: const TextStyle(color: PulseColors.inkMuted),
            ),
          ),
      ],
    );
  }
}
