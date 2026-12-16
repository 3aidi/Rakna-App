// Edit-name dialog opened from the Profile header.
// Owns only the text field and save state; the actual write is
// the onSave callback (AuthRepository.updateDisplayName), and
// the saved name is returned to ProfileScreen as the dialog
// result so it can refresh the header and greeting.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../data/repositories/auth_repository.dart';

/// Dialog allowing the authenticated driver to update their full name.
/// One "Full Name" field, prefilled and autofocused. Save is
/// blocked while saving, the dialog cannot be dismissed mid-save
/// (barrier tap or back button), and a failed save keeps the
/// dialog open with the error under the field.
class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({
    super.key,
    required this.initialName,
    required this.onSave,
  });

  final String initialName;
  final Future<String> Function(String newName) onSave;

  /// Opens the dialog and returns the updated name on success, or `null` when
  /// dismissed.
  static Future<String?> show(
    BuildContext context, {
    required String initialName,
    required Future<String> Function(String newName) onSave,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          EditProfileDialog(initialName: initialName, onSave: onSave),
    );
  }

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

/// Form key for validation, the name controller, and the
/// saving/error state shown in the dialog.
class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Validates (name must be non-empty), saves the trimmed name
  /// through onSave, and closes returning the saved name. Errors
  /// stay in the dialog so the driver can fix and retry.
  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final updatedName = await widget.onSave(_nameController.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop(updatedName);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Could not update your name right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(
          'Edit Profile',
          style: Theme.of(context).dialogTheme.titleTextStyle?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                enabled: !_isSaving,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'Enter your full name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Please enter your full name';
                  }
                  return null;
                },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  style: textTheme.bodySmall?.copyWith(color: colors.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
