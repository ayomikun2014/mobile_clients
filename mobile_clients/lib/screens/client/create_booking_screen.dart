import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../config/constants.dart';
import '../../models/artisan_model.dart';
import '../../models/booking_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/location_provider.dart';
import '../../services/storage_service.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_overlay.dart';
import '../shared/booking_details_screen.dart';

/// Form to create a new service booking with an artisan.
class CreateBookingScreen extends StatefulWidget {
  const CreateBookingScreen({super.key, required this.artisan});

  final ArtisanModel artisan;

  @override
  State<CreateBookingScreen> createState() => _CreateBookingScreenState();
}

class _CreateBookingScreenState extends State<CreateBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  final _storage = StorageService();

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _selectedTime;
  bool _isEmergency = false;
  final List<File> _images = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefillAddress());
  }

  Future<void> _prefillAddress() async {
    final location = context.read<LocationProvider>();
    final auth = context.read<AuthProvider>();
    if (auth.clientProfile?.address != null) {
      _addressController.text = auth.clientProfile!.address!;
    } else if (location.address != null) {
      _addressController.text = location.address!;
    } else {
      await location.fetchCurrentLocation();
      if (location.address != null) {
        _addressController.text = location.address!;
      }
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final files = await _picker.pickMultiImage(imageQuality: 80);
    if (files.isEmpty) return;
    setState(() => _images.addAll(files.map((x) => File(x.path))));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDay == null || _selectedTime == null) {
      Helpers.showSnack(context, 'Please select date and time.', isError: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    final location = context.read<LocationProvider>();
    final bookingProvider = context.read<BookingProvider>();

    if (auth.user == null || auth.clientProfile == null) {
      Helpers.showSnack(context, 'Please sign in to book.', isError: true);
      return;
    }

    final client = auth.clientProfile!;
    final booking = BookingModel(
      id: '',
      clientId: client.uid,
      clientName: client.fullName,
      clientPhone: client.phone,
      clientPhotoUrl: client.photoUrl,
      artisanId: widget.artisan.uid,
      artisanName: widget.artisan.fullName,
      artisanBusinessName: widget.artisan.businessName,
      artisanPhone: widget.artisan.phone,
      trade: widget.artisan.trade,
      categoryId: widget.artisan.categoryId,
      preferredDate: _selectedDay!,
      preferredTime: _selectedTime!,
      address: _addressController.text.trim(),
      city: location.city ?? client.city,
      latitude: location.latitude ?? client.latitude,
      longitude: location.longitude ?? client.longitude,
      description: _descriptionController.text.trim(),
      isEmergency: _isEmergency,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final created = await bookingProvider.createBooking(booking);
    if (created == null) {
      if (mounted) {
        Helpers.showSnack(
          context,
          bookingProvider.errorMessage ?? 'Booking failed',
          isError: true,
        );
      }
      return;
    }

    // Upload the photos, then attach them to the booking. The urls used to be
    // collected and thrown away, so booking photos never actually saved.
    if (_images.isNotEmpty) {
      final urls = <String>[];
      for (final file in _images) {
        try {
          urls.add(
            await _storage.uploadBookingImage(
              bookingId: created.id,
              file: file,
            ),
          );
        } catch (_) {
          // Skip a failed upload rather than losing the whole booking.
        }
      }
      if (urls.isNotEmpty) {
        await bookingProvider.attachImages(created.id, urls);
      }
    }

    if (mounted) {
      Helpers.showSnack(context, 'Booking submitted!', isSuccess: true);
      Navigator.pop(context);
      context.push(BookingDetailsScreen(bookingId: created.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingProvider = context.watch<BookingProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('Book ${widget.artisan.businessName}')),
      body: LoadingOverlayStack(
        isLoading: bookingProvider.isLoading,
        message: 'Submitting booking…',
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Select date',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                child: TableCalendar(
                  firstDay: DateTime.now(),
                  lastDay: DateTime.now().add(const Duration(days: 90)),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (d) =>
                      _selectedDay != null && d.isSameDay(_selectedDay!),
                  onDaySelected: (selected, focused) {
                    setState(() {
                      _selectedDay = selected;
                      _focusedDay = focused;
                    });
                  },
                  calendarStyle: CalendarStyle(
                    selectedDecoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    todayDecoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                  ),
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Time slot', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.timeSlots.map((slot) {
                  final selected = _selectedTime == slot;
                  return ChoiceChip(
                    label: Text(slot),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedTime = slot),
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _addressController,
                label: 'Service address',
                hint: 'Where should the artisan come?',
                validator: (v) => Validators.required(v, 'Address'),
                prefixIcon: const Icon(Icons.location_on_outlined),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final loc = context.read<LocationProvider>();
                      final ok = await loc.fetchCurrentLocation();
                      if (ok && loc.address != null) {
                        _addressController.text = loc.address!;
                      }
                    },
                    icon: const Icon(Icons.my_location, size: 18),
                    label: const Text('Use my location'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _descriptionController,
                label: 'Describe the job',
                hint: 'What needs to be done?',
                validator: (v) => Validators.minLength(v, 10, 'Description'),
                maxLines: 4,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Emergency request'),
                subtitle: const Text('Mark as urgent if needed immediately'),
                value: _isEmergency,
                activeTrackColor: AppColors.error,
                onChanged: (v) => setState(() => _isEmergency = v),
              ),
              const SizedBox(height: 8),
              Text(
                'Photos (optional)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._images.map(
                    (f) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            f,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => setState(() => _images.remove(f)),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: _pickImages,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.lightBorder),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.add_a_photo_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              CustomButton(
                label: 'Confirm Booking',
                icon: Icons.check_circle_outline,
                onPressed: _submit,
                isLoading: bookingProvider.isLoading,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
