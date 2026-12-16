// Create/edit dialog for a parking area: name, address, map-picked
// location, hourly rate, and (on create only) number of spaces.
// The dialog validates and collects values; saving is injected as a
// callback, so the same form serves create and edit unchanged.
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/map_constants.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';
import 'area_location_picker.dart';

/// Plain values handed to the save callback once validation passes.
/// [hourlyRateEgp] is in pounds as typed; the repository converts it to
/// stored minor units. [numberOfSpaces] is set only when creating.
///
/// Validated form values submitted from [AreaFormDialog].
class AreaFormValues {
  const AreaFormValues({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.hourlyRateEgp,
    this.numberOfSpaces,
  });

  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double hourlyRateEgp;
  final int? numberOfSpaces;
}

/// Whether this is create or edit is decided by [existingArea]: present
/// means edit (pre-filled, no space-count field), absent means create.
///
/// Dialog for creating or editing a parking area in the Admin Web Dashboard.
class AreaFormDialog extends StatefulWidget {
  const AreaFormDialog({super.key, this.existingArea, required this.onSubmit});

  final AreaModel? existingArea;
  final Future<void> Function(AreaFormValues values) onSubmit;

  /// The barrier is not dismissible, so a stray click outside cannot
  /// discard a half-filled form; Cancel or the close button exits.
  ///
  /// Opens the dialog and returns `true` when the area is saved successfully.
  static Future<bool?> show(
    BuildContext context, {
    AreaModel? existingArea,
    required Future<void> Function(AreaFormValues values) onSubmit,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          AreaFormDialog(existingArea: existingArea, onSubmit: onSubmit),
    );
  }

  /// Wires the form to the repository: spaces are auto-numbered A01, A02,
  /// ... and written with the area in one batch, so an area never exists
  /// half-created without its spaces (or vice versa).
  ///
  /// Opens the dialog to atomically create a new parking area and its initial
  /// numbered spaces (`A01`..`Ann`), returning `true` when saved.
  static Future<bool?> showCreate(
    BuildContext context, {
    required AdminAreaRepository adminAreaRepository,
    required String ownerAdminId,
  }) {
    return show(
      context,
      onSubmit: (values) {
        final spaceCount = values.numberOfSpaces ?? 0;
        final spaceNumbers = List<String>.generate(
          spaceCount,
          (index) => 'A${(index + 1).toString().padLeft(2, '0')}',
          growable: false,
        );
        return adminAreaRepository.createArea(
          name: values.name,
          address: values.address,
          latitude: values.latitude,
          longitude: values.longitude,
          hourlyRateEgp: values.hourlyRateEgp,
          ownerAdminId: ownerAdminId,
          initialSpaceNumbers: spaceNumbers,
        );
      },
    );
  }

  @override
  State<AreaFormDialog> createState() => _AreaFormDialogState();
}

/// Form state: one controller per field plus the map picker. The text
/// fields are the single source of truth for location (see [_mapPoint]).
class _AreaFormDialogState extends State<AreaFormDialog> {
  // New areas default to 20 spaces, capped at 100 by the form, well
  // inside the repository's atomic-batch limit for area plus spaces.
  static const int _defaultSpaceCount = 20;
  static const int _maxSpaceCount = 100;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _hourlyRateController;
  late final TextEditingController _spaceCountController;
  late final MapController _pickerMapController;
  late final LatLng _initialMapCenter;

  bool _isSaving = false;
  String? _errorMessage;

  /// Edit mode hides the space-count field and relabels the actions.
  bool get _isEditing => widget.existingArea != null;

  @override
  /// Pre-fills every field from the existing area when editing, and
  /// centers the picker map on it; creating starts blank, centered on
  /// the default Egypt view with no pin placed yet.
  void initState() {
    super.initState();
    final area = widget.existingArea;
    _nameController = TextEditingController(text: area?.name ?? '');
    _addressController = TextEditingController(text: area?.address ?? '');
    _latitudeController = TextEditingController(
      text: area != null ? area.latitude.toString() : '',
    );
    _longitudeController = TextEditingController(
      text: area != null ? area.longitude.toString() : '',
    );
    _hourlyRateController = TextEditingController(
      text: area != null ? _formatInitialEgp(area.hourlyRateMinorUnits) : '',
    );
    _spaceCountController = TextEditingController(
      text: _defaultSpaceCount.toString(),
    );
    _pickerMapController = MapController();
    _initialMapCenter = area != null
        ? LatLng(area.latitude, area.longitude)
        : MapConstants.defaultEgyptCenter;
  }

  /// Stored minor units back to editable EGP text: whole pounds stay
  /// clean ("20"), fractions keep two decimals ("20.50").
  String _formatInitialEgp(int minorUnits) {
    if (minorUnits % 100 == 0) {
      return (minorUnits ~/ 100).toString();
    }
    return (minorUnits / 100).toStringAsFixed(2);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _hourlyRateController.dispose();
    _spaceCountController.dispose();
    _pickerMapController.dispose();
    super.dispose();
  }

  /// The pin position, derived live from the latitude/longitude fields.
  ///
  /// This is the two-way sync: typing valid coordinates moves the pin,
  /// and tapping the map writes the fields (see [_handleMapTap]). While
  /// the text is empty, unparsable, or out of range there is no pin,
  /// and the picker shows its "No pin placed yet" badge instead.
  LatLng? get _mapPoint {
    final lat = double.tryParse(_latitudeController.text.trim());
    final lng = double.tryParse(_longitudeController.text.trim());
    if (lat == null ||
        lng == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180) {
      return null;
    }
    return LatLng(lat, lng);
  }

