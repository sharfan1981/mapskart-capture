import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// How the dashboard shows a tree's review state.
enum TreeStatus {
  isNew('new', Color(0xFF4C9BFF)),
  qcFlag('qc_flag', PulseColors.warning),
  sentBack('sent_back', PulseColors.danger),
  approved('approved', PulseColors.pulseGreen);

  const TreeStatus(this.param, this.color);

  /// The value of the `status` URL query for this status.
  final String param;

  /// The status colour, as on the canvas.
  final Color color;

  String label(AppLocalizations l10n) => switch (this) {
    TreeStatus.isNew => l10n.statusNew,
    TreeStatus.qcFlag => l10n.statusQcFlag,
    TreeStatus.sentBack => l10n.statusSentBack,
    TreeStatus.approved => l10n.statusApproved,
  };

  /// The status for a `status` URL value, or null for none or unknown.
  static TreeStatus? fromParam(String? param) {
    for (final s in values) {
      if (s.param == param) return s;
    }
    return null;
  }
}

/// The `status` URL value for the review queue: new, resubmitted and QC
/// flag together.
const waitingParam = 'waiting';

/// The status a tree shows, from its `review_state` and its count of
/// warn/fail QC results. QC flags only matter while a tree is waiting.
TreeStatus displayStatus(String reviewState, int qcFlags) =>
    switch (reviewState) {
      'approved' => TreeStatus.approved,
      'sent_back' => TreeStatus.sentBack,
      _ when qcFlags > 0 => TreeStatus.qcFlag,
      _ => TreeStatus.isNew,
    };
