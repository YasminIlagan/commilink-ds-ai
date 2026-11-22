import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/cta_button.dart';
import '../widgets/initials_avatar.dart';
import 'request_commission_screen.dart';

/// Page 06 · Freelancer profile (Figma node 7:362)
class FreelancerProfileScreen extends StatelessWidget {
  const FreelancerProfileScreen({super.key, required this.service});

  final Service service;

  void _message(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _openRequest(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RequestCommissionScreen(service: service),
      ),
    );
  }

  void _openGallery(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PortfolioGalleryScreen(
          name: service.freelancerName,
          urls: service.imageUrls,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCover(context),
                  const SizedBox(height: 72),
                  _buildIdentity(),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStats(),
                        const SizedBox(height: 16),
                        _PublicInfo(freelancerId: service.freelancerId),
                        Text('About', style: AppText.title16),
                        const SizedBox(height: 6),
                        Text(
                          'I build quality work for clients across the '
                              'Philippines. ${service.description}',
                          style: AppText.body14.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Portfolio', style: AppText.title16),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => _openGallery(context),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                child: Text(
                                  'See all',
                                  style: AppText.small12Medium.copyWith(
                                    color: AppColors.wine700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildPortfolio(context),
                        const SizedBox(height: 16),
                        Text('Services', style: AppText.title16),
                        const SizedBox(height: 12),
                        _buildServiceRow(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildBottomBar(context),
        ],
      ),
    );
  }

  Widget _buildCover(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          height: 210,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.wine900, AppColors.wine700],
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _roundButton(
                    Icons.arrow_back_rounded,
                        () => Navigator.of(context).maybePop(),
                  ),
                  _roundButton(
                    Icons.favorite_border_rounded,
                        () => _message(context, 'Saved freelancers: coming later.'),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: -60,
          child: Center(
            child: Container(
              width: 120,
              height: 120,
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: InitialsAvatar(
                name: service.freelancerName,
                size: 112,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _buildIdentity() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  service.freelancerName,
                  style: AppText.heading20,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              const Tooltip(
                message: 'Verified freelancer',
                child: Icon(
                  Icons.verified_rounded,
                  size: 22,
                  color: AppColors.wine700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            service.role,
            textAlign: TextAlign.center,
            style: AppText.small12,
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    Widget cell(Widget value, String label) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              value,
              const SizedBox(height: 2),
              Text(label, style: AppText.caption11),
            ],
          ),
        ),
      );
    }

    final ratingText =
    service.reviewCount == 0 ? 'New' : service.rating.toStringAsFixed(1);

    return Row(
      children: [
        cell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ratingText, style: AppText.title16),
              const SizedBox(width: 3),
              const Icon(
                Icons.star_rounded,
                size: 18,
                color: AppColors.peach400,
              ),
            ],
          ),
          'Rating',
        ),
        const SizedBox(width: 10),
        cell(Text('${service.reviewCount}', style: AppText.title16), 'Reviews'),
        const SizedBox(width: 10),
        cell(
          Text('${service.deliveryDays} days', style: AppText.title16),
          'Avg. delivery',
        ),
      ],
    );
  }

  Widget _buildPortfolio(BuildContext context) {
    final urls = service.imageUrls;

    Widget tile(String? url) {
      return Expanded(
        child: GestureDetector(
          onTap: url == null ? null : () => _showImage(context, url),
          child: Container(
            height: 104,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFCEEE1), Color(0xFFF5E1E6)],
              ),
            ),
            child: url == null
                ? const Icon(
              Icons.image_outlined,
              size: 24,
              color: AppColors.wine500,
            )
                : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.broken_image_outlined,
                color: AppColors.wine500,
              ),
            ),
          ),
        ),
      );
    }

    // Real portfolio images from "Post a service" (placeholders if none).
    String? at(int i) => i < urls.length ? urls[i] : null;

    return Row(
      children: [
        tile(at(0)),
        const SizedBox(width: 10),
        tile(at(1)),
        const SizedBox(width: 10),
        tile(at(2)),
      ],
    );
  }

  Widget _buildServiceRow() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.peach100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.work_outline_rounded,
              size: 22,
              color: AppColors.wine700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title,
                  style: AppText.label14,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${service.deliveryDays} days · from ${formatPeso(service.price)}',
                  style: AppText.small12,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Row(
            children: [
              Material(
                color: AppColors.surface,
                shape: const CircleBorder(
                  side: BorderSide(color: AppColors.border),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () =>
                      _message(context, 'Chat is coming in a later step.'),
                  child: const SizedBox(
                    width: 60,
                    height: 60,
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 22,
                      color: AppColors.wine700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CtaButton(
                  label: 'Request commission',
                  height: 60,
                  onPressed: () => _openRequest(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows the freelancer's location and school (public info only).
class _PublicInfo extends StatelessWidget {
  const _PublicInfo({required this.freelancerId});

  final String freelancerId;

  Future<Map<String, dynamic>?> _load() {
    return Supabase.instance.client
        .from('profiles')
        .select('location, school')
        .eq('id', freelancerId)
        .maybeSingle();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _load(),
      builder: (context, snap) {
        final data = snap.data;
        final location = ((data?['location'] ?? '') as String).trim();
        final school = ((data?['school'] ?? '') as String).trim();
        if (location.isEmpty && school.isEmpty) return const SizedBox.shrink();

        Widget row(IconData icon, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.wine700),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: AppText.body14)),
            ],
          ),
        );

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              if (location.isNotEmpty)
                row(Icons.location_on_outlined, location),
              if (school.isNotEmpty) row(Icons.school_outlined, school),
            ],
          ),
        );
      },
    );
  }
}

/// Opens one portfolio image big (pinch to zoom, tap outside to close).
void _showImage(BuildContext context, String url) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (dialogContext) => GestureDetector(
      onTap: () => Navigator.of(dialogContext).pop(),
      child: Center(
        child: InteractiveViewer(
          child: Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white,
              size: 48,
            ),
          ),
        ),
      ),
    ),
  );
}

/// "See all" page for the portfolio.
class _PortfolioGalleryScreen extends StatelessWidget {
  const _PortfolioGalleryScreen({required this.name, required this.urls});

  final String name;
  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(title: 'Portfolio'),
            Expanded(
              child: urls.isEmpty
                  ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.image_outlined,
                        size: 32,
                        color: AppColors.textTertiary,
                      ),
                      const SizedBox(height: 12),
                      Text('No portfolio yet', style: AppText.title16),
                      const SizedBox(height: 4),
                      Text(
                        '$name hasn\u2019t added portfolio images yet.',
                        textAlign: TextAlign.center,
                        style: AppText.small12,
                      ),
                    ],
                  ),
                ),
              )
                  : GridView.builder(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: urls.length,
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => _showImage(context, urls[i]),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: AppColors.peach100,
                    ),
                    child: Image.network(
                      urls[i],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.wine500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}