  /// Map tap writes the tapped coordinates into the fields at 6 decimal
  /// places (~0.1 m precision); the pin then follows via [_mapPoint].
  /// Ignored while saving so the location cannot change mid-submit.
  void _handleMapTap(TapPosition _, LatLng point) {
    if (_isSaving) return;
    setState(() {
      _latitudeController.text = point.latitude.toStringAsFixed(6);
      _longitudeController.text = point.longitude.toStringAsFixed(6);
    });
  }

  /// Validates, packages the values, and runs the injected save.
  ///
  /// Parsing here is safe because the validators already guaranteed
  /// numeric, in-range input. Success pops `true` (callers toast and
  /// reload); failure keeps the dialog open with the error shown inline
  /// so the admin can fix and retry without retyping everything.
  Future<void> _handleSubmit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final values = AreaFormValues(
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      latitude: double.parse(_latitudeController.text.trim()),
      longitude: double.parse(_longitudeController.text.trim()),
      hourlyRateEgp: double.parse(_hourlyRateController.text.trim()),
      numberOfSpaces: _isEditing
          ? null
          : int.parse(_spaceCountController.text.trim()),
    );

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(values);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AreaRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.message;
      });
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage =
            e.message?.toString() ?? 'Please check the entered area details.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Could not save parking area right now.';
      });
    }
  }

  /// Non-empty check for name and address; returns the error text or null.
  String? _validateRequired(String? value, String label) {
    if ((value?.trim() ?? '').isEmpty) {
      return 'Please enter $label';
    }
    return null;
  }

  /// Coordinate check shared by latitude (-90..90) and longitude
  /// (-180..180): required, numeric, finite, and inside the valid range.
  String? _validateCoordinate(
    String? value, {
    required String label,
    required double min,
    required double max,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Enter $label';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite || parsed < min || parsed > max) {
      return 'Must be between ${min.toInt()} and ${max.toInt()}';
    }
    return null;
  }

  /// Hourly rate must be a positive EGP amount; zero or negative rates
  /// would make bookings free or nonsensical, so they are rejected.
  String? _validateHourlyRate(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter hourly rate in EGP';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return 'Hourly rate must be a positive EGP amount';
    }
    return null;
  }

  /// Space count (create only) must be a whole number from 1 to the cap.
  String? _validateSpaceCount(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter number of spaces';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1 || parsed > _maxSpaceCount) {
      return 'Must be between 1 and $_maxSpaceCount';
    }
    return null;
  }

  /// One shared field style so every input in the dialog looks identical.
  InputDecoration _fieldDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppColors.surfaceLight,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // While saving, back/close is blocked and inputs disable, so the
    // dialog cannot be dismissed halfway through the Firestore write.
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Row(
          children: [
            Expanded(
              child: Text(
                _isEditing ? 'Edit Parking Area' : 'Add Parking Area',
                style: textTheme.titleLarge,
              ),
            ),
            IconButton(
              onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
              icon: const Icon(LucideIcons300.x, size: 18),
              tooltip: 'Close',
            ),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    enabled: !_isSaving,
                    textInputAction: TextInputAction.next,
                    decoration: _fieldDecoration(
                      'Area Name',
                      hint: 'e.g. El Tur Downtown',
                    ),
                    validator: (v) => _validateRequired(v, 'the area name'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _addressController,
                    enabled: !_isSaving,
                    textInputAction: TextInputAction.next,
                    decoration: _fieldDecoration(
                      'Address',
                      hint: 'e.g. Corniche Road, El Tur',
                    ),
                    validator: (v) => _validateRequired(v, 'the address'),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(
                        LucideIcons300.mapPin,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Location *',
                        style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: colors.onSurfaceVariant),
                      ),
                      Spacer(),
                      Text(
                        'Click the map to place a pin',
                        style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AreaLocationPicker(
                    mapController: _pickerMapController,
                    initialCenter: _initialMapCenter,
                    point: _mapPoint,
                    onTap: _handleMapTap,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latitudeController,
                          enabled: !_isSaving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          textInputAction: TextInputAction.next,
                          decoration: _fieldDecoration(
                            'Latitude',
                            hint: 'e.g. 28.2364',
                          ),
                          validator: (v) => _validateCoordinate(
                            v,
                            label: 'latitude',
                            min: -90,
                            max: 90,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _longitudeController,
                          enabled: !_isSaving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          textInputAction: TextInputAction.next,
                          decoration: _fieldDecoration(
                            'Longitude',
                            hint: 'e.g. 33.6254',
                          ),
                          validator: (v) => _validateCoordinate(
                            v,
                            label: 'longitude',
                            min: -180,
                            max: 180,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _hourlyRateController,
                          enabled: !_isSaving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: _isEditing
                              ? TextInputAction.done
                              : TextInputAction.next,
                          onFieldSubmitted:
                              _isEditing ? (_) => _handleSubmit() : null,
                          decoration: _fieldDecoration(
                            'Hourly Rate (EGP) *',
                            hint: 'e.g. 20',
                          ),
                          validator: _validateHourlyRate,
                        ),
                      ),
                      // Space count exists only at creation; editing an
                      // area never adds or removes its spaces.
                      if (!_isEditing) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _spaceCountController,
                            enabled: !_isSaving,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _handleSubmit(),
                            decoration: _fieldDecoration(
                              'Total Spaces *',
                              hint: 'e.g. 20',
                            ),
                            validator: _validateSpaceCount,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.dangerBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 18,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500, color: colors.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _isSaving ? null : _handleSubmit,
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
                : Text(_isEditing ? 'Save Changes' : 'Create Area'),
          ),
        ],
      ),
    );
  }
}
