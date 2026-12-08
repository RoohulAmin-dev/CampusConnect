import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../data/marketplace_service.dart';
import '../data/marketplace_values.dart';
import '../models/marketplace_listing.dart';
import 'marketplace_image_view.dart';
import 'marketplace_ui_helpers.dart';

class MyListingsPage extends StatefulWidget {
  const MyListingsPage({required this.marketplaceService, super.key});

  final MarketplaceService marketplaceService;

  @override
  State<MyListingsPage> createState() => _MyListingsPageState();
}

class _MyListingsPageState extends State<MyListingsPage> {
  List<MarketplaceMyListing> _listings = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadListings();
  }

  Future<void> _loadListings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final listings = await widget.marketplaceService.getMyListings();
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(context),
        const SizedBox(height: 20),
        if (_isLoading)
          const SizedBox(
            height: 220,
            child: CcLoadingIndicator(message: 'Loading your listings…'),
          )
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadListings)
        else if (_listings.isEmpty)
          CcEmptyState(
            title: 'No listings yet',
            message: 'Your marketplace listings will appear here after publishing.',
            icon: Icons.inventory_2_outlined,
            actionLabel: 'Create a listing',
            onAction: () => context.go('/marketplace/create'),
          )
        else
          _buildListingGrid(context),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Listings',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Review your items and their current marketplace status.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            CcButton(
              label: 'Marketplace',
              icon: Icons.arrow_back,
              style: CcButtonStyle.secondary,
              onPressed: () => context.go('/marketplace'),
            ),
            CcButton(
              label: 'Create Listing',
              icon: Icons.add,
              onPressed: () => context.go('/marketplace/create'),
            ),
            IconButton(
              key: const Key('refresh-my-listings'),
              tooltip: 'Refresh my listings',
              onPressed: _isLoading ? null : _loadListings,
              icon: const Icon(Icons.refresh),
            ),
          ],
        );
        if (constraints.maxWidth >= 740) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [Expanded(child: intro), actions],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [intro, const SizedBox(height: 16), actions],
        );
      },
    );
  }

  Widget _buildListingGrid(BuildContext context) {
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
                child: _MyListingCard(
                  listing: listing,
                  marketplaceService: widget.marketplaceService,
                  onTap: listing.status == 'Available'
                      ? () => context.go(
                          '/marketplace/listings/${listing.id}',
                        )
                      : null,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MyListingCard extends StatelessWidget {
  const _MyListingCard({
    required this.listing,
    required this.marketplaceService,
    required this.onTap,
  });

  final MarketplaceMyListing listing;
  final MarketplaceService marketplaceService;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CcCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (listing.primaryImageUrl case final imageUrl?)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: MarketplaceImageView(
                marketplaceService: marketplaceService,
                imageUrl: imageUrl,
                height: 170,
              ),
            )
          else
            Container(
              height: 170,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 40,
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
                      label: listing.status,
                      tone: marketplaceStatusTone(listing.status),
                    ),
                    CcStatusChip(label: listing.itemCondition),
                  ],
                ),
                const SizedBox(height: 12),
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
                  '${listing.categoryName} · Listed ${formatMarketplaceDate(listing.createdAt)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'View details  →',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
