import 'package:material_ui/material_ui.dart';

import '../core/dock_controller.dart';
import '../models/schedule_event.dart';
import 'glass_tap_scale.dart';
import 'liquid_glass_container.dart';
import 'shred_away_item.dart';

class AgendaWidget extends StatefulWidget {
  const AgendaWidget({
    super.key,
    required this.controller,
  });

  final DockController controller;

  @override
  State<AgendaWidget> createState() => _AgendaWidgetState();
}

class _AgendaWidgetState extends State<AgendaWidget> {
  final Set<String> _shreddingIds = <String>{};

  void _shredTask(String id) {
    if (_shreddingIds.contains(id)) return;
    widget.controller.shredHaptic();
    setState(() => _shreddingIds.add(id));
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = controller.theme;
    final items = controller.agendaItems;

    return LiquidGlassContainer(
      theme: theme,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.checklist_rounded, size: 15, color: theme.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "TODAY'S AGENDA",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: theme.accent,
                  ),
                ),
              ),
              Text(
                'INTERACTIVE TASKS',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.2,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(width: 8),
              GlassTapScale(
                onTap: () => _showTaskDialog(context),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: theme.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.accent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(Icons.add_rounded, size: 16, color: theme.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_available_rounded,
                          size: 32,
                          color: theme.secondaryText.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No Agenda Items Set',
                          style: TextStyle(
                            color: theme.secondaryText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: () => _showTaskDialog(context),
                          icon: Icon(Icons.add_rounded,
                              size: 16, color: theme.accent),
                          label: Text(
                            'Add to Agenda',
                            style: TextStyle(color: theme.accent),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: EdgeInsets.zero,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return ShredAwayItem(
                        key: ValueKey('shred_task_${item.id}'),
                        shredding: _shreddingIds.contains(item.id),
                        stripColor: theme.surfaceBorder.withValues(alpha: 0.45),
                        accentColor: theme.accent,
                        onShredComplete: () {
                          _shreddingIds.remove(item.id);
                          controller.removeTask(item.id);
                        },
                        child: _AgendaRow(
                          item: item,
                          controller: controller,
                          onEdit: item.isTask
                              ? () => _showTaskDialog(context, existing: item)
                              : null,
                          onDelete: item.isTask ? () => _shredTask(item.id) : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showTaskDialog(
    BuildContext context, {
    ScheduleEvent? existing,
  }) async {
    final controller = widget.controller;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final timeCtrl = TextEditingController(text: existing?.timeLabel ?? 'Today');
    final theme = controller.theme;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF141820),
          title: Text(
            existing == null ? 'New Agenda Task' : 'Edit Agenda Task',
            style: TextStyle(color: theme.primaryText, fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                autofocus: true,
                style: TextStyle(color: theme.primaryText),
                decoration: InputDecoration(
                  labelText: 'Task title',
                  labelStyle: TextStyle(color: theme.secondaryText),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: timeCtrl,
                style: TextStyle(color: theme.primaryText),
                decoration: InputDecoration(
                  labelText: 'Time / Tag',
                  labelStyle: TextStyle(color: theme.secondaryText),
                ),
              ),
            ],
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _shredTask(existing.id);
                },
                child: const Text(
                  'Shred',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: TextStyle(color: theme.secondaryText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accent,
                foregroundColor: theme.background,
              ),
              onPressed: () {
                if (existing == null) {
                  controller.addTask(titleCtrl.text, timeLabel: timeCtrl.text);
                } else {
                  controller.updateTask(
                    existing.id,
                    titleCtrl.text,
                    timeLabel: timeCtrl.text,
                  );
                }
                Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    titleCtrl.dispose();
    timeCtrl.dispose();
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({
    required this.item,
    required this.controller,
    this.onEdit,
    this.onDelete,
  });

  final ScheduleEvent item;
  final DockController controller;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = controller.theme;
    return GestureDetector(
      onTap: item.isTask
          ? () {
              controller.hapticTap();
              controller.toggleTaskCompleted(item.id);
            }
          : null,
      onLongPress: onEdit,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.24),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: item.completed
                ? theme.surfaceBorder.withValues(alpha: 0.2)
                : theme.surfaceBorder.withValues(alpha: 0.42),
          ),
        ),
        child: Row(
          children: [
            Icon(
              item.fromCalendar
                  ? Icons.event_rounded
                  : item.completed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: item.completed
                  ? theme.secondaryText
                  : item.fromCalendar
                      ? theme.accentSecondary
                      : theme.accent,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  decoration:
                      item.completed ? TextDecoration.lineThrough : null,
                  color: item.completed
                      ? theme.secondaryText
                      : theme.primaryText,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              item.timeLabel,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: theme.secondaryText,
              ),
            ),
            if (onEdit != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onEdit,
                child: Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: theme.secondaryText.withValues(alpha: 0.78),
                ),
              ),
            ],
            if (onDelete != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onDelete,
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 15,
                  color: theme.secondaryText.withValues(alpha: 0.78),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
