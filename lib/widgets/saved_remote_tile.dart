import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/saved_remote.dart';
import '../services/haptics_service.dart';
import '../services/remote_store.dart';
import 'device_category_ui.dart';

enum _Action { rename, delete }

/// A saved remote: tap to open it, hold or use the three dots to change it.
class SavedRemoteTile extends StatefulWidget {
  const SavedRemoteTile({
    super.key,
    required this.remote,
    required this.store,
    required this.haptics,
    required this.onTap,
  });

  final SavedRemote remote;
  final RemoteStore store;
  final HapticsService haptics;
  final VoidCallback onTap;

  @override
  State<SavedRemoteTile> createState() => _SavedRemoteTileState();
}

class _SavedRemoteTileState extends State<SavedRemoteTile> {
  final _menu = GlobalKey<PopupMenuButtonState<_Action>>();

  void _showMenu() {
    widget.haptics.tap();
    _menu.currentState?.showButtonMenu();
  }

  Future<void> _rename() async {
    final l10n = AppLocalizations.of(context);
    final remote = widget.remote;
    final shown = remote.displayName(l10n);
    final entered = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(name: shown),
    );
    if (entered == null) return;
    final name = entered.trim();
    // An unchanged default name keeps following the language.
    if (name == shown) return;
    await widget.store.rename(remote.id, name.isEmpty ? null : name);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final remote = widget.remote;
    final store = widget.store;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          l10n.deleteRemoteQuestion(remote.displayName(l10n)),
          style: const TextStyle(fontSize: 20, height: 1.4),
        ),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel, style: const TextStyle(fontSize: 18)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l10n.delete, style: const TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await store.remove(remote.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;

    PopupMenuItem<_Action> item(_Action action, IconData icon, String label) =>
        PopupMenuItem(
          value: action,
          height: 56,
          child: Row(
            spacing: 12,
            children: [
              Icon(icon),
              Flexible(
                child: Text(label, style: const TextStyle(fontSize: 18)),
              ),
            ],
          ),
        );

    return Card(
      child: ListTile(
        onTap: widget.onTap,
        onLongPress: _showMenu,
        minTileHeight: 72,
        contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
        leading: Icon(
          widget.remote.category.icon,
          size: 36,
          color: colors.primary,
        ),
        title: Text(
          widget.remote.displayName(l10n),
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: PopupMenuButton<_Action>(
          key: _menu,
          tooltip: l10n.options,
          iconColor: colors.onSurface,
          iconSize: 28,
          onSelected: (action) => switch (action) {
            _Action.rename => _rename(),
            _Action.delete => _delete(),
          },
          itemBuilder: (_) => [
            item(_Action.rename, Icons.edit, l10n.rename),
            item(_Action.delete, Icons.delete, l10n.delete),
          ],
        ),
      ),
    );
  }
}

/// Returns the entered name, or null when cancelled.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.name});

  final String name;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController.fromValue(
    TextEditingValue(
      text: widget.name,
      // Typing replaces the old name.
      selection: TextSelection(baseOffset: 0, extentOffset: widget.name.length),
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.rename),
      scrollable: true,
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        style: const TextStyle(fontSize: 20),
        decoration: InputDecoration(labelText: l10n.remoteName),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel, style: const TextStyle(fontSize: 18)),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(l10n.save, style: const TextStyle(fontSize: 18)),
        ),
      ],
    );
  }
}
