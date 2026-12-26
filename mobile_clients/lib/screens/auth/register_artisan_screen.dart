import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../routes/app_routes.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import 'widgets/auth_branded_header.dart';
import '../../config/app_config.dart';

class RegisterArtisanScreen extends StatefulWidget {
  const RegisterArtisanScreen({super.key});

  @override
  State<RegisterArtisanScreen> createState() => _RegisterArtisanScreenState();
}

class _RegisterArtisanScreenState extends State<RegisterArtisanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _tradeController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().init();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _businessNameController.dispose();
    _tradeController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      Helpers.showSnack(context, 'Select a service category', isError: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    final success = await auth.registerArtisan(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      fullName: _fullNameController.text.trim(),
      phone: _phoneController.text.trim(),
      businessName: _businessNameController.text.trim(),
      trade: _tradeController.text.trim(),
      categoryId: _categoryId!,
      minPrice: double.tryParse(_minPriceController.text.trim()),
      maxPrice: double.tryParse(_maxPriceController.text.trim()),
    );

    if (!mounted) return;
    if (success) {
      Helpers.showSnack(
        context,
        'Registration successful! Awaiting admin approval.',
        isSuccess: true,
      );
      Navigator.of(context).pushReplacementNamed(AppRoutes.artisanHome);
    } else {
      Helpers.showSnack(
        context,
        auth.errorMessage ?? 'Registration failed',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final categories = context.watch<CategoryProvider>().categories;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const AuthBrandedHeader(
              title: 'Join as Artisan',
              subtitle: 'Create your business profile to receive bookings.',
              showBackButton: true,
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    CustomTextField(
                      controller: _fullNameController,
                      label: 'Full Name',
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _emailController,
                      label: 'Email',
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _phoneController,
                      label: 'Phone',
                      validator: Validators.phone,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _passwordController,
                      label: 'Password',
                      obscureText: true,
                      enableObscureToggle: true,
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _businessNameController,
                      label: 'Business Name',
                      validator: (v) => Validators.required(v, 'Business name'),
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _tradeController,
                      label: 'Trade / Specialty',
                      validator: (v) => Validators.required(v, 'Trade'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _categoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _categoryId = v),
                      validator: (v) => v == null ? 'Select a category' : null,
                    ),
                    const SizedBox(height: 12),
                    // Collected at sign-up so clients see a price range on the
                    // artisan's card straight away.
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: _minPriceController,
                            label: 'Price From (${AppConfig.currencySymbol})',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (v) =>
                                Validators.required(v, 'Starting price'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomTextField(
                            controller: _maxPriceController,
                            label: 'Price To (${AppConfig.currencySymbol})',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: (v) {
                              final required = Validators.required(
                                v,
                                'Upper price',
                              );
                              if (required != null) return required;
                              final maxV =
                                  double.tryParse((v ?? '').trim()) ?? 0;
                              final minV =
                                  double.tryParse(
                                    _minPriceController.text.trim(),
                                  ) ??
                                  0;
                              if (maxV < minV)
                                return 'Must be above the lower price';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      label: 'Create Account',
                      isLoading: auth.isLoading,
                      onPressed: _register,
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
