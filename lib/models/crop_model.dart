import 'price_history_model.dart';

class CropRate {
  final String id;
  final String yardId;
  final String name;
  final String gujaratiName;
  final String imageAsset;
  int arrivalBags;
  int totalQuantityKg;
  int minPrice;
  int avgPrice;
  int maxPrice;
  int changeAmount;
  double changePercentage;
  bool isRise;
  String lastUpdated;
  String priceUnit;
  bool isFavorite;
  List<PriceHistoryRecord> history;

  CropRate({
    required this.id,
    this.yardId = 'rajkot',
    required this.name,
    required this.gujaratiName,
    required this.imageAsset,
    required this.arrivalBags,
    required this.totalQuantityKg,
    required this.minPrice,
    required this.avgPrice,
    required this.maxPrice,
    required this.changeAmount,
    required this.changePercentage,
    required this.isRise,
    required this.lastUpdated,
    this.priceUnit = '20 Kg',
    this.isFavorite = false,
    required this.history,
  });

  String get displayName => name;

  List<PriceHistoryRecord> get effectiveHistory {
    if (history.isNotEmpty) return history;
    return generateDefaultHistory(minPrice, avgPrice, maxPrice);
  }

  static List<PriceHistoryRecord> generateDefaultHistory(int min, int avg, int max) {
    final List<PriceHistoryRecord> list = [];
    final now = DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final variations = [-20, 15, -30, 25, -10, 10, 0];
    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: i));
      final dateStr = '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
      final v = variations[i % variations.length];
      list.add(PriceHistoryRecord(
        date: dateStr,
        minPrice: (min + v - 10).clamp(50, 999999),
        avgPrice: (avg + v).clamp(50, 999999),
        maxPrice: (max + v + 15).clamp(50, 999999),
      ));
    }
    return list;
  }

  CropRate copyWith({
    String? id,
    String? yardId,
    String? name,
    String? gujaratiName,
    String? imageAsset,
    int? arrivalBags,
    int? totalQuantityKg,
    int? minPrice,
    int? avgPrice,
    int? maxPrice,
    int? changeAmount,
    double? changePercentage,
    bool? isRise,
    String? lastUpdated,
    String? priceUnit,
    bool? isFavorite,
    List<PriceHistoryRecord>? history,
  }) {
    return CropRate(
      id: id ?? this.id,
      yardId: yardId ?? this.yardId,
      name: name ?? this.name,
      gujaratiName: gujaratiName ?? this.gujaratiName,
      imageAsset: imageAsset ?? this.imageAsset,
      arrivalBags: arrivalBags ?? this.arrivalBags,
      totalQuantityKg: totalQuantityKg ?? this.totalQuantityKg,
      minPrice: minPrice ?? this.minPrice,
      avgPrice: avgPrice ?? this.avgPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      changeAmount: changeAmount ?? this.changeAmount,
      changePercentage: changePercentage ?? this.changePercentage,
      isRise: isRise ?? this.isRise,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      priceUnit: priceUnit ?? this.priceUnit,
      isFavorite: isFavorite ?? this.isFavorite,
      history: history ?? this.history,
    );
  }
}
