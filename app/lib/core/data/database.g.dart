// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $PropertiesTable extends Properties
    with TableInfo<$PropertiesTable, Property> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PropertiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countyMeta = const VerificationMeta('county');
  @override
  late final GeneratedColumn<String> county = GeneratedColumn<String>(
    'county',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _appraisalDistrictMeta = const VerificationMeta(
    'appraisalDistrict',
  );
  @override
  late final GeneratedColumn<String> appraisalDistrict =
      GeneratedColumn<String>(
        'appraisal_district',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _totalAcresMeta = const VerificationMeta(
    'totalAcres',
  );
  @override
  late final GeneratedColumn<double> totalAcres = GeneratedColumn<double>(
    'total_acres',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wildlifeAcresMeta = const VerificationMeta(
    'wildlifeAcres',
  );
  @override
  late final GeneratedColumn<double> wildlifeAcres = GeneratedColumn<double>(
    'wildlife_acres',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ecoregionMeta = const VerificationMeta(
    'ecoregion',
  );
  @override
  late final GeneratedColumn<String> ecoregion = GeneratedColumn<String>(
    'ecoregion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String>
  accountNumbers = GeneratedColumn<String>(
    'account_numbers',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<List<String>>($PropertiesTable.$converteraccountNumbers);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> owners =
      GeneratedColumn<String>(
        'owners',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<String>>($PropertiesTable.$converterowners);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    name,
    county,
    appraisalDistrict,
    totalAcres,
    wildlifeAcres,
    ecoregion,
    accountNumbers,
    owners,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'properties';
  @override
  VerificationContext validateIntegrity(
    Insertable<Property> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedByMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('county')) {
      context.handle(
        _countyMeta,
        county.isAcceptableOrUnknown(data['county']!, _countyMeta),
      );
    }
    if (data.containsKey('appraisal_district')) {
      context.handle(
        _appraisalDistrictMeta,
        appraisalDistrict.isAcceptableOrUnknown(
          data['appraisal_district']!,
          _appraisalDistrictMeta,
        ),
      );
    }
    if (data.containsKey('total_acres')) {
      context.handle(
        _totalAcresMeta,
        totalAcres.isAcceptableOrUnknown(data['total_acres']!, _totalAcresMeta),
      );
    }
    if (data.containsKey('wildlife_acres')) {
      context.handle(
        _wildlifeAcresMeta,
        wildlifeAcres.isAcceptableOrUnknown(
          data['wildlife_acres']!,
          _wildlifeAcresMeta,
        ),
      );
    }
    if (data.containsKey('ecoregion')) {
      context.handle(
        _ecoregionMeta,
        ecoregion.isAcceptableOrUnknown(data['ecoregion']!, _ecoregionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Property map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Property(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      county: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}county'],
      ),
      appraisalDistrict: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appraisal_district'],
      ),
      totalAcres: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_acres'],
      ),
      wildlifeAcres: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}wildlife_acres'],
      ),
      ecoregion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ecoregion'],
      ),
      accountNumbers: $PropertiesTable.$converteraccountNumbers.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}account_numbers'],
        )!,
      ),
      owners: $PropertiesTable.$converterowners.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}owners'],
        )!,
      ),
    );
  }

  @override
  $PropertiesTable createAlias(String alias) {
    return $PropertiesTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converteraccountNumbers =
      const StringListConverter();
  static TypeConverter<List<String>, String> $converterowners =
      const StringListConverter();
}

