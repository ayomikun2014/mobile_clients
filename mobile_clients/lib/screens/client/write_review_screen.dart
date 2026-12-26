import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/booking_model.dart';
import '../../models/review_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/review_provider.dart';
import '../../services/storage_service.dart';
import '../../themes/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/loading_overlay.dart';

/// Submit or edit a review for a completed booking.
class WriteReviewScreen extends StatefulWidget {
  const WriteReviewScreen({super.key, this.booking, this.existingReview})
    : assert(booking != null || existingReview != null);

  final BookingModel? booking;
  final ReviewModel? existingReview;

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  final _picker = ImagePicker();
  final _storage = StorageService();

  double _rating = 4;
  final List<File> _newPhotos = [];
  List<String> _existingUrls = [];

  bool get _isEditing => widget.existingReview != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final r = widget.existingReview!;
      _rating = r.rating;
      _commentController.text = r.comment;
      _existingUrls = List.from(r.photoUrls);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final files = await _picker.pickMultiImage(imageQuality: 80);
    if (files.isEmpty) return;
    setState(() => _newPhotos.addAll(files.map((x) => File(x.path))));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final reviewProvider = context.read<ReviewProvider>();
    if (auth.user == null) return;

    if (_isEditing) {
      final review = widget.existingReview!;
      final photoUrls = List<String>.from(_existingUrls);
      for (final file in _newPhotos) {
        final url = await _storage.uploadReviewPhoto(
          reviewId: review.id,
          file: file,
        );
        photoUrls.add(url);
      }
      final updated = review.copyWith(
        rating: _rating,
        comment: _commentController.text.trim(),
        photoUrls: photoUrls,
        updatedAt: DateTime.now(),
      );
      final ok = await reviewProvider.updateReview(updated);
      if (mounted) {
        Helpers.showSnack(
          context,
          ok ? 'Review updated' : 'Update failed',
          isError: !ok,
          isSuccess: ok,
        );
        if (ok) Navigator.pop(context);
      }
      return;
    }

    final booking = widget.booking!;
    final review = ReviewModel(
      id: '',
      bookingId: booking.id,
      clientId: auth.user!.uid,
      clientName: auth.clientProfile?.fullName ?? auth.user!.fullName,
      clientPhotoUrl: auth.clientProfile?.photoUrl,
      artisanId: booking.artisanId,
      rating: _rating,
      comment: _commentController.text.trim(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final created = await reviewProvider.submitReview(review);
    if (created == null) {
      if (mounted) {
        Helpers.showSnack(
          context,
          reviewProvider.errorMessage ?? 'Failed',
          isError: true,
        );
      }
      return;
    }

    for (final file in _newPhotos) {
      await _storage.uploadReviewPhoto(reviewId: created.id, file: file);
    }

    if (mounted) {
      Helpers.showSnack(context, 'Review submitted!', isSuccess: true);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Review' : 'Write Review')),
      body: LoadingOverlayStack(
        isLoading: provider.isLoading,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Your rating',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Center(
                child: RatingBar.builder(
                  initialRating: _rating,
                  minRating: 1,
                  itemCount: 5,
                  itemSize: 40,
                  glow: false,
                  unratedColor: AppColors.lightBorder,
                  itemBuilder: (_, __) => const Icon(
                    Icons.star_rounded,
                    color: AppColors.secondary,
                  ),
                  onRatingUpdate: (v) => setState(() => _rating = v),
                ),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                controller: _commentController,
                label: 'Your review',
                hint: 'Share your experience…',
                maxLines: 5,
                validator: (v) => Validators.minLength(v, 10, 'Review'),
              ),
              const SizedBox(height: 16),
              Text(
                'Photos (optional)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._existingUrls.map(
                    (url) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            url,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _existingUrls.remove(url)),
                            child: const Icon(
                              Icons.cancel,
                              color: AppColors.error,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ..._newPhotos.map(
                    (f) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        f,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _pickPhotos,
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
                label: _isEditing ? 'Update Review' : 'Submit Review',
                onPressed: _submit,
                isLoading: provider.isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
