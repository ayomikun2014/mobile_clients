import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../repositories/artisan_repository.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../utils/error_messages.dart';

class ArtisanServicesScreen extends StatefulWidget {
  const ArtisanServicesScreen({super.key});

  @override
  State<ArtisanServicesScreen> createState() => _ArtisanServicesScreenState();
}

class _ArtisanServicesScreenState extends State<ArtisanServicesScreen> {
  final _artisanRepo = ArtisanRepository();
  final _descriptionController = TextEditingController();
  final _skillsController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountNameController = TextEditingController();
  final Set<String> _selectedCategories = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final artisan = context.read<AuthProvider>().artisanProfile;
    if (artisan != null) {
      _descriptionController.text = artisan.serviceDescription;
      _skillsController.text = artisan.skills.join(', ');
      _bankNameController.text = artisan.bankName;
      _accountNumberController.text = artisan.bankAccountNumber;
      _accountNameController.text = artisan.bankAccountName;
      _selectedCategories.addAll(artisan.serviceCategories);
      if (_selectedCategories.isEmpty && artisan.categoryId.isNotEmpty) {
        _selectedCategories.add(artisan.categoryId);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().init();
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _skillsController.dispose();
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final artisan = auth.artisanProfile!;
    final skills = _skillsController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    try {
      final updated = artisan.copyWith(
        serviceDescription: _descriptionController.text.trim(),
        skills: skills,
        serviceCategories: _selectedCategories.toList(),
        bankName: _bankNameController.text.trim(),
        bankAccountNumber: _accountNumberController.text.trim(),
        bankAccountName: _accountNameController.text.trim(),
        updatedAt: DateTime.now(),
      );
      await _artisanRepo.updateArtisan(updated);
      await auth.refreshProfile();
      if (mounted) {
        Helpers.showSnack(context, 'Services updated', isSuccess: true);
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted)
        Helpers.showSnack(context, AppError.message(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories;

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Services')),
      body: RefreshIndicator(
        onRefresh: () async {
          await context.read<CategoryProvider>().init();
          if (context.mounted) {
            await context.read<AuthProvider>().refreshProfile();
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Service Categories',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories.map((cat) {
                  final selected = _selectedCategories.contains(cat.id);
                  return FilterChip(
                    label: Text(
                      cat.name,
                      style: TextStyle(
                        color: selected ? Colors.white : AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedCategories.add(cat.id);
                        } else {
                          _selectedCategories.remove(cat.id);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _descriptionController,
                label: 'Service Description',
                hint: 'Describe the services you offer…',
                maxLines: 5,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _skillsController,
                label: 'Skills (comma-separated)',
                hint: 'e.g. Pipe fitting, Wiring, AC repair',
              ),
              const SizedBox(height: 28),
              Text(
                'Bank Details',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Shown to clients who choose to pay you by bank transfer. '
                'Leave blank to hide the transfer option.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _bankNameController,
                label: 'Bank Name',
                hint: 'e.g. First Bank',
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _accountNumberController,
                label: 'Account Number',
                hint: '0123456789',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _accountNameController,
                label: 'Account Name',
                hint: 'Name on the account',
              ),
              const SizedBox(height: 24),
              CustomButton(
                label: 'Save Services',
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
