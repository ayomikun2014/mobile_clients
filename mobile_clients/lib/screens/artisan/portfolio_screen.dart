import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/portfolio_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/image_gallery.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) context.read<PortfolioProvider>().listen(uid);
    });
  }

  Future<void> _addItem() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    // One item can carry several photos, and at least one is required.
    final images = <Uint8List>[];

    final add = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final canSave =
              images.isNotEmpty && titleController.text.trim().isNotEmpty;

          Future<void> pick() async {
            final picked = await _picker.pickMultiImage(imageQuality: 80);
            if (picked.isEmpty) return;
            final bytes = <Uint8List>[];
            for (final x in picked) {
              bytes.add(await x.readAsBytes());
            }
            setDialogState(() => images.addAll(bytes));
          }

          return AlertDialog(
            title: const Text('Add Portfolio Item'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (images.isNotEmpty) ...[
                    SizedBox(
                      height: 100,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                images[i],
                                height: 100,
                                width: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: IconButton.filledTonal(
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    setDialogState(() => images.removeAt(i)),
                                icon: const Icon(Icons.close, size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${images.length} selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                  ],
                  OutlinedButton.icon(
                    onPressed: pick,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      images.isEmpty
                          ? 'Add Photos (required)'
                          : 'Add More Photos',
                    ),
                  ),
                  if (images.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'At least one photo is required.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: titleController,
                    label: 'Title',
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: descController,
                    label: 'Description',
                    maxLines: 3,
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
                onPressed: canSave ? () => Navigator.pop(ctx, true) : null,
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );

    if (add != true || images.isEmpty || !mounted) {
      titleController.dispose();
      descController.dispose();
      return;
    }

    final uid = context.read<AuthProvider>().user!.uid;
    final provider = context.read<PortfolioProvider>();

    final ok = await provider.addItem(
      artisanId: uid,
      title: titleController.text.trim(),
      description: descController.text.trim(),
      imageBytes: images,
    );

    titleController.dispose();
    descController.dispose();

    if (mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Portfolio item added' : provider.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
    }
  }

  Future<void> _deleteItem(String id) async {
    final confirm = await Helpers.showConfirmDialog(
      context,
      title: 'Delete Item',
      message: 'Remove this portfolio item?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirm || !mounted) return;

    final provider = context.read<PortfolioProvider>();
    final ok = await provider.deleteItem(id);
    if (mounted) {
      Helpers.showSnack(
        context,
        ok ? 'Deleted' : provider.errorMessage ?? 'Failed',
        isSuccess: ok,
        isError: !ok,
      );
    }
  }

  Future<void> _refresh() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid != null) await context.read<PortfolioProvider>().refresh(uid);
  }

  Widget _buildDefaultPlaceholder(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.handyman_rounded,
            size: 40,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 4),
          Text(
            'Portfolio',
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PortfolioProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio'),
        automaticallyImplyLeading: !widget.embedded,
        actions: [
          IconButton(onPressed: _addItem, icon: const Icon(Icons.add_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addItem,
        child: const Icon(Icons.add_a_photo_outlined),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: provider.items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 120),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_library_outlined,
                          size: 64,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 16),
                        const Text('No portfolio items yet'),
                        const SizedBox(height: 16),
                        CustomButton(
                          label: 'Add First Item',
                          fullWidth: false,
                          onPressed: _addItem,
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: provider.items.length,
                itemBuilder: (context, index) {
                  final item = provider.items[index];
                  final images = item.allImages;
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: GestureDetector(
                            // One item, however many photos — open them all.
                            onTap: images.isEmpty
                                ? null
                                : () => ImageGalleryDialog.open(
                                    context,
                                    urls: images,
                                    title: item.title,
                                    subtitle: item.description,
                                    heroPrefix: 'portfolio-${item.id}',
                                  ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (images.isNotEmpty)
                                  CachedNetworkImage(
                                    imageUrl: images.first,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => Container(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withValues(alpha: 0.1),
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) =>
                                        _buildDefaultPlaceholder(context),
                                  )
                                else
                                  _buildDefaultPlaceholder(context),
                                // Badge showing how many photos are inside.
                                if (item.hasMultipleImages)
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.collections_rounded,
                                            size: 12,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${images.length}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              if (item.description.isNotEmpty)
                                Text(
                                  item.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                  ),
                                  onPressed: () => _deleteItem(item.id),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
