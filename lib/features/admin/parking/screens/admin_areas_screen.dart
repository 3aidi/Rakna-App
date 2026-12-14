import 'dart:async';

import 'package:data_table_2/data_table_2.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../widgets/reservation_table_cells.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../widgets/admin_icon_rail.dart';
import '../../widgets/admin_shell_scaffold.dart';
import '../widgets/area_form_dialog.dart';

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
  int? _sortColumnIndex;
  bool _sortAscending = true;
  bool _isLoading = true;
  String? _errorMessage;
  String? _deletingAreaId;
  StreamSubscription<List<AreaModel>>? _areasSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAreas());
  }

  String? get _adminUid => FirebaseAuth.instance.currentUser?.uid;

  /// (Re)subscribes to the realtime areas stream (B5). Refresh/retry
  /// call this again; previous listener cancelled first, [dispose]
  /// cancels the active one. Add/edit/delete update via the stream.
  Future<void> _loadAreas() async {
    await _areasSubscription?.cancel();
    _areasSubscription = null;
    if (!mounted) return;
    setState(() {
      _isLoading = _areas.isEmpty;
      _errorMessage = null;
    });
    _areasSubscription = widget.adminAreaRepository.watchAllAreas().listen(
      (areas) {
        if (!mounted) return;
        setState(() {
          _areas = areas;
          _isLoading = false;
          _errorMessage = null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _errorMessage = error is AreaRepositoryException
              ? error.message
              : AppStrings.loadParkingAreasFailed;
          _isLoading = false;
        });
      },
    );
  }

  @override
  void dispose() {
    _areasSubscription?.cancel();
    super.dispose();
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
    }
  }

  Future<void> _handleDeleteArea(AreaModel area) async {
    final areaId = area.id;
    if (areaId == null || areaId.trim().isEmpty || _deletingAreaId != null) {
      return;
    }

    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Parking Area?',
      message:
          'Are you sure you want to delete "${area.name}" and all of its spaces? This action cannot be undone.',
      confirmLabel: 'Delete',
    );

    if (!confirmed || !mounted) return;

    setState(() => _deletingAreaId = areaId);
    try {
      await widget.adminAreaRepository.deleteArea(areaId);
      if (!mounted) return;
      setState(() => _deletingAreaId = null);
      showToast(context, 'Parking area deleted.', ToastType.success);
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
            _buildToolbar(),
            if (!_isLoading && _errorMessage == null && _areas.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSummaryStrip(),
            ],
            const SizedBox(height: 16),
            _buildBody(),
          ],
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

  Widget _buildBody() {
    if (_isLoading) {
      return _buildSkeletonTable();
    }

    if (_errorMessage != null) {
      return _buildMessageCard(
        child: StatusErrorView(message: _errorMessage!, onRetry: _loadAreas),
      );
    }

    if (_areas.isEmpty) {
      return _buildMessageCard(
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

    final sortedAreas = List<AreaModel>.of(_areas);
    final sortColumn = _sortColumnIndex;
    if (sortColumn != null) {
      sortedAreas.sort((a, b) {
        final result = switch (sortColumn) {
          0 => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          1 => a.address.toLowerCase().compareTo(b.address.toLowerCase()),
          2 => a.hourlyRateMinorUnits.compareTo(b.hourlyRateMinorUnits),
          3 => a.totalSpaces.compareTo(b.totalSpaces),
          _ => a.status.name.compareTo(b.status.name),
        };
        return _sortAscending ? result : -result;
      });
    }
    void onSort(int columnIndex, bool ascending) {
      setState(() {
        _sortColumnIndex = columnIndex;
        _sortAscending = ascending;
      });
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
          // DataTable2 needs bounded height (screen scrolls vertically).
          SizedBox(
            height: (44.0 + sortedAreas.length * 64.0).clamp(200.0, 640.0),
            child: DataTable2(
              columnSpacing: 12,
              horizontalMargin: 20,
              minWidth: 900,
              headingRowHeight: 44,
              dataRowHeight: 64,
              dividerThickness: 1,
              showCheckboxColumn: false,
              headingRowColor: const WidgetStatePropertyAll<Color>(
                AppColors.surfaceLight,
              ),
              headingTextStyle: adminTableHeaderStyle,
              sortColumnIndex: _sortColumnIndex,
              sortAscending: _sortAscending,
              columns: [
                DataColumn2(
                  label: const Text('NAME'),
                  size: ColumnSize.L,
                  onSort: onSort,
                ),
                DataColumn2(
                  label: const Text('ADDRESS'),
                  size: ColumnSize.L,
                  onSort: onSort,
                ),
                DataColumn2(
                  label: const Text('HOURLY RATE'),
                  size: ColumnSize.M,
                  numeric: true,
                  onSort: onSort,
                ),
                DataColumn2(
                  label: const Text('SPACES'),
                  size: ColumnSize.S,
                  numeric: true,
                  onSort: onSort,
                ),
                DataColumn2(
                  label: const Text('STATUS'),
                  size: ColumnSize.M,
                  onSort: onSort,
                ),
                const DataColumn2(label: Text('ACTIONS'), size: ColumnSize.L),
              ],
              rows: [
                for (final area in sortedAreas)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          area.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          area.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${BookingUtils.formatEgp(area.hourlyRateMinorUnits)} / hr',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      DataCell(
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${area.totalSpaces}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                      DataCell(_buildStatusPill(area)),
                      DataCell(_buildRowActions(area)),
                    ],
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Container(
            color: AppColors.surfaceLight,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text(
              'Showing ${_areas.length} of ${_areas.length} '
              '${_areas.length == 1 ? 'area' : 'areas'}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip() {
    final totalSpaces = _areas.fold<int>(0, (s, a) => s + a.totalSpaces);
    final avgMinor = _areas.isEmpty
        ? 0
        : (_areas.fold<int>(0, (s, a) => s + a.hourlyRateMinorUnits) /
                  _areas.length)
              .round();
    return Row(
      children: [
        Expanded(
          child: _SummaryStatCard(
            label: 'Total Areas',
            value: '${_areas.length}',
            icon: LucideIcons300.mapPin,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _SummaryStatCard(
            label: 'Total Capacity',
            value: '$totalSpaces spaces',
            icon: LucideIcons300.car,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _SummaryStatCard(
            label: 'Avg Hourly Rate',
            value: '${BookingUtils.formatEgp(avgMinor)} / hr',
            icon: LucideIcons300.banknote,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusPill(AreaModel area) {
    final isActive = area.status == ParkingAreaStatus.active;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? AppColors.successSoft : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          isActive ? 'Active' : 'Inactive',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? AppColors.success : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildRowActions(AreaModel area) {
    final isDeleting = _deletingAreaId != null && _deletingAreaId == area.id;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton.icon(
          onPressed: isDeleting ? null : () => _handleEditArea(area),
          icon: const Icon(LucideIcons300.pencil, size: 14),
          label: const Text('Edit'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton.icon(
          onPressed: isDeleting ? null : () => _handleDeleteArea(area),
          icon: isDeleting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.danger,
                  ),
                )
              : const Icon(
                  LucideIcons300.trash2,
                  size: 15,
                  color: AppColors.danger,
                ),
          label: const Text(
            'Delete',
            style: TextStyle(color: AppColors.danger),
          ),
          style: TextButton.styleFrom(
            backgroundColor: AppColors.dangerSoft,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonTable() {
    return _buildMessageCard(
      child: Skeletonizer(
        enabled: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < 5; i++) ...[
              if (i > 0)
                const Divider(height: 1),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        'Parking area name',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(flex: 3, child: Text('Street address, City')),
                    Expanded(flex: 2, child: Text('EGP 60 / hr')),
                    Expanded(flex: 1, child: Text('24')),
                    Expanded(flex: 2, child: Text('Active')),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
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

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

