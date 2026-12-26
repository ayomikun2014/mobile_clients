import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../models/artisan_model.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/admin_drawer.dart';
import '../../widgets/admin_guard.dart';
import '../../widgets/status_badge.dart';

class ManageArtisansScreen extends StatefulWidget {
  const ManageArtisansScreen({super.key});

  @override
  State<ManageArtisansScreen> createState() => _ManageArtisansScreenState();
}

class _ManageArtisansScreenState extends State<ManageArtisansScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().listenArtisans();
    });
  }

  List<ArtisanModel> _filtered(List<ArtisanModel> artisans) {
    switch (_filter) {
      case AppConstants.artisanPending:
        return artisans.where((a) => a.isPending).toList();
      case AppConstants.artisanApproved:
        return artisans.where((a) => a.isApproved).toList();
      case AppConstants.artisanSuspended:
        return artisans.where((a) => a.isSuspended).toList();
      default:
        return artisans;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Builder(
        builder: (context) {
          final admin = context.watch<AdminProvider>();
          final artisans = _filtered(admin.artisans);

          return Scaffold(
            appBar: AppBar(title: const Text('Manage Artisans')),
            drawer: const AdminDrawer(selected: AppRoutes.manageArtisans),
            body: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      FilterChip(
                        label: Text(
                          'All',
                          style: TextStyle(
                            color: _filter == 'all'
                                ? Colors.white
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: _filter == 'all',
                        onSelected: (_) => setState(() => _filter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(
                          'Pending',
                          style: TextStyle(
                            color: _filter == AppConstants.artisanPending
                                ? Colors.white
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: _filter == AppConstants.artisanPending,
                        onSelected: (_) => setState(
                          () => _filter = AppConstants.artisanPending,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(
                          'Approved',
                          style: TextStyle(
                            color: _filter == AppConstants.artisanApproved
                                ? Colors.white
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: _filter == AppConstants.artisanApproved,
                        onSelected: (_) => setState(
                          () => _filter = AppConstants.artisanApproved,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(
                          'Suspended',
                          style: TextStyle(
                            color: _filter == AppConstants.artisanSuspended
                                ? Colors.white
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: _filter == AppConstants.artisanSuspended,
                        onSelected: (_) => setState(
                          () => _filter = AppConstants.artisanSuspended,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: admin.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: () => admin.loadArtisans(),
                          child: artisans.isEmpty
                              ? ListView(
                                  children: const [
                                    SizedBox(
                                      height: 120,
                                      child: Center(
                                        child: Text('No artisans found'),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: artisans.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final artisan = artisans[index];
                                    return Card(
                                      child: ListTile(
                                        title: Text(artisan.businessName),
                                        subtitle: Text(
                                          '${artisan.trade} · ${artisan.email}',
                                        ),
                                        trailing: StatusBadge(
                                          status: artisan.status,
                                          compact: true,
                                        ),
                                        onTap: () =>
                                            _showProfile(context, artisan),
                                        onLongPress: () =>
                                            _showActions(context, artisan),
                                      ),
                                    );
                                  },
                                ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showProfile(BuildContext context, ArtisanModel artisan) {
    Helpers.showAppBottomSheet(
      context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              artisan.businessName,
              style: Theme.of(ctx).textTheme.headlineSmall,
            ),
            Text(artisan.trade),
            const SizedBox(height: 8),
            Text(artisan.serviceDescription),
            const SizedBox(height: 8),
            Text('Phone: ${artisan.phone}'),
            Text('Areas: ${artisan.operatingAreas.join(', ')}'),
            Text('Experience: ${artisan.yearsOfExperience} yrs'),
            Text('Price: ${artisan.priceRangeLabel}'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _showActions(context, artisan);
              },
              child: const Text('Moderation Actions'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showActions(BuildContext context, ArtisanModel artisan) async {
    final action = await Helpers.showAppBottomSheet<String>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (artisan.isPending)
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: const Text('Approve'),
              onTap: () => Navigator.pop(ctx, 'approve'),
            ),
          if (!artisan.isSuspended)
            ListTile(
              leading: Icon(Icons.block, color: AppColors.error),
              title: const Text('Suspend'),
              onTap: () => Navigator.pop(ctx, 'suspend'),
            ),
          if (artisan.isSuspended)
            ListTile(
              leading: Icon(
                Icons.check_circle_outline,
                color: AppColors.success,
              ),
              title: const Text('Activate'),
              onTap: () => Navigator.pop(ctx, 'activate'),
            ),
          if (artisan.isPending)
            ListTile(
              leading: Icon(Icons.cancel_outlined, color: AppColors.error),
              title: const Text('Reject'),
              onTap: () => Navigator.pop(ctx, 'reject'),
            ),
        ],
      ),
    );

    if (action == null || !context.mounted) return;
    final auth = context.read<AuthProvider>();
    final admin = context.read<AdminProvider>();
    bool ok = false;

    switch (action) {
      case 'approve':
        ok = await admin.approveArtisan(
          artisan.uid,
          adminId: auth.user!.uid,
          adminName: auth.user!.fullName,
        );
      case 'reject':
        ok = await admin.rejectArtisan(
          artisan.uid,
          adminId: auth.user!.uid,
          adminName: auth.user!.fullName,
        );
      case 'suspend':
        ok = await admin.suspendArtisan(
          artisan.uid,
          adminId: auth.user!.uid,
          adminName: auth.user!.fullName,
        );
      case 'activate':
        ok = await admin.activateUser(
          artisan.uid,
          adminId: auth.user!.uid,
          adminName: auth.user!.fullName,
        );
    }

    if (context.mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Updated' : admin.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
      await admin.loadArtisans();
    }
  }
}
