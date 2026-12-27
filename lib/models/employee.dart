/// نموذج الموظف مطابق 1:1 لنسخة الويب
class Employee {
  final String id;
  final int ord;
  final String name;
  final String fp;
  final String phone;
  final String cc;
  final String dept;
  final String spec;
  final String start;
  final String shift;
  final num nom;
  final num allow;
  final String allowDate;
  final bool ss;
  final String notes;
  final String photo;
  final List<String> photos;
  final int ct;

  const Employee({
    required this.id,
    this.ord = 999999,
    this.name = '',
    this.fp = '',
    this.phone = '',
    this.cc = 'مشترك',
    this.dept = 'الادارة',
    this.spec = '',
    this.start = '',
    this.shift = 'صباحي',
    this.nom = 0,
    this.allow = 0,
    this.allowDate = '',
    this.ss = false,
    this.notes = '',
    this.photo = '',
    this.photos = const [],
    this.ct = 0,
  });

  /// الراتب الكلي = الاسمي + المخصصات
  num get totalSalary => nom + allow;

  factory Employee.fromJson(String id, Map<String, dynamic> json) {
    final rawPhotos = json['photos'];
    final photosList = rawPhotos is List
        ? rawPhotos.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    return Employee(
      id: id,
      ord: (json['ord'] is num) ? (json['ord'] as num).toInt() : 999999,
      name: (json['name'] ?? '').toString(),
      fp: (json['fp'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      cc: (json['cc'] ?? '').toString(),
      dept: (json['dept'] ?? '').toString(),
      spec: (json['spec'] ?? '').toString(),
      start: (json['start'] ?? '').toString(),
      shift: (json['shift'] ?? '').toString(),
      nom: num.tryParse('${json['nom'] ?? 0}') ?? 0,
      allow: num.tryParse('${json['allow'] ?? 0}') ?? 0,
      allowDate: (json['allowDate'] ?? '').toString(),
      ss: json['ss'] == true,
      notes: (json['notes'] ?? '').toString(),
      photo: (json['photo'] ?? '').toString(),
      photos: photosList,
      ct: (json['ct'] is num) ? (json['ct'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'ord': ord,
        'name': name,
        'fp': fp,
        'phone': phone,
        'cc': cc,
        'dept': dept,
        'spec': spec,
        'start': start,
        'shift': shift,
        'nom': nom,
        'allow': allow,
        'allowDate': allowDate,
        'ss': ss,
        'notes': notes,
        'photo': photo,
        'photos': photos,
        'ct': ct,
      };

  Employee copyWith({
    String? id,
    int? ord,
    String? name,
    String? fp,
    String? phone,
    String? cc,
    String? dept,
    String? spec,
    String? start,
    String? shift,
    num? nom,
    num? allow,
    String? allowDate,
    bool? ss,
    String? notes,
    String? photo,
    List<String>? photos,
    int? ct,
  }) {
    return Employee(
      id: id ?? this.id,
      ord: ord ?? this.ord,
      name: name ?? this.name,
      fp: fp ?? this.fp,
      phone: phone ?? this.phone,
      cc: cc ?? this.cc,
      dept: dept ?? this.dept,
      spec: spec ?? this.spec,
      start: start ?? this.start,
      shift: shift ?? this.shift,
      nom: nom ?? this.nom,
      allow: allow ?? this.allow,
      allowDate: allowDate ?? this.allowDate,
      ss: ss ?? this.ss,
      notes: notes ?? this.notes,
      photo: photo ?? this.photo,
      photos: photos ?? this.photos,
      ct: ct ?? this.ct,
    );
  }
}
