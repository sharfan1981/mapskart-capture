/// One entry in the offline species list.
class SpeciesEntry {
  const SpeciesEntry(this.scientificName, this.localName);
  final String scientificName;
  final String localName;
}

/// Date the bundled offline species list was last revised.
final DateTime speciesCatalogRevised = DateTime(2026, 12, 10);

/// Common urban and roadside trees in Peninsular Malaysia, for offline
/// search. Extend this list, or replace it with a project list, as needed.
const List<SpeciesEntry> speciesCatalog = [
  SpeciesEntry('Alstonia angustiloba', 'Pulai'),
  SpeciesEntry('Bauhinia purpurea', 'Tapak kuda · Orchid tree'),
  SpeciesEntry('Callerya atropurpurea', 'Tulang daing'),
  SpeciesEntry('Cassia fistula', 'Rajah kayu · Golden shower'),
  SpeciesEntry('Cinnamomum iners', 'Kayu manis hutan'),
  SpeciesEntry('Delonix regia', 'Semarak api · Flame of the forest'),
  SpeciesEntry('Dyera costulata', 'Jelutong'),
  SpeciesEntry('Ficus benjamina', 'Beringin · Weeping fig'),
  SpeciesEntry('Ficus microcarpa', 'Jejawi · Malayan banyan'),
  SpeciesEntry('Hopea odorata', 'Merawan siput jantan'),
  SpeciesEntry('Khaya senegalensis', 'Khaya · African mahogany'),
  SpeciesEntry('Lagerstroemia speciosa', 'Bungor · Pride of India'),
  SpeciesEntry('Mesua ferrea', 'Penaga lilin · Ironwood'),
  SpeciesEntry('Mimusops elengi', 'Bunga tanjung'),
  SpeciesEntry('Peltophorum pterocarpum', 'Batai laut · Yellow flame'),
  SpeciesEntry('Polyalthia longifolia', 'Glodokan tiang · Mast tree'),
  SpeciesEntry('Pterocarpus indicus', 'Angsana'),
  SpeciesEntry('Roystonea regia', 'Palma diraja · Royal palm'),
  SpeciesEntry('Samanea saman', 'Hujan-hujan · Rain tree'),
  SpeciesEntry('Shorea roxburghii', 'Meranti temak'),
  SpeciesEntry('Swietenia macrophylla', 'Mahogani · Big-leaf mahogany'),
  SpeciesEntry('Syzygium grande', 'Jambu laut · Sea apple'),
  SpeciesEntry('Tabebuia rosea', 'Tecoma · Pink trumpet tree'),
  SpeciesEntry('Terminalia catappa', 'Ketapang · Sea almond'),
];

/// Case-insensitive search on scientific and local names. Pure.
List<SpeciesEntry> searchSpecies(String query, {int limit = 6}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  return speciesCatalog
      .where(
        (e) =>
            e.scientificName.toLowerCase().contains(q) ||
            e.localName.toLowerCase().contains(q),
      )
      .take(limit)
      .toList();
}

/// Local name for a scientific name, if it's in the offline list.
String? localNameFor(String scientificName) {
  for (final e in speciesCatalog) {
    if (e.scientificName.toLowerCase() == scientificName.toLowerCase()) {
      return e.localName;
    }
  }
  return null;
}
