import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../data/marketplace_service.dart';
import '../data/marketplace_values.dart';
import '../models/marketplace_category.dart';

class CreateListingPage extends StatefulWidget {
  const CreateListingPage({required this.marketplaceService, super.key});

  final MarketplaceService marketplaceService;

  @override
  State<CreateListingPage> createState() => _CreateListingPageState();
}

class _CreateListingPageState extends State<CreateListingPage> {
  static const _maximumImageSizeBytes = 5 * 1024 * 1024;
  static const _allowedImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<_SelectedMarketplaceImage> _selectedImages = [];
  int? _selectedCategoryId;
  String _itemCondition = marketplaceItemConditions.first;
  List<MarketplaceCategory> _categories = const [];
  int? _createdListingId;
  int _uploadedImageCount = 0;
  int? _failedImageIndex;
  String? _categoryError;
  String? _submitError;
  String? _imageUploadError;
  bool _isLoadingCategories = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoadingCategories = true;
      _categoryError = null;
    });
    try {
      final categories = await widget.marketplaceService.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _isLoadingCategories = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _categoryError = exception.message;
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _pickImages() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedImageExtensions.toList(),
      );
      if (result.isEmpty || !mounted) return;

      final acceptedFiles = <_SelectedMarketplaceImage>[];
      final rejectedFiles = <String>[];
      for (final file in result) {
        final extension = file.extension?.toLowerCase();
        if (extension == null || !_allowedImageExtensions.contains(extension)) {
          rejectedFiles.add('${file.name}: use JPEG, PNG, or WebP.');
          continue;
        }
        final size = await file.length();
        if (size == null) {
          rejectedFiles.add('${file.name}: the file size could not be read.');
          continue;
        }
        if (size > _maximumImageSizeBytes) {
          rejectedFiles.add('${file.name}: images must be 5 MB or smaller.');
          continue;
        }
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes != size || bytes.isEmpty) {
          rejectedFiles.add('${file.name}: the file could not be read.');
          continue;
        }
        acceptedFiles.add(
          _SelectedMarketplaceImage(file: file, bytes: bytes),
        );
      }

      if (!mounted) return;
      setState(() {
        _selectedImages
          ..clear()
          ..addAll(acceptedFiles);
        _imageUploadError = rejectedFiles.isEmpty
            ? null
            : rejectedFiles.join('\n');
      });
    } on PlatformException catch (exception) {
      if (mounted) {
        setState(
          () => _imageUploadError =
              exception.message ?? 'The image picker could not be opened.',
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_createdListingId != null) {
      await _uploadRemainingImages();
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final categoryId = _selectedCategoryId;
    if (categoryId == null) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
      _imageUploadError = null;
    });
    try {
      final listing = await widget.marketplaceService.createListing(
        categoryId: categoryId,
        title: _titleController.text,
        description: _descriptionController.text,
        price: double.parse(_priceController.text.trim()),
        itemCondition: _itemCondition,
      );
      if (!mounted) return;
      setState(() => _createdListingId = listing.id);
      if (_selectedImages.isEmpty) {
        _openMyListings(message: 'Your listing has been published.');
        return;
      }
      await _uploadRemainingImages();
    } on ApiException catch (exception) {
      if (mounted) setState(() => _submitError = exception.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _uploadRemainingImages() async {
    final listingId = _createdListingId;
    if (listingId == null) return;
    setState(() {
      _isSubmitting = true;
      _imageUploadError = null;
      _failedImageIndex = null;
    });

    try {
      for (
        var index = _uploadedImageCount;
        index < _selectedImages.length;
        index++
      ) {
        final selectedImage = _selectedImages[index];
        try {
          await widget.marketplaceService.uploadListingImage(
            listingId: listingId,
            bytes: selectedImage.bytes,
            fileName: selectedImage.file.name,
          );
        } on ApiException catch (exception) {
          if (!mounted) return;
          setState(() {
            _failedImageIndex = index;
            _imageUploadError =
                'Listing created, but ${selectedImage.file.name} could not be uploaded: ${exception.message}';
          });
          return;
        }
        _uploadedImageCount = index + 1;
      }
      if (mounted) _openMyListings(message: 'Your listing has been published.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _removeFailedImage() {
    final index = _failedImageIndex;
    if (index == null) return;
    setState(() {
      _selectedImages.removeAt(index);
      _imageUploadError = null;
      _failedImageIndex = null;
    });
  }

  void _openMyListings({required String message}) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    context.go('/marketplace/my-listings');
  }

  String? _validatePrice(String? value) {
    final text = value?.trim() ?? '';
    final price = double.tryParse(text);
    if (price == null || !price.isFinite || price <= 0) {
      return 'Enter a price greater than zero.';
    }
    if (price > 9999999999.99) {
      return 'The price exceeds the supported maximum.';
    }
    if (text.contains('.') && text.split('.').last.length > 2) {
      return 'Use no more than two decimal places.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CcButton(
                label: 'Back to Marketplace',
                icon: Icons.arrow_back,
                style: CcButtonStyle.quiet,
                onPressed: _isSubmitting
                    ? null
                    : () => context.go('/marketplace'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Create Marketplace Listing',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'List an item for students in your university community.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            _buildForm(context, constraints.maxWidth),
          ],
        );
        if (constraints.maxHeight.isFinite) {
          return SingleChildScrollView(child: content);
        }
        return content;
      },
    );
  }

  Widget _buildForm(BuildContext context, double maxWidth) {
    final created = _createdListingId != null;
    return CcCard(
      padding: EdgeInsets.all(maxWidth < 520 ? 16 : 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CcTextField(
              controller: _titleController,
              label: 'Listing title',
              hint: 'Describe the item in a few words',
              maxLength: 150,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) {
                final title = value?.trim() ?? '';
                if (title.isEmpty) return 'Enter a listing title.';
                if (title.length > 150) {
                  return 'The title must be 150 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final fields = <Widget>[
                  _buildPriceField(),
                  _buildCategoryField(),
                  _buildConditionField(),
                ];
                if (constraints.maxWidth >= 760) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var index = 0; index < fields.length; index++) ...[
                        if (index > 0) const SizedBox(width: 14),
                        Expanded(child: fields[index]),
                      ],
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    fields[0],
                    const SizedBox(height: 16),
                    fields[1],
                    const SizedBox(height: 16),
                    fields[2],
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            CcTextField(
              controller: _descriptionController,
              label: 'Description',
              hint: 'Describe the condition and included items.',
              minLines: 4,
              maxLines: 8,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) {
                if ((value?.length ?? 0) > 2000) {
                  return 'The description must be 2,000 characters or fewer.';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            _buildImagePicker(context),
            if (_categoryError != null) ...[
              const SizedBox(height: 14),
              CcInlineError(message: _categoryError!),
              Align(
                alignment: Alignment.centerLeft,
                child: CcButton(
                  label: 'Retry categories',
                  style: CcButtonStyle.quiet,
                  onPressed: _isLoadingCategories ? null : _loadCategories,
                ),
              ),
            ],
            if (!_isLoadingCategories &&
                _categoryError == null &&
                _categories.isEmpty) ...[
              const SizedBox(height: 14),
              const CcInlineError(
                message:
                    'No active marketplace categories are available right now.',
              ),
            ],
            if (_submitError != null) ...[
              const SizedBox(height: 14),
              CcInlineError(message: _submitError!),
            ],
            if (_imageUploadError != null) ...[
              const SizedBox(height: 14),
              CcInlineError(message: _imageUploadError!),
              if (_failedImageIndex != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: CcButton(
                    label: 'Remove failed photo',
                    style: CcButtonStyle.quiet,
                    onPressed: _isSubmitting ? null : _removeFailedImage,
                  ),
                ),
            ],
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                if (created && _imageUploadError != null)
                  CcButton(
                    label: 'Continue to My Listings',
                    style: CcButtonStyle.secondary,
                    onPressed: _isSubmitting
                        ? null
                        : () => _openMyListings(
                            message:
                                'Your listing was created; some photos were not uploaded.',
                          ),
                  ),
                CcButton(
                  key: const Key('publish-marketplace-listing'),
                  label: created
                      ? 'Retry photo uploads'
                      : 'Publish Listing',
                  icon: created ? Icons.refresh : Icons.publish_outlined,
                  isLoading: _isSubmitting,
                  onPressed: _isSubmitting ||
                          _isLoadingCategories ||
                          _categories.isEmpty
                      ? null
                      : _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceField() {
    return CcTextField(
      controller: _priceController,
      label: 'Price (PKR)',
      hint: '0.00',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: _validatePrice,
    );
  }

  Widget _buildCategoryField() {
    return DropdownButtonFormField<int>(
      key: const Key('create-listing-category'),
      initialValue: _selectedCategoryId,
      isExpanded: true,
      menuMaxHeight: 360,
      decoration: const InputDecoration(labelText: 'Category'),
      hint: Text(_isLoadingCategories ? 'Loading categories…' : 'Select category'),
      items: [
        for (final category in _categories)
          DropdownMenuItem<int>(
            value: category.id,
            child: Text(category.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (value) => value == null ? 'Select a category.' : null,
      onChanged: createdOrBusy ? null : (value) {
        setState(() => _selectedCategoryId = value);
      },
    );
  }

  bool get createdOrBusy => _createdListingId != null || _isSubmitting;

  Widget _buildConditionField() {
    return DropdownButtonFormField<String>(
      key: const Key('create-listing-condition'),
      initialValue: _itemCondition,
      isExpanded: true,
      menuMaxHeight: 320,
      decoration: const InputDecoration(labelText: 'Condition'),
      items: [
        for (final condition in marketplaceItemConditions)
          DropdownMenuItem(value: condition, child: Text(condition)),
      ],
      onChanged: createdOrBusy
          ? null
          : (value) {
              if (value != null) setState(() => _itemCondition = value);
            },
    );
  }

  Widget _buildImagePicker(BuildContext context) {
    final created = _createdListingId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Photos (Optional)', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('choose-listing-images'),
          onPressed: _isSubmitting || created ? null : _pickImages,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Choose item photos'),
        ),
        const SizedBox(height: 5),
        Text(
          'JPEG, PNG, or WebP. Maximum 5 MB per image.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        if (_selectedImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (var index = 0; index < _selectedImages.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            CcCard(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _selectedImages[index].bytes,
                      width: 58,
                      height: 58,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedImages[index].file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          '${(_selectedImages[index].bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (_uploadedImageCount > index)
                    const CcStatusChip(
                      label: 'Uploaded',
                      tone: CcStatusTone.success,
                    )
                  else if (_failedImageIndex == index)
                    const CcStatusChip(
                      label: 'Failed',
                      tone: CcStatusTone.danger,
                    )
                  else if (created)
                    const CcStatusChip(label: 'Pending')
                  else
                    IconButton(
                      tooltip: 'Remove ${_selectedImages[index].file.name}',
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() {
                              _selectedImages.removeAt(index);
                            }),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _SelectedMarketplaceImage {
  const _SelectedMarketplaceImage({
    required this.file,
    required this.bytes,
  });

  final PlatformFile file;
  final Uint8List bytes;
}
