import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/map_constants.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';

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

/// Dialog for creating or editing a parking area in the Admin Web Dashboard.
class AreaFormDialog extends StatefulWidget {
  const AreaFormDialog({super.key, this.existingArea, required this.onSubmit});

  final AreaModel? existingArea;
  final Future<void> Function(AreaFormValues values) onSubmit;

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

class _AreaFormDialogState extends State<AreaFormDialog> {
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

  bool get _isEditing => widget.existingArea != null;

  @override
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

  void _handleMapTap(TapPosition _, LatLng point) {
    if (_isSaving) return;
    setState(() {
      _latitudeController.text = point.latitude.toStringAsFixed(6);
      _longitudeController.text = point.longitude.toStringAsFixed(6);
    });
  }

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

  String? _validateRequired(String? value, String label) {
    if ((value?.trim() ?? '').isEmpty) {
      return 'Please enter $label';
    }
    return null;
  }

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

  void _zoomPicker(double delta) {
    final camera = _pickerMapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(
      MapConstants.minZoom,
      MapConstants.maxZoom,
    );
    _pickerMapController.move(camera.center, nextZoom);
  }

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
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Row(
          children: [
            Expanded(
              child: Text(
                _isEditing ? 'Edit Parking Area' : 'Add Parking Area',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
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
                  const Row(
                    children: [
                      Icon(
                        LucideIcons300.mapPin,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Location *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Spacer(),
                      Text(
                        'Click the map to place a pin',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(1),
                      child: RepaintBoundary(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: SizedBox(
                            height: 220,
                            child: Stack(
                              children: [
                                FlutterMap(
                                  mapController: _pickerMapController,
                                  options: MapOptions(
                                    initialCenter: _initialMapCenter,
                                    initialZoom: MapConstants.defaultZoom,
                                    minZoom: MapConstants.minZoom,
                                    maxZoom: MapConstants.maxZoom,
                                    interactionOptions:
                                        const InteractionOptions(
                                      flags: InteractiveFlag.all &
                                          ~InteractiveFlag.rotate,
                                    ),
                                    onTap: _handleMapTap,
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate: MapConstants.osmTileUrl,
                                      userAgentPackageName: MapConstants
                                          .tileUserAgentPackageName,
                                      tileDisplay:
                                          const TileDisplay.instantaneous(),
                                    ),
                                    if (_mapPoint != null)
                                      MarkerLayer(
                                        markers: [
                                          Marker(
                                            point: _mapPoint!,
                                            width: 40,
                                            height: 40,
                                            child: const Icon(
                                              Icons.location_pin,
                                              size: 40,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                if (_mapPoint == null)
                                  Positioned(
                                    left: 10,
                                    top: 10,
                                    child: IgnorePointer(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.92,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        child: const Text(
                                          'No pin placed yet',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  right: 10,
                                  top: 10,
                                  child: Column(
                                    children: [
                                      _MapZoomButton(
                                        icon: LucideIcons300.plus,
                                        onTap: () => _zoomPicker(1),
                                      ),
                                      const SizedBox(height: 4),
                                      _MapZoomButton(
                                        icon: LucideIcons300.minus,
                                        onTap: () => _zoomPicker(-1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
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
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.danger,
                                fontWeight: FontWeight.w500,
                              ),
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

class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 15, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
