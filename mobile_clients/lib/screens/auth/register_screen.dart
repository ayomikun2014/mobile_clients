import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/constants.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'widgets/auth_branded_header.dart';

/// Client and artisan registration screen with role-specific fields.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _yearsController = TextEditingController();

  bool _isArtisan = false;
  bool _acceptedTerms = false;
  String? _selectedCategoryId;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _businessNameController.dispose();
    _yearsController.dispose();
    super.dispose();
  }

  Map<String, String>? get _selectedCategory {
    if (_selectedCategoryId == null) return null;
    return AppConstants.defaultCategories.firstWhere(
      (c) => c['id'] == _selectedCategoryId,
      orElse: () => AppConstants.defaultCategories.first,
    );
  }

  Future<void> _register() async {
    if (!_acceptedTerms) {
      Helpers.showSnack(
        context,
        'Please accept the Terms of Service to continue.',
        isError: true,
      );
      return;
    }

    // Never fail silently: with this many fields, a failing one is easily
    // scrolled out of view, which made the button look completely dead.
    if (!_formKey.currentState!.validate()) {
      Helpers.showSnack(
        context,
        'Please check the highlighted fields and try again.',
        isError: true,
      );
      return;
    }

    if (_isArtisan && _selectedCategoryId == null) {
      Helpers.showSnack(
        context,
        'Please select a trade category.',
        isError: true,
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    auth.clearError();

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final fullName = _fullNameController.text.trim();
    final phone = _phoneController.text.trim();

    bool success;
    if (_isArtisan) {
      final category = _selectedCategory!;
      success = await auth.registerArtisan(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        businessName: _businessNameController.text.trim(),
        trade: category['name']!,
        categoryId: category['id']!,
        yearsOfExperience: int.parse(_yearsController.text.trim()),
      );
    } else {
      success = await auth.registerClient(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
      );
    }

    if (!mounted) return;

    if (success) {
      Helpers.showSnack(
        context,
        'Account created successfully!',
        isSuccess: true,
      );
      AppRoutes.navigateToRoleHome(context, auth);
    } else {
      Helpers.showSnack(
        context,
        auth.errorMessage ?? 'Registration failed. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthBrandedHeader(
              title: 'Create account',
              subtitle:
                  'Join ArtisanHub as a client or register your artisan business.',
              showBackButton: true,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _RoleToggle(
                      isArtisan: _isArtisan,
                      onChanged: auth.isLoading
                          ? null
                          : (value) => setState(() => _isArtisan = value),
                    ),
                    const SizedBox(height: 24),
                    CustomTextField(
                      controller: _fullNameController,
                      label: 'Full name',
                      textInputAction: TextInputAction.next,
                      prefixIcon: const Icon(Icons.person_outline),
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _emailController,
                      label: 'Email',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      prefixIcon: const Icon(Icons.email_outlined),
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _phoneController,
                      label: 'Phone number',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      prefixIcon: const Icon(Icons.phone_outlined),
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _passwordController,
                      label: 'Password',
                      obscureText: true,
                      enableObscureToggle: true,
                      textInputAction: TextInputAction.next,
                      prefixIcon: const Icon(Icons.lock_outline),
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _confirmPasswordController,
                      label: 'Confirm password',
                      obscureText: true,
                      enableObscureToggle: true,
                      textInputAction: _isArtisan
                          ? TextInputAction.next
                          : TextInputAction.done,
                      prefixIcon: const Icon(Icons.lock_outline),
                      validator: (value) => Validators.confirmPassword(
                        value,
                        _passwordController.text,
                      ),
                    ),
                    if (_isArtisan) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Artisan details',
                        style: context.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: _businessNameController,
                        label: 'Business name',
                        textInputAction: TextInputAction.next,
                        prefixIcon: const Icon(Icons.store_outlined),
                        validator: (value) =>
                            Validators.required(value, 'Business name'),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedCategoryId,
                        decoration: const InputDecoration(
                          labelText: 'Trade / category',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        hint: const Text('Select your trade'),
                        items: AppConstants.defaultCategories.map((category) {
                          return DropdownMenuItem<String>(
                            value: category['id'],
                            child: Text(category['name']!),
                          );
                        }).toList(),
                        onChanged: auth.isLoading
                            ? null
                            : (value) =>
                                  setState(() => _selectedCategoryId = value),
                        validator: (value) {
                          if (!_isArtisan) return null;
                          if (value == null || value.isEmpty) {
                            return 'Please select a category';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: _yearsController,
                        label: 'Years of experience',
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        prefixIcon: const Icon(Icons.work_history_outlined),
                        validator: Validators.yearsOfExperience,
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _acceptedTerms,
                          onChanged: auth.isLoading
                              ? null
                              : (value) => setState(
                                  () => _acceptedTerms = value ?? false,
                                ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              'I agree to the ArtisanHub Terms of Service and Privacy Policy.',
                              style: context.textTheme.bodySmall,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    CustomButton(
                      label: _isArtisan
                          ? 'Register as Artisan'
                          : 'Register as Client',
                      isLoading: auth.isLoading,
                      onPressed: _register,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account?',
                          style: context.textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: auth.isLoading
                              ? null
                              : () => context.pop(),
                          child: const Text('Sign In'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleToggle extends StatelessWidget {
  const _RoleToggle({required this.isArtisan, required this.onChanged});

  final bool isArtisan;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RoleChip(
              label: 'Client',
              icon: Icons.person_outline,
              selected: !isArtisan,
              onTap: onChanged == null ? null : () => onChanged!(false),
            ),
          ),
          Expanded(
            child: _RoleChip(
              label: 'Artisan',
              icon: Icons.handyman_outlined,
              selected: isArtisan,
              onTap: onChanged == null ? null : () => onChanged!(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.icon,
    required this.selected,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.colorScheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : context.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: context.textTheme.labelLarge?.copyWith(
                  color: selected ? Colors.white : context.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
