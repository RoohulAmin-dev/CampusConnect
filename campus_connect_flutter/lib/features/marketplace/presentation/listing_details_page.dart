import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/cc_button.dart';
import '../../../core/widgets/cc_card.dart';
import '../../../core/widgets/cc_feedback.dart';
import '../../../core/widgets/cc_status_chip.dart';
import '../../messaging/data/messaging_service.dart';
import '../data/marketplace_service.dart';
import '../data/marketplace_values.dart';
import '../models/marketplace_listing.dart';
import 'marketplace_image_view.dart';
import 'marketplace_ui_helpers.dart';

class ListingDetailsPage extends StatefulWidget {
  const ListingDetailsPage({
    required this.marketplaceService,
    required this.listingId,
    this.messagingService,
    this.currentUserId,
    super.key,
  });

  final MarketplaceService marketplaceService;
  final int listingId;
  final MessagingService? messagingService;
  final int? currentUserId;

  @override
  State<ListingDetailsPage> createState() => _ListingDetailsPageState();
}

class _ListingDetailsPageState extends State<ListingDetailsPage> {
  MarketplaceListing? _listing;
  List<MarketplaceListingImage> _images = const [];
  String? _errorMessage;
  String? _imageError;
  String? _messageError;
  bool _isLoading = true;
  bool _isStartingMessage = false;

  @override
  void initState() {
    super.initState();
    _loadListing();
  }

  Future<void> _loadListing() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _imageError = null;
    });
    try {
      if (widget.listingId <= 0) {
        throw const ApiException(message: 'The listing ID is invalid.');
      }
      final listing = await widget.marketplaceService.getListing(
        widget.listingId,
      );
      List<MarketplaceListingImage> images = const [];
      String? imageError;
      try {
        images = await widget.marketplaceService.getListingImages(
          widget.listingId,
        );
      } on ApiException catch (exception) {
        imageError = exception.message;
      }
      if (!mounted) return;
      setState(() {
        _listing = listing;
        _images = images;
        _imageError = imageError;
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

  Future<void> _messageSeller(MarketplaceListing listing) async {
    final messagingService = widget.messagingService;
    if (messagingService == null || _isStartingMessage) return;
    setState(() {
      _isStartingMessage = true;
      _messageError = null;
    });
    try {
      final conversation = await messagingService.startConversation(
        listing.sellerUserId,
      );
      if (!mounted) return;
      context.go('/messages/${conversation.conversationId}');
    } on ApiException catch (exception) {
      if (!mounted) return;
      setState(() {
        _messageError = exception.message;
        _isStartingMessage = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _messageError = exception.message;
        _isStartingMessage = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CcButton(
            label: 'Back to Marketplace',
            icon: Icons.arrow_back,
            style: CcButtonStyle.quiet,
            onPressed: () => context.go('/marketplace'),
          ),
        ),
        const SizedBox(height: 12),
        if (_isLoading)
          const SizedBox(
            height: 240,
            child: CcLoadingIndicator(message: 'Loading listing…'),
          )
        else if (_errorMessage != null)
          CcErrorState(message: _errorMessage!, onRetry: _loadListing)
        else if (_listing != null)
          _buildListing(context, _listing!),
      ],
    );
  }

  Widget _buildListing(BuildContext context, MarketplaceListing listing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CcCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  CcStatusChip(
                    label: listing.status ?? 'Available',
                    tone: marketplaceStatusTone(listing.status ?? 'Available'),
                  ),
                  CcStatusChip(label: listing.itemCondition),
                  CcStatusChip(label: listing.categoryName),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                listing.title,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                formatMarketplacePrice(listing.price),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final imageSection = _buildImages(context);
            final information = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildListingInformation(context, listing),
                const SizedBox(height: 20),
                _buildSeller(context, listing),
              ],
            );
            if (constraints.maxWidth >= 1000) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: imageSection),
                  const SizedBox(width: 20),
                  Expanded(flex: 5, child: information),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [imageSection, const SizedBox(height: 20), information],
            );
          },
        ),
      ],
    );
  }

  Widget _buildImages(BuildContext context) {
    return CcCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Listing Photos',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          if (_imageError != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CcInlineError(message: _imageError!),
                CcButton(
                  label: 'Retry listing data',
                  style: CcButtonStyle.quiet,
                  onPressed: _isLoading ? null : _loadListing,
                ),
              ],
            )
          else if (_images.isEmpty)
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.image_not_supported_outlined,
                      size: 38,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No photos for this listing.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final imageWidth = math.min(
                  560.0,
                  math.max(240.0, constraints.maxWidth),
                );
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var index = 0; index < _images.length; index++) ...[
                        if (index > 0) const SizedBox(width: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: imageWidth,
                            child: MarketplaceImageView(
                              marketplaceService: widget.marketplaceService,
                              imageUrl: _images[index].imageUrl,
                              height: 300,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildListingInformation(
    BuildContext context,
    MarketplaceListing listing,
  ) {
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Listing Information',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          if (listing.description?.trim().isNotEmpty == true)
            Text(
              listing.description!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(height: 1.5),
            )
          else
            Text(
              'No description was provided.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 18),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          const SizedBox(height: 14),
          _ListingInfoRow(label: 'Category', value: listing.categoryName),
          const SizedBox(height: 10),
          _ListingInfoRow(label: 'Condition', value: listing.itemCondition),
          const SizedBox(height: 10),
          _ListingInfoRow(
            label: 'Listed',
            value: formatMarketplaceDate(listing.createdAt),
          ),
          if (listing.updatedAt != null) ...[
            const SizedBox(height: 10),
            _ListingInfoRow(
              label: 'Updated',
              value: formatMarketplaceDate(listing.updatedAt!),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSeller(BuildContext context, MarketplaceListing listing) {
    final canMessage =
        widget.messagingService != null &&
        listing.sellerUserId != 0 &&
        listing.sellerUserId != widget.currentUserId;
    return CcCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Seller',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                foregroundColor: Theme.of(context).colorScheme.primary,
                child: const Icon(Icons.person_outline),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  listing.sellerName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (canMessage) ...[
            const SizedBox(height: 16),
            if (_messageError != null) ...[
              CcInlineError(message: _messageError!),
              const SizedBox(height: 10),
            ],
            CcButton(
              label: _isStartingMessage ? 'Opening…' : 'Message seller',
              icon: Icons.chat_bubble_outline,
              style: CcButtonStyle.secondary,
              isLoading: _isStartingMessage,
              expand: true,
              onPressed: _isStartingMessage
                  ? null
                  : () => _messageSeller(listing),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListingInfoRow extends StatelessWidget {
  const _ListingInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
  }
}
