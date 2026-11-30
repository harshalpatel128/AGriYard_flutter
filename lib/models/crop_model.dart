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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'yardId': yardId,
      'name': name,
      'gujaratiName': gujaratiName,
      'imageAsset': imageAsset,
      'arrivalBags': arrivalBags,
      'totalQuantityKg': totalQuantityKg,
      'minPrice': minPrice,
      'avgPrice': avgPrice,
      'maxPrice': maxPrice,
      'changeAmount': changeAmount,
      'changePercentage': changePercentage,
      'isRise': isRise,
      'lastUpdated': lastUpdated,
      'priceUnit': priceUnit,
      'isFavorite': isFavorite,
      'history': history.map((h) => {
        'date': h.date,
        'minPrice': h.minPrice,
        'avgPrice': h.avgPrice,
        'maxPrice': h.maxPrice,
      }).toList(),
    };
  }

  factory CropRate.fromMap(Map<String, dynamic> map, {String? docId}) {
    final minP = (map['minPrice'] as num?)?.toInt() ?? 500;
    final avgP = (map['avgPrice'] as num?)?.toInt() ?? 600;
    final maxP = (map['maxPrice'] as num?)?.toInt() ?? 700;
    final arrival = (map['arrivalBags'] as num?)?.toInt() ?? 500;
    final quantity = (map['totalQuantityKg'] as num?)?.toInt() ?? (arrival * 20);

    return CropRate(
      id: docId ?? map['id']?.toString() ?? '',
      yardId: map['yardId']?.toString() ?? 'rajkot',
      name: map['name']?.toString() ?? '',
      gujaratiName: map['gujaratiName']?.toString() ?? '',
      imageAsset: map['imageAsset']?.toString() ?? 'assets/images/crop_wheat.png',
      arrivalBags: arrival,
      totalQuantityKg: quantity,
      minPrice: minP,
      avgPrice: avgP,
      maxPrice: maxP,
      changeAmount: (map['changeAmount'] as num?)?.toInt() ?? 0,
      changePercentage: (map['changePercentage'] as num?)?.toDouble() ?? 0.0,
      isRise: map['isRise'] as bool? ?? true,
      lastUpdated: map['lastUpdated']?.toString() ?? '',
      priceUnit: map['priceUnit']?.toString() ?? '20 Kg',
      isFavorite: map['isFavorite'] as bool? ?? false,
      history: () {
        final list = (map['history'] as List<dynamic>?)?.map((h) {
          return PriceHistoryRecord(
            date: h['date']?.toString() ?? '',
            minPrice: (h['minPrice'] as num?)?.toInt() ?? minP,
            avgPrice: (h['avgPrice'] as num?)?.toInt() ?? avgP,
            maxPrice: (h['maxPrice'] as num?)?.toInt() ?? maxP,
          );
        }).toList();
        if (list != null && list.isNotEmpty) return list;
        return CropRate.generateDefaultHistory(minP, avgP, maxP);
      }(),
    );
  }
}
