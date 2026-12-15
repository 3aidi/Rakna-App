import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../widgets/admin_icon_rail.dart';
import '../../widgets/admin_shell_scaffold.dart';
import '../widgets/admin_area_row.dart';
import '../widgets/area_form_dialog.dart';
import '../widgets/areas_summary_strip.dart';

/// Admin web screen for viewing, adding, and editing parking areas.
class AdminAreasScreen extends StatefulWidget {
  const AdminAreasScreen({
    super.key,
    required this.authRepository,
    required this.adminAreaRepository,
    required this.onOpenDashboard,
    required this.onOpenReservations,
  });

  final AuthRepository authRepository;
  final AdminAreaRepository adminAreaRepository;
  final VoidCallback onOpenDashboard;
  final VoidCallback onOpenReservations;

  @override
  State<AdminAreasScreen> createState() => _AdminAreasScreenState();
}

class _AdminAreasScreenState extends State<AdminAreasScreen> {
  List<AreaModel> _areas = const <AreaModel>[];
  bool _isLoading = true;
  String? _errorMessage;
  String? _deletingAreaId;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAreas());
  }

  String? get _adminUid => FirebaseAuth.instance.currentUser?.uid;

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
      showToast(
        context,
        'Please sign in again to add a parking area.',
        ToastType.error,
      );
      return;
    }

    final saved = await AreaFormDialog.showCreate(
      context,
      adminAreaRepository: widget.adminAreaRepository,
      ownerAdminId: ownerUid,
    );

    if (saved == true && mounted) {
      showToast(context, 'Parking area created.', ToastType.success);
      await _loadAreas();
    }
  }

  Future<void> _handleEditArea(AreaModel area) async {
    final areaId = area.id;
    if (areaId == null || areaId.trim().isEmpty) {
      showToast(
        context,
        'Parking area identifier is missing.',
        ToastType.error,
      );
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
      showToast(context, 'Parking area updated.', ToastType.success);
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
          'Are you sure you want to delete "${area.name}" and all of its spaces? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Delete',
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                    color: Theme.of(dialogContext).colorScheme.error,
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
      showToast(context, 'Parking area deleted.', ToastType.success);
      await _loadAreas();
    } on AreaRepositoryException catch (e) {
      if (!mounted) return;
      setState(() => _deletingAreaId = null);
      showToast(context, e.message, ToastType.error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deletingAreaId = null);
      showToast(
        context,
        'Could not delete parking area right now.',
        ToastType.error,
      );
    }
  }

  void _handleNavSectionSelected(AdminNavSection section) {
    switch (section) {
      case AdminNavSection.dashboard:
        widget.onOpenDashboard();
      case AdminNavSection.areas:
        return;
      case AdminNavSection.reservations:
        widget.onOpenReservations();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShellScaffold(
      activeSection: AdminNavSection.areas,
      authRepository: widget.authRepository,
      onSectionSelected: _handleNavSectionSelected,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildToolbar(context),
            if (!_isLoading && _errorMessage == null && _areas.isNotEmpty) ...[
              const SizedBox(height: 16),
              AreasSummaryStrip(areas: _areas),
            ],
            const SizedBox(height: 16),
            _buildBody(context),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
            Text(
              'Manage Parking Areas',
              style: textTheme.headlineMedium,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, color: colors.onSurfaceVariant),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _loadAreas,
              icon: const Icon(LucideIcons300.refreshCw, size: 16),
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
              icon: const Icon(LucideIcons300.plus, size: 17),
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

  Widget _buildBody(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    if (_isLoading) {
      return _buildMessageCard(context, 
        child: const StatusLoadingView(message: AppStrings.loadingParkingAreas),
      );
    }

    if (_errorMessage != null) {
      return _buildMessageCard(context, 
        child: StatusErrorView(message: _errorMessage!, onRetry: _loadAreas),
      );
    }

    if (_areas.isEmpty) {
      return _buildMessageCard(context, 
        child: StatusEmptyView(
          icon: Icons.local_parking_outlined,
          iconContainerSize: 56,
          iconSize: 28,
          title: 'No parking areas yet',
          subtitle:
              'Add your first parking area to make it available in Rakna.',
          actionLabel: 'Add Parking Area',
          actionIcon: Icons.add,
          onAction: _handleAddArea,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.surfaceLight,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: const Row(
              children: [
                Expanded(flex: 4, child: _AreaHeaderCell('NAME')),
                SizedBox(width: 12),
                Expanded(flex: 4, child: _AreaHeaderCell('ADDRESS')),
                SizedBox(width: 12),
                Expanded(flex: 3, child: _AreaHeaderCell('HOURLY RATE')),
                SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _AreaHeaderCell('SPACES'),
                  ),
                ),
                SizedBox(width: 24),
                Expanded(flex: 3, child: _AreaHeaderCell('STATUS')),
                SizedBox(width: 12),
                Expanded(
                  flex: 5,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _AreaHeaderCell('ACTIONS'),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),
          for (var i = 0; i < _areas.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.cardBorder),
            AdminAreaRow(
              area: _areas[i],
              isDeleting: _deletingAreaId != null &&
                  _deletingAreaId == _areas[i].id,
              onEdit: () => _handleEditArea(_areas[i]),
              onDelete: () => _handleDeleteArea(_areas[i]),
            ),
          ],
          const Divider(height: 1, color: AppColors.cardBorder),
          Container(
            color: AppColors.surfaceLight,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text(
              'Showing ${_areas.length} of ${_areas.length} '
              '${_areas.length == 1 ? 'area' : 'areas'}',
              style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard(BuildContext context, {required Widget child}) {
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

class _AreaHeaderCell extends StatelessWidget {
  const _AreaHeaderCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Text(
      text,
      style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant, letterSpacing: 0.4),
    );
  }
}
