import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:mapskart_capture/features/home/home_summary.dart';
import 'package:mapskart_capture/features/home/widgets/home_header.dart';
import 'package:mapskart_capture/features/home/widgets/project_card.dart';
import 'package:mapskart_capture/features/home/widgets/tree_list_tile.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:mapskart_capture/features/reviews/to_fix_section.dart';
import 'package:material_ui/material_ui.dart';

/// Screen 1: today's progress, recent trees and New tree.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final views = ref.watch(treeViewsProvider);
    final capture = ref.read(captureProvider.notifier);
    final reviews = ref.watch(reviewsProvider).value ?? const {};
    final toFix = [
      for (final r in ref.watch(toFixProvider))
        if (reviews[r.id] case final review?) (record: r, review: review),
    ];

    void open(String id) {
      if (capture.open(id)) context.go(Routes.captureReview);
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              const HomeHeader(),
              const ProjectCard(),
              if (toFix.isNotEmpty) ToFixSection(items: toFix, onOpen: open),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.recentTrees,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go(Routes.map),
                    child: Text(l10n.viewMap),
                  ),
                ],
              ),
              Expanded(
                child: views.isEmpty
                    ? Center(
                        child: Text(
                          l10n.noTreesYet,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: PulseColors.inkMuted),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: views.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) => TreeListTile(
                          view: views[i],
                          onTap: () async {
                            final view = views[i];
                            if (view.review == ReviewChip.approved &&
                                !await confirmEditApproved(context)) {
                              return;
                            }
                            if (context.mounted) open(view.record.id);
                          },
                        ),
                      ),
              ),
              PrimaryButton(
                label: l10n.newTree,
                icon: Icons.add,
                onPressed: () {
                  capture.startNew();
                  context.go(Routes.capturePhoto);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
