import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../models/artisan_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/search_provider.dart';
import '../../themes/app_colors.dart';
import '../../utils/extensions.dart';
import '../../utils/helpers.dart';
import '../../widgets/artisan_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_loading.dart';
import 'artisan_details_screen.dart';

/// Artisan search with voice input and filter bottom sheet.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.isTab = false,
    this.initialCategoryId,
    this.emergencyOnly = false,
  });

  final bool isTab;
  final String? initialCategoryId;
  final bool emergencyOnly;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryController = TextEditingController();
  final _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final search = context.read<SearchProvider>();
    search.bindLocationProvider(context.read<LocationProvider>());

    if (widget.initialCategoryId != null) {
      search.setCategoryId(widget.initialCategoryId);
    }
    if (widget.emergencyOnly) {
      search.setOnlyAvailable(true);
    }

    try {
      _speechAvailable = await _speech.initialize(
        onError: (_) => setState(() => _isListening = false),
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            setState(() => _isListening = false);
          }
        },
      );
    } catch (_) {
      _speechAvailable = false;
    }

    await search.applyFilters();
  }

  @override
  void dispose() {
    _queryController.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (!_speechAvailable) {
      Helpers.showSnack(
        context,
        'Voice search is not available on this device.',
      );
      return;
    }
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }
    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (result) {
        _queryController.text = result.recognizedWords;
        context.read<SearchProvider>().setQuery(result.recognizedWords);
        if (result.finalResult) {
          context.read<SearchProvider>().applyFilters();
        }
      },
    );
  }

  void _showFilters() {
    Helpers.showAppBottomSheet(
      context,
      isScrollControlled: true,
      builder: (ctx) => _FilterSheet(
        onApply: () {
          Navigator.pop(ctx);
          context.read<SearchProvider>().applyFilters();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.isTab
          ? AppBar(title: const Text('Search'))
          : AppBar(title: const Text('Search Artisans')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _queryController,
                    decoration: InputDecoration(
                      hintText: 'Search by name, trade, skill…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: _isListening
                              ? AppColors.error
                              : AppColors.primary,
                        ),
                        onPressed: _toggleVoice,
                      ),
                    ),
                    onSubmitted: (v) {
                      context.read<SearchProvider>().setQuery(v);
                      context.read<SearchProvider>().applyFilters();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _showFilters,
                  icon: const Icon(Icons.tune_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Consumer2<SearchProvider, LocationProvider>(
              builder: (context, search, location, _) {
                final results = search.artisanProvider.searchResults;
                final loading = search.isSearching;

                if (loading && results.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: ArtisanListShimmer(),
                  );
                }

                if (results.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: search.applyFilters,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: EmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'No artisans found',
                            subtitle:
                                'Try adjusting your filters or search terms.',
                            actionLabel: 'Reset filters',
                            onAction: () {
                              search.resetFilters();
                              search.applyFilters();
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: search.applyFilters,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _ResultTile(artisan: results[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.artisan});

  final ArtisanModel artisan;

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    double? dist;
    if (location.hasLocation &&
        artisan.latitude != null &&
        artisan.longitude != null) {
      dist = Helpers.distanceKm(
        location.latitude!,
        location.longitude!,
        artisan.latitude!,
        artisan.longitude!,
      );
    }
    return ArtisanCard(
      artisan: artisan,
      distanceKm: dist,
      onTap: () => context.push(ArtisanDetailsScreen(artisanId: artisan.uid)),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.onApply});

  final VoidCallback onApply;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  String? _categoryId;
  double _minRating = 0;
  double _minExperience = 0;
  RangeValues _priceRange = const RangeValues(0, 50000);
  double _distance = 15;
  bool _onlyAvailable = false;

  @override
  void initState() {
    super.initState();
    final search = context.read<SearchProvider>();
    _categoryId = search.categoryId;
    _minRating = search.minRating ?? 0;
    _minExperience = (search.minExperience ?? 0).toDouble();
    _priceRange = RangeValues(search.minPrice ?? 0, search.maxPrice ?? 50000);
    _distance = search.distanceKm;
    _onlyAvailable = search.onlyAvailable ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().categories;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Filters', style: Theme.of(context).textTheme.titleLarge),
                TextButton(
                  onPressed: () {
                    context.read<SearchProvider>().resetFilters();
                    Navigator.pop(context);
                    context.read<SearchProvider>().applyFilters();
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Category', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              initialValue: _categoryId,
              decoration: const InputDecoration(hintText: 'All categories'),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('All categories'),
                ),
                ...categories.map(
                  (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                ),
              ],
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            const SizedBox(height: 16),
            Text(
              'Min rating: ${_minRating.toStringAsFixed(1)}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Slider(
              value: _minRating,
              min: 0,
              max: 5,
              divisions: 10,
              label: _minRating.toStringAsFixed(1),
              onChanged: (v) => setState(() => _minRating = v),
            ),
            Text(
              'Min experience: ${_minExperience.round()} yrs',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Slider(
              value: _minExperience,
              min: 0,
              max: 30,
              divisions: 30,
              onChanged: (v) => setState(() => _minExperience = v),
            ),
            Text(
              'Price range (₦)',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            RangeSlider(
              values: _priceRange,
              min: 0,
              max: 100000,
              divisions: 20,
              labels: RangeLabels(
                _priceRange.start.round().toString(),
                _priceRange.end.round().toString(),
              ),
              onChanged: (v) => setState(() => _priceRange = v),
            ),
            Text(
              'Distance: ${_distance.round()} km',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Slider(
              value: _distance,
              min: 1,
              max: 50,
              divisions: 49,
              onChanged: (v) => setState(() => _distance = v),
            ),
            SwitchListTile(
              title: const Text('Available now'),
              value: _onlyAvailable,
              onChanged: (v) => setState(() => _onlyAvailable = v),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final search = context.read<SearchProvider>();
                  search.setCategoryId(_categoryId);
                  search.setMinRating(_minRating > 0 ? _minRating : null);
                  search.setMinExperience(
                    _minExperience > 0 ? _minExperience.round() : null,
                  );
                  search.setPriceRange(
                    min: _priceRange.start > 0 ? _priceRange.start : null,
                    max: _priceRange.end < 100000 ? _priceRange.end : null,
                  );
                  search.setDistance(_distance);
                  search.setOnlyAvailable(_onlyAvailable ? true : null);
                  widget.onApply();
                },
                child: const Text('Apply Filters'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
