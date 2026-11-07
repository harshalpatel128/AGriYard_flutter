import 'package:flutter/material.dart';
import '../../resources/resources.dart';
import '../../services/app_state.dart';
import '../../models/crop_model.dart';
import '../../widgets/yard_selector_bar.dart';
import 'crop_detail_screen.dart';


// Screen displaying daily market prices for all crops
class MarketRatesScreen extends StatelessWidget {
  final bool isTab;
  final ValueChanged<int>? onNavigateTab;
  const MarketRatesScreen({super.key, this.isTab = true, this.onNavigateTab});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        leading: isTab
            ? null
            : IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: AppDimensions.iconM,
                  color: AppColors.textDark,
                ),
                onPressed: () => Navigator.pop(context),
              ),
        title: const Column(
          children: [
            Text(
              AppStrings.marketRatesTitle,
              style: TextStyle(
                fontSize: AppDimensions.textXXL,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: 2),
            Text(
              AppStrings.marketRatesUnit,
              style: TextStyle(
                fontSize: AppDimensions.textSM,             

                fontWeight: FontWeight.normal,
                color: AppColors.textLight,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            const YardSelectorBar(),
            const SizedBox(height: 6),
            ListenableBuilder(
              listenable: AppState(),
              builder: (context, _) {
                final currentYard = AppState().currentYard;
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.screenPaddingH,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: AppColors.primaryGreen),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Market: ${currentYard.name}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMedium,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const Divider(height: 12, color: AppColors.borderLight),
            Expanded(
              child: ListenableBuilder(
                listenable: AppState(),
                builder: (context, _) {
                  final crops = AppState().cropsForSelectedYard;
                  if (crops.isEmpty) {
                    return const Center(
                      child: Text(
                        'No crops available for this yard',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.screenPaddingH,
                      vertical: AppDimensions.paddingM,
                    ),
                    itemCount: crops.length + 1,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 20, color: AppColors.borderLight),
                    itemBuilder: (context, index) {
                      if (index < crops.length) {
                        return _buildCropRateRow(context, crops[index]);
                      } else {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              AppStrings.marketRatesDisclaimer,
                              style: TextStyle(
                                fontSize: AppDimensions.textSM,
                                color: AppColors.textMuted,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCropRateRow(BuildContext context, CropRate crop) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CropDetailScreen(crop: crop)),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.paddingXS),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _cropBackground(crop.id),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: Image.asset(
                crop.imageAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.eco, color: AppColors.primaryGreen),
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    crop.displayName,
                    style: const TextStyle(
                      fontSize: AppDimensions.textM,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _rateStat(
                        AppStrings.marketArrival,
                        '${crop.arrivalBags} ${AppConstants.arrivalUnit}',
                      ),
                      _rateStat(
                        AppStrings.marketMin,
                        '${AppConstants.currencySymbol}${crop.minPrice}',
                      ),
                      _rateStat(
                        AppStrings.marketAvg,
                        '${AppConstants.currencySymbol}${crop.avgPrice}',
                      ),
                      _rateStat(
                        AppStrings.marketMax,
                        '${AppConstants.currencySymbol}${crop.maxPrice}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            SizedBox(
              width: 46,
              height: AppDimensions.buttonHeightSm,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  maximumSize: const Size(46, AppDimensions.buttonHeightSm),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CropDetailScreen(crop: crop),
                    ),
                  );
                },
                child: const Text(
                  AppStrings.marketViewDetails,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppDimensions.textS,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rateStat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: AppColors.textLight),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryGreen,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Color _cropBackground(String cropId) {
    return switch (cropId) {
      'wheat' || 'chana' => const Color(0xFFFFF3D5),
      'soyabean' || 'tuver' => const Color(0xFFF0F9D8),
      'cotton' || 'garlic' => const Color(0xFFF1F3F5),
      _ => const Color(0xFFF6F8F6),
    };
  }
}
