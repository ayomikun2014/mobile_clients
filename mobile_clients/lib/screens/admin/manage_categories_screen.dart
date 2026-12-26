import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/category_model.dart';
import '../../providers/admin_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/helpers.dart';
import '../../widgets/admin_drawer.dart';
import '../../widgets/admin_guard.dart';
import '../../widgets/custom_text_field.dart';

class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminProvider>().loadCategories();
    });
  }

  Future<void> _seedDefaults() async {
    final admin = context.read<AdminProvider>();
    final ok = await admin.seedCategories();
    if (mounted)
      Helpers.showSnack(
        context,
        ok ? 'Default categories seeded' : admin.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
  }

  Future<void> _showEditor([CategoryModel? existing]) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final iconController = TextEditingController(
      text: existing?.icon ?? 'handyman',
    );
    final descController = TextEditingController(
      text: existing?.description ?? '',
    );
    var isActive = existing?.isActive ?? true;

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Category' : 'Edit Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(controller: nameController, label: 'Name'),
                const SizedBox(height: 8),
                CustomTextField(controller: iconController, label: 'Icon key'),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: descController,
                  label: 'Description',
                  maxLines: 2,
                ),
                SwitchListTile(
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: (v) => setDialogState(() => isActive = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (save != true || nameController.text.trim().isEmpty || !mounted) {
      nameController.dispose();
      iconController.dispose();
      descController.dispose();
      return;
    }

    final admin = context.read<AdminProvider>();
    bool ok;
    if (existing == null) {
      ok = await admin.createCategory(
        CategoryModel(
          id: const Uuid().v4(),
          name: nameController.text.trim(),
          icon: iconController.text.trim(),
          description: descController.text.trim(),
          isActive: isActive,
          createdAt: DateTime.now(),
        ),
      );
    } else {
      ok = await admin.updateCategory(existing.id, {
        'name': nameController.text.trim(),
        'icon': iconController.text.trim(),
        'description': descController.text.trim(),
        'isActive': isActive,
      });
    }

    nameController.dispose();
    iconController.dispose();
    descController.dispose();

    if (mounted)
      Helpers.showSnack(
        context,
        ok ? 'Saved' : admin.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
  }

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: Builder(
        builder: (context) {
          final admin = context.watch<AdminProvider>();

          return Scaffold(
            appBar: AppBar(
              title: const Text('Categories'),
              actions: [
                TextButton(
                  onPressed: _seedDefaults,
                  child: const Text('Seed Defaults'),
                ),
                IconButton(
                  onPressed: () => _showEditor(),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            drawer: const AdminDrawer(selected: AppRoutes.manageCategories),
            body: admin.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => admin.loadCategories(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: admin.categories.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final cat = admin.categories[index];
                        return Card(
                          child: ListTile(
                            leading: Icon(Helpers.categoryIcon(cat.icon)),
                            title: Text(cat.name),
                            subtitle: Text(cat.description ?? ''),
                            trailing: PopupMenuButton<String>(
                              onSelected: (action) async {
                                if (action == 'edit') {
                                  await _showEditor(cat);
                                } else if (action == 'delete') {
                                  final confirm =
                                      await Helpers.showConfirmDialog(
                                        context,
                                        title: 'Delete',
                                        message: 'Delete ${cat.name}?',
                                        confirmLabel: 'Delete',
                                        isDestructive: true,
                                      );
                                  if (confirm && context.mounted) {
                                    final ok = await admin.deleteCategory(
                                      cat.id,
                                    );
                                    if (context.mounted)
                                      Helpers.showSnack(
                                        context,
                                        ok
                                            ? 'Deleted'
                                            : admin.errorMessage ?? 'Failed',
                                        isSuccess: ok,
                                        isError: !ok,
                                      );
                                  }
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
            floatingActionButton: FloatingActionButton(
              onPressed: () => _showEditor(),
              child: const Icon(Icons.add),
            ),
          );
        },
      ),
    );
  }
}
