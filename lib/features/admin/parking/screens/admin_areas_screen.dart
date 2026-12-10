import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../widgets/area_form_dialog.dart';

/// Admin web screen for viewing, adding, editing, and deleting parking areas.
class AdminAreasScreen extends StatefulWidget {
  const AdminAreasScreen({
    super.key,
    required this.authRepository,
    required this.adminAreaRepository,
  });

  final AuthRepository authRepository;
  final AdminAreaRepository adminAreaRepository;

  @override
  State<AdminAreasScreen> createState() => _AdminAreasScreenState();
}

class _AdminAreasScreenState extends State<AdminAreasScreen> {
  List<AreaModel> _areas = const <AreaModel>[];
  bool _isLoading = true;
  String? _errorMessage;
  String? _deletingAreaId;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAreas());
  }

  String? get _adminEmail {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.email;
  }

  String? get _adminUid {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<void> _loadAreas() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final fetched = await widget.adminAreaRepository.getAllAreas();
      if (!mounted) return;
      setState(() {
        _areas = fetched;
        _isLoading = false;
      });
    } on AreaRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = AppStrings.loadParkingAreasFailed;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleAddArea() async {
    final ownerUid = _adminUid;
    if (ownerUid == null || ownerUid.trim().isEmpty) {
      _showSnackBar('Please sign in again to add a parking area.');
      return;
    }

    final saved = await AreaFormDialog.show(
      context,
      onSubmit: (values) async {
        await widget.adminAreaRepository.createArea(
          name: values.name,
          address: values.address,
          latitude: values.latitude,
          longitude: values.longitude,
          hourlyRateEgp: values.hourlyRateEgp,
          ownerAdminId: ownerUid,
        );
      },
    );

    if (saved == true && mounted) {
      _showSnackBar('Parking area created.');
      await _loadAreas();
    }
  }

  Future<void> _handleEditArea(AreaModel area) async {
    final areaId = area.id;
    if (areaId == null || areaId.trim().isEmpty) {
      _showSnackBar('Parking area identifier is missing.');
      return;
    }

    final saved = await AreaFormDialog.show(
      context,
      existingArea: area,
      onSubmit: (values) async {
        await widget.adminAreaRepository.updateArea(
          areaId: areaId,
          name: values.name,
          address: values.address,
          latitude: values.latitude,
          longitude: values.longitude,
          hourlyRateEgp: values.hourlyRateEgp,
        );
      },
    );

    if (saved == true && mounted) {
      _showSnackBar('Parking area updated.');
      await _loadAreas();
    }
  }

  Future<void> _handleDeleteArea(AreaModel area) async {
    final areaId = area.id;
    if (areaId == null || areaId.trim().isEmpty || _deletingAreaId != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Parking Area?'),
        content: Text(
          'Are you sure you want to delete "${area.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(
                color: Color(0xFFDC2626),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingAreaId = areaId);
    try {
      await widget.adminAreaRepository.deleteArea(areaId);
      if (!mounted) return;
      setState(() => _deletingAreaId = null);
      _showSnackBar('Parking area deleted.');
      await _loadAreas();
    } on AreaRepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _deletingAreaId = null);
      _showSnackBar(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deletingAreaId = null);
      _showSnackBar('Could not delete parking area right now.');
    }
  }

  Future<void> _handleLogOut() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await widget.authRepository.signOut();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      _showSnackBar(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      _showSnackBar('Unable to log out right now. Please try again.');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final email = _adminEmail;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Parking Areas',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (email != null && email.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  email,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton.icon(
              onPressed: _isLoggingOut ? null : _handleLogOut,
              icon: _isLoggingOut
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFDC2626),
                      ),
                    )
                  : const Icon(
                      Icons.logout,
                      size: 18,
                      color: Color(0xFFDC2626),
                    ),
              label: const Text(
                'Log Out',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.spacingLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildToolbar(),
                const SizedBox(height: 20),
                _buildBody(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    final subtitle = _isLoading
        ? 'Loading parking areas...'
        : '${_areas.length} ${_areas.length == 1 ? 'parking area' : 'parking areas'}';

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage Parking Areas',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _loadAreas,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Refresh'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _handleAddArea,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Parking Area'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildMessageCard(
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 14),
            Text(
              AppStrings.loadingParkingAreas,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildMessageCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: Color(0xFFDC2626)),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadAreas,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      );
    }

    if (_areas.isEmpty) {
      return _buildMessageCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_parking_outlined,
                size: 28,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No parking areas yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Add your first parking area to make it available in Rakna.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _handleAddArea,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Parking Area'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFF9FAFB),
                ),
                dataRowMinHeight: 56,
                dataRowMaxHeight: 72,
                columns: const [
                  DataColumn(
                    label: Text(
                      'Name',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Address',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Hourly Rate',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    numeric: true,
                    label: Text(
                      'Total Spaces',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Actions',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
                rows: _areas.map(_buildAreaRow).toList(growable: false),
              ),
            ),
          );
        },
      ),
    );
  }

  DataRow _buildAreaRow(AreaModel area) {
    final isDeleting = _deletingAreaId != null && _deletingAreaId == area.id;
    final rateLabel =
        '${BookingUtils.formatEgp(area.hourlyRateMinorUnits)} / hr';

    return DataRow(
      cells: [
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Text(
              area.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              area.address,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
        DataCell(
          Text(
            rateLabel,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
        DataCell(
          Text(
            '${area.totalSpaces}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton.icon(
                onPressed: isDeleting ? null : () => _handleEditArea(area),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
              ),
              const SizedBox(width: 4),
              TextButton.icon(
                onPressed: isDeleting ? null : () => _handleDeleteArea(area),
                icon: isDeleting
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFDC2626),
                        ),
                      )
                    : const Icon(
                        Icons.delete_outline,
                        size: 17,
                        color: Color(0xFFDC2626),
                      ),
                label: const Text(
                  'Delete',
                  style: TextStyle(color: Color(0xFFDC2626)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessageCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
