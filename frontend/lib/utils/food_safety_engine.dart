class FoodSafetyResult {
  final String status;
  final int score;
  final List<String> reasons;
  final List<String> flags;
  final int qualityScore;
  final double foodAgeHours;
  final double hoursRemaining;

  const FoodSafetyResult({
    required this.status,
    required this.score,
    required this.reasons,
    required this.flags,
    required this.qualityScore,
    required this.foodAgeHours,
    required this.hoursRemaining,
  });

  Map<String, dynamic> toJson() => {
        'status': status,
        'score': score,
        'reasons': reasons,
        'flags': flags,
        'quality_score': qualityScore,
        'food_age_hours': foodAgeHours,
        'hours_remaining': hoursRemaining,
      };
}

class FoodSafetyEngine {
  static FoodSafetyResult evaluate({
    required String foodType,
    required String category,
    required DateTime cookedTime,
    required DateTime currentTime,
    required String storageType,
    required String packagingType,
    required bool reheated,
    required int reheatedCount,
    required String smellCondition,
    required List<String> flags,
    required int qualityScore,
  }) {
    final normalizedType = foodType.toLowerCase();
    final foodAgeHours = currentTime.difference(cookedTime).inMinutes / 60;
    final reasons = <String>[];
    var score = 100;
    var highRisk = false;
    var mediumRisk = false;

    void addReason(String reason) {
      if (!reasons.contains(reason)) reasons.add(reason);
    }

    if (flags.contains('mold_detected')) {
      score -= 50;
      highRisk = true;
      addReason('Mold detected in the uploaded image');
    }
    if (flags.contains('discoloration')) {
      score -= 20;
      addReason('Visible discoloration detected');
    }
    if (flags.contains('burnt')) {
      score -= 10;
      addReason('Burnt areas detected');
    }
    if (flags.contains('contaminated')) {
      score -= 20;
      addReason('Visible contamination detected');
    }

    if (smellCondition == 'Bad') {
      score -= 40;
      highRisk = true;
      addReason('Bad smell reported');
    } else if (smellCondition == 'Slightly off') {
      score -= 15;
      mediumRisk = true;
      addReason('Slight smell issue reported');
    }

    if (packagingType == 'Open') {
      score -= 10;
      mediumRisk = true;
      addReason('Open packaging increases contamination risk');
    } else if (packagingType == 'Sealed') {
      addReason('Sealed packaging reduces contamination risk');
    }

    if (reheated && reheatedCount > 1) {
      score -= 15;
      mediumRisk = true;
      addReason('Food has been reheated multiple times');
    }

    if (storageType == 'Room Temp' && foodAgeHours > 4) {
      score -= 40;
      highRisk = true;
      addReason('Food stayed at room temperature for more than 4 hours');
    }

    if ((normalizedType.contains('non') || normalizedType.contains('meat')) &&
        storageType != 'Refrigerated' &&
        foodAgeHours > 2) {
      highRisk = true;
      addReason('Non-veg food exceeded the 2-hour unrefrigerated limit');
    }

    if (foodAgeHours >= 3 && foodAgeHours <= 6) {
      mediumRisk = true;
      addReason('Food age is in the medium-risk window');
    }

    if (storageType == 'Refrigerated') {
      addReason('Food was stored under refrigeration');
    }

    if (foodAgeHours < 4 && flags.isEmpty && smellCondition == 'Normal') {
      addReason('Fresh food profile with no major AI issues');
    }

    score = score.clamp(0, 100).toInt();

    String status;
    if (highRisk || score < 50) {
      status = 'UNSAFE';
    } else if (mediumRisk || score < 80) {
      status = 'REVIEW';
    } else {
      status = 'SAFE';
    }

    final shelfLifeHours = _shelfLifeHours(
      category: category,
      foodType: foodType,
      storageType: storageType,
    );

    return FoodSafetyResult(
      status: status,
      score: score,
      reasons: reasons,
      flags: flags,
      qualityScore: qualityScore,
      foodAgeHours: foodAgeHours,
      hoursRemaining: (shelfLifeHours - foodAgeHours).clamp(0, shelfLifeHours),
    );
  }

  static double _shelfLifeHours({
    required String category,
    required String foodType,
    required String storageType,
  }) {
    final normalizedCategory = category.toLowerCase();
    final normalizedType = foodType.toLowerCase();

    double base;
    if (normalizedType.contains('non')) {
      base = storageType == 'Refrigerated' ? 6 : 2;
    } else if (normalizedCategory.contains('rice')) {
      base = storageType == 'Refrigerated' ? 8 : 4;
    } else if (normalizedCategory.contains('curry')) {
      base = storageType == 'Refrigerated' ? 10 : 5;
    } else if (normalizedCategory.contains('bread') || normalizedCategory.contains('snack')) {
      base = storageType == 'Refrigerated' ? 12 : 6;
    } else {
      base = storageType == 'Refrigerated' ? 10 : 4;
    }

    return base;
  }
}
