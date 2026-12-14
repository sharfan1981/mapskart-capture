import 'package:mapskart_capture/core/l10n.dart';
import 'package:mapskart_capture/core/theme/pulse_tokens.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/auth/presentation/role_label.dart';
import 'package:material_ui/material_ui.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    required this.session,
    required this.onSwitchProject,
    super.key,
  });
  final Session session;
  final VoidCallback onSwitchProject;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(PulseRadius.lg),
      ),
      child: Row(
        spacing: 14,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: PulseColors.fieldGreen,
            child: Text(
              session.initials,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: PulseColors.ink,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.displayName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${roleLabel(l10n, session.role)} · ${session.projectName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: PulseColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onSwitchProject,
            child: Text(l10n.switchProject),
          ),
        ],
      ),
    );
  }
}

/// A titled card of rows separated by dividers.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.title, required this.children, super.key});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: PulseColors.inkMuted,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: PulseColors.surfaceRaised,
            border: Border.all(color: PulseColors.line),
            borderRadius: BorderRadius.circular(PulseRadius.lg),
          ),
          child: Column(
            children: [
              for (final (i, child) in children.indexed) ...[
                if (i > 0) const Divider(height: 1, color: PulseColors.line),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RowText extends StatelessWidget {
  const _RowText({required this.label, this.detail});
  final String label;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14)),
        if (detail case final d?)
          Text(
            d,
            style: const TextStyle(fontSize: 12, color: PulseColors.inkMuted),
          ),
      ],
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
    this.detail,
  });

  final String label;
  final String? detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: _RowText(label: label, detail: detail),
      activeThumbColor: PulseColors.onGreen,
      activeTrackColor: PulseColors.pulseGreen,
      inactiveTrackColor: PulseColors.line,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 4),
    );
  }
}

class ActionRow extends StatelessWidget {
  const ActionRow({
    required this.label,
    required this.action,
    required this.onPressed,
    super.key,
    this.detail,
  });

  final String label;
  final String? detail;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: _RowText(label: label, detail: detail),
          ),
          TextButton(onPressed: onPressed, child: Text(action)),
        ],
      ),
    );
  }
}

/// Tap to pick one of a few values from a menu.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    required this.label,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    super.key,
  });

  final String label;
  final T value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      initialValue: value,
      onSelected: onChanged,
      color: PulseColors.surfaceRaised,
      tooltip: label,
      itemBuilder: (_) => [
        for (final o in options)
          PopupMenuItem(value: o, child: Text(labelOf(o))),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 14)),
              ),
              Text(
                labelOf(value),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: PulseColors.pulseGreen,
                ),
              ),
              const Icon(Icons.expand_more, color: PulseColors.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
