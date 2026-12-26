import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../services/storage_service.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/profile_avatar.dart';

/// Edit client name, phone, address, and profile photo.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _picker = ImagePicker();
  final _storage = StorageService();

  File? _newPhoto;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  void _loadProfile() {
    final client = context.read<AuthProvider>().clientProfile;
    if (client == null) return;
    _nameController.text = client.fullName;
    _phoneController.text = client.phone;
    _addressController.text = client.address ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null) setState(() => _newPhoto = File(file.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final location = context.read<LocationProvider>();
    if (auth.user == null) return;

    String? photoUrl;
    if (_newPhoto != null) {
      photoUrl = await _storage.uploadProfileImage(
        userId: auth.user!.uid,
        file: _newPhoto!,
      );
    }

    final ok = await auth.updateClientProfile(
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      photoUrl: photoUrl,
      address: _addressController.text.trim(),
      city: location.city ?? auth.clientProfile?.city,
      state: location.state ?? auth.clientProfile?.state,
      latitude: location.latitude ?? auth.clientProfile?.latitude,
      longitude: location.longitude ?? auth.clientProfile?.longitude,
    );

    if (mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Profile updated' : auth.errorMessage ?? 'Update failed',
        isError: !ok,
        isSuccess: ok,
      );
      if (ok) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final client = auth.clientProfile;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: LoadingOverlayStack(
        isLoading: auth.isLoading,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Stack(
                  children: [
                    _newPhoto != null
                        ? CircleAvatar(
                            radius: 48,
                            backgroundImage: FileImage(_newPhoto!),
                          )
                        : ProfileAvatar(
                            imageUrl: client?.photoUrl,
                            name: client?.fullName ?? '',
                            radius: 48,
                          ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: IconButton.filled(
                        onPressed: _pickPhoto,
                        icon: const Icon(Icons.camera_alt, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _nameController,
                label: 'Full name',
                validator: Validators.name,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _phoneController,
                label: 'Phone',
                keyboardType: TextInputType.phone,
                validator: Validators.phone,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _addressController,
                label: 'Address',
                maxLines: 2,
                validator: (v) => Validators.required(v, 'Address'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final loc = context.read<LocationProvider>();
                  final ok = await loc.fetchCurrentLocation();
                  if (ok && loc.address != null) {
                    _addressController.text = loc.address!;
                  }
                },
                icon: const Icon(Icons.my_location, size: 18),
                label: const Text('Use current location'),
              ),
              const SizedBox(height: 28),
              CustomButton(
                label: 'Save Changes',
                onPressed: _save,
                isLoading: auth.isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
