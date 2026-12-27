/// نموذج الآلية (عجلة أو مولدة) مطابق 1:1 لنسخة الويب
class Vehicle {
  final String id;
  final String kind; // 'veh' or 'gen'
  final int ord;
  final String plate;
  final String numType;
  final String letter;
  final String model;
  final String numOwner;
  final String type;
  final String owner;
  final String chassis;
  final String regExp;
  final String loadReg;
  final String loadReal;
  final String skip;
  final String regInfo;
  final String realState;
  final String gps;
  final String duty;
  final String complex;
  final String genNo;
  final String notes;
  final String regFront;
  final String regBack;
  final List<String> photos;
  final String driver;
  final String regStart;
  final String tireDate;
  final String tireF;
  final String tireR;
  final int ct;

  const Vehicle({
    required this.id,
    this.kind = 'veh',
    this.ord = 999999,
    this.plate = '',
    this.numType = '',
    this.letter = '',
    this.model = '',
    this.numOwner = '',
    this.type = '',
    this.owner = '',
    this.chassis = '',
    this.regExp = '',
    this.loadReg = '',
    this.loadReal = '',
    this.skip = '',
    this.regInfo = '',
    this.realState = '',
    this.gps = '',
    this.duty = '',
    this.complex = '',
    this.genNo = '',
    this.notes = '',
    this.regFront = '',
    this.regBack = '',
    this.photos = const [],
    this.driver = '',
    this.regStart = '',
    this.tireDate = '',
    this.tireF = '',
    this.tireR = '',
    this.ct = 0,
  });

  bool get isGen => kind == 'gen';

  String get displayName {
    if (isGen) return type.isNotEmpty ? type : genNo;
    final parts = [plate, type].where((e) => e.isNotEmpty).toList();
    return parts.join(' — ');
  }

  String get title => isGen ? type : (plate.isNotEmpty ? plate : type);

  String get subtitle =>
      [type, owner].where((e) => e.isNotEmpty).join(' • ');

  String field(String key) {
    switch (key) {
      case 'plate':
        return plate;
      case 'numType':
        return numType;
      case 'letter':
        return letter;
      case 'model':
        return model;
      case 'numOwner':
        return numOwner;
      case 'type':
        return type;
      case 'owner':
        return owner;
      case 'chassis':
        return chassis;
      case 'regExp':
        return regExp;
      case 'loadReg':
        return loadReg;
      case 'loadReal':
        return loadReal;
      case 'skip':
        return skip;
      case 'regInfo':
        return regInfo;
      case 'realState':
        return realState;
      case 'gps':
        return gps;
      case 'duty':
        return duty;
      case 'complex':
        return complex;
      case 'genNo':
        return genNo;
      case 'notes':
        return notes;
      default:
        return '';
    }
  }

  factory Vehicle.fromJson(String id, Map<String, dynamic> json) {
    final rawPhotos = json['photos'];
    final photosList = rawPhotos is List
        ? rawPhotos.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    return Vehicle(
      id: id,
      kind: (json['kind'] ?? 'veh').toString(),
      ord: (json['ord'] is num) ? (json['ord'] as num).toInt() : 999999,
      plate: (json['plate'] ?? '').toString(),
      numType: (json['numType'] ?? '').toString(),
      letter: (json['letter'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      numOwner: (json['numOwner'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      owner: (json['owner'] ?? '').toString(),
      chassis: (json['chassis'] ?? '').toString(),
      regExp: (json['regExp'] ?? '').toString(),
      loadReg: (json['loadReg'] ?? '').toString(),
      loadReal: (json['loadReal'] ?? '').toString(),
      skip: (json['skip'] ?? '').toString(),
      regInfo: (json['regInfo'] ?? '').toString(),
      realState: (json['realState'] ?? '').toString(),
      gps: (json['gps'] ?? '').toString(),
      duty: (json['duty'] ?? '').toString(),
      complex: (json['complex'] ?? '').toString(),
      genNo: (json['genNo'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      regFront: (json['regFront'] ?? '').toString(),
      regBack: (json['regBack'] ?? '').toString(),
      photos: photosList,
      driver: (json['driver'] ?? '').toString(),
      regStart: (json['regStart'] ?? '').toString(),
      tireDate: (json['tireDate'] ?? '').toString(),
      tireF: (json['tireF'] ?? '').toString(),
      tireR: (json['tireR'] ?? '').toString(),
      ct: (json['ct'] is num) ? (json['ct'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'ord': ord,
        'plate': plate,
        'numType': numType,
        'letter': letter,
        'model': model,
        'numOwner': numOwner,
        'type': type,
        'owner': owner,
        'chassis': chassis,
        'regExp': regExp,
        'loadReg': loadReg,
        'loadReal': loadReal,
        'skip': skip,
        'regInfo': regInfo,
        'realState': realState,
        'gps': gps,
        'duty': duty,
        'complex': complex,
        'genNo': genNo,
        'notes': notes,
        'regFront': regFront,
        'regBack': regBack,
        'photos': photos,
        'driver': driver,
        'regStart': regStart,
        'tireDate': tireDate,
        'tireF': tireF,
        'tireR': tireR,
        'ct': ct,
      };

  Vehicle copyWith({
    String? id,
    String? kind,
    int? ord,
    String? plate,
    String? numType,
    String? letter,
    String? model,
    String? numOwner,
    String? type,
    String? owner,
    String? chassis,
    String? regExp,
    String? loadReg,
    String? loadReal,
    String? skip,
    String? regInfo,
    String? realState,
    String? gps,
    String? duty,
    String? complex,
    String? genNo,
    String? notes,
    String? regFront,
    String? regBack,
    List<String>? photos,
    String? driver,
    String? regStart,
    String? tireDate,
    String? tireF,
    String? tireR,
    int? ct,
  }) {
    return Vehicle(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      ord: ord ?? this.ord,
      plate: plate ?? this.plate,
      numType: numType ?? this.numType,
      letter: letter ?? this.letter,
      model: model ?? this.model,
      numOwner: numOwner ?? this.numOwner,
      type: type ?? this.type,
      owner: owner ?? this.owner,
      chassis: chassis ?? this.chassis,
      regExp: regExp ?? this.regExp,
      loadReg: loadReg ?? this.loadReg,
      loadReal: loadReal ?? this.loadReal,
      skip: skip ?? this.skip,
      regInfo: regInfo ?? this.regInfo,
      realState: realState ?? this.realState,
      gps: gps ?? this.gps,
      duty: duty ?? this.duty,
      complex: complex ?? this.complex,
      genNo: genNo ?? this.genNo,
      notes: notes ?? this.notes,
      regFront: regFront ?? this.regFront,
      regBack: regBack ?? this.regBack,
      photos: photos ?? this.photos,
      driver: driver ?? this.driver,
      regStart: regStart ?? this.regStart,
      tireDate: tireDate ?? this.tireDate,
      tireF: tireF ?? this.tireF,
      tireR: tireR ?? this.tireR,
      ct: ct ?? this.ct,
    );
  }
}
