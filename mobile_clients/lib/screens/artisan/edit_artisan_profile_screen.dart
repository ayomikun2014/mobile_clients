import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/artisan_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../repositories/artisan_repository.dart';
import '../../services/storage_service.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../utils/error_messages.dart';

class EditArtisanProfileScreen extends StatefulWidget {
  const EditArtisanProfileScreen({super.key});

  @override
  State<EditArtisanProfileScreen> createState() =>
      _EditArtisanProfileScreenState();
}

class _EditArtisanProfileScreenState extends State<EditArtisanProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _artisanRepo = ArtisanRepository();
  final _storage = StorageService();
  final _picker = ImagePicker();

  late final TextEditingController _businessNameController;
  late final TextEditingController _tradeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _skillsController;
  late final TextEditingController _certificationsController;
  late final TextEditingController _areasController;
  late final TextEditingController _minPriceController;
  late final TextEditingController _maxPriceController;
  late final TextEditingController _experienceController;

  String? _categoryId;
  bool _acceptsEmergency = false;
  File? _photoFile;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final artisan = context.read<AuthProvider>().artisanProfile!;
    _businessNameController = TextEditingController(text: artisan.businessName);
    _tradeController = TextEditingController(text: artisan.trade);
    _descriptionController = TextEditingController(
      text: artisan.serviceDescription,
    );
    _skillsController = TextEditingController(text: artisan.skills.join(', '));
    _certificationsController = TextEditingController(
      text: artisan.certifications.join(', '),
    );
    _areasController = TextEditingController(
      text: artisan.operatingAreas.join(', '),
    );
    _minPriceController = TextEditingController(
      text: artisan.minPrice?.toStringAsFixed(0) ?? '',
    );
    _maxPriceController = TextEditingController(
      text: artisan.maxPrice?.toStringAsFixed(0) ?? '',
    );
    _experienceController = TextEditingController(
      text: '${artisan.yearsOfExperience}',
    );
    _categoryId = artisan.categoryId;
    _acceptsEmergency = artisan.acceptsEmergency;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().init();
    });
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _tradeController.dispose();
    _descriptionController.dispose();
    _skillsController.dispose();
    _certificationsController.dispose();
    _areasController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  List<String> _splitList(String value) =>
      value.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked != null) setState(() => _photoFile = File(picked.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final uid = auth.user!.uid;
    final artisan = auth.artisanProfile!;

    try {
      String? photoUrl = artisan.photoUrl;
      if (_photoFile != null) {
        photoUrl = await _storage.uploadProfileImage(
          userId: uid,
          file: _photoFile!,
        );
      }

      final updated = artisan.copyWith(
        businessName: _businessNameController.text.trim(),
        trade: _tradeController.text.trim(),
        categoryId: _categoryId ?? artisan.categoryId,
        serviceDescription: _descriptionController.text.trim(),
        skills: _splitList(_skillsController.text),
        certifications: _splitList(_certificationsController.text),
        operatingAreas: _splitList(_areasController.text),
        minPrice: double.tryParse(_minPriceController.text),
        maxPrice: double.tryParse(_maxPriceController.text),
        yearsOfExperience: int.tryParse(_experienceController.text) ?? 0,
        photoUrl: photoUrl,
        acceptsEmergency: _acceptsEmergency,
        updatedAt: DateTime.now(),
      );

      await _artisanRepo.updateArtisan(updated);
      await auth.refreshProfile();

      if (mounted) {
        Helpers.showSnack(context, 'Profile updated', isSuccess: true);
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted)
        Helpers.showSnack(context, AppError.message(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildAvatar(ArtisanModel? artisan) {
    if (_photoFile != null) {
      return CircleAvatar(radius: 48, backgroundImage: FileImage(_photoFile!));
    }
    if (artisan?.photoUrl != null) {
      return CircleAvatar(
        radius: 48,
        backgroundImage: CachedNetworkImageProvider(artisan!.photoUrl!),
      );
    }
    return const CircleAvatar(
      radius: 48,
      child: Icon(Icons.camera_alt, size: 32),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories;
    final artisan = context.watch<AuthProvider>().artisanProfile;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(onTap: _pickPhoto, child: _buildAvatar(artisan)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _pickPhoto,
                child: const Text('Change Photo'),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _businessNameController,
                label: 'Business Name',
                validator: (v) => Validators.required(v, 'Business name'),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _tradeController,
                label: 'Trade',
                validator: (v) => Validators.required(v, 'Trade'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _descriptionController,
                label: 'Description',
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _skillsController,
                label: 'Skills (comma-separated)',
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _certificationsController,
                label: 'Certifications (comma-separated)',
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _areasController,
                label: 'Operating Areas (comma-separated)',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _minPriceController,
                      label: 'Min Price (₦)',
                      keyboardType: TextInputType.number,
                      validator: Validators.price,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _maxPriceController,
                      label: 'Max Price (₦)',
                      keyboardType: TextInputType.number,
                      validator: Validators.price,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _experienceController,
                label: 'Years of Experience',
                keyboardType: TextInputType.number,
                validator: Validators.yearsOfExperience,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Accept Emergency Requests'),
                value: _acceptsEmergency,
                onChanged: (v) => setState(() => _acceptsEmergency = v),
              ),
              const SizedBox(height: 24),
              CustomButton(
                label: 'Save Changes',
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
