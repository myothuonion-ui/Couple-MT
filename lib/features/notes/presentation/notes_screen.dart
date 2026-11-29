import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:couple_mt/core/providers/preferences_provider.dart';
import 'package:couple_mt/core/theme/glass_card.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/notes/models/couple_note.dart';
import 'package:couple_mt/features/notes/providers/notes_providers.dart';

class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  static const _palette = <int>[
    0xFFF48FB1,
    0xFFB39DDB,
    0xFF80DEEA,
    0xFFFFCC80,
    0xFFA5D6A7,
  ];

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    CoupleNote? existing,
  }) async {
    final me = ref.read(currentAppUserProvider).valueOrNull;
    if (me == null) return;

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    final itemCtrl = TextEditingController();

    var type = existing?.type ?? 'note';
    var isPinned = existing?.isPinned ?? false;
    var colorHex = existing?.colorHex ?? _palette.first;
    final items = List<ChecklistItem>.from(
      existing?.checklistItems ?? const <ChecklistItem>[],
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          existing == null ? 'New Memory Note' : 'Edit Note',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          tooltip: isPinned ? 'Unpin' : 'Pin',
                          onPressed: () =>
                              setModalState(() => isPinned = !isPinned),
                          icon: Icon(
                            isPinned
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'note',
                          icon: Icon(Icons.notes_rounded),
                          label: Text('Sticky Note'),
                        ),
                        ButtonSegment(
                          value: 'checklist',
                          icon: Icon(Icons.checklist_rounded),
                          label: Text('Checklist'),
                        ),
                      ],
                      selected: <String>{type},
                      onSelectionChanged: (s) =>
                          setModalState(() => type = s.first),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (type == 'note')
                      TextField(
                        controller: contentCtrl,
                        minLines: 3,
                        maxLines: 6,
                        decoration: const InputDecoration(
                          labelText: 'Write your note or memory...',
                          border: OutlineInputBorder(),
                        ),
                      )
                    else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: itemCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Add checklist item',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: () {
                              final txt = itemCtrl.text.trim();
                              if (txt.isEmpty) return;
                              setModalState(() {
                                items.add(
                                  ChecklistItem(
                                    id: DateTime.now()
                                        .microsecondsSinceEpoch
                                        .toString(),
                                    text: txt,
                                    done: false,
                                  ),
                                );
                                itemCtrl.clear();
                              });
                            },
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...items.map(
                        (item) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Checkbox(
                            value: item.done,
                            onChanged: (v) {
                              setModalState(() {
                                final idx = items.indexOf(item);
                                items[idx] = item.copyWith(done: v ?? false);
                              });
                            },
                          ),
                          title: Text(item.text),
                          trailing: IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () =>
                                setModalState(() => items.remove(item)),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      children: _palette.map((hex) {
                        final selected = hex == colorHex;
                        return GestureDetector(
                          onTap: () => setModalState(() => colorHex = hex),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(hex),
                            child: selected
                                ? const Icon(Icons.check_rounded,
                                    size: 18, color: Colors.black87)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final mediaAccess =
                              ref.read(mediaAccessProvider).valueOrNull;
                          final prefs = ref.read(userPreferencesProvider);
                          final sendPush =
                              (mediaAccess?.allowNotifications ?? false) &&
                                  !prefs.muteNoteAlerts;

                          await ref.read(notesRepositoryProvider).saveNote(
                                noteId: existing?.id,
                                title: titleCtrl.text,
                                content: contentCtrl.text,
                                type: type,
                                checklistItems: items,
                                isPinned: isPinned,
                                colorHex: colorHex,
                                createdBy: existing?.createdBy ?? me.uid,
                                senderName: me.displayName,
                                partnerUid: me.partnerUid,
                                sendPush: sendPush,
                              );
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('Save Note'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    titleCtrl.dispose();
    contentCtrl.dispose();
    itemCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Note'),
      ),
      body: notesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Unable to load notes.')),
        data: (notes) {
          if (notes.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: GlassCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sticky_note_2_rounded,
                          size: 44, color: colors.secondary),
                      const SizedBox(height: 12),
                      Text(
                        'No Notes or Checklists Yet',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Works offline automatically — add shared bucket lists, '
                        'love notes, or date ideas anytime.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
            itemCount: notes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final note = notes[index];
              final accent = Color(note.colorHex);

              return GlassCard(
                onTap: () => _openEditor(context, ref, existing: note),
                padding: const EdgeInsets.all(16),
                borderRadius: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            note.title.isEmpty ? 'Untitled Note' : note.title,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (note.hasPendingWrites)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Tooltip(
                              message: 'Saved offline — syncing when online',
                              child: Icon(
                                Icons.cloud_upload_outlined,
                                size: 16,
                                color: colors.tertiary,
                              ),
                            ),
                          ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: note.isPinned ? 'Unpin' : 'Pin',
                          onPressed: () =>
                              ref.read(notesRepositoryProvider).togglePin(note),
                          icon: Icon(
                            note.isPinned
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            size: 18,
                            color: note.isPinned
                                ? accent
                                : colors.onSurfaceVariant,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Delete',
                          onPressed: () => ref
                              .read(notesRepositoryProvider)
                              .deleteNote(note.id),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: colors.error,
                          ),
                        ),
                      ],
                    ),
                    if (note.type == 'note' && note.content.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        note.content,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (note.type == 'checklist' &&
                        note.checklistItems.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      ...note.checklistItems.map(
                        (item) => InkWell(
                          onTap: () => ref
                              .read(notesRepositoryProvider)
                              .toggleChecklistItem(note, item.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(
                                  item.done
                                      ? Icons.check_box_rounded
                                      : Icons.check_box_outline_blank_rounded,
                                  size: 20,
                                  color: item.done
                                      ? accent
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.text,
                                    style: textTheme.bodyMedium?.copyWith(
                                      decoration: item.done
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: item.done
                                          ? colors.onSurfaceVariant
                                          : colors.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      DateFormat('MMM d, HH:mm').format(note.updatedAt),
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
