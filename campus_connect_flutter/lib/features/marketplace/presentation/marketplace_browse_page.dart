import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../../core/widgets/cc_text_field.dart';
import '../../messaging/data/messaging_service.dart';
import '../data/marketplace_service.dart';
import '../data/marketplace_values.dart';
import '../models/marketplace_category.dart';
import '../models/marketplace_listing.dart';

class MarketplaceBrowsePage extends StatefulWidget {
  const MarketplaceBrowsePage({
    required this.marketplaceService,
    required this.canManageListings,
    this.messagingService,
    this.currentUserId,
    super.key,
  });

  final MarketplaceService marketplaceService;
  final bool canManageListings;
  final MessagingService? messagingService;
  final int? currentUserId;

  @override
  State<MarketplaceBrowsePage> createState() => _MarketplaceBrowsePageState();
}

class _MarketplaceBrowsePageState extends State<MarketplaceBrowsePage> {
  final _searchController = TextEditingController();
  List<MarketplaceCategory> _categories = const [];
  List<MarketplaceListing> _listings = const [];
  final Set<int> _busyMessageListingIds = {};
  int? _selectedCategoryId;
  Timer? _searchTimer;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final categories = await widget.marketplaceService.getCategories();
      final listings = await widget.marketplaceService.getListings();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _listings = listings;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadListings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final listings = await widget.marketplaceService.getListings(
        categoryId: _selectedCategoryId,
        search: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _listings = listings;
        _isLoading = false;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _errorMessage = exception.message;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => _loadListings(),
    );
  }

  void _onCategoryChanged(int? categoryId) {
    setState(() => _selectedCategoryId = categoryId);
    _loadListings();
  }

  bool _canMessageSeller(MarketplaceListing listing) {
    return widget.messagingService != null &&
        listing.sellerUserId != 0 &&
        listing.sellerUserId != widget.currentUserId;
  }

  Future<void> _messageSeller(MarketplaceListing listing) async {
    final messagingService = widget.messagingService;
    if (messagingService == null ||
        _busyMessageListingIds.contains(listing.id)) {
      return;
    }
    setState(() => _busyMessageListingIds.add(listing.id));
    try {
      final conversation = await messagingService.startConversation(
        listing.sellerUserId,
      );
      if (!mounted) return;
      context.go('/messages/${conversation.conversationId}');
    } on ApiException catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(exception.message)));
      }
    } on FormatException catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(exception.message)));
      }
    } finally {
      if (mounted) setState(() => _busyMessageListingIds.remove(listing.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context),
        const SizedBox(height: 20),
        _buildFilters(context),
        const SizedBox(height: 20),
        if (_isLoading)
          const SizedBox(
            height: 240,
            child: CcLoadingIndicator(message: 'Loading marketplace listings…'),
          )
        else if (_errorMessage != null)
          CcErrorState(
            message: _errorMessage!,
            onRetry: _categories.isEmpty ? _loadInitialData : _loadListings,
          )
        else
          _buildListings(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.canManageListings)
              CcButton(
                label: 'My Listings',
                icon: Icons.inventory_2_outlined,
                style: CcButtonStyle.secondary,
                onPressed: () => context.go('/marketplace/my-listings'),
              ),
            if (widget.canManageListings)
              CcButton(
                label: 'Create Listing',
                icon: Icons.add,
                onPressed: () => context.go('/marketplace/create'),
              ),
          ],
        );
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Campus Marketplace',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Buy and sell items with your university community.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        if (constraints.maxWidth >= 740) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: intro),
              actions,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            intro,
            if (widget.canManageListings) ...[
              const SizedBox(height: 16),
              actions,
            ],
          ],
        );
      },
    );
  }

  Widget _buildFilters(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final categoryWidth = (constraints.maxWidth * 0.34)
              .clamp(210.0, 320.0)
              .toDouble();
          return Wrap(
            spacing: 14,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: constraints.maxWidth < 520
                    ? constraints.maxWidth
                    : constraints.maxWidth - categoryWidth - 14,
                child: CcTextField(
                  key: const Key('marketplace-search'),
                  controller: _searchController,
                  label: 'Search listings',
                  hint: 'Search by title or description',
                  maxLength: 100,
                  prefixIcon: Icons.search,
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: (_) => _loadListings(),
                  onChanged: _onSearchChanged,
                ),
              ),
              SizedBox(
                width: categoryWidth,
                child: DropdownButtonFormField<int?>(
                  key: const Key('marketplace-category-filter'),
                  initialValue: _selectedCategoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All categories'),
                    ),
                    for (final category in _categories)
                      DropdownMenuItem<int?>(
                        value: category.id,
                        child: Text(
                          category.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _onCategoryChanged,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildListings(BuildContext context) {
    if (_listings.isEmpty) {
      return CcEmptyState(
        title: 'No listings found',
        message:
            _searchController.text.trim().isEmpty && _selectedCategoryId == null
            ? 'There are no available marketplace listings right now.'
            : 'Try a different search or category.',
        icon: Icons.storefront_outlined,
        actionLabel:
            _searchController.text.trim().isEmpty && _selectedCategoryId == null
            ? null
            : 'Clear filters',
        onAction:
            _searchController.text.trim().isEmpty && _selectedCategoryId == null
            ? null
            : () {
                _searchController.clear();
                setState(() => _selectedCategoryId = null);
                _loadListings();
              },
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1100
            ? 3
            : constraints.maxWidth >= 700
            ? 2
            : 1;
        final cardWidth =
            ((constraints.maxWidth - (columns - 1) * 20) / columns)
                .clamp(0.0, double.infinity)
                .toDouble();
        return Wrap(
          spacing: 20,
          runSpacing: 20,
          children: [
            for (final listing in _listings)
              SizedBox(
                width: cardWidth,
                child: _MarketplaceListingCard(
                  listing: listing,
                  onTap: () =>
                      context.go('/marketplace/listings/${listing.id}'),
                  onMessage: _canMessageSeller(listing)
                      ? () => _messageSeller(listing)
                      : null,
                  isMessaging: _busyMessageListingIds.contains(listing.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MarketplaceListingCard extends StatelessWidget {
  const _MarketplaceListingCard({
    required this.listing,
    required this.onTap,
    this.onMessage,
    this.isMessaging = false,
  });

  final MarketplaceListing listing;
  final VoidCallback onTap;
  final VoidCallback? onMessage;
  final bool isMessaging;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 160,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Icon(
              _categoryIcon(listing.categoryName),
              size: 42,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    CcStatusChip(
                      label: listing.status ?? 'Available',
                      tone: CcStatusTone.success,
                    ),
                    CcStatusChip(label: listing.itemCondition),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  listing.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  formatMarketplacePrice(listing.price),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  listing.description?.trim().isNotEmpty == true
                      ? listing.description!
                      : listing.categoryName,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: Theme.of(context).dividerColor),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${listing.sellerName} · ${listing.categoryName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward, size: 18),
                  ],
                ),
                if (onMessage != null) ...[
                  const SizedBox(height: 12),
                  CcButton(
                    label: isMessaging ? 'Opening…' : 'Message',
                    icon: Icons.chat_bubble_outline,
                    style: CcButtonStyle.secondary,
                    isLoading: isMessaging,
                    expand: true,
                    onPressed: onMessage,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _categoryIcon(String categoryName) {
    final normalized = categoryName.toLowerCase();
    if (normalized.contains('book')) return Icons.menu_book_outlined;
    if (normalized.contains('electronic')) return Icons.devices_outlined;
    if (normalized.contains('dorm') || normalized.contains('study')) {
      return Icons.chair_alt_outlined;
    }
    if (normalized.contains('lab')) return Icons.science_outlined;
    return Icons.shopping_bag_outlined;
  }
}
