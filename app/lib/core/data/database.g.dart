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
  static const VerificationMeta _countyFipsMeta = const VerificationMeta(
    'countyFips',
  );
  @override
  late final GeneratedColumn<String> countyFips = GeneratedColumn<String>(
    'county_fips',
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
  static const VerificationMeta _appraisalDistrictWebsiteMeta =
      const VerificationMeta('appraisalDistrictWebsite');
  @override
  late final GeneratedColumn<String> appraisalDistrictWebsite =
      GeneratedColumn<String>(
        'appraisal_district_website',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _appraisalDistrictPhoneMeta =
      const VerificationMeta('appraisalDistrictPhone');
  @override
  late final GeneratedColumn<String> appraisalDistrictPhone =
      GeneratedColumn<String>(
        'appraisal_district_phone',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _appraisalDistrictAddressMeta =
      const VerificationMeta('appraisalDistrictAddress');
  @override
  late final GeneratedColumn<String> appraisalDistrictAddress =
      GeneratedColumn<String>(
        'appraisal_district_address',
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
  static const VerificationMeta _ecoregionKeyMeta = const VerificationMeta(
    'ecoregionKey',
  );
  @override
  late final GeneratedColumn<String> ecoregionKey = GeneratedColumn<String>(
    'ecoregion_key',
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
  late final GeneratedColumnWithTypeConverter<ReportRequirement, String>
  reportRequired = GeneratedColumn<String>(
    'report_required',
    aliasedName,
    false,
    check: () =>
        reportRequired.isIn(const ['unknown', 'required', 'notRequired']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  ).withConverter<ReportRequirement>($PropertiesTable.$converterreportRequired);
  static const VerificationMeta _reportDueMonthMeta = const VerificationMeta(
    'reportDueMonth',
  );
  @override
  late final GeneratedColumn<int> reportDueMonth = GeneratedColumn<int>(
    'report_due_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reportDueDayMeta = const VerificationMeta(
    'reportDueDay',
  );
  @override
  late final GeneratedColumn<int> reportDueDay = GeneratedColumn<int>(
    'report_due_day',
    aliasedName,
    true,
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
    name,
    county,
    countyFips,
    appraisalDistrict,
    appraisalDistrictWebsite,
    appraisalDistrictPhone,
    appraisalDistrictAddress,
    totalAcres,
    wildlifeAcres,
    ecoregion,
    ecoregionKey,
    accountNumbers,
    owners,
    reportRequired,
    reportDueMonth,
    reportDueDay,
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
    if (data.containsKey('county_fips')) {
      context.handle(
        _countyFipsMeta,
        countyFips.isAcceptableOrUnknown(data['county_fips']!, _countyFipsMeta),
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
    if (data.containsKey('appraisal_district_website')) {
      context.handle(
        _appraisalDistrictWebsiteMeta,
        appraisalDistrictWebsite.isAcceptableOrUnknown(
          data['appraisal_district_website']!,
          _appraisalDistrictWebsiteMeta,
        ),
      );
    }
    if (data.containsKey('appraisal_district_phone')) {
      context.handle(
        _appraisalDistrictPhoneMeta,
        appraisalDistrictPhone.isAcceptableOrUnknown(
          data['appraisal_district_phone']!,
          _appraisalDistrictPhoneMeta,
        ),
      );
    }
    if (data.containsKey('appraisal_district_address')) {
      context.handle(
        _appraisalDistrictAddressMeta,
        appraisalDistrictAddress.isAcceptableOrUnknown(
          data['appraisal_district_address']!,
          _appraisalDistrictAddressMeta,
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
    if (data.containsKey('ecoregion_key')) {
      context.handle(
        _ecoregionKeyMeta,
        ecoregionKey.isAcceptableOrUnknown(
          data['ecoregion_key']!,
          _ecoregionKeyMeta,
        ),
      );
    }
    if (data.containsKey('report_due_month')) {
      context.handle(
        _reportDueMonthMeta,
        reportDueMonth.isAcceptableOrUnknown(
          data['report_due_month']!,
          _reportDueMonthMeta,
        ),
      );
    }
    if (data.containsKey('report_due_day')) {
      context.handle(
        _reportDueDayMeta,
        reportDueDay.isAcceptableOrUnknown(
          data['report_due_day']!,
          _reportDueDayMeta,
        ),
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
      countyFips: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}county_fips'],
      ),
      appraisalDistrict: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appraisal_district'],
      ),
      appraisalDistrictWebsite: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appraisal_district_website'],
      ),
      appraisalDistrictPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appraisal_district_phone'],
      ),
      appraisalDistrictAddress: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appraisal_district_address'],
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
      ecoregionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ecoregion_key'],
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
      reportRequired: $PropertiesTable.$converterreportRequired.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}report_required'],
        )!,
      ),
      reportDueMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_due_month'],
      ),
      reportDueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_due_day'],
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
  static JsonTypeConverter2<ReportRequirement, String, String>
  $converterreportRequired = const EnumNameConverter<ReportRequirement>(
    ReportRequirement.values,
  );
}

class Property extends DataClass implements Insertable<Property> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String name;

  /// "Llano County" when picked from the directory (S02-6), or Sprint 1's
  /// free text.
  final String? county;

  /// The county's FIPS code ("48299") when picked from the directory.
  final String? countyFips;

  /// The appraisal district's name, from the directory (or Sprint 1's text).
  final String? appraisalDistrict;
  final String? appraisalDistrictWebsite;
  final String? appraisalDistrictPhone;

  /// The district's mailing address (Q22).
  final String? appraisalDistrictAddress;
  final double? totalAcres;
  final double? wildlifeAcres;

  /// The ecoregion's name, or Sprint 1's free text (S02-6).
  final String? ecoregion;

  /// The S02-2 ecoregion key, when one was chosen from the list.
  final String? ecoregionKey;

  /// Appraisal account numbers, as JSON text.
  final List<String> accountNumbers;

  /// Owner names, as JSON text.
  final List<String> owners;

  /// Whether the district requires an annual report (CAD-2), by name.
  final ReportRequirement reportRequired;

  /// The report's due date, a month and day that repeats every year (Q20).
  final int? reportDueMonth;
  final int? reportDueDay;
  const Property({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.name,
    this.county,
    this.countyFips,
    this.appraisalDistrict,
    this.appraisalDistrictWebsite,
    this.appraisalDistrictPhone,
    this.appraisalDistrictAddress,
    this.totalAcres,
    this.wildlifeAcres,
    this.ecoregion,
    this.ecoregionKey,
    required this.accountNumbers,
    required this.owners,
    required this.reportRequired,
    this.reportDueMonth,
    this.reportDueDay,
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
    if (!nullToAbsent || countyFips != null) {
      map['county_fips'] = Variable<String>(countyFips);
    }
    if (!nullToAbsent || appraisalDistrict != null) {
      map['appraisal_district'] = Variable<String>(appraisalDistrict);
    }
    if (!nullToAbsent || appraisalDistrictWebsite != null) {
      map['appraisal_district_website'] = Variable<String>(
        appraisalDistrictWebsite,
      );
    }
    if (!nullToAbsent || appraisalDistrictPhone != null) {
      map['appraisal_district_phone'] = Variable<String>(
        appraisalDistrictPhone,
      );
    }
    if (!nullToAbsent || appraisalDistrictAddress != null) {
      map['appraisal_district_address'] = Variable<String>(
        appraisalDistrictAddress,
      );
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
    if (!nullToAbsent || ecoregionKey != null) {
      map['ecoregion_key'] = Variable<String>(ecoregionKey);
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
    {
      map['report_required'] = Variable<String>(
        $PropertiesTable.$converterreportRequired.toSql(reportRequired),
      );
    }
    if (!nullToAbsent || reportDueMonth != null) {
      map['report_due_month'] = Variable<int>(reportDueMonth);
    }
    if (!nullToAbsent || reportDueDay != null) {
      map['report_due_day'] = Variable<int>(reportDueDay);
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
      countyFips: countyFips == null && nullToAbsent
          ? const Value.absent()
          : Value(countyFips),
      appraisalDistrict: appraisalDistrict == null && nullToAbsent
          ? const Value.absent()
          : Value(appraisalDistrict),
      appraisalDistrictWebsite: appraisalDistrictWebsite == null && nullToAbsent
          ? const Value.absent()
          : Value(appraisalDistrictWebsite),
      appraisalDistrictPhone: appraisalDistrictPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(appraisalDistrictPhone),
      appraisalDistrictAddress: appraisalDistrictAddress == null && nullToAbsent
          ? const Value.absent()
          : Value(appraisalDistrictAddress),
      totalAcres: totalAcres == null && nullToAbsent
          ? const Value.absent()
          : Value(totalAcres),
      wildlifeAcres: wildlifeAcres == null && nullToAbsent
          ? const Value.absent()
          : Value(wildlifeAcres),
      ecoregion: ecoregion == null && nullToAbsent
          ? const Value.absent()
          : Value(ecoregion),
      ecoregionKey: ecoregionKey == null && nullToAbsent
          ? const Value.absent()
          : Value(ecoregionKey),
      accountNumbers: Value(accountNumbers),
      owners: Value(owners),
      reportRequired: Value(reportRequired),
      reportDueMonth: reportDueMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(reportDueMonth),
      reportDueDay: reportDueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(reportDueDay),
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
      countyFips: serializer.fromJson<String?>(json['countyFips']),
      appraisalDistrict: serializer.fromJson<String?>(
        json['appraisalDistrict'],
      ),
      appraisalDistrictWebsite: serializer.fromJson<String?>(
        json['appraisalDistrictWebsite'],
      ),
      appraisalDistrictPhone: serializer.fromJson<String?>(
        json['appraisalDistrictPhone'],
      ),
      appraisalDistrictAddress: serializer.fromJson<String?>(
        json['appraisalDistrictAddress'],
      ),
      totalAcres: serializer.fromJson<double?>(json['totalAcres']),
      wildlifeAcres: serializer.fromJson<double?>(json['wildlifeAcres']),
      ecoregion: serializer.fromJson<String?>(json['ecoregion']),
      ecoregionKey: serializer.fromJson<String?>(json['ecoregionKey']),
      accountNumbers: serializer.fromJson<List<String>>(json['accountNumbers']),
      owners: serializer.fromJson<List<String>>(json['owners']),
      reportRequired: $PropertiesTable.$converterreportRequired.fromJson(
        serializer.fromJson<String>(json['reportRequired']),
      ),
      reportDueMonth: serializer.fromJson<int?>(json['reportDueMonth']),
      reportDueDay: serializer.fromJson<int?>(json['reportDueDay']),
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
      'countyFips': serializer.toJson<String?>(countyFips),
      'appraisalDistrict': serializer.toJson<String?>(appraisalDistrict),
      'appraisalDistrictWebsite': serializer.toJson<String?>(
        appraisalDistrictWebsite,
      ),
      'appraisalDistrictPhone': serializer.toJson<String?>(
        appraisalDistrictPhone,
      ),
      'appraisalDistrictAddress': serializer.toJson<String?>(
        appraisalDistrictAddress,
      ),
      'totalAcres': serializer.toJson<double?>(totalAcres),
      'wildlifeAcres': serializer.toJson<double?>(wildlifeAcres),
      'ecoregion': serializer.toJson<String?>(ecoregion),
      'ecoregionKey': serializer.toJson<String?>(ecoregionKey),
      'accountNumbers': serializer.toJson<List<String>>(accountNumbers),
      'owners': serializer.toJson<List<String>>(owners),
      'reportRequired': serializer.toJson<String>(
        $PropertiesTable.$converterreportRequired.toJson(reportRequired),
      ),
      'reportDueMonth': serializer.toJson<int?>(reportDueMonth),
      'reportDueDay': serializer.toJson<int?>(reportDueDay),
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
    Value<String?> countyFips = const Value.absent(),
    Value<String?> appraisalDistrict = const Value.absent(),
    Value<String?> appraisalDistrictWebsite = const Value.absent(),
    Value<String?> appraisalDistrictPhone = const Value.absent(),
    Value<String?> appraisalDistrictAddress = const Value.absent(),
    Value<double?> totalAcres = const Value.absent(),
    Value<double?> wildlifeAcres = const Value.absent(),
    Value<String?> ecoregion = const Value.absent(),
    Value<String?> ecoregionKey = const Value.absent(),
    List<String>? accountNumbers,
    List<String>? owners,
    ReportRequirement? reportRequired,
    Value<int?> reportDueMonth = const Value.absent(),
    Value<int?> reportDueDay = const Value.absent(),
  }) => Property(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
    county: county.present ? county.value : this.county,
    countyFips: countyFips.present ? countyFips.value : this.countyFips,
    appraisalDistrict: appraisalDistrict.present
        ? appraisalDistrict.value
        : this.appraisalDistrict,
    appraisalDistrictWebsite: appraisalDistrictWebsite.present
        ? appraisalDistrictWebsite.value
        : this.appraisalDistrictWebsite,
    appraisalDistrictPhone: appraisalDistrictPhone.present
        ? appraisalDistrictPhone.value
        : this.appraisalDistrictPhone,
    appraisalDistrictAddress: appraisalDistrictAddress.present
        ? appraisalDistrictAddress.value
        : this.appraisalDistrictAddress,
    totalAcres: totalAcres.present ? totalAcres.value : this.totalAcres,
    wildlifeAcres: wildlifeAcres.present
        ? wildlifeAcres.value
        : this.wildlifeAcres,
    ecoregion: ecoregion.present ? ecoregion.value : this.ecoregion,
    ecoregionKey: ecoregionKey.present ? ecoregionKey.value : this.ecoregionKey,
    accountNumbers: accountNumbers ?? this.accountNumbers,
    owners: owners ?? this.owners,
    reportRequired: reportRequired ?? this.reportRequired,
    reportDueMonth: reportDueMonth.present
        ? reportDueMonth.value
        : this.reportDueMonth,
    reportDueDay: reportDueDay.present ? reportDueDay.value : this.reportDueDay,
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
      countyFips: data.countyFips.present
          ? data.countyFips.value
          : this.countyFips,
      appraisalDistrict: data.appraisalDistrict.present
          ? data.appraisalDistrict.value
          : this.appraisalDistrict,
      appraisalDistrictWebsite: data.appraisalDistrictWebsite.present
          ? data.appraisalDistrictWebsite.value
          : this.appraisalDistrictWebsite,
      appraisalDistrictPhone: data.appraisalDistrictPhone.present
          ? data.appraisalDistrictPhone.value
          : this.appraisalDistrictPhone,
      appraisalDistrictAddress: data.appraisalDistrictAddress.present
          ? data.appraisalDistrictAddress.value
          : this.appraisalDistrictAddress,
      totalAcres: data.totalAcres.present
          ? data.totalAcres.value
          : this.totalAcres,
      wildlifeAcres: data.wildlifeAcres.present
          ? data.wildlifeAcres.value
          : this.wildlifeAcres,
      ecoregion: data.ecoregion.present ? data.ecoregion.value : this.ecoregion,
      ecoregionKey: data.ecoregionKey.present
          ? data.ecoregionKey.value
          : this.ecoregionKey,
      accountNumbers: data.accountNumbers.present
          ? data.accountNumbers.value
          : this.accountNumbers,
      owners: data.owners.present ? data.owners.value : this.owners,
      reportRequired: data.reportRequired.present
          ? data.reportRequired.value
          : this.reportRequired,
      reportDueMonth: data.reportDueMonth.present
          ? data.reportDueMonth.value
          : this.reportDueMonth,
      reportDueDay: data.reportDueDay.present
          ? data.reportDueDay.value
          : this.reportDueDay,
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
          ..write('countyFips: $countyFips, ')
          ..write('appraisalDistrict: $appraisalDistrict, ')
          ..write('appraisalDistrictWebsite: $appraisalDistrictWebsite, ')
          ..write('appraisalDistrictPhone: $appraisalDistrictPhone, ')
          ..write('appraisalDistrictAddress: $appraisalDistrictAddress, ')
          ..write('totalAcres: $totalAcres, ')
          ..write('wildlifeAcres: $wildlifeAcres, ')
          ..write('ecoregion: $ecoregion, ')
          ..write('ecoregionKey: $ecoregionKey, ')
          ..write('accountNumbers: $accountNumbers, ')
          ..write('owners: $owners, ')
          ..write('reportRequired: $reportRequired, ')
          ..write('reportDueMonth: $reportDueMonth, ')
          ..write('reportDueDay: $reportDueDay')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    name,
    county,
    countyFips,
    appraisalDistrict,
    appraisalDistrictWebsite,
    appraisalDistrictPhone,
    appraisalDistrictAddress,
    totalAcres,
    wildlifeAcres,
    ecoregion,
    ecoregionKey,
    accountNumbers,
    owners,
    reportRequired,
    reportDueMonth,
    reportDueDay,
  ]);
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
          other.countyFips == this.countyFips &&
          other.appraisalDistrict == this.appraisalDistrict &&
          other.appraisalDistrictWebsite == this.appraisalDistrictWebsite &&
          other.appraisalDistrictPhone == this.appraisalDistrictPhone &&
          other.appraisalDistrictAddress == this.appraisalDistrictAddress &&
          other.totalAcres == this.totalAcres &&
          other.wildlifeAcres == this.wildlifeAcres &&
          other.ecoregion == this.ecoregion &&
          other.ecoregionKey == this.ecoregionKey &&
          other.accountNumbers == this.accountNumbers &&
          other.owners == this.owners &&
          other.reportRequired == this.reportRequired &&
          other.reportDueMonth == this.reportDueMonth &&
          other.reportDueDay == this.reportDueDay);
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
  final Value<String?> countyFips;
  final Value<String?> appraisalDistrict;
  final Value<String?> appraisalDistrictWebsite;
  final Value<String?> appraisalDistrictPhone;
  final Value<String?> appraisalDistrictAddress;
  final Value<double?> totalAcres;
  final Value<double?> wildlifeAcres;
  final Value<String?> ecoregion;
  final Value<String?> ecoregionKey;
  final Value<List<String>> accountNumbers;
  final Value<List<String>> owners;
  final Value<ReportRequirement> reportRequired;
  final Value<int?> reportDueMonth;
  final Value<int?> reportDueDay;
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
    this.countyFips = const Value.absent(),
    this.appraisalDistrict = const Value.absent(),
    this.appraisalDistrictWebsite = const Value.absent(),
    this.appraisalDistrictPhone = const Value.absent(),
    this.appraisalDistrictAddress = const Value.absent(),
    this.totalAcres = const Value.absent(),
    this.wildlifeAcres = const Value.absent(),
    this.ecoregion = const Value.absent(),
    this.ecoregionKey = const Value.absent(),
    this.accountNumbers = const Value.absent(),
    this.owners = const Value.absent(),
    this.reportRequired = const Value.absent(),
    this.reportDueMonth = const Value.absent(),
    this.reportDueDay = const Value.absent(),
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
    this.countyFips = const Value.absent(),
    this.appraisalDistrict = const Value.absent(),
    this.appraisalDistrictWebsite = const Value.absent(),
    this.appraisalDistrictPhone = const Value.absent(),
    this.appraisalDistrictAddress = const Value.absent(),
    this.totalAcres = const Value.absent(),
    this.wildlifeAcres = const Value.absent(),
    this.ecoregion = const Value.absent(),
    this.ecoregionKey = const Value.absent(),
    this.accountNumbers = const Value.absent(),
    this.owners = const Value.absent(),
    this.reportRequired = const Value.absent(),
    this.reportDueMonth = const Value.absent(),
    this.reportDueDay = const Value.absent(),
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
    Expression<String>? countyFips,
    Expression<String>? appraisalDistrict,
    Expression<String>? appraisalDistrictWebsite,
    Expression<String>? appraisalDistrictPhone,
    Expression<String>? appraisalDistrictAddress,
    Expression<double>? totalAcres,
    Expression<double>? wildlifeAcres,
    Expression<String>? ecoregion,
    Expression<String>? ecoregionKey,
    Expression<String>? accountNumbers,
    Expression<String>? owners,
    Expression<String>? reportRequired,
    Expression<int>? reportDueMonth,
    Expression<int>? reportDueDay,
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
      if (countyFips != null) 'county_fips': countyFips,
      if (appraisalDistrict != null) 'appraisal_district': appraisalDistrict,
      if (appraisalDistrictWebsite != null)
        'appraisal_district_website': appraisalDistrictWebsite,
      if (appraisalDistrictPhone != null)
        'appraisal_district_phone': appraisalDistrictPhone,
      if (appraisalDistrictAddress != null)
        'appraisal_district_address': appraisalDistrictAddress,
      if (totalAcres != null) 'total_acres': totalAcres,
      if (wildlifeAcres != null) 'wildlife_acres': wildlifeAcres,
      if (ecoregion != null) 'ecoregion': ecoregion,
      if (ecoregionKey != null) 'ecoregion_key': ecoregionKey,
      if (accountNumbers != null) 'account_numbers': accountNumbers,
      if (owners != null) 'owners': owners,
      if (reportRequired != null) 'report_required': reportRequired,
      if (reportDueMonth != null) 'report_due_month': reportDueMonth,
      if (reportDueDay != null) 'report_due_day': reportDueDay,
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
    Value<String?>? countyFips,
    Value<String?>? appraisalDistrict,
    Value<String?>? appraisalDistrictWebsite,
    Value<String?>? appraisalDistrictPhone,
    Value<String?>? appraisalDistrictAddress,
    Value<double?>? totalAcres,
    Value<double?>? wildlifeAcres,
    Value<String?>? ecoregion,
    Value<String?>? ecoregionKey,
    Value<List<String>>? accountNumbers,
    Value<List<String>>? owners,
    Value<ReportRequirement>? reportRequired,
    Value<int?>? reportDueMonth,
    Value<int?>? reportDueDay,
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
      countyFips: countyFips ?? this.countyFips,
      appraisalDistrict: appraisalDistrict ?? this.appraisalDistrict,
      appraisalDistrictWebsite:
          appraisalDistrictWebsite ?? this.appraisalDistrictWebsite,
      appraisalDistrictPhone:
          appraisalDistrictPhone ?? this.appraisalDistrictPhone,
      appraisalDistrictAddress:
          appraisalDistrictAddress ?? this.appraisalDistrictAddress,
      totalAcres: totalAcres ?? this.totalAcres,
      wildlifeAcres: wildlifeAcres ?? this.wildlifeAcres,
      ecoregion: ecoregion ?? this.ecoregion,
      ecoregionKey: ecoregionKey ?? this.ecoregionKey,
      accountNumbers: accountNumbers ?? this.accountNumbers,
      owners: owners ?? this.owners,
      reportRequired: reportRequired ?? this.reportRequired,
      reportDueMonth: reportDueMonth ?? this.reportDueMonth,
      reportDueDay: reportDueDay ?? this.reportDueDay,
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
    if (countyFips.present) {
      map['county_fips'] = Variable<String>(countyFips.value);
    }
    if (appraisalDistrict.present) {
      map['appraisal_district'] = Variable<String>(appraisalDistrict.value);
    }
    if (appraisalDistrictWebsite.present) {
      map['appraisal_district_website'] = Variable<String>(
        appraisalDistrictWebsite.value,
      );
    }
    if (appraisalDistrictPhone.present) {
      map['appraisal_district_phone'] = Variable<String>(
        appraisalDistrictPhone.value,
      );
    }
    if (appraisalDistrictAddress.present) {
      map['appraisal_district_address'] = Variable<String>(
        appraisalDistrictAddress.value,
      );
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
    if (ecoregionKey.present) {
      map['ecoregion_key'] = Variable<String>(ecoregionKey.value);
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
    if (reportRequired.present) {
      map['report_required'] = Variable<String>(
        $PropertiesTable.$converterreportRequired.toSql(reportRequired.value),
      );
    }
    if (reportDueMonth.present) {
      map['report_due_month'] = Variable<int>(reportDueMonth.value);
    }
    if (reportDueDay.present) {
      map['report_due_day'] = Variable<int>(reportDueDay.value);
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
          ..write('countyFips: $countyFips, ')
          ..write('appraisalDistrict: $appraisalDistrict, ')
          ..write('appraisalDistrictWebsite: $appraisalDistrictWebsite, ')
          ..write('appraisalDistrictPhone: $appraisalDistrictPhone, ')
          ..write('appraisalDistrictAddress: $appraisalDistrictAddress, ')
          ..write('totalAcres: $totalAcres, ')
          ..write('wildlifeAcres: $wildlifeAcres, ')
          ..write('ecoregion: $ecoregion, ')
          ..write('ecoregionKey: $ecoregionKey, ')
          ..write('accountNumbers: $accountNumbers, ')
          ..write('owners: $owners, ')
          ..write('reportRequired: $reportRequired, ')
          ..write('reportDueMonth: $reportDueMonth, ')
          ..write('reportDueDay: $reportDueDay, ')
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
  static const VerificationMeta _preparedByOwnerMeta = const VerificationMeta(
    'preparedByOwner',
  );
  @override
  late final GeneratedColumn<bool> preparedByOwner = GeneratedColumn<bool>(
    'prepared_by_owner',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("prepared_by_owner" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _basedOnVersionIdMeta = const VerificationMeta(
    'basedOnVersionId',
  );
  @override
  late final GeneratedColumn<String> basedOnVersionId = GeneratedColumn<String>(
    'based_on_version_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES plan_versions (id)',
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
    preparedByOwner,
    changeNote,
    activities,
    basedOnVersionId,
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
    if (data.containsKey('prepared_by_owner')) {
      context.handle(
        _preparedByOwnerMeta,
        preparedByOwner.isAcceptableOrUnknown(
          data['prepared_by_owner']!,
          _preparedByOwnerMeta,
        ),
      );
    }
    if (data.containsKey('change_note')) {
      context.handle(
        _changeNoteMeta,
        changeNote.isAcceptableOrUnknown(data['change_note']!, _changeNoteMeta),
      );
    }
    if (data.containsKey('based_on_version_id')) {
      context.handle(
        _basedOnVersionIdMeta,
        basedOnVersionId.isAcceptableOrUnknown(
          data['based_on_version_id']!,
          _basedOnVersionIdMeta,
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
      preparedByOwner: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}prepared_by_owner'],
      )!,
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
      basedOnVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}based_on_version_id'],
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

  /// "I prepared this plan myself" (S02-9): the property's owners are the
  /// preparer, so [preparer] stays null.
  final bool preparedByOwner;
  final String? changeNote;

  /// The activities chosen in the wizard, as JSON text of enum names.
  final List<Activity> activities;

  /// The saved version a draft made by "Edit plan" started from (S02-12);
  /// null otherwise. The plan's files are in `plan_documents`.
  final String? basedOnVersionId;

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
    required this.preparedByOwner,
    this.changeNote,
    required this.activities,
    this.basedOnVersionId,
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
    map['prepared_by_owner'] = Variable<bool>(preparedByOwner);
    if (!nullToAbsent || changeNote != null) {
      map['change_note'] = Variable<String>(changeNote);
    }
    {
      map['activities'] = Variable<String>(
        $PlanVersionsTable.$converteractivities.toSql(activities),
      );
    }
    if (!nullToAbsent || basedOnVersionId != null) {
      map['based_on_version_id'] = Variable<String>(basedOnVersionId);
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
      preparedByOwner: Value(preparedByOwner),
      changeNote: changeNote == null && nullToAbsent
          ? const Value.absent()
          : Value(changeNote),
      activities: Value(activities),
      basedOnVersionId: basedOnVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(basedOnVersionId),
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
      preparedByOwner: serializer.fromJson<bool>(json['preparedByOwner']),
      changeNote: serializer.fromJson<String?>(json['changeNote']),
      activities: serializer.fromJson<List<Activity>>(json['activities']),
      basedOnVersionId: serializer.fromJson<String?>(json['basedOnVersionId']),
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
      'preparedByOwner': serializer.toJson<bool>(preparedByOwner),
      'changeNote': serializer.toJson<String?>(changeNote),
      'activities': serializer.toJson<List<Activity>>(activities),
      'basedOnVersionId': serializer.toJson<String?>(basedOnVersionId),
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
    bool? preparedByOwner,
    Value<String?> changeNote = const Value.absent(),
    List<Activity>? activities,
    Value<String?> basedOnVersionId = const Value.absent(),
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
    preparedByOwner: preparedByOwner ?? this.preparedByOwner,
    changeNote: changeNote.present ? changeNote.value : this.changeNote,
    activities: activities ?? this.activities,
    basedOnVersionId: basedOnVersionId.present
        ? basedOnVersionId.value
        : this.basedOnVersionId,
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
      preparedByOwner: data.preparedByOwner.present
          ? data.preparedByOwner.value
          : this.preparedByOwner,
      changeNote: data.changeNote.present
          ? data.changeNote.value
          : this.changeNote,
      activities: data.activities.present
          ? data.activities.value
          : this.activities,
      basedOnVersionId: data.basedOnVersionId.present
          ? data.basedOnVersionId.value
          : this.basedOnVersionId,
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
          ..write('preparedByOwner: $preparedByOwner, ')
          ..write('changeNote: $changeNote, ')
          ..write('activities: $activities, ')
          ..write('basedOnVersionId: $basedOnVersionId, ')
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
    preparedByOwner,
    changeNote,
    activities,
    basedOnVersionId,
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
          other.preparedByOwner == this.preparedByOwner &&
          other.changeNote == this.changeNote &&
          other.activities == this.activities &&
          other.basedOnVersionId == this.basedOnVersionId &&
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
  final Value<bool> preparedByOwner;
  final Value<String?> changeNote;
  final Value<List<Activity>> activities;
  final Value<String?> basedOnVersionId;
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
    this.preparedByOwner = const Value.absent(),
    this.changeNote = const Value.absent(),
    this.activities = const Value.absent(),
    this.basedOnVersionId = const Value.absent(),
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
    this.preparedByOwner = const Value.absent(),
    this.changeNote = const Value.absent(),
    this.activities = const Value.absent(),
    this.basedOnVersionId = const Value.absent(),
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
    Expression<bool>? preparedByOwner,
    Expression<String>? changeNote,
    Expression<String>? activities,
    Expression<String>? basedOnVersionId,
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
      if (preparedByOwner != null) 'prepared_by_owner': preparedByOwner,
      if (changeNote != null) 'change_note': changeNote,
      if (activities != null) 'activities': activities,
      if (basedOnVersionId != null) 'based_on_version_id': basedOnVersionId,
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
    Value<bool>? preparedByOwner,
    Value<String?>? changeNote,
    Value<List<Activity>>? activities,
    Value<String?>? basedOnVersionId,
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
      preparedByOwner: preparedByOwner ?? this.preparedByOwner,
      changeNote: changeNote ?? this.changeNote,
      activities: activities ?? this.activities,
      basedOnVersionId: basedOnVersionId ?? this.basedOnVersionId,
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
    if (preparedByOwner.present) {
      map['prepared_by_owner'] = Variable<bool>(preparedByOwner.value);
    }
    if (changeNote.present) {
      map['change_note'] = Variable<String>(changeNote.value);
    }
    if (activities.present) {
      map['activities'] = Variable<String>(
        $PlanVersionsTable.$converteractivities.toSql(activities.value),
      );
    }
    if (basedOnVersionId.present) {
      map['based_on_version_id'] = Variable<String>(basedOnVersionId.value);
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
          ..write('preparedByOwner: $preparedByOwner, ')
          ..write('changeNote: $changeNote, ')
          ..write('activities: $activities, ')
          ..write('basedOnVersionId: $basedOnVersionId, ')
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

class $PlanDocumentsTable extends PlanDocuments
    with TableInfo<$PlanDocumentsTable, PlanDocument> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanDocumentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES documents (id)',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    check: () => ComparableExpr(position).isBiggerOrEqualValue(1),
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
    documentId,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_documents';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanDocument> instance, {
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
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlanDocument map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanDocument(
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
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $PlanDocumentsTable createAlias(String alias) {
    return $PlanDocumentsTable(attachedDatabase, alias);
  }
}

class PlanDocument extends DataClass implements Insertable<PlanDocument> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String planVersionId;
  final String documentId;

  /// The file's place in the version's list, 1 to n. Not a page number: a
  /// PDF in the list has many pages. Not UNIQUE, because reordering
  /// rewrites the numbers in one transaction; the repository keeps them 1
  /// to n.
  final int position;
  const PlanDocument({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.planVersionId,
    required this.documentId,
    required this.position,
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
    map['document_id'] = Variable<String>(documentId);
    map['position'] = Variable<int>(position);
    return map;
  }

  PlanDocumentsCompanion toCompanion(bool nullToAbsent) {
    return PlanDocumentsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      planVersionId: Value(planVersionId),
      documentId: Value(documentId),
      position: Value(position),
    );
  }

  factory PlanDocument.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanDocument(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      planVersionId: serializer.fromJson<String>(json['planVersionId']),
      documentId: serializer.fromJson<String>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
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
      'documentId': serializer.toJson<String>(documentId),
      'position': serializer.toJson<int>(position),
    };
  }

  PlanDocument copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? planVersionId,
    String? documentId,
    int? position,
  }) => PlanDocument(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    planVersionId: planVersionId ?? this.planVersionId,
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
  );
  PlanDocument copyWithCompanion(PlanDocumentsCompanion data) {
    return PlanDocument(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      planVersionId: data.planVersionId.present
          ? data.planVersionId.value
          : this.planVersionId,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanDocument(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position')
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
    documentId,
    position,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanDocument &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.planVersionId == this.planVersionId &&
          other.documentId == this.documentId &&
          other.position == this.position);
}

class PlanDocumentsCompanion extends UpdateCompanion<PlanDocument> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> planVersionId;
  final Value<String> documentId;
  final Value<int> position;
  final Value<int> rowid;
  const PlanDocumentsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.planVersionId = const Value.absent(),
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlanDocumentsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String planVersionId,
    required String documentId,
    required int position,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       planVersionId = Value(planVersionId),
       documentId = Value(documentId),
       position = Value(position);
  static Insertable<PlanDocument> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? planVersionId,
    Expression<String>? documentId,
    Expression<int>? position,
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
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlanDocumentsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? planVersionId,
    Value<String>? documentId,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return PlanDocumentsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      planVersionId: planVersionId ?? this.planVersionId,
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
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
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanDocumentsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChangesTable extends Changes
    with TableInfo<$ChangesTable, ChangeRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChangesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _changedTableMeta = const VerificationMeta(
    'changedTable',
  );
  @override
  late final GeneratedColumn<String> changedTable = GeneratedColumn<String>(
    'table_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _changedRowIdMeta = const VerificationMeta(
    'changedRowId',
  );
  @override
  late final GeneratedColumn<String> changedRowId = GeneratedColumn<String>(
    'row_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldMeta = const VerificationMeta('field');
  @override
  late final GeneratedColumn<String> field = GeneratedColumn<String>(
    'field',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oldValueMeta = const VerificationMeta(
    'oldValue',
  );
  @override
  late final GeneratedColumn<String> oldValue = GeneratedColumn<String>(
    'old_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newValueMeta = const VerificationMeta(
    'newValue',
  );
  @override
  late final GeneratedColumn<String> newValue = GeneratedColumn<String>(
    'new_value',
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
    changedTable,
    changedRowId,
    field,
    oldValue,
    newValue,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'changes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChangeRecord> instance, {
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
    if (data.containsKey('table_name')) {
      context.handle(
        _changedTableMeta,
        changedTable.isAcceptableOrUnknown(
          data['table_name']!,
          _changedTableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_changedTableMeta);
    }
    if (data.containsKey('row_id')) {
      context.handle(
        _changedRowIdMeta,
        changedRowId.isAcceptableOrUnknown(data['row_id']!, _changedRowIdMeta),
      );
    } else if (isInserting) {
      context.missing(_changedRowIdMeta);
    }
    if (data.containsKey('field')) {
      context.handle(
        _fieldMeta,
        field.isAcceptableOrUnknown(data['field']!, _fieldMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldMeta);
    }
    if (data.containsKey('old_value')) {
      context.handle(
        _oldValueMeta,
        oldValue.isAcceptableOrUnknown(data['old_value']!, _oldValueMeta),
      );
    }
    if (data.containsKey('new_value')) {
      context.handle(
        _newValueMeta,
        newValue.isAcceptableOrUnknown(data['new_value']!, _newValueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChangeRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChangeRecord(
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
      changedTable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}table_name'],
      )!,
      changedRowId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}row_id'],
      )!,
      field: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field'],
      )!,
      oldValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}old_value'],
      ),
      newValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_value'],
      ),
    );
  }

  @override
  $ChangesTable createAlias(String alias) {
    return $ChangesTable(attachedDatabase, alias);
  }
}

class ChangeRecord extends DataClass implements Insertable<ChangeRecord> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;

  /// The changed row's table, e.g. `log_entries`. (`tableName` is taken by
  /// drift's `Table`.)
  final String changedTable;

  /// The changed row's id.
  final String changedRowId;

  /// The changed column, in snake_case, e.g. `amount`.
  final String field;

  /// The values as JSON text (numbers, strings, `"YYYY-MM-DD"` dates,
  /// ISO-8601 UTC timestamps with milliseconds); SQL NULL for null.
  final String? oldValue;
  final String? newValue;
  const ChangeRecord({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.changedTable,
    required this.changedRowId,
    required this.field,
    this.oldValue,
    this.newValue,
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
    map['table_name'] = Variable<String>(changedTable);
    map['row_id'] = Variable<String>(changedRowId);
    map['field'] = Variable<String>(field);
    if (!nullToAbsent || oldValue != null) {
      map['old_value'] = Variable<String>(oldValue);
    }
    if (!nullToAbsent || newValue != null) {
      map['new_value'] = Variable<String>(newValue);
    }
    return map;
  }

  ChangesCompanion toCompanion(bool nullToAbsent) {
    return ChangesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      changedTable: Value(changedTable),
      changedRowId: Value(changedRowId),
      field: Value(field),
      oldValue: oldValue == null && nullToAbsent
          ? const Value.absent()
          : Value(oldValue),
      newValue: newValue == null && nullToAbsent
          ? const Value.absent()
          : Value(newValue),
    );
  }

  factory ChangeRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChangeRecord(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      changedTable: serializer.fromJson<String>(json['changedTable']),
      changedRowId: serializer.fromJson<String>(json['changedRowId']),
      field: serializer.fromJson<String>(json['field']),
      oldValue: serializer.fromJson<String?>(json['oldValue']),
      newValue: serializer.fromJson<String?>(json['newValue']),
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
      'changedTable': serializer.toJson<String>(changedTable),
      'changedRowId': serializer.toJson<String>(changedRowId),
      'field': serializer.toJson<String>(field),
      'oldValue': serializer.toJson<String?>(oldValue),
      'newValue': serializer.toJson<String?>(newValue),
    };
  }

  ChangeRecord copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? changedTable,
    String? changedRowId,
    String? field,
    Value<String?> oldValue = const Value.absent(),
    Value<String?> newValue = const Value.absent(),
  }) => ChangeRecord(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    changedTable: changedTable ?? this.changedTable,
    changedRowId: changedRowId ?? this.changedRowId,
    field: field ?? this.field,
    oldValue: oldValue.present ? oldValue.value : this.oldValue,
    newValue: newValue.present ? newValue.value : this.newValue,
  );
  ChangeRecord copyWithCompanion(ChangesCompanion data) {
    return ChangeRecord(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      changedTable: data.changedTable.present
          ? data.changedTable.value
          : this.changedTable,
      changedRowId: data.changedRowId.present
          ? data.changedRowId.value
          : this.changedRowId,
      field: data.field.present ? data.field.value : this.field,
      oldValue: data.oldValue.present ? data.oldValue.value : this.oldValue,
      newValue: data.newValue.present ? data.newValue.value : this.newValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChangeRecord(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('changedTable: $changedTable, ')
          ..write('changedRowId: $changedRowId, ')
          ..write('field: $field, ')
          ..write('oldValue: $oldValue, ')
          ..write('newValue: $newValue')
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
    changedTable,
    changedRowId,
    field,
    oldValue,
    newValue,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChangeRecord &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.changedTable == this.changedTable &&
          other.changedRowId == this.changedRowId &&
          other.field == this.field &&
          other.oldValue == this.oldValue &&
          other.newValue == this.newValue);
}

class ChangesCompanion extends UpdateCompanion<ChangeRecord> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> changedTable;
  final Value<String> changedRowId;
  final Value<String> field;
  final Value<String?> oldValue;
  final Value<String?> newValue;
  final Value<int> rowid;
  const ChangesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.changedTable = const Value.absent(),
    this.changedRowId = const Value.absent(),
    this.field = const Value.absent(),
    this.oldValue = const Value.absent(),
    this.newValue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChangesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String changedTable,
    required String changedRowId,
    required String field,
    this.oldValue = const Value.absent(),
    this.newValue = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       changedTable = Value(changedTable),
       changedRowId = Value(changedRowId),
       field = Value(field);
  static Insertable<ChangeRecord> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? changedTable,
    Expression<String>? changedRowId,
    Expression<String>? field,
    Expression<String>? oldValue,
    Expression<String>? newValue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (changedTable != null) 'table_name': changedTable,
      if (changedRowId != null) 'row_id': changedRowId,
      if (field != null) 'field': field,
      if (oldValue != null) 'old_value': oldValue,
      if (newValue != null) 'new_value': newValue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChangesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? changedTable,
    Value<String>? changedRowId,
    Value<String>? field,
    Value<String?>? oldValue,
    Value<String?>? newValue,
    Value<int>? rowid,
  }) {
    return ChangesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      changedTable: changedTable ?? this.changedTable,
      changedRowId: changedRowId ?? this.changedRowId,
      field: field ?? this.field,
      oldValue: oldValue ?? this.oldValue,
      newValue: newValue ?? this.newValue,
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
    if (changedTable.present) {
      map['table_name'] = Variable<String>(changedTable.value);
    }
    if (changedRowId.present) {
      map['row_id'] = Variable<String>(changedRowId.value);
    }
    if (field.present) {
      map['field'] = Variable<String>(field.value);
    }
    if (oldValue.present) {
      map['old_value'] = Variable<String>(oldValue.value);
    }
    if (newValue.present) {
      map['new_value'] = Variable<String>(newValue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChangesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('changedTable: $changedTable, ')
          ..write('changedRowId: $changedRowId, ')
          ..write('field: $field, ')
          ..write('oldValue: $oldValue, ')
          ..write('newValue: $newValue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, Reminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemindersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReminderRuleKind, String>
  ruleKind = GeneratedColumn<String>(
    'rule_kind',
    aliasedName,
    false,
    check: () => ruleKind.isIn(const ['weekly', 'monthly']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ReminderRuleKind>($RemindersTable.$converterruleKind);
  @override
  late final GeneratedColumnWithTypeConverter<List<int>, String> weekdays =
      GeneratedColumn<String>(
        'weekdays',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<int>>($RemindersTable.$converterweekdays);
  static const VerificationMeta _dayOfMonthMeta = const VerificationMeta(
    'dayOfMonth',
  );
  @override
  late final GeneratedColumn<int> dayOfMonth = GeneratedColumn<int>(
    'day_of_month',
    aliasedName,
    true,
    check: () => ComparableExpr(dayOfMonth).isBetweenValues(1, 31),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeOfDayMeta = const VerificationMeta(
    'timeOfDay',
  );
  @override
  late final GeneratedColumn<int> timeOfDay = GeneratedColumn<int>(
    'time_of_day',
    aliasedName,
    false,
    check: () => ComparableExpr(timeOfDay).isBetweenValues(0, lastMinuteOfDay),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
    ownerId,
    practiceKey,
    title,
    ruleKind,
    weekdays,
    dayOfMonth,
    timeOfDay,
    enabled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reminder> instance, {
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
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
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
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('day_of_month')) {
      context.handle(
        _dayOfMonthMeta,
        dayOfMonth.isAcceptableOrUnknown(
          data['day_of_month']!,
          _dayOfMonthMeta,
        ),
      );
    }
    if (data.containsKey('time_of_day')) {
      context.handle(
        _timeOfDayMeta,
        timeOfDay.isAcceptableOrUnknown(data['time_of_day']!, _timeOfDayMeta),
      );
    } else if (isInserting) {
      context.missing(_timeOfDayMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Reminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reminder(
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
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      practiceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}practice_key'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      ruleKind: $RemindersTable.$converterruleKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}rule_kind'],
        )!,
      ),
      weekdays: $RemindersTable.$converterweekdays.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}weekdays'],
        )!,
      ),
      dayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_of_month'],
      ),
      timeOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_of_day'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReminderRuleKind, String, String>
  $converterruleKind = const EnumNameConverter<ReminderRuleKind>(
    ReminderRuleKind.values,
  );
  static TypeConverter<List<int>, String> $converterweekdays =
      const IntListConverter();
}

class Reminder extends DataClass implements Insertable<Reminder> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The user who gets it.
  final String ownerId;

  /// The planned practice it is for, and/or a title of its own.
  final String? practiceKey;
  final String? title;
  final ReminderRuleKind ruleKind;

  /// ISO weekdays (1 = Monday … 7 = Sunday) as JSON text; weekly only.
  final List<int> weekdays;

  /// 1–31; monthly only.
  final int? dayOfMonth;

  /// Minutes after midnight, 0–1439.
  final int timeOfDay;
  final bool enabled;
  const Reminder({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.ownerId,
    this.practiceKey,
    this.title,
    required this.ruleKind,
    required this.weekdays,
    this.dayOfMonth,
    required this.timeOfDay,
    required this.enabled,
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
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || practiceKey != null) {
      map['practice_key'] = Variable<String>(practiceKey);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    {
      map['rule_kind'] = Variable<String>(
        $RemindersTable.$converterruleKind.toSql(ruleKind),
      );
    }
    {
      map['weekdays'] = Variable<String>(
        $RemindersTable.$converterweekdays.toSql(weekdays),
      );
    }
    if (!nullToAbsent || dayOfMonth != null) {
      map['day_of_month'] = Variable<int>(dayOfMonth);
    }
    map['time_of_day'] = Variable<int>(timeOfDay);
    map['enabled'] = Variable<bool>(enabled);
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      ownerId: Value(ownerId),
      practiceKey: practiceKey == null && nullToAbsent
          ? const Value.absent()
          : Value(practiceKey),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      ruleKind: Value(ruleKind),
      weekdays: Value(weekdays),
      dayOfMonth: dayOfMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(dayOfMonth),
      timeOfDay: Value(timeOfDay),
      enabled: Value(enabled),
    );
  }

  factory Reminder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reminder(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      practiceKey: serializer.fromJson<String?>(json['practiceKey']),
      title: serializer.fromJson<String?>(json['title']),
      ruleKind: $RemindersTable.$converterruleKind.fromJson(
        serializer.fromJson<String>(json['ruleKind']),
      ),
      weekdays: serializer.fromJson<List<int>>(json['weekdays']),
      dayOfMonth: serializer.fromJson<int?>(json['dayOfMonth']),
      timeOfDay: serializer.fromJson<int>(json['timeOfDay']),
      enabled: serializer.fromJson<bool>(json['enabled']),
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
      'ownerId': serializer.toJson<String>(ownerId),
      'practiceKey': serializer.toJson<String?>(practiceKey),
      'title': serializer.toJson<String?>(title),
      'ruleKind': serializer.toJson<String>(
        $RemindersTable.$converterruleKind.toJson(ruleKind),
      ),
      'weekdays': serializer.toJson<List<int>>(weekdays),
      'dayOfMonth': serializer.toJson<int?>(dayOfMonth),
      'timeOfDay': serializer.toJson<int>(timeOfDay),
      'enabled': serializer.toJson<bool>(enabled),
    };
  }

  Reminder copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? ownerId,
    Value<String?> practiceKey = const Value.absent(),
    Value<String?> title = const Value.absent(),
    ReminderRuleKind? ruleKind,
    List<int>? weekdays,
    Value<int?> dayOfMonth = const Value.absent(),
    int? timeOfDay,
    bool? enabled,
  }) => Reminder(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    ownerId: ownerId ?? this.ownerId,
    practiceKey: practiceKey.present ? practiceKey.value : this.practiceKey,
    title: title.present ? title.value : this.title,
    ruleKind: ruleKind ?? this.ruleKind,
    weekdays: weekdays ?? this.weekdays,
    dayOfMonth: dayOfMonth.present ? dayOfMonth.value : this.dayOfMonth,
    timeOfDay: timeOfDay ?? this.timeOfDay,
    enabled: enabled ?? this.enabled,
  );
  Reminder copyWithCompanion(RemindersCompanion data) {
    return Reminder(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      practiceKey: data.practiceKey.present
          ? data.practiceKey.value
          : this.practiceKey,
      title: data.title.present ? data.title.value : this.title,
      ruleKind: data.ruleKind.present ? data.ruleKind.value : this.ruleKind,
      weekdays: data.weekdays.present ? data.weekdays.value : this.weekdays,
      dayOfMonth: data.dayOfMonth.present
          ? data.dayOfMonth.value
          : this.dayOfMonth,
      timeOfDay: data.timeOfDay.present ? data.timeOfDay.value : this.timeOfDay,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reminder(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('ownerId: $ownerId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('title: $title, ')
          ..write('ruleKind: $ruleKind, ')
          ..write('weekdays: $weekdays, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('timeOfDay: $timeOfDay, ')
          ..write('enabled: $enabled')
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
    ownerId,
    practiceKey,
    title,
    ruleKind,
    weekdays,
    dayOfMonth,
    timeOfDay,
    enabled,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reminder &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.ownerId == this.ownerId &&
          other.practiceKey == this.practiceKey &&
          other.title == this.title &&
          other.ruleKind == this.ruleKind &&
          other.weekdays == this.weekdays &&
          other.dayOfMonth == this.dayOfMonth &&
          other.timeOfDay == this.timeOfDay &&
          other.enabled == this.enabled);
}

class RemindersCompanion extends UpdateCompanion<Reminder> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> ownerId;
  final Value<String?> practiceKey;
  final Value<String?> title;
  final Value<ReminderRuleKind> ruleKind;
  final Value<List<int>> weekdays;
  final Value<int?> dayOfMonth;
  final Value<int> timeOfDay;
  final Value<bool> enabled;
  final Value<int> rowid;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.practiceKey = const Value.absent(),
    this.title = const Value.absent(),
    this.ruleKind = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.timeOfDay = const Value.absent(),
    this.enabled = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RemindersCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String ownerId,
    this.practiceKey = const Value.absent(),
    this.title = const Value.absent(),
    required ReminderRuleKind ruleKind,
    this.weekdays = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    required int timeOfDay,
    this.enabled = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       ownerId = Value(ownerId),
       ruleKind = Value(ruleKind),
       timeOfDay = Value(timeOfDay);
  static Insertable<Reminder> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? ownerId,
    Expression<String>? practiceKey,
    Expression<String>? title,
    Expression<String>? ruleKind,
    Expression<String>? weekdays,
    Expression<int>? dayOfMonth,
    Expression<int>? timeOfDay,
    Expression<bool>? enabled,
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
      if (ownerId != null) 'owner_id': ownerId,
      if (practiceKey != null) 'practice_key': practiceKey,
      if (title != null) 'title': title,
      if (ruleKind != null) 'rule_kind': ruleKind,
      if (weekdays != null) 'weekdays': weekdays,
      if (dayOfMonth != null) 'day_of_month': dayOfMonth,
      if (timeOfDay != null) 'time_of_day': timeOfDay,
      if (enabled != null) 'enabled': enabled,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RemindersCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? ownerId,
    Value<String?>? practiceKey,
    Value<String?>? title,
    Value<ReminderRuleKind>? ruleKind,
    Value<List<int>>? weekdays,
    Value<int?>? dayOfMonth,
    Value<int>? timeOfDay,
    Value<bool>? enabled,
    Value<int>? rowid,
  }) {
    return RemindersCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      ownerId: ownerId ?? this.ownerId,
      practiceKey: practiceKey ?? this.practiceKey,
      title: title ?? this.title,
      ruleKind: ruleKind ?? this.ruleKind,
      weekdays: weekdays ?? this.weekdays,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      enabled: enabled ?? this.enabled,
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
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (practiceKey.present) {
      map['practice_key'] = Variable<String>(practiceKey.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (ruleKind.present) {
      map['rule_kind'] = Variable<String>(
        $RemindersTable.$converterruleKind.toSql(ruleKind.value),
      );
    }
    if (weekdays.present) {
      map['weekdays'] = Variable<String>(
        $RemindersTable.$converterweekdays.toSql(weekdays.value),
      );
    }
    if (dayOfMonth.present) {
      map['day_of_month'] = Variable<int>(dayOfMonth.value);
    }
    if (timeOfDay.present) {
      map['time_of_day'] = Variable<int>(timeOfDay.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('ownerId: $ownerId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('title: $title, ')
          ..write('ruleKind: $ruleKind, ')
          ..write('weekdays: $weekdays, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('timeOfDay: $timeOfDay, ')
          ..write('enabled: $enabled, ')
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
  late final $PlanDocumentsTable planDocuments = $PlanDocumentsTable(this);
  late final $ChangesTable changes = $ChangesTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  late final Index logEntriesPropertyStart = Index(
    'log_entries_property_start',
    'CREATE INDEX log_entries_property_start ON log_entries (property_id, start_date)',
  );
  late final Index planDocumentsVersionPosition = Index(
    'plan_documents_version_position',
    'CREATE INDEX plan_documents_version_position ON plan_documents (plan_version_id, position)',
  );
  late final Index changesTableRow = Index(
    'changes_table_row',
    'CREATE INDEX changes_table_row ON changes (table_name, row_id)',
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
    planDocuments,
    changes,
    reminders,
    logEntriesPropertyStart,
    planDocumentsVersionPosition,
    changesTableRow,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}
