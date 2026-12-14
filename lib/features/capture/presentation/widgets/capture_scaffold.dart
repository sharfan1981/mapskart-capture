import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/routes.dart';
import 'package:mapskart_capture/core/widgets/pulse_buttons.dart';
import 'package:mapskart_capture/core/widgets/show_message.dart';
import 'package:mapskart_capture/core/widgets/step_header.dart';
import 'package:mapskart_capture/features/capture/presentation/capture_notifier.dart';
import 'package:material_ui/material_ui.dart';

export 'package:mapskart_capture/core/widgets/show_message.dart';

/// Shared frame for the five capture steps: header, scrolling body and a
/// pinned "Next" button that saves progress before moving on.
class CaptureScaffold extends ConsumerStatefulWidget {
  const CaptureScaffold({
    required this.step,
    required this.stepName,
    required this.backRoute,
    required this.children,
    super.key,
    this.nextLabel,
    this.nextRoute,
    this.footer,
  });

  final int step;
  final String stepName;
  final String backRoute;
  final List<Widget> children;
  final String? nextLabel;
  final String? nextRoute;

  /// Replaces the Next button (used by the review step).
  final Widget? footer;

  @override
  ConsumerState<CaptureScaffold> createState() => _CaptureScaffoldState();
}

class _CaptureScaffoldState extends ConsumerState<CaptureScaffold> {
  bool _saving = false;

  Future<void> _next() async {
    final route = widget.nextRoute;
    if (route == null) return;
    setState(() => _saving = true);
    final ok = await ref.read(captureProvider.notifier).persistProgress();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      context.go(route);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.saveFailed)));
    }
  }

  /// Saves what's been entered so far, closes the record and goes Home.
  Future<void> _home() async {
    final notifier = ref.read(captureProvider.notifier);
    final ok = await notifier.persistProgress();
    if (!mounted) return;
    if (!ok) {
      showMessage(context, context.l10n.saveFailed);
      return;
    }
    notifier.close();
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final record = ref.watch(captureProvider);
    if (record == null) return const Scaffold();
    final isNew = ref.read(captureProvider.notifier).isNew;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              StepHeader(
                title: isNew
                    ? l10n.treeTitleNew(record.tag)
                    : l10n.treeTitle(record.tag),
                step: widget.step,
                stepName: widget.stepName,
                onBack: () => context.go(widget.backRoute),
                onHome: _home,
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final (i, child) in widget.children.indexed) ...[
                      if (i > 0) const SizedBox(height: 14),
                      child,
                    ],
                  ],
                ),
              ),
              widget.footer ??
                  PrimaryButton(
                    label: widget.nextLabel ?? '',
                    busy: _saving,
                    onPressed: _next,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