class Property extends DataClass implements Insertable<Property> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String name;
  final String? county;
  final String? appraisalDistrict;
  final double? totalAcres;
  final double? wildlifeAcres;
  final String? ecoregion;

  /// Appraisal account numbers, as JSON text.
  final List<String> accountNumbers;

  /// Owner names, as JSON text.
  final List<String> owners;
  const Property({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.name,
    this.county,
    this.appraisalDistrict,
    this.totalAcres,
    this.wildlifeAcres,
    this.ecoregion,
    required this.accountNumbers,
    required this.owners,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['updated_by'] = Variable<String>(updatedBy);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || county != null) {
      map['county'] = Variable<String>(county);
    }
    if (!nullToAbsent || appraisalDistrict != null) {
      map['appraisal_district'] = Variable<String>(appraisalDistrict);
    }
    if (!nullToAbsent || totalAcres != null) {
      map['total_acres'] = Variable<double>(totalAcres);
    }
    if (!nullToAbsent || wildlifeAcres != null) {
      map['wildlife_acres'] = Variable<double>(wildlifeAcres);
    }
    if (!nullToAbsent || ecoregion != null) {
      map['ecoregion'] = Variable<String>(ecoregion);
    }
    {
      map['account_numbers'] = Variable<String>(
        $PropertiesTable.$converteraccountNumbers.toSql(accountNumbers),
      );
    }
    {
      map['owners'] = Variable<String>(
        $PropertiesTable.$converterowners.toSql(owners),
      );
    }
    return map;
  }

  PropertiesCompanion toCompanion(bool nullToAbsent) {
    return PropertiesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      county: county == null && nullToAbsent
          ? const Value.absent()
          : Value(county),
      appraisalDistrict: appraisalDistrict == null && nullToAbsent
          ? const Value.absent()
          : Value(appraisalDistrict),
      totalAcres: totalAcres == null && nullToAbsent
          ? const Value.absent()
          : Value(totalAcres),
      wildlifeAcres: wildlifeAcres == null && nullToAbsent
          ? const Value.absent()
          : Value(wildlifeAcres),
      ecoregion: ecoregion == null && nullToAbsent
          ? const Value.absent()
          : Value(ecoregion),
      accountNumbers: Value(accountNumbers),
      owners: Value(owners),
    );
  }

  factory Property.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Property(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      county: serializer.fromJson<String?>(json['county']),
      appraisalDistrict: serializer.fromJson<String?>(
        json['appraisalDistrict'],
      ),
      totalAcres: serializer.fromJson<double?>(json['totalAcres']),
      wildlifeAcres: serializer.fromJson<double?>(json['wildlifeAcres']),
      ecoregion: serializer.fromJson<String?>(json['ecoregion']),
      accountNumbers: serializer.fromJson<List<String>>(json['accountNumbers']),
      owners: serializer.fromJson<List<String>>(json['owners']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'updatedBy': serializer.toJson<String>(updatedBy),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'county': serializer.toJson<String?>(county),
      'appraisalDistrict': serializer.toJson<String?>(appraisalDistrict),
      'totalAcres': serializer.toJson<double?>(totalAcres),
      'wildlifeAcres': serializer.toJson<double?>(wildlifeAcres),
      'ecoregion': serializer.toJson<String?>(ecoregion),
      'accountNumbers': serializer.toJson<List<String>>(accountNumbers),
      'owners': serializer.toJson<List<String>>(owners),
    };
  }

  Property copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? name,
    Value<String?> county = const Value.absent(),
    Value<String?> appraisalDistrict = const Value.absent(),
    Value<double?> totalAcres = const Value.absent(),
    Value<double?> wildlifeAcres = const Value.absent(),
    Value<String?> ecoregion = const Value.absent(),
    List<String>? accountNumbers,
    List<String>? owners,
  }) => Property(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
    county: county.present ? county.value : this.county,
    appraisalDistrict: appraisalDistrict.present
        ? appraisalDistrict.value
        : this.appraisalDistrict,
    totalAcres: totalAcres.present ? totalAcres.value : this.totalAcres,
    wildlifeAcres: wildlifeAcres.present
        ? wildlifeAcres.value
        : this.wildlifeAcres,
    ecoregion: ecoregion.present ? ecoregion.value : this.ecoregion,
    accountNumbers: accountNumbers ?? this.accountNumbers,
    owners: owners ?? this.owners,
  );
  Property copyWithCompanion(PropertiesCompanion data) {
    return Property(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      county: data.county.present ? data.county.value : this.county,
      appraisalDistrict: data.appraisalDistrict.present
          ? data.appraisalDistrict.value
          : this.appraisalDistrict,
      totalAcres: data.totalAcres.present
          ? data.totalAcres.value
          : this.totalAcres,
      wildlifeAcres: data.wildlifeAcres.present
          ? data.wildlifeAcres.value
          : this.wildlifeAcres,
      ecoregion: data.ecoregion.present ? data.ecoregion.value : this.ecoregion,
      accountNumbers: data.accountNumbers.present
          ? data.accountNumbers.value
          : this.accountNumbers,
      owners: data.owners.present ? data.owners.value : this.owners,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Property(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('county: $county, ')
          ..write('appraisalDistrict: $appraisalDistrict, ')
          ..write('totalAcres: $totalAcres, ')
          ..write('wildlifeAcres: $wildlifeAcres, ')
          ..write('ecoregion: $ecoregion, ')
          ..write('accountNumbers: $accountNumbers, ')
          ..write('owners: $owners')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    name,
    county,
    appraisalDistrict,
    totalAcres,
    wildlifeAcres,
    ecoregion,
    accountNumbers,
    owners,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Property &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.county == this.county &&
          other.appraisalDistrict == this.appraisalDistrict &&
          other.totalAcres == this.totalAcres &&
          other.wildlifeAcres == this.wildlifeAcres &&
          other.ecoregion == this.ecoregion &&
          other.accountNumbers == this.accountNumbers &&
          other.owners == this.owners);
}

class PropertiesCompanion extends UpdateCompanion<Property> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> name;
  final Value<String?> county;
  final Value<String?> appraisalDistrict;
  final Value<double?> totalAcres;
  final Value<double?> wildlifeAcres;
  final Value<String?> ecoregion;
  final Value<List<String>> accountNumbers;
  final Value<List<String>> owners;
  final Value<int> rowid;
  const PropertiesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.county = const Value.absent(),
    this.appraisalDistrict = const Value.absent(),
    this.totalAcres = const Value.absent(),
    this.wildlifeAcres = const Value.absent(),
    this.ecoregion = const Value.absent(),
    this.accountNumbers = const Value.absent(),
    this.owners = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PropertiesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String name,
    this.county = const Value.absent(),
    this.appraisalDistrict = const Value.absent(),
    this.totalAcres = const Value.absent(),
    this.wildlifeAcres = const Value.absent(),
    this.ecoregion = const Value.absent(),
    this.accountNumbers = const Value.absent(),
    this.owners = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       name = Value(name);
  static Insertable<Property> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? name,
    Expression<String>? county,
    Expression<String>? appraisalDistrict,
    Expression<double>? totalAcres,
    Expression<double>? wildlifeAcres,
    Expression<String>? ecoregion,
    Expression<String>? accountNumbers,
    Expression<String>? owners,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (county != null) 'county': county,
      if (appraisalDistrict != null) 'appraisal_district': appraisalDistrict,
      if (totalAcres != null) 'total_acres': totalAcres,
      if (wildlifeAcres != null) 'wildlife_acres': wildlifeAcres,
      if (ecoregion != null) 'ecoregion': ecoregion,
      if (accountNumbers != null) 'account_numbers': accountNumbers,
      if (owners != null) 'owners': owners,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PropertiesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? name,
    Value<String?>? county,
    Value<String?>? appraisalDistrict,
    Value<double?>? totalAcres,
    Value<double?>? wildlifeAcres,
    Value<String?>? ecoregion,
    Value<List<String>>? accountNumbers,
    Value<List<String>>? owners,
    Value<int>? rowid,
  }) {
    return PropertiesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      county: county ?? this.county,
      appraisalDistrict: appraisalDistrict ?? this.appraisalDistrict,
      totalAcres: totalAcres ?? this.totalAcres,
      wildlifeAcres: wildlifeAcres ?? this.wildlifeAcres,
      ecoregion: ecoregion ?? this.ecoregion,
      accountNumbers: accountNumbers ?? this.accountNumbers,
      owners: owners ?? this.owners,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (county.present) {
      map['county'] = Variable<String>(county.value);
    }
    if (appraisalDistrict.present) {
      map['appraisal_district'] = Variable<String>(appraisalDistrict.value);
    }
    if (totalAcres.present) {
      map['total_acres'] = Variable<double>(totalAcres.value);
    }
    if (wildlifeAcres.present) {
      map['wildlife_acres'] = Variable<double>(wildlifeAcres.value);
    }
    if (ecoregion.present) {
      map['ecoregion'] = Variable<String>(ecoregion.value);
    }
    if (accountNumbers.present) {
      map['account_numbers'] = Variable<String>(
        $PropertiesTable.$converteraccountNumbers.toSql(accountNumbers.value),
      );
    }
    if (owners.present) {
      map['owners'] = Variable<String>(
        $PropertiesTable.$converterowners.toSql(owners.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PropertiesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('county: $county, ')
          ..write('appraisalDistrict: $appraisalDistrict, ')
          ..write('totalAcres: $totalAcres, ')
          ..write('wildlifeAcres: $wildlifeAcres, ')
          ..write('ecoregion: $ecoregion, ')
          ..write('accountNumbers: $accountNumbers, ')
          ..write('owners: $owners, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DocumentsTable extends Documents
    with TableInfo<$DocumentsTable, Document> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DocumentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _propertyIdMeta = const VerificationMeta(
    'propertyId',
  );
  @override
  late final GeneratedColumn<String> propertyId = GeneratedColumn<String>(
    'property_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES properties (id)',
    ),
  );
  static const VerificationMeta _logEntryIdMeta = const VerificationMeta(
    'logEntryId',
  );
  @override
  late final GeneratedColumn<String> logEntryId = GeneratedColumn<String>(
    'log_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DocumentKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        check: () =>
            kind.isIn(const ['planSource', 'receipt', 'letter', 'other']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DocumentKind>($DocumentsTable.$converterkind);
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _driveFileIdMeta = const VerificationMeta(
    'driveFileId',
  );
  @override
  late final GeneratedColumn<String> driveFileId = GeneratedColumn<String>(
    'drive_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    logEntryId,
    kind,
    fileName,
    localPath,
    mimeType,
    sizeBytes,
    driveFileId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'documents';
  @override
  VerificationContext validateIntegrity(
    Insertable<Document> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedByMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('property_id')) {
      context.handle(
        _propertyIdMeta,
        propertyId.isAcceptableOrUnknown(data['property_id']!, _propertyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_propertyIdMeta);
    }
    if (data.containsKey('log_entry_id')) {
      context.handle(
        _logEntryIdMeta,
        logEntryId.isAcceptableOrUnknown(
          data['log_entry_id']!,
          _logEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('drive_file_id')) {
      context.handle(
        _driveFileIdMeta,
        driveFileId.isAcceptableOrUnknown(
          data['drive_file_id']!,
          _driveFileIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Document map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Document(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      propertyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}property_id'],
      )!,
      logEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}log_entry_id'],
      ),
      kind: $DocumentsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      ),
      driveFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_file_id'],
      ),
    );
  }

  @override
  $DocumentsTable createAlias(String alias) {
    return $DocumentsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DocumentKind, String, String> $converterkind =
      const EnumNameConverter<DocumentKind>(DocumentKind.values);
}

class Document extends DataClass implements Insertable<Document> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The entry it belongs to (receipts, later sprints); null this sprint.
  /// Not a foreign key, since `log_entries` points back here through
  /// `plan_versions`, and drift can't order tables that form a cycle.
  final String? logEntryId;
  final DocumentKind kind;

  /// The original file name, e.g. "Plan 2024.PDF".
  final String fileName;

  /// Path of the local copy, relative to the app documents folder.
  final String localPath;
  final String? mimeType;
  final int? sizeBytes;

  /// Null until the file is synced.
  final String? driveFileId;
  const Document({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    this.logEntryId,
    required this.kind,
    required this.fileName,
    required this.localPath,
    this.mimeType,
    this.sizeBytes,
    this.driveFileId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['updated_by'] = Variable<String>(updatedBy);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['property_id'] = Variable<String>(propertyId);
    if (!nullToAbsent || logEntryId != null) {
      map['log_entry_id'] = Variable<String>(logEntryId);
    }
    {
      map['kind'] = Variable<String>(
        $DocumentsTable.$converterkind.toSql(kind),
      );
    }
    map['file_name'] = Variable<String>(fileName);
    map['local_path'] = Variable<String>(localPath);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    if (!nullToAbsent || driveFileId != null) {
      map['drive_file_id'] = Variable<String>(driveFileId);
    }
    return map;
  }

  DocumentsCompanion toCompanion(bool nullToAbsent) {
    return DocumentsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      logEntryId: logEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(logEntryId),
      kind: Value(kind),
      fileName: Value(fileName),
      localPath: Value(localPath),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
      driveFileId: driveFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(driveFileId),
    );
  }

  factory Document.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Document(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      logEntryId: serializer.fromJson<String?>(json['logEntryId']),
      kind: $DocumentsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      fileName: serializer.fromJson<String>(json['fileName']),
      localPath: serializer.fromJson<String>(json['localPath']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      driveFileId: serializer.fromJson<String?>(json['driveFileId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'updatedBy': serializer.toJson<String>(updatedBy),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'propertyId': serializer.toJson<String>(propertyId),
      'logEntryId': serializer.toJson<String?>(logEntryId),
      'kind': serializer.toJson<String>(
        $DocumentsTable.$converterkind.toJson(kind),
      ),
      'fileName': serializer.toJson<String>(fileName),
      'localPath': serializer.toJson<String>(localPath),
      'mimeType': serializer.toJson<String?>(mimeType),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'driveFileId': serializer.toJson<String?>(driveFileId),
    };
  }

  Document copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    Value<String?> logEntryId = const Value.absent(),
    DocumentKind? kind,
    String? fileName,
    String? localPath,
    Value<String?> mimeType = const Value.absent(),
    Value<int?> sizeBytes = const Value.absent(),
    Value<String?> driveFileId = const Value.absent(),
  }) => Document(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    logEntryId: logEntryId.present ? logEntryId.value : this.logEntryId,
    kind: kind ?? this.kind,
    fileName: fileName ?? this.fileName,
    localPath: localPath ?? this.localPath,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    driveFileId: driveFileId.present ? driveFileId.value : this.driveFileId,
  );
  Document copyWithCompanion(DocumentsCompanion data) {
    return Document(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      logEntryId: data.logEntryId.present
          ? data.logEntryId.value
          : this.logEntryId,
      kind: data.kind.present ? data.kind.value : this.kind,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      driveFileId: data.driveFileId.present
          ? data.driveFileId.value
          : this.driveFileId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Document(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('kind: $kind, ')
          ..write('fileName: $fileName, ')
          ..write('localPath: $localPath, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('driveFileId: $driveFileId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    logEntryId,
    kind,
    fileName,
    localPath,
    mimeType,
    sizeBytes,
    driveFileId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Document &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.logEntryId == this.logEntryId &&
          other.kind == this.kind &&
          other.fileName == this.fileName &&
          other.localPath == this.localPath &&
          other.mimeType == this.mimeType &&
          other.sizeBytes == this.sizeBytes &&
          other.driveFileId == this.driveFileId);
}

class DocumentsCompanion extends UpdateCompanion<Document> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String?> logEntryId;
  final Value<DocumentKind> kind;
  final Value<String> fileName;
  final Value<String> localPath;
  final Value<String?> mimeType;
  final Value<int?> sizeBytes;
  final Value<String?> driveFileId;
  final Value<int> rowid;
  const DocumentsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.logEntryId = const Value.absent(),
    this.kind = const Value.absent(),
    this.fileName = const Value.absent(),
    this.localPath = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.driveFileId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DocumentsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    this.logEntryId = const Value.absent(),
    required DocumentKind kind,
    required String fileName,
    required String localPath,
    this.mimeType = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.driveFileId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       kind = Value(kind),
       fileName = Value(fileName),
       localPath = Value(localPath);
  static Insertable<Document> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? logEntryId,
    Expression<String>? kind,
    Expression<String>? fileName,
    Expression<String>? localPath,
    Expression<String>? mimeType,
    Expression<int>? sizeBytes,
    Expression<String>? driveFileId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (propertyId != null) 'property_id': propertyId,
      if (logEntryId != null) 'log_entry_id': logEntryId,
      if (kind != null) 'kind': kind,
      if (fileName != null) 'file_name': fileName,
      if (localPath != null) 'local_path': localPath,
      if (mimeType != null) 'mime_type': mimeType,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (driveFileId != null) 'drive_file_id': driveFileId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DocumentsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String?>? logEntryId,
    Value<DocumentKind>? kind,
    Value<String>? fileName,
    Value<String>? localPath,
    Value<String?>? mimeType,
    Value<int?>? sizeBytes,
    Value<String?>? driveFileId,
    Value<int>? rowid,
  }) {
    return DocumentsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      logEntryId: logEntryId ?? this.logEntryId,
      kind: kind ?? this.kind,
      fileName: fileName ?? this.fileName,
      localPath: localPath ?? this.localPath,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      driveFileId: driveFileId ?? this.driveFileId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (propertyId.present) {
      map['property_id'] = Variable<String>(propertyId.value);
    }
    if (logEntryId.present) {
      map['log_entry_id'] = Variable<String>(logEntryId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $DocumentsTable.$converterkind.toSql(kind.value),
      );
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (driveFileId.present) {
      map['drive_file_id'] = Variable<String>(driveFileId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DocumentsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('kind: $kind, ')
          ..write('fileName: $fileName, ')
          ..write('localPath: $localPath, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('driveFileId: $driveFileId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlanVersionsTable extends PlanVersions
    with TableInfo<$PlanVersionsTable, PlanVersion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _propertyIdMeta = const VerificationMeta(
    'propertyId',
  );
  @override
  late final GeneratedColumn<String> propertyId = GeneratedColumn<String>(
    'property_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES properties (id)',
    ),
  );
  static const VerificationMeta _versionNumberMeta = const VerificationMeta(
    'versionNumber',
  );
  @override
  late final GeneratedColumn<int> versionNumber = GeneratedColumn<int>(
    'version_number',
    aliasedName,
    false,
    check: () => ComparableExpr(versionNumber).isBiggerOrEqualValue(1),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlanVersionStatus, String>
  status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['draft', 'active', 'superseded']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PlanVersionStatus>($PlanVersionsTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, String> effectiveFrom =
      GeneratedColumn<String>(
        'effective_from',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PlanVersionsTable.$convertereffectiveFromn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, String> effectiveTo =
      GeneratedColumn<String>(
        'effective_to',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PlanVersionsTable.$convertereffectiveTon);
  static const VerificationMeta _startYearMeta = const VerificationMeta(
    'startYear',
  );
  @override
  late final GeneratedColumn<int> startYear = GeneratedColumn<int>(
    'start_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endYearMeta = const VerificationMeta(
    'endYear',
  );
  @override
  late final GeneratedColumn<int> endYear = GeneratedColumn<int>(
    'end_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String>
  targetSpecies = GeneratedColumn<String>(
    'target_species',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<List<String>>($PlanVersionsTable.$convertertargetSpecies);
  static const VerificationMeta _preparerMeta = const VerificationMeta(
    'preparer',
  );
  @override
  late final GeneratedColumn<String> preparer = GeneratedColumn<String>(
    'preparer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _changeNoteMeta = const VerificationMeta(
    'changeNote',
  );
  @override
  late final GeneratedColumn<String> changeNote = GeneratedColumn<String>(
    'change_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<Activity>, String>
  activities = GeneratedColumn<String>(
    'activities',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<List<Activity>>($PlanVersionsTable.$converteractivities);
  static const VerificationMeta _sourceDocumentIdMeta = const VerificationMeta(
    'sourceDocumentId',
  );
  @override
  late final GeneratedColumn<String> sourceDocumentId = GeneratedColumn<String>(
    'source_document_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id)',
    ),
  );
  static const VerificationMeta _importStepMeta = const VerificationMeta(
    'importStep',
  );
  @override
  late final GeneratedColumn<int> importStep = GeneratedColumn<int>(
    'import_step',
    aliasedName,
    true,
    check: () => ComparableExpr(importStep).isBetweenValues(1, 5),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    versionNumber,
    status,
    effectiveFrom,
    effectiveTo,
    startYear,
    endYear,
    targetSpecies,
    preparer,
    changeNote,
    activities,
    sourceDocumentId,
    importStep,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanVersion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedByMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('property_id')) {
      context.handle(
        _propertyIdMeta,
        propertyId.isAcceptableOrUnknown(data['property_id']!, _propertyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_propertyIdMeta);
    }
    if (data.containsKey('version_number')) {
      context.handle(
        _versionNumberMeta,
        versionNumber.isAcceptableOrUnknown(
          data['version_number']!,
          _versionNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_versionNumberMeta);
    }
    if (data.containsKey('start_year')) {
      context.handle(
        _startYearMeta,
        startYear.isAcceptableOrUnknown(data['start_year']!, _startYearMeta),
      );
    }
    if (data.containsKey('end_year')) {
      context.handle(
        _endYearMeta,
        endYear.isAcceptableOrUnknown(data['end_year']!, _endYearMeta),
      );
    }
    if (data.containsKey('preparer')) {
      context.handle(
        _preparerMeta,
        preparer.isAcceptableOrUnknown(data['preparer']!, _preparerMeta),
      );
    }
    if (data.containsKey('change_note')) {
      context.handle(
        _changeNoteMeta,
        changeNote.isAcceptableOrUnknown(data['change_note']!, _changeNoteMeta),
      );
    }
    if (data.containsKey('source_document_id')) {
      context.handle(
        _sourceDocumentIdMeta,
        sourceDocumentId.isAcceptableOrUnknown(
          data['source_document_id']!,
          _sourceDocumentIdMeta,
        ),
      );
    }
    if (data.containsKey('import_step')) {
      context.handle(
        _importStepMeta,
        importStep.isAcceptableOrUnknown(data['import_step']!, _importStepMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlanVersion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanVersion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      propertyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}property_id'],
      )!,
      versionNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version_number'],
      )!,
      status: $PlanVersionsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      effectiveFrom: $PlanVersionsTable.$convertereffectiveFromn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_from'],
        ),
      ),
      effectiveTo: $PlanVersionsTable.$convertereffectiveTon.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_to'],
        ),
      ),
      startYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_year'],
      ),
      endYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_year'],
      ),
      targetSpecies: $PlanVersionsTable.$convertertargetSpecies.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}target_species'],
        )!,
      ),
      preparer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preparer'],
      ),
      changeNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}change_note'],
      ),
      activities: $PlanVersionsTable.$converteractivities.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}activities'],
        )!,
      ),
      sourceDocumentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_document_id'],
      ),
      importStep: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}import_step'],
      ),
    );
  }

  @override
  $PlanVersionsTable createAlias(String alias) {
    return $PlanVersionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PlanVersionStatus, String, String>
  $converterstatus = const EnumNameConverter<PlanVersionStatus>(
    PlanVersionStatus.values,
  );
  static TypeConverter<DateTime, String> $convertereffectiveFrom =
      const DateOnlyConverter();
  static TypeConverter<DateTime?, String?> $convertereffectiveFromn =
      NullAwareTypeConverter.wrap($convertereffectiveFrom);
  static TypeConverter<DateTime, String> $convertereffectiveTo =
      const DateOnlyConverter();
  static TypeConverter<DateTime?, String?> $convertereffectiveTon =
      NullAwareTypeConverter.wrap($convertereffectiveTo);
  static TypeConverter<List<String>, String> $convertertargetSpecies =
      const StringListConverter();
  static TypeConverter<List<Activity>, String> $converteractivities =
      const ActivityListConverter();
}

