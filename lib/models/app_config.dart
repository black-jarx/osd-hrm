/// إعدادات الاستقطاعات والضمان الاجتماعي
class AppConfig {
  final num zman;
  final num late;
  final num div;
  final num ssAmt;
  final bool excl;

  const AppConfig({
    this.zman = 0,
    this.late = 5000,
    this.div = 30,
    this.ssAmt = 29750,
    this.excl = false,
  });

  factory AppConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AppConfig();
    final divVal = num.tryParse('${json['div'] ?? 30}') ?? 30;
    return AppConfig(
      zman: num.tryParse('${json['zman'] ?? 0}') ?? 0,
      late: num.tryParse('${json['late'] ?? 5000}') ?? 5000,
      div: divVal < 1 ? 30 : divVal,
      ssAmt: num.tryParse('${json['ssAmt'] ?? 29750}') ?? 29750,
      excl: json['excl'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'zman': zman,
        'late': late,
        'div': div,
        'ssAmt': ssAmt,
        'excl': excl,
      };

  AppConfig copyWith({
    num? zman,
    num? late,
    num? div,
    num? ssAmt,
    bool? excl,
  }) {
    return AppConfig(
      zman: zman ?? this.zman,
      late: late ?? this.late,
      div: div ?? this.div,
      ssAmt: ssAmt ?? this.ssAmt,
      excl: excl ?? this.excl,
    );
  }
}