class PlanVersion extends DataClass implements Insertable<PlanVersion> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final int versionNumber;
  final PlanVersionStatus status;

  /// First and last day in effect (inclusive), as `YYYY-MM-DD`.
  final DateTime? effectiveFrom;
  final DateTime? effectiveTo;
  final int? startYear;

  /// Null for an ongoing plan.
  final int? endYear;
  final List<String> targetSpecies;
  final String? preparer;
  final String? changeNote;

  /// The activities chosen in the wizard, as JSON text of enum names.
  final List<Activity> activities;
  final String? sourceDocumentId;

  /// The wizard step (1–5) while a draft; null once saved.
  final int? importStep;
  const PlanVersion({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.versionNumber,
    required this.status,
    this.effectiveFrom,
    this.effectiveTo,
    this.startYear,
    this.endYear,
    required this.targetSpecies,
    this.preparer,
    this.changeNote,
    required this.activities,
    this.sourceDocumentId,
    this.importStep,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['updated_by'] = Variable<String>(updatedBy);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['property_id'] = Variable<String>(propertyId);
    map['version_number'] = Variable<int>(versionNumber);
    {
      map['status'] = Variable<String>(
        $PlanVersionsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || effectiveFrom != null) {
      map['effective_from'] = Variable<String>(
        $PlanVersionsTable.$convertereffectiveFromn.toSql(effectiveFrom),
      );
    }
    if (!nullToAbsent || effectiveTo != null) {
      map['effective_to'] = Variable<String>(
        $PlanVersionsTable.$convertereffectiveTon.toSql(effectiveTo),
      );
    }
    if (!nullToAbsent || startYear != null) {
      map['start_year'] = Variable<int>(startYear);
    }
    if (!nullToAbsent || endYear != null) {
      map['end_year'] = Variable<int>(endYear);
    }
    {
      map['target_species'] = Variable<String>(
        $PlanVersionsTable.$convertertargetSpecies.toSql(targetSpecies),
      );
    }
    if (!nullToAbsent || preparer != null) {
      map['preparer'] = Variable<String>(preparer);
    }
    if (!nullToAbsent || changeNote != null) {
      map['change_note'] = Variable<String>(changeNote);
    }
    {
      map['activities'] = Variable<String>(
        $PlanVersionsTable.$converteractivities.toSql(activities),
      );
    }
    if (!nullToAbsent || sourceDocumentId != null) {
      map['source_document_id'] = Variable<String>(sourceDocumentId);
    }
    if (!nullToAbsent || importStep != null) {
      map['import_step'] = Variable<int>(importStep);
    }
    return map;
  }

  PlanVersionsCompanion toCompanion(bool nullToAbsent) {
    return PlanVersionsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      versionNumber: Value(versionNumber),
      status: Value(status),
      effectiveFrom: effectiveFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(effectiveFrom),
      effectiveTo: effectiveTo == null && nullToAbsent
          ? const Value.absent()
          : Value(effectiveTo),
      startYear: startYear == null && nullToAbsent
          ? const Value.absent()
          : Value(startYear),
      endYear: endYear == null && nullToAbsent
          ? const Value.absent()
          : Value(endYear),
      targetSpecies: Value(targetSpecies),
      preparer: preparer == null && nullToAbsent
          ? const Value.absent()
          : Value(preparer),
      changeNote: changeNote == null && nullToAbsent
          ? const Value.absent()
          : Value(changeNote),
      activities: Value(activities),
      sourceDocumentId: sourceDocumentId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDocumentId),
      importStep: importStep == null && nullToAbsent
          ? const Value.absent()
          : Value(importStep),
    );
  }

  factory PlanVersion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanVersion(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      versionNumber: serializer.fromJson<int>(json['versionNumber']),
      status: $PlanVersionsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      effectiveFrom: serializer.fromJson<DateTime?>(json['effectiveFrom']),
      effectiveTo: serializer.fromJson<DateTime?>(json['effectiveTo']),
      startYear: serializer.fromJson<int?>(json['startYear']),
      endYear: serializer.fromJson<int?>(json['endYear']),
      targetSpecies: serializer.fromJson<List<String>>(json['targetSpecies']),
      preparer: serializer.fromJson<String?>(json['preparer']),
      changeNote: serializer.fromJson<String?>(json['changeNote']),
      activities: serializer.fromJson<List<Activity>>(json['activities']),
      sourceDocumentId: serializer.fromJson<String?>(json['sourceDocumentId']),
      importStep: serializer.fromJson<int?>(json['importStep']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'updatedBy': serializer.toJson<String>(updatedBy),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'propertyId': serializer.toJson<String>(propertyId),
      'versionNumber': serializer.toJson<int>(versionNumber),
      'status': serializer.toJson<String>(
        $PlanVersionsTable.$converterstatus.toJson(status),
      ),
      'effectiveFrom': serializer.toJson<DateTime?>(effectiveFrom),
      'effectiveTo': serializer.toJson<DateTime?>(effectiveTo),
      'startYear': serializer.toJson<int?>(startYear),
      'endYear': serializer.toJson<int?>(endYear),
      'targetSpecies': serializer.toJson<List<String>>(targetSpecies),
      'preparer': serializer.toJson<String?>(preparer),
      'changeNote': serializer.toJson<String?>(changeNote),
      'activities': serializer.toJson<List<Activity>>(activities),
      'sourceDocumentId': serializer.toJson<String?>(sourceDocumentId),
      'importStep': serializer.toJson<int?>(importStep),
    };
  }

  PlanVersion copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    int? versionNumber,
    PlanVersionStatus? status,
    Value<DateTime?> effectiveFrom = const Value.absent(),
    Value<DateTime?> effectiveTo = const Value.absent(),
    Value<int?> startYear = const Value.absent(),
    Value<int?> endYear = const Value.absent(),
    List<String>? targetSpecies,
    Value<String?> preparer = const Value.absent(),
    Value<String?> changeNote = const Value.absent(),
    List<Activity>? activities,
    Value<String?> sourceDocumentId = const Value.absent(),
    Value<int?> importStep = const Value.absent(),
  }) => PlanVersion(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    versionNumber: versionNumber ?? this.versionNumber,
    status: status ?? this.status,
    effectiveFrom: effectiveFrom.present
        ? effectiveFrom.value
        : this.effectiveFrom,
    effectiveTo: effectiveTo.present ? effectiveTo.value : this.effectiveTo,
    startYear: startYear.present ? startYear.value : this.startYear,
    endYear: endYear.present ? endYear.value : this.endYear,
    targetSpecies: targetSpecies ?? this.targetSpecies,
    preparer: preparer.present ? preparer.value : this.preparer,
    changeNote: changeNote.present ? changeNote.value : this.changeNote,
    activities: activities ?? this.activities,
    sourceDocumentId: sourceDocumentId.present
        ? sourceDocumentId.value
        : this.sourceDocumentId,
    importStep: importStep.present ? importStep.value : this.importStep,
  );
  PlanVersion copyWithCompanion(PlanVersionsCompanion data) {
    return PlanVersion(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      versionNumber: data.versionNumber.present
          ? data.versionNumber.value
          : this.versionNumber,
      status: data.status.present ? data.status.value : this.status,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      effectiveTo: data.effectiveTo.present
          ? data.effectiveTo.value
          : this.effectiveTo,
      startYear: data.startYear.present ? data.startYear.value : this.startYear,
      endYear: data.endYear.present ? data.endYear.value : this.endYear,
      targetSpecies: data.targetSpecies.present
          ? data.targetSpecies.value
          : this.targetSpecies,
      preparer: data.preparer.present ? data.preparer.value : this.preparer,
      changeNote: data.changeNote.present
          ? data.changeNote.value
          : this.changeNote,
      activities: data.activities.present
          ? data.activities.value
          : this.activities,
      sourceDocumentId: data.sourceDocumentId.present
          ? data.sourceDocumentId.value
          : this.sourceDocumentId,
      importStep: data.importStep.present
          ? data.importStep.value
          : this.importStep,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanVersion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('versionNumber: $versionNumber, ')
          ..write('status: $status, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('effectiveTo: $effectiveTo, ')
          ..write('startYear: $startYear, ')
          ..write('endYear: $endYear, ')
          ..write('targetSpecies: $targetSpecies, ')
          ..write('preparer: $preparer, ')
          ..write('changeNote: $changeNote, ')
          ..write('activities: $activities, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('importStep: $importStep')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    versionNumber,
    status,
    effectiveFrom,
    effectiveTo,
    startYear,
    endYear,
    targetSpecies,
    preparer,
    changeNote,
    activities,
    sourceDocumentId,
    importStep,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanVersion &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.versionNumber == this.versionNumber &&
          other.status == this.status &&
          other.effectiveFrom == this.effectiveFrom &&
          other.effectiveTo == this.effectiveTo &&
          other.startYear == this.startYear &&
          other.endYear == this.endYear &&
          other.targetSpecies == this.targetSpecies &&
          other.preparer == this.preparer &&
          other.changeNote == this.changeNote &&
          other.activities == this.activities &&
          other.sourceDocumentId == this.sourceDocumentId &&
          other.importStep == this.importStep);
}

class PlanVersionsCompanion extends UpdateCompanion<PlanVersion> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<int> versionNumber;
  final Value<PlanVersionStatus> status;
  final Value<DateTime?> effectiveFrom;
  final Value<DateTime?> effectiveTo;
  final Value<int?> startYear;
  final Value<int?> endYear;
  final Value<List<String>> targetSpecies;
  final Value<String?> preparer;
  final Value<String?> changeNote;
  final Value<List<Activity>> activities;
  final Value<String?> sourceDocumentId;
  final Value<int?> importStep;
  final Value<int> rowid;
  const PlanVersionsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.versionNumber = const Value.absent(),
    this.status = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.effectiveTo = const Value.absent(),
    this.startYear = const Value.absent(),
    this.endYear = const Value.absent(),
    this.targetSpecies = const Value.absent(),
    this.preparer = const Value.absent(),
    this.changeNote = const Value.absent(),
    this.activities = const Value.absent(),
    this.sourceDocumentId = const Value.absent(),
    this.importStep = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlanVersionsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required int versionNumber,
    required PlanVersionStatus status,
    this.effectiveFrom = const Value.absent(),
    this.effectiveTo = const Value.absent(),
    this.startYear = const Value.absent(),
    this.endYear = const Value.absent(),
    this.targetSpecies = const Value.absent(),
    this.preparer = const Value.absent(),
    this.changeNote = const Value.absent(),
    this.activities = const Value.absent(),
    this.sourceDocumentId = const Value.absent(),
    this.importStep = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       versionNumber = Value(versionNumber),
       status = Value(status);
  static Insertable<PlanVersion> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<int>? versionNumber,
    Expression<String>? status,
    Expression<String>? effectiveFrom,
    Expression<String>? effectiveTo,
    Expression<int>? startYear,
    Expression<int>? endYear,
    Expression<String>? targetSpecies,
    Expression<String>? preparer,
    Expression<String>? changeNote,
    Expression<String>? activities,
    Expression<String>? sourceDocumentId,
    Expression<int>? importStep,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (propertyId != null) 'property_id': propertyId,
      if (versionNumber != null) 'version_number': versionNumber,
      if (status != null) 'status': status,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (effectiveTo != null) 'effective_to': effectiveTo,
      if (startYear != null) 'start_year': startYear,
      if (endYear != null) 'end_year': endYear,
      if (targetSpecies != null) 'target_species': targetSpecies,
      if (preparer != null) 'preparer': preparer,
      if (changeNote != null) 'change_note': changeNote,
      if (activities != null) 'activities': activities,
      if (sourceDocumentId != null) 'source_document_id': sourceDocumentId,
      if (importStep != null) 'import_step': importStep,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlanVersionsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<int>? versionNumber,
    Value<PlanVersionStatus>? status,
    Value<DateTime?>? effectiveFrom,
    Value<DateTime?>? effectiveTo,
    Value<int?>? startYear,
    Value<int?>? endYear,
    Value<List<String>>? targetSpecies,
    Value<String?>? preparer,
    Value<String?>? changeNote,
    Value<List<Activity>>? activities,
    Value<String?>? sourceDocumentId,
    Value<int?>? importStep,
    Value<int>? rowid,
  }) {
    return PlanVersionsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      versionNumber: versionNumber ?? this.versionNumber,
      status: status ?? this.status,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      effectiveTo: effectiveTo ?? this.effectiveTo,
      startYear: startYear ?? this.startYear,
      endYear: endYear ?? this.endYear,
      targetSpecies: targetSpecies ?? this.targetSpecies,
      preparer: preparer ?? this.preparer,
      changeNote: changeNote ?? this.changeNote,
      activities: activities ?? this.activities,
      sourceDocumentId: sourceDocumentId ?? this.sourceDocumentId,
      importStep: importStep ?? this.importStep,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (propertyId.present) {
      map['property_id'] = Variable<String>(propertyId.value);
    }
    if (versionNumber.present) {
      map['version_number'] = Variable<int>(versionNumber.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $PlanVersionsTable.$converterstatus.toSql(status.value),
      );
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(
        $PlanVersionsTable.$convertereffectiveFromn.toSql(effectiveFrom.value),
      );
    }
    if (effectiveTo.present) {
      map['effective_to'] = Variable<String>(
        $PlanVersionsTable.$convertereffectiveTon.toSql(effectiveTo.value),
      );
    }
    if (startYear.present) {
      map['start_year'] = Variable<int>(startYear.value);
    }
    if (endYear.present) {
      map['end_year'] = Variable<int>(endYear.value);
    }
    if (targetSpecies.present) {
      map['target_species'] = Variable<String>(
        $PlanVersionsTable.$convertertargetSpecies.toSql(targetSpecies.value),
      );
    }
    if (preparer.present) {
      map['preparer'] = Variable<String>(preparer.value);
    }
    if (changeNote.present) {
      map['change_note'] = Variable<String>(changeNote.value);
    }
    if (activities.present) {
      map['activities'] = Variable<String>(
        $PlanVersionsTable.$converteractivities.toSql(activities.value),
      );
    }
    if (sourceDocumentId.present) {
      map['source_document_id'] = Variable<String>(sourceDocumentId.value);
    }
    if (importStep.present) {
      map['import_step'] = Variable<int>(importStep.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanVersionsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('versionNumber: $versionNumber, ')
          ..write('status: $status, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('effectiveTo: $effectiveTo, ')
          ..write('startYear: $startYear, ')
          ..write('endYear: $endYear, ')
          ..write('targetSpecies: $targetSpecies, ')
          ..write('preparer: $preparer, ')
          ..write('changeNote: $changeNote, ')
          ..write('activities: $activities, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('importStep: $importStep, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlannedPracticesTable extends PlannedPractices
    with TableInfo<$PlannedPracticesTable, PlannedPractice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlannedPracticesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _planVersionIdMeta = const VerificationMeta(
    'planVersionId',
  );
  @override
  late final GeneratedColumn<String> planVersionId = GeneratedColumn<String>(
    'plan_version_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plan_versions (id)',
    ),
  );
  static const VerificationMeta _practiceKeyMeta = const VerificationMeta(
    'practiceKey',
  );
  @override
  late final GeneratedColumn<String> practiceKey = GeneratedColumn<String>(
    'practice_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Activity, String> activity =
      GeneratedColumn<String>(
        'activity',
        aliasedName,
        false,
        check: () => activity.isIn(const [
          'habitatControl',
          'erosionControl',
          'predatorControl',
          'supplementalWater',
          'supplementalFood',
          'supplementalShelter',
          'census',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Activity>($PlannedPracticesTable.$converteractivity);
  static const VerificationMeta _catalogKeyMeta = const VerificationMeta(
    'catalogKey',
  );
  @override
  late final GeneratedColumn<String> catalogKey = GeneratedColumn<String>(
    'catalog_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetAmountMeta = const VerificationMeta(
    'targetAmount',
  );
  @override
  late final GeneratedColumn<double> targetAmount = GeneratedColumn<double>(
    'target_amount',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PracticeUnit, String> unit =
      GeneratedColumn<String>(
        'unit',
        aliasedName,
        false,
        check: () => unit.isIn(const [
          'acres',
          'miles',
          'each',
          'gallons',
          'hours',
          'head',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PracticeUnit>($PlannedPracticesTable.$converterunit);
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<int>, String> years =
      GeneratedColumn<String>(
        'years',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<int>>($PlannedPracticesTable.$converteryears);
  static const VerificationMeta _windowStartMonthMeta = const VerificationMeta(
    'windowStartMonth',
  );
  @override
  late final GeneratedColumn<int> windowStartMonth = GeneratedColumn<int>(
    'window_start_month',
    aliasedName,
    false,
    check: () => ComparableExpr(windowStartMonth).isBetweenValues(1, 12),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _windowEndMonthMeta = const VerificationMeta(
    'windowEndMonth',
  );
  @override
  late final GeneratedColumn<int> windowEndMonth = GeneratedColumn<int>(
    'window_end_month',
    aliasedName,
    false,
    check: () => ComparableExpr(windowEndMonth).isBetweenValues(1, 12),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FrequencyKind, String>
  frequencyKind =
      GeneratedColumn<String>(
        'frequency_kind',
        aliasedName,
        false,
        check: () => frequencyKind.isIn(const [
          'once',
          'times',
          'weekly',
          'monthly',
          'ongoing',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FrequencyKind>(
        $PlannedPracticesTable.$converterfrequencyKind,
      );
  static const VerificationMeta _frequencyCountMeta = const VerificationMeta(
    'frequencyCount',
  );
  @override
  late final GeneratedColumn<int> frequencyCount = GeneratedColumn<int>(
    'frequency_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    planVersionId,
    practiceKey,
    activity,
    catalogKey,
    description,
    targetAmount,
    unit,
    location,
    years,
    windowStartMonth,
    windowEndMonth,
    frequencyKind,
    frequencyCount,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'planned_practices';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlannedPractice> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedByMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('plan_version_id')) {
      context.handle(
        _planVersionIdMeta,
        planVersionId.isAcceptableOrUnknown(
          data['plan_version_id']!,
          _planVersionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_planVersionIdMeta);
    }
    if (data.containsKey('practice_key')) {
      context.handle(
        _practiceKeyMeta,
        practiceKey.isAcceptableOrUnknown(
          data['practice_key']!,
          _practiceKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_practiceKeyMeta);
    }
    if (data.containsKey('catalog_key')) {
      context.handle(
        _catalogKeyMeta,
        catalogKey.isAcceptableOrUnknown(data['catalog_key']!, _catalogKeyMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('target_amount')) {
      context.handle(
        _targetAmountMeta,
        targetAmount.isAcceptableOrUnknown(
          data['target_amount']!,
          _targetAmountMeta,
        ),
      );
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('window_start_month')) {
      context.handle(
        _windowStartMonthMeta,
        windowStartMonth.isAcceptableOrUnknown(
          data['window_start_month']!,
          _windowStartMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_windowStartMonthMeta);
    }
    if (data.containsKey('window_end_month')) {
      context.handle(
        _windowEndMonthMeta,
        windowEndMonth.isAcceptableOrUnknown(
          data['window_end_month']!,
          _windowEndMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_windowEndMonthMeta);
    }
    if (data.containsKey('frequency_count')) {
      context.handle(
        _frequencyCountMeta,
        frequencyCount.isAcceptableOrUnknown(
          data['frequency_count']!,
          _frequencyCountMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlannedPractice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlannedPractice(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      planVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_version_id'],
      )!,
      practiceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}practice_key'],
      )!,
      activity: $PlannedPracticesTable.$converteractivity.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}activity'],
        )!,
      ),
      catalogKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_key'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      targetAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_amount'],
      ),
      unit: $PlannedPracticesTable.$converterunit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}unit'],
        )!,
      ),
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      ),
      years: $PlannedPracticesTable.$converteryears.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}years'],
        )!,
      ),
      windowStartMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}window_start_month'],
      )!,
      windowEndMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}window_end_month'],
      )!,
      frequencyKind: $PlannedPracticesTable.$converterfrequencyKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}frequency_kind'],
        )!,
      ),
      frequencyCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}frequency_count'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $PlannedPracticesTable createAlias(String alias) {
    return $PlannedPracticesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Activity, String, String> $converteractivity =
      const EnumNameConverter<Activity>(Activity.values);
  static JsonTypeConverter2<PracticeUnit, String, String> $converterunit =
      const EnumNameConverter<PracticeUnit>(PracticeUnit.values);
  static TypeConverter<List<int>, String> $converteryears =
      const IntListConverter();
  static JsonTypeConverter2<FrequencyKind, String, String>
  $converterfrequencyKind = const EnumNameConverter<FrequencyKind>(
    FrequencyKind.values,
  );
}

class PlannedPractice extends DataClass implements Insertable<PlannedPractice> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String planVersionId;

  /// Stable across plan versions (PLN-8); a UUID v4 that differs from `id`.
  final String practiceKey;
  final Activity activity;

  /// The catalog entry it came from; null for a custom practice.
  final String? catalogKey;
  final String description;
  final double? targetAmount;
  final PracticeUnit unit;

  /// The plan's "area or location" text.
  final String? location;

  /// Plan years the practice is limited to; empty means every plan year.
  final List<int> years;
  final int windowStartMonth;
  final int windowEndMonth;
  final FrequencyKind frequencyKind;

  /// 2–99 for a "times" frequency, else null.
  final int? frequencyCount;
  final int sortOrder;
  const PlannedPractice({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.planVersionId,
    required this.practiceKey,
    required this.activity,
    this.catalogKey,
    required this.description,
    this.targetAmount,
    required this.unit,
    this.location,
    required this.years,
    required this.windowStartMonth,
    required this.windowEndMonth,
    required this.frequencyKind,
    this.frequencyCount,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['updated_by'] = Variable<String>(updatedBy);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['plan_version_id'] = Variable<String>(planVersionId);
    map['practice_key'] = Variable<String>(practiceKey);
    {
      map['activity'] = Variable<String>(
        $PlannedPracticesTable.$converteractivity.toSql(activity),
      );
    }
    if (!nullToAbsent || catalogKey != null) {
      map['catalog_key'] = Variable<String>(catalogKey);
    }
    map['description'] = Variable<String>(description);
    if (!nullToAbsent || targetAmount != null) {
      map['target_amount'] = Variable<double>(targetAmount);
    }
    {
      map['unit'] = Variable<String>(
        $PlannedPracticesTable.$converterunit.toSql(unit),
      );
    }
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    {
      map['years'] = Variable<String>(
        $PlannedPracticesTable.$converteryears.toSql(years),
      );
    }
    map['window_start_month'] = Variable<int>(windowStartMonth);
    map['window_end_month'] = Variable<int>(windowEndMonth);
    {
      map['frequency_kind'] = Variable<String>(
        $PlannedPracticesTable.$converterfrequencyKind.toSql(frequencyKind),
      );
    }
    if (!nullToAbsent || frequencyCount != null) {
      map['frequency_count'] = Variable<int>(frequencyCount);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  PlannedPracticesCompanion toCompanion(bool nullToAbsent) {
    return PlannedPracticesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      planVersionId: Value(planVersionId),
      practiceKey: Value(practiceKey),
      activity: Value(activity),
      catalogKey: catalogKey == null && nullToAbsent
          ? const Value.absent()
          : Value(catalogKey),
      description: Value(description),
      targetAmount: targetAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(targetAmount),
      unit: Value(unit),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      years: Value(years),
      windowStartMonth: Value(windowStartMonth),
      windowEndMonth: Value(windowEndMonth),
      frequencyKind: Value(frequencyKind),
      frequencyCount: frequencyCount == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyCount),
      sortOrder: Value(sortOrder),
    );
  }

  factory PlannedPractice.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlannedPractice(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      planVersionId: serializer.fromJson<String>(json['planVersionId']),
      practiceKey: serializer.fromJson<String>(json['practiceKey']),
      activity: $PlannedPracticesTable.$converteractivity.fromJson(
        serializer.fromJson<String>(json['activity']),
      ),
      catalogKey: serializer.fromJson<String?>(json['catalogKey']),
      description: serializer.fromJson<String>(json['description']),
      targetAmount: serializer.fromJson<double?>(json['targetAmount']),
      unit: $PlannedPracticesTable.$converterunit.fromJson(
        serializer.fromJson<String>(json['unit']),
      ),
      location: serializer.fromJson<String?>(json['location']),
      years: serializer.fromJson<List<int>>(json['years']),
      windowStartMonth: serializer.fromJson<int>(json['windowStartMonth']),
      windowEndMonth: serializer.fromJson<int>(json['windowEndMonth']),
      frequencyKind: $PlannedPracticesTable.$converterfrequencyKind.fromJson(
        serializer.fromJson<String>(json['frequencyKind']),
      ),
      frequencyCount: serializer.fromJson<int?>(json['frequencyCount']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'updatedBy': serializer.toJson<String>(updatedBy),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'planVersionId': serializer.toJson<String>(planVersionId),
      'practiceKey': serializer.toJson<String>(practiceKey),
      'activity': serializer.toJson<String>(
        $PlannedPracticesTable.$converteractivity.toJson(activity),
      ),
      'catalogKey': serializer.toJson<String?>(catalogKey),
      'description': serializer.toJson<String>(description),
      'targetAmount': serializer.toJson<double?>(targetAmount),
      'unit': serializer.toJson<String>(
        $PlannedPracticesTable.$converterunit.toJson(unit),
      ),
      'location': serializer.toJson<String?>(location),
      'years': serializer.toJson<List<int>>(years),
      'windowStartMonth': serializer.toJson<int>(windowStartMonth),
      'windowEndMonth': serializer.toJson<int>(windowEndMonth),
      'frequencyKind': serializer.toJson<String>(
        $PlannedPracticesTable.$converterfrequencyKind.toJson(frequencyKind),
      ),
      'frequencyCount': serializer.toJson<int?>(frequencyCount),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  PlannedPractice copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? planVersionId,
    String? practiceKey,
    Activity? activity,
    Value<String?> catalogKey = const Value.absent(),
    String? description,
    Value<double?> targetAmount = const Value.absent(),
    PracticeUnit? unit,
    Value<String?> location = const Value.absent(),
    List<int>? years,
    int? windowStartMonth,
    int? windowEndMonth,
    FrequencyKind? frequencyKind,
    Value<int?> frequencyCount = const Value.absent(),
    int? sortOrder,
  }) => PlannedPractice(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    planVersionId: planVersionId ?? this.planVersionId,
    practiceKey: practiceKey ?? this.practiceKey,
    activity: activity ?? this.activity,
    catalogKey: catalogKey.present ? catalogKey.value : this.catalogKey,
    description: description ?? this.description,
    targetAmount: targetAmount.present ? targetAmount.value : this.targetAmount,
    unit: unit ?? this.unit,
    location: location.present ? location.value : this.location,
    years: years ?? this.years,
    windowStartMonth: windowStartMonth ?? this.windowStartMonth,
    windowEndMonth: windowEndMonth ?? this.windowEndMonth,
    frequencyKind: frequencyKind ?? this.frequencyKind,
    frequencyCount: frequencyCount.present
        ? frequencyCount.value
        : this.frequencyCount,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  PlannedPractice copyWithCompanion(PlannedPracticesCompanion data) {
    return PlannedPractice(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      planVersionId: data.planVersionId.present
          ? data.planVersionId.value
          : this.planVersionId,
      practiceKey: data.practiceKey.present
          ? data.practiceKey.value
          : this.practiceKey,
      activity: data.activity.present ? data.activity.value : this.activity,
      catalogKey: data.catalogKey.present
          ? data.catalogKey.value
          : this.catalogKey,
      description: data.description.present
          ? data.description.value
          : this.description,
      targetAmount: data.targetAmount.present
          ? data.targetAmount.value
          : this.targetAmount,
      unit: data.unit.present ? data.unit.value : this.unit,
      location: data.location.present ? data.location.value : this.location,
      years: data.years.present ? data.years.value : this.years,
      windowStartMonth: data.windowStartMonth.present
          ? data.windowStartMonth.value
          : this.windowStartMonth,
      windowEndMonth: data.windowEndMonth.present
          ? data.windowEndMonth.value
          : this.windowEndMonth,
      frequencyKind: data.frequencyKind.present
          ? data.frequencyKind.value
          : this.frequencyKind,
      frequencyCount: data.frequencyCount.present
          ? data.frequencyCount.value
          : this.frequencyCount,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlannedPractice(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('activity: $activity, ')
          ..write('catalogKey: $catalogKey, ')
          ..write('description: $description, ')
          ..write('targetAmount: $targetAmount, ')
          ..write('unit: $unit, ')
          ..write('location: $location, ')
          ..write('years: $years, ')
          ..write('windowStartMonth: $windowStartMonth, ')
          ..write('windowEndMonth: $windowEndMonth, ')
          ..write('frequencyKind: $frequencyKind, ')
          ..write('frequencyCount: $frequencyCount, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    planVersionId,
    practiceKey,
    activity,
    catalogKey,
    description,
    targetAmount,
    unit,
    location,
    years,
    windowStartMonth,
    windowEndMonth,
    frequencyKind,
    frequencyCount,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlannedPractice &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.planVersionId == this.planVersionId &&
          other.practiceKey == this.practiceKey &&
          other.activity == this.activity &&
          other.catalogKey == this.catalogKey &&
          other.description == this.description &&
          other.targetAmount == this.targetAmount &&
          other.unit == this.unit &&
          other.location == this.location &&
          other.years == this.years &&
          other.windowStartMonth == this.windowStartMonth &&
          other.windowEndMonth == this.windowEndMonth &&
          other.frequencyKind == this.frequencyKind &&
          other.frequencyCount == this.frequencyCount &&
          other.sortOrder == this.sortOrder);
}

class PlannedPracticesCompanion extends UpdateCompanion<PlannedPractice> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> planVersionId;
  final Value<String> practiceKey;
  final Value<Activity> activity;
  final Value<String?> catalogKey;
  final Value<String> description;
  final Value<double?> targetAmount;
  final Value<PracticeUnit> unit;
  final Value<String?> location;
  final Value<List<int>> years;
  final Value<int> windowStartMonth;
  final Value<int> windowEndMonth;
  final Value<FrequencyKind> frequencyKind;
  final Value<int?> frequencyCount;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const PlannedPracticesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.planVersionId = const Value.absent(),
    this.practiceKey = const Value.absent(),
    this.activity = const Value.absent(),
    this.catalogKey = const Value.absent(),
    this.description = const Value.absent(),
    this.targetAmount = const Value.absent(),
    this.unit = const Value.absent(),
    this.location = const Value.absent(),
    this.years = const Value.absent(),
    this.windowStartMonth = const Value.absent(),
    this.windowEndMonth = const Value.absent(),
    this.frequencyKind = const Value.absent(),
    this.frequencyCount = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlannedPracticesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String planVersionId,
    required String practiceKey,
    required Activity activity,
    this.catalogKey = const Value.absent(),
    required String description,
    this.targetAmount = const Value.absent(),
    required PracticeUnit unit,
    this.location = const Value.absent(),
    this.years = const Value.absent(),
    required int windowStartMonth,
    required int windowEndMonth,
    required FrequencyKind frequencyKind,
    this.frequencyCount = const Value.absent(),
    required int sortOrder,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       planVersionId = Value(planVersionId),
       practiceKey = Value(practiceKey),
       activity = Value(activity),
       description = Value(description),
       unit = Value(unit),
       windowStartMonth = Value(windowStartMonth),
       windowEndMonth = Value(windowEndMonth),
       frequencyKind = Value(frequencyKind),
       sortOrder = Value(sortOrder);
  static Insertable<PlannedPractice> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? planVersionId,
    Expression<String>? practiceKey,
    Expression<String>? activity,
    Expression<String>? catalogKey,
    Expression<String>? description,
    Expression<double>? targetAmount,
    Expression<String>? unit,
    Expression<String>? location,
    Expression<String>? years,
    Expression<int>? windowStartMonth,
    Expression<int>? windowEndMonth,
    Expression<String>? frequencyKind,
    Expression<int>? frequencyCount,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (planVersionId != null) 'plan_version_id': planVersionId,
      if (practiceKey != null) 'practice_key': practiceKey,
      if (activity != null) 'activity': activity,
      if (catalogKey != null) 'catalog_key': catalogKey,
      if (description != null) 'description': description,
      if (targetAmount != null) 'target_amount': targetAmount,
      if (unit != null) 'unit': unit,
      if (location != null) 'location': location,
      if (years != null) 'years': years,
      if (windowStartMonth != null) 'window_start_month': windowStartMonth,
      if (windowEndMonth != null) 'window_end_month': windowEndMonth,
      if (frequencyKind != null) 'frequency_kind': frequencyKind,
      if (frequencyCount != null) 'frequency_count': frequencyCount,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlannedPracticesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? planVersionId,
    Value<String>? practiceKey,
    Value<Activity>? activity,
    Value<String?>? catalogKey,
    Value<String>? description,
    Value<double?>? targetAmount,
    Value<PracticeUnit>? unit,
    Value<String?>? location,
    Value<List<int>>? years,
    Value<int>? windowStartMonth,
    Value<int>? windowEndMonth,
    Value<FrequencyKind>? frequencyKind,
    Value<int?>? frequencyCount,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return PlannedPracticesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      planVersionId: planVersionId ?? this.planVersionId,
      practiceKey: practiceKey ?? this.practiceKey,
      activity: activity ?? this.activity,
      catalogKey: catalogKey ?? this.catalogKey,
      description: description ?? this.description,
      targetAmount: targetAmount ?? this.targetAmount,
      unit: unit ?? this.unit,
      location: location ?? this.location,
      years: years ?? this.years,
      windowStartMonth: windowStartMonth ?? this.windowStartMonth,
      windowEndMonth: windowEndMonth ?? this.windowEndMonth,
      frequencyKind: frequencyKind ?? this.frequencyKind,
      frequencyCount: frequencyCount ?? this.frequencyCount,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (planVersionId.present) {
      map['plan_version_id'] = Variable<String>(planVersionId.value);
    }
    if (practiceKey.present) {
      map['practice_key'] = Variable<String>(practiceKey.value);
    }
    if (activity.present) {
      map['activity'] = Variable<String>(
        $PlannedPracticesTable.$converteractivity.toSql(activity.value),
      );
    }
    if (catalogKey.present) {
      map['catalog_key'] = Variable<String>(catalogKey.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (targetAmount.present) {
      map['target_amount'] = Variable<double>(targetAmount.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(
        $PlannedPracticesTable.$converterunit.toSql(unit.value),
      );
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (years.present) {
      map['years'] = Variable<String>(
        $PlannedPracticesTable.$converteryears.toSql(years.value),
      );
    }
    if (windowStartMonth.present) {
      map['window_start_month'] = Variable<int>(windowStartMonth.value);
    }
    if (windowEndMonth.present) {
      map['window_end_month'] = Variable<int>(windowEndMonth.value);
    }
    if (frequencyKind.present) {
      map['frequency_kind'] = Variable<String>(
        $PlannedPracticesTable.$converterfrequencyKind.toSql(
          frequencyKind.value,
        ),
      );
    }
    if (frequencyCount.present) {
      map['frequency_count'] = Variable<int>(frequencyCount.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlannedPracticesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('activity: $activity, ')
          ..write('catalogKey: $catalogKey, ')
          ..write('description: $description, ')
          ..write('targetAmount: $targetAmount, ')
          ..write('unit: $unit, ')
          ..write('location: $location, ')
          ..write('years: $years, ')
          ..write('windowStartMonth: $windowStartMonth, ')
          ..write('windowEndMonth: $windowEndMonth, ')
          ..write('frequencyKind: $frequencyKind, ')
          ..write('frequencyCount: $frequencyCount, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LogEntriesTable extends LogEntries
    with TableInfo<$LogEntriesTable, LogEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LogEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _propertyIdMeta = const VerificationMeta(
    'propertyId',
  );
  @override
  late final GeneratedColumn<String> propertyId = GeneratedColumn<String>(
    'property_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES properties (id)',
    ),
  );
  static const VerificationMeta _practiceKeyMeta = const VerificationMeta(
    'practiceKey',
  );
  @override
  late final GeneratedColumn<String> practiceKey = GeneratedColumn<String>(
    'practice_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Activity, String> activity =
      GeneratedColumn<String>(
        'activity',
        aliasedName,
        false,
        check: () => activity.isIn(const [
          'habitatControl',
          'erosionControl',
          'predatorControl',
          'supplementalWater',
          'supplementalFood',
          'supplementalShelter',
          'census',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Activity>($LogEntriesTable.$converteractivity);
  static const VerificationMeta _planVersionIdMeta = const VerificationMeta(
    'planVersionId',
  );
  @override
  late final GeneratedColumn<String> planVersionId = GeneratedColumn<String>(
    'plan_version_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plan_versions (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> startDate =
      GeneratedColumn<String>(
        'start_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($LogEntriesTable.$converterstartDate);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> endDate =
      GeneratedColumn<String>(
        'end_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($LogEntriesTable.$converterendDate);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PracticeUnit?, String> unit =
      GeneratedColumn<String>(
        'unit',
        aliasedName,
        true,
        check: () => unit.isIn(const [
          'acres',
          'miles',
          'each',
          'gallons',
          'hours',
          'head',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<PracticeUnit?>($LogEntriesTable.$converterunitn);
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hoursMeta = const VerificationMeta('hours');
  @override
  late final GeneratedColumn<double> hours = GeneratedColumn<double>(
    'hours',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _costCentsMeta = const VerificationMeta(
    'costCents',
  );
  @override
  late final GeneratedColumn<int> costCents = GeneratedColumn<int>(
    'cost_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _performedByMeta = const VerificationMeta(
    'performedBy',
  );
  @override
  late final GeneratedColumn<String> performedBy = GeneratedColumn<String>(
    'performed_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    practiceKey,
    activity,
    planVersionId,
    startDate,
    endDate,
    amount,
    unit,
    description,
    hours,
    costCents,
    performedBy,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'log_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LogEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedByMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('property_id')) {
      context.handle(
        _propertyIdMeta,
        propertyId.isAcceptableOrUnknown(data['property_id']!, _propertyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_propertyIdMeta);
    }
    if (data.containsKey('practice_key')) {
      context.handle(
        _practiceKeyMeta,
        practiceKey.isAcceptableOrUnknown(
          data['practice_key']!,
          _practiceKeyMeta,
        ),
      );
    }
    if (data.containsKey('plan_version_id')) {
      context.handle(
        _planVersionIdMeta,
        planVersionId.isAcceptableOrUnknown(
          data['plan_version_id']!,
          _planVersionIdMeta,
        ),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('hours')) {
      context.handle(
        _hoursMeta,
        hours.isAcceptableOrUnknown(data['hours']!, _hoursMeta),
      );
    }
    if (data.containsKey('cost_cents')) {
      context.handle(
        _costCentsMeta,
        costCents.isAcceptableOrUnknown(data['cost_cents']!, _costCentsMeta),
      );
    }
    if (data.containsKey('performed_by')) {
      context.handle(
        _performedByMeta,
        performedBy.isAcceptableOrUnknown(
          data['performed_by']!,
          _performedByMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LogEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LogEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      propertyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}property_id'],
      )!,
      practiceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}practice_key'],
      ),
      activity: $LogEntriesTable.$converteractivity.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}activity'],
        )!,
      ),
      planVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_version_id'],
      ),
      startDate: $LogEntriesTable.$converterstartDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}start_date'],
        )!,
      ),
      endDate: $LogEntriesTable.$converterendDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}end_date'],
        )!,
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      ),
      unit: $LogEntriesTable.$converterunitn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}unit'],
        ),
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      hours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}hours'],
      ),
      costCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cost_cents'],
      ),
      performedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}performed_by'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $LogEntriesTable createAlias(String alias) {
    return $LogEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Activity, String, String> $converteractivity =
      const EnumNameConverter<Activity>(Activity.values);
  static TypeConverter<DateTime, String> $converterstartDate =
      const DateOnlyConverter();
  static TypeConverter<DateTime, String> $converterendDate =
      const DateOnlyConverter();
  static JsonTypeConverter2<PracticeUnit, String, String> $converterunit =
      const EnumNameConverter<PracticeUnit>(PracticeUnit.values);
  static JsonTypeConverter2<PracticeUnit?, String?, String?> $converterunitn =
      JsonTypeConverter2.asNullable($converterunit);
}

class LogEntry extends DataClass implements Insertable<LogEntry> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The planned practice's stable key; null for unplanned work.
  final String? practiceKey;
  final Activity activity;

  /// The plan version in effect on the start date (PLN-9), if any.
  final String? planVersionId;

  /// First and last day of the work, as `YYYY-MM-DD`; equal for one day.
  final DateTime startDate;
  final DateTime endDate;
  final double? amount;

  /// Copied from the practice when saved, or chosen for unplanned work (Q11).
  final PracticeUnit? unit;

  /// "What was done", for unplanned work only (Q11).
  final String? description;
  final double? hours;
  final int? costCents;
  final String? performedBy;
  final String? notes;
  const LogEntry({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    this.practiceKey,
    required this.activity,
    this.planVersionId,
    required this.startDate,
    required this.endDate,
    this.amount,
    this.unit,
    this.description,
    this.hours,
    this.costCents,
    this.performedBy,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['updated_by'] = Variable<String>(updatedBy);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['property_id'] = Variable<String>(propertyId);
    if (!nullToAbsent || practiceKey != null) {
      map['practice_key'] = Variable<String>(practiceKey);
    }
    {
      map['activity'] = Variable<String>(
        $LogEntriesTable.$converteractivity.toSql(activity),
      );
    }
    if (!nullToAbsent || planVersionId != null) {
      map['plan_version_id'] = Variable<String>(planVersionId);
    }
    {
      map['start_date'] = Variable<String>(
        $LogEntriesTable.$converterstartDate.toSql(startDate),
      );
    }
    {
      map['end_date'] = Variable<String>(
        $LogEntriesTable.$converterendDate.toSql(endDate),
      );
    }
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<double>(amount);
    }
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(
        $LogEntriesTable.$converterunitn.toSql(unit),
      );
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || hours != null) {
      map['hours'] = Variable<double>(hours);
    }
    if (!nullToAbsent || costCents != null) {
      map['cost_cents'] = Variable<int>(costCents);
    }
    if (!nullToAbsent || performedBy != null) {
      map['performed_by'] = Variable<String>(performedBy);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  LogEntriesCompanion toCompanion(bool nullToAbsent) {
    return LogEntriesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      practiceKey: practiceKey == null && nullToAbsent
          ? const Value.absent()
          : Value(practiceKey),
      activity: Value(activity),
      planVersionId: planVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(planVersionId),
      startDate: Value(startDate),
      endDate: Value(endDate),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      hours: hours == null && nullToAbsent
          ? const Value.absent()
          : Value(hours),
      costCents: costCents == null && nullToAbsent
          ? const Value.absent()
          : Value(costCents),
      performedBy: performedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(performedBy),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory LogEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LogEntry(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      practiceKey: serializer.fromJson<String?>(json['practiceKey']),
      activity: $LogEntriesTable.$converteractivity.fromJson(
        serializer.fromJson<String>(json['activity']),
      ),
      planVersionId: serializer.fromJson<String?>(json['planVersionId']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime>(json['endDate']),
      amount: serializer.fromJson<double?>(json['amount']),
      unit: $LogEntriesTable.$converterunitn.fromJson(
        serializer.fromJson<String?>(json['unit']),
      ),
      description: serializer.fromJson<String?>(json['description']),
      hours: serializer.fromJson<double?>(json['hours']),
      costCents: serializer.fromJson<int?>(json['costCents']),
      performedBy: serializer.fromJson<String?>(json['performedBy']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'updatedBy': serializer.toJson<String>(updatedBy),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'propertyId': serializer.toJson<String>(propertyId),
      'practiceKey': serializer.toJson<String?>(practiceKey),
      'activity': serializer.toJson<String>(
        $LogEntriesTable.$converteractivity.toJson(activity),
      ),
      'planVersionId': serializer.toJson<String?>(planVersionId),
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime>(endDate),
      'amount': serializer.toJson<double?>(amount),
      'unit': serializer.toJson<String?>(
        $LogEntriesTable.$converterunitn.toJson(unit),
      ),
      'description': serializer.toJson<String?>(description),
      'hours': serializer.toJson<double?>(hours),
      'costCents': serializer.toJson<int?>(costCents),
      'performedBy': serializer.toJson<String?>(performedBy),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  LogEntry copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    Value<String?> practiceKey = const Value.absent(),
    Activity? activity,
    Value<String?> planVersionId = const Value.absent(),
    DateTime? startDate,
    DateTime? endDate,
    Value<double?> amount = const Value.absent(),
    Value<PracticeUnit?> unit = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<double?> hours = const Value.absent(),
    Value<int?> costCents = const Value.absent(),
    Value<String?> performedBy = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) => LogEntry(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    practiceKey: practiceKey.present ? practiceKey.value : this.practiceKey,
    activity: activity ?? this.activity,
    planVersionId: planVersionId.present
        ? planVersionId.value
        : this.planVersionId,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    amount: amount.present ? amount.value : this.amount,
    unit: unit.present ? unit.value : this.unit,
    description: description.present ? description.value : this.description,
    hours: hours.present ? hours.value : this.hours,
    costCents: costCents.present ? costCents.value : this.costCents,
    performedBy: performedBy.present ? performedBy.value : this.performedBy,
    notes: notes.present ? notes.value : this.notes,
  );
  LogEntry copyWithCompanion(LogEntriesCompanion data) {
    return LogEntry(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      practiceKey: data.practiceKey.present
          ? data.practiceKey.value
          : this.practiceKey,
      activity: data.activity.present ? data.activity.value : this.activity,
      planVersionId: data.planVersionId.present
          ? data.planVersionId.value
          : this.planVersionId,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      amount: data.amount.present ? data.amount.value : this.amount,
      unit: data.unit.present ? data.unit.value : this.unit,
      description: data.description.present
          ? data.description.value
          : this.description,
      hours: data.hours.present ? data.hours.value : this.hours,
      costCents: data.costCents.present ? data.costCents.value : this.costCents,
      performedBy: data.performedBy.present
          ? data.performedBy.value
          : this.performedBy,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LogEntry(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('activity: $activity, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('amount: $amount, ')
          ..write('unit: $unit, ')
          ..write('description: $description, ')
          ..write('hours: $hours, ')
          ..write('costCents: $costCents, ')
          ..write('performedBy: $performedBy, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    practiceKey,
    activity,
    planVersionId,
    startDate,
    endDate,
    amount,
    unit,
    description,
    hours,
    costCents,
    performedBy,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LogEntry &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.practiceKey == this.practiceKey &&
          other.activity == this.activity &&
          other.planVersionId == this.planVersionId &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.amount == this.amount &&
          other.unit == this.unit &&
          other.description == this.description &&
          other.hours == this.hours &&
          other.costCents == this.costCents &&
          other.performedBy == this.performedBy &&
          other.notes == this.notes);
}

class LogEntriesCompanion extends UpdateCompanion<LogEntry> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String?> practiceKey;
  final Value<Activity> activity;
  final Value<String?> planVersionId;
  final Value<DateTime> startDate;
  final Value<DateTime> endDate;
  final Value<double?> amount;
  final Value<PracticeUnit?> unit;
  final Value<String?> description;
  final Value<double?> hours;
  final Value<int?> costCents;
  final Value<String?> performedBy;
  final Value<String?> notes;
  final Value<int> rowid;
  const LogEntriesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.practiceKey = const Value.absent(),
    this.activity = const Value.absent(),
    this.planVersionId = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.amount = const Value.absent(),
    this.unit = const Value.absent(),
    this.description = const Value.absent(),
    this.hours = const Value.absent(),
    this.costCents = const Value.absent(),
    this.performedBy = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LogEntriesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    this.practiceKey = const Value.absent(),
    required Activity activity,
    this.planVersionId = const Value.absent(),
    required DateTime startDate,
    required DateTime endDate,
    this.amount = const Value.absent(),
    this.unit = const Value.absent(),
    this.description = const Value.absent(),
    this.hours = const Value.absent(),
    this.costCents = const Value.absent(),
    this.performedBy = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       activity = Value(activity),
       startDate = Value(startDate),
       endDate = Value(endDate);
  static Insertable<LogEntry> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? practiceKey,
    Expression<String>? activity,
    Expression<String>? planVersionId,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<double>? amount,
    Expression<String>? unit,
    Expression<String>? description,
    Expression<double>? hours,
    Expression<int>? costCents,
    Expression<String>? performedBy,
    Expression<String>? notes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (propertyId != null) 'property_id': propertyId,
      if (practiceKey != null) 'practice_key': practiceKey,
      if (activity != null) 'activity': activity,
      if (planVersionId != null) 'plan_version_id': planVersionId,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (amount != null) 'amount': amount,
      if (unit != null) 'unit': unit,
      if (description != null) 'description': description,
      if (hours != null) 'hours': hours,
      if (costCents != null) 'cost_cents': costCents,
      if (performedBy != null) 'performed_by': performedBy,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LogEntriesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String?>? practiceKey,
    Value<Activity>? activity,
    Value<String?>? planVersionId,
    Value<DateTime>? startDate,
    Value<DateTime>? endDate,
    Value<double?>? amount,
    Value<PracticeUnit?>? unit,
    Value<String?>? description,
    Value<double?>? hours,
    Value<int?>? costCents,
    Value<String?>? performedBy,
    Value<String?>? notes,
    Value<int>? rowid,
  }) {
    return LogEntriesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      practiceKey: practiceKey ?? this.practiceKey,
      activity: activity ?? this.activity,
      planVersionId: planVersionId ?? this.planVersionId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      amount: amount ?? this.amount,
      unit: unit ?? this.unit,
      description: description ?? this.description,
      hours: hours ?? this.hours,
      costCents: costCents ?? this.costCents,
      performedBy: performedBy ?? this.performedBy,
      notes: notes ?? this.notes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (propertyId.present) {
      map['property_id'] = Variable<String>(propertyId.value);
    }
    if (practiceKey.present) {
      map['practice_key'] = Variable<String>(practiceKey.value);
    }
    if (activity.present) {
      map['activity'] = Variable<String>(
        $LogEntriesTable.$converteractivity.toSql(activity.value),
      );
    }
    if (planVersionId.present) {
      map['plan_version_id'] = Variable<String>(planVersionId.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(
        $LogEntriesTable.$converterstartDate.toSql(startDate.value),
      );
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(
        $LogEntriesTable.$converterendDate.toSql(endDate.value),
      );
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(
        $LogEntriesTable.$converterunitn.toSql(unit.value),
      );
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (hours.present) {
      map['hours'] = Variable<double>(hours.value);
    }
    if (costCents.present) {
      map['cost_cents'] = Variable<int>(costCents.value);
    }
    if (performedBy.present) {
      map['performed_by'] = Variable<String>(performedBy.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LogEntriesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('activity: $activity, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('amount: $amount, ')
          ..write('unit: $unit, ')
          ..write('description: $description, ')
          ..write('hours: $hours, ')
          ..write('costCents: $costCents, ')
          ..write('performedBy: $performedBy, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PracticeCompletionsTable extends PracticeCompletions
    with TableInfo<$PracticeCompletionsTable, PracticeCompletion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PracticeCompletionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _propertyIdMeta = const VerificationMeta(
    'propertyId',
  );
  @override
  late final GeneratedColumn<String> propertyId = GeneratedColumn<String>(
    'property_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES properties (id)',
    ),
  );
  static const VerificationMeta _practiceKeyMeta = const VerificationMeta(
    'practiceKey',
  );
  @override
  late final GeneratedColumn<String> practiceKey = GeneratedColumn<String>(
    'practice_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    practiceKey,
    year,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'practice_completions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PracticeCompletion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedByMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('property_id')) {
      context.handle(
        _propertyIdMeta,
        propertyId.isAcceptableOrUnknown(data['property_id']!, _propertyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_propertyIdMeta);
    }
    if (data.containsKey('practice_key')) {
      context.handle(
        _practiceKeyMeta,
        practiceKey.isAcceptableOrUnknown(
          data['practice_key']!,
          _practiceKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_practiceKeyMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PracticeCompletion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PracticeCompletion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      propertyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}property_id'],
      )!,
      practiceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}practice_key'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
    );
  }

  @override
  $PracticeCompletionsTable createAlias(String alias) {
    return $PracticeCompletionsTable(attachedDatabase, alias);
  }
}

class PracticeCompletion extends DataClass
    implements Insertable<PracticeCompletion> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String practiceKey;
  final int year;
  const PracticeCompletion({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.practiceKey,
    required this.year,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['updated_by'] = Variable<String>(updatedBy);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['property_id'] = Variable<String>(propertyId);
    map['practice_key'] = Variable<String>(practiceKey);
    map['year'] = Variable<int>(year);
    return map;
  }

  PracticeCompletionsCompanion toCompanion(bool nullToAbsent) {
    return PracticeCompletionsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      practiceKey: Value(practiceKey),
      year: Value(year),
    );
  }

  factory PracticeCompletion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PracticeCompletion(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      practiceKey: serializer.fromJson<String>(json['practiceKey']),
      year: serializer.fromJson<int>(json['year']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'updatedBy': serializer.toJson<String>(updatedBy),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'propertyId': serializer.toJson<String>(propertyId),
      'practiceKey': serializer.toJson<String>(practiceKey),
      'year': serializer.toJson<int>(year),
    };
  }

  PracticeCompletion copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? practiceKey,
    int? year,
  }) => PracticeCompletion(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    practiceKey: practiceKey ?? this.practiceKey,
    year: year ?? this.year,
  );
  PracticeCompletion copyWithCompanion(PracticeCompletionsCompanion data) {
    return PracticeCompletion(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      practiceKey: data.practiceKey.present
          ? data.practiceKey.value
          : this.practiceKey,
      year: data.year.present ? data.year.value : this.year,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PracticeCompletion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('year: $year')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    practiceKey,
    year,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PracticeCompletion &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.practiceKey == this.practiceKey &&
          other.year == this.year);
}

class PracticeCompletionsCompanion extends UpdateCompanion<PracticeCompletion> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> practiceKey;
  final Value<int> year;
  final Value<int> rowid;
  const PracticeCompletionsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.practiceKey = const Value.absent(),
    this.year = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PracticeCompletionsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String practiceKey,
    required int year,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       practiceKey = Value(practiceKey),
       year = Value(year);
  static Insertable<PracticeCompletion> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? practiceKey,
    Expression<int>? year,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (propertyId != null) 'property_id': propertyId,
      if (practiceKey != null) 'practice_key': practiceKey,
      if (year != null) 'year': year,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PracticeCompletionsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? practiceKey,
    Value<int>? year,
    Value<int>? rowid,
  }) {
    return PracticeCompletionsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      practiceKey: practiceKey ?? this.practiceKey,
      year: year ?? this.year,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (propertyId.present) {
      map['property_id'] = Variable<String>(propertyId.value);
    }
    if (practiceKey.present) {
      map['practice_key'] = Variable<String>(practiceKey.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PracticeCompletionsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('year: $year, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSettingsTable extends LocalSettings
    with TableInfo<$LocalSettingsTable, LocalSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedByMeta = const VerificationMeta(
    'updatedBy',
  );
  @override
  late final GeneratedColumn<String> updatedBy = GeneratedColumn<String>(
    'updated_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    key,
    value,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('updated_by')) {
      context.handle(
        _updatedByMeta,
        updatedBy.isAcceptableOrUnknown(data['updated_by']!, _updatedByMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedByMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      updatedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $LocalSettingsTable createAlias(String alias) {
    return $LocalSettingsTable(attachedDatabase, alias);
  }
}

class LocalSetting extends DataClass implements Insertable<LocalSetting> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String key;
  final String value;
  const LocalSetting({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.key,
    required this.value,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_by'] = Variable<String>(createdBy);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['updated_by'] = Variable<String>(updatedBy);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  LocalSettingsCompanion toCompanion(bool nullToAbsent) {
    return LocalSettingsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      key: Value(key),
      value: Value(value),
    );
  }

  factory LocalSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSetting(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdBy': serializer.toJson<String>(createdBy),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'updatedBy': serializer.toJson<String>(updatedBy),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  LocalSetting copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? key,
    String? value,
  }) => LocalSetting(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    key: key ?? this.key,
    value: value ?? this.value,
  );
  LocalSetting copyWithCompanion(LocalSettingsCompanion data) {
    return LocalSetting(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSetting(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    key,
    value,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSetting &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.key == this.key &&
          other.value == this.value);
}

class LocalSettingsCompanion extends UpdateCompanion<LocalSetting> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const LocalSettingsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSettingsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       key = Value(key),
       value = Value(value);
  static Insertable<LocalSetting> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSettingsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return LocalSettingsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (updatedBy.present) {
      map['updated_by'] = Variable<String>(updatedBy.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSettingsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final $PropertiesTable properties = $PropertiesTable(this);
  late final $DocumentsTable documents = $DocumentsTable(this);
  late final $PlanVersionsTable planVersions = $PlanVersionsTable(this);
  late final $PlannedPracticesTable plannedPractices = $PlannedPracticesTable(
    this,
  );
  late final $LogEntriesTable logEntries = $LogEntriesTable(this);
  late final $PracticeCompletionsTable practiceCompletions =
      $PracticeCompletionsTable(this);
  late final $LocalSettingsTable localSettings = $LocalSettingsTable(this);
  late final Index logEntriesPropertyStart = Index(
    'log_entries_property_start',
    'CREATE INDEX log_entries_property_start ON log_entries (property_id, start_date)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    properties,
    documents,
    planVersions,
    plannedPractices,
    logEntries,
    practiceCompletions,
    localSettings,
    logEntriesPropertyStart,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}
