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
  static const VerificationMeta _boundaryMeta = const VerificationMeta(
    'boundary',
  );
  @override
  late final GeneratedColumn<String> boundary = GeneratedColumn<String>(
    'boundary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationDescriptionMeta =
      const VerificationMeta('locationDescription');
  @override
  late final GeneratedColumn<String> locationDescription =
      GeneratedColumn<String>(
        'location_description',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _legalDescriptionMeta = const VerificationMeta(
    'legalDescription',
  );
  @override
  late final GeneratedColumn<String> legalDescription = GeneratedColumn<String>(
    'legal_description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _additionalCountiesMeta =
      const VerificationMeta('additionalCounties');
  @override
  late final GeneratedColumn<String> additionalCounties =
      GeneratedColumn<String>(
        'additional_counties',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  @override
  late final GeneratedColumnWithTypeConverter<HighFence?, String> highFence =
      GeneratedColumn<String>(
        'high_fence',
        aliasedName,
        true,
        check: () => highFence.isIn(const ['yes', 'no', 'partial']),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<HighFence?>($PropertiesTable.$converterhighFencen);
  static const VerificationMeta _highFenceNoteMeta = const VerificationMeta(
    'highFenceNote',
  );
  @override
  late final GeneratedColumn<String> highFenceNote = GeneratedColumn<String>(
    'high_fence_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressStreetMeta = const VerificationMeta(
    'addressStreet',
  );
  @override
  late final GeneratedColumn<String> addressStreet = GeneratedColumn<String>(
    'address_street',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressCityMeta = const VerificationMeta(
    'addressCity',
  );
  @override
  late final GeneratedColumn<String> addressCity = GeneratedColumn<String>(
    'address_city',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressStateMeta = const VerificationMeta(
    'addressState',
  );
  @override
  late final GeneratedColumn<String> addressState = GeneratedColumn<String>(
    'address_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressZipMeta = const VerificationMeta(
    'addressZip',
  );
  @override
  late final GeneratedColumn<String> addressZip = GeneratedColumn<String>(
    'address_zip',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mapPointMeta = const VerificationMeta(
    'mapPoint',
  );
  @override
  late final GeneratedColumn<String> mapPoint = GeneratedColumn<String>(
    'map_point',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressPointMeta = const VerificationMeta(
    'addressPoint',
  );
  @override
  late final GeneratedColumn<String> addressPoint = GeneratedColumn<String>(
    'address_point',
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
    boundary,
    locationDescription,
    legalDescription,
    additionalCounties,
    highFence,
    highFenceNote,
    addressStreet,
    addressCity,
    addressState,
    addressZip,
    mapPoint,
    addressPoint,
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
    if (data.containsKey('boundary')) {
      context.handle(
        _boundaryMeta,
        boundary.isAcceptableOrUnknown(data['boundary']!, _boundaryMeta),
      );
    }
    if (data.containsKey('location_description')) {
      context.handle(
        _locationDescriptionMeta,
        locationDescription.isAcceptableOrUnknown(
          data['location_description']!,
          _locationDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('legal_description')) {
      context.handle(
        _legalDescriptionMeta,
        legalDescription.isAcceptableOrUnknown(
          data['legal_description']!,
          _legalDescriptionMeta,
        ),
      );
    }
    if (data.containsKey('additional_counties')) {
      context.handle(
        _additionalCountiesMeta,
        additionalCounties.isAcceptableOrUnknown(
          data['additional_counties']!,
          _additionalCountiesMeta,
        ),
      );
    }
    if (data.containsKey('high_fence_note')) {
      context.handle(
        _highFenceNoteMeta,
        highFenceNote.isAcceptableOrUnknown(
          data['high_fence_note']!,
          _highFenceNoteMeta,
        ),
      );
    }
    if (data.containsKey('address_street')) {
      context.handle(
        _addressStreetMeta,
        addressStreet.isAcceptableOrUnknown(
          data['address_street']!,
          _addressStreetMeta,
        ),
      );
    }
    if (data.containsKey('address_city')) {
      context.handle(
        _addressCityMeta,
        addressCity.isAcceptableOrUnknown(
          data['address_city']!,
          _addressCityMeta,
        ),
      );
    }
    if (data.containsKey('address_state')) {
      context.handle(
        _addressStateMeta,
        addressState.isAcceptableOrUnknown(
          data['address_state']!,
          _addressStateMeta,
        ),
      );
    }
    if (data.containsKey('address_zip')) {
      context.handle(
        _addressZipMeta,
        addressZip.isAcceptableOrUnknown(data['address_zip']!, _addressZipMeta),
      );
    }
    if (data.containsKey('map_point')) {
      context.handle(
        _mapPointMeta,
        mapPoint.isAcceptableOrUnknown(data['map_point']!, _mapPointMeta),
      );
    }
    if (data.containsKey('address_point')) {
      context.handle(
        _addressPointMeta,
        addressPoint.isAcceptableOrUnknown(
          data['address_point']!,
          _addressPointMeta,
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
      boundary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}boundary'],
      ),
      locationDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_description'],
      ),
      legalDescription: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}legal_description'],
      ),
      additionalCounties: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}additional_counties'],
      )!,
      highFence: $PropertiesTable.$converterhighFencen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}high_fence'],
        ),
      ),
      highFenceNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}high_fence_note'],
      ),
      addressStreet: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_street'],
      ),
      addressCity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_city'],
      ),
      addressState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_state'],
      ),
      addressZip: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_zip'],
      ),
      mapPoint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_point'],
      ),
      addressPoint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_point'],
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
  static JsonTypeConverter2<HighFence, String, String> $converterhighFence =
      const EnumNameConverter<HighFence>(HighFence.values);
  static JsonTypeConverter2<HighFence?, String?, String?> $converterhighFencen =
      JsonTypeConverter2.asNullable($converterhighFence);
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

  /// The property's boundary (PLN-1, MAP-6; M5): a GeoJSON `Polygon`, or a
  /// `MultiPolygon` with several parts, in D15's written form. Plain text
  /// with no converter, read tolerantly (D16). One merge field; deleting
  /// the boundary sets it to null.
  final String? boundary;

  /// Distance and direction from the nearest town, road numbers; a 911 or
  /// gate address can go here too (O16, PWD-885 Part II).
  final String? locationDescription;

  /// As on the appraisal district's records or the deed (O16).
  final String? legalDescription;

  /// The other counties the property is in, as a JSON list of county FIPS
  /// codes, e.g. `["48053"]` (O16, D13). Plain text with no converter and
  /// no CHECK on the list, so a value that can't be read is read as none
  /// (S03-29) rather than breaking the row.
  final String additionalCounties;

  /// `yes`, `no` or `partial` (O16), by name.
  final HighFence? highFence;
  final String? highFenceNote;

  /// The physical address, for the user. Since O24 it may be looked up
  /// online while it is typed (S04-3); what is stored is what the user
  /// saved.
  final String? addressStreet;
  final String? addressCity;
  final String? addressState;
  final String? addressZip;

  /// The point the user placed for the overview map (O16, O17), a GeoJSON
  /// `Point` in D15's written form. Only the placed point: a point from the
  /// boundary is worked out when shown (S03-29, D18).
  final String? mapPoint;

  /// The point of the physical address, from a picked address suggestion
  /// (O25, D22; schema 4), a GeoJSON `Point` in D15's written form. Stored
  /// with the address, in its merge group, and changed only with it or by
  /// "Remove". Shown only when there is no boundary and no placed point
  /// (`propertyMapPoint`).
  final String? addressPoint;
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
    this.boundary,
    this.locationDescription,
    this.legalDescription,
    required this.additionalCounties,
    this.highFence,
    this.highFenceNote,
    this.addressStreet,
    this.addressCity,
    this.addressState,
    this.addressZip,
    this.mapPoint,
    this.addressPoint,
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
    if (!nullToAbsent || boundary != null) {
      map['boundary'] = Variable<String>(boundary);
    }
    if (!nullToAbsent || locationDescription != null) {
      map['location_description'] = Variable<String>(locationDescription);
    }
    if (!nullToAbsent || legalDescription != null) {
      map['legal_description'] = Variable<String>(legalDescription);
    }
    map['additional_counties'] = Variable<String>(additionalCounties);
    if (!nullToAbsent || highFence != null) {
      map['high_fence'] = Variable<String>(
        $PropertiesTable.$converterhighFencen.toSql(highFence),
      );
    }
    if (!nullToAbsent || highFenceNote != null) {
      map['high_fence_note'] = Variable<String>(highFenceNote);
    }
    if (!nullToAbsent || addressStreet != null) {
      map['address_street'] = Variable<String>(addressStreet);
    }
    if (!nullToAbsent || addressCity != null) {
      map['address_city'] = Variable<String>(addressCity);
    }
    if (!nullToAbsent || addressState != null) {
      map['address_state'] = Variable<String>(addressState);
    }
    if (!nullToAbsent || addressZip != null) {
      map['address_zip'] = Variable<String>(addressZip);
    }
    if (!nullToAbsent || mapPoint != null) {
      map['map_point'] = Variable<String>(mapPoint);
    }
    if (!nullToAbsent || addressPoint != null) {
      map['address_point'] = Variable<String>(addressPoint);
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
      boundary: boundary == null && nullToAbsent
          ? const Value.absent()
          : Value(boundary),
      locationDescription: locationDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(locationDescription),
      legalDescription: legalDescription == null && nullToAbsent
          ? const Value.absent()
          : Value(legalDescription),
      additionalCounties: Value(additionalCounties),
      highFence: highFence == null && nullToAbsent
          ? const Value.absent()
          : Value(highFence),
      highFenceNote: highFenceNote == null && nullToAbsent
          ? const Value.absent()
          : Value(highFenceNote),
      addressStreet: addressStreet == null && nullToAbsent
          ? const Value.absent()
          : Value(addressStreet),
      addressCity: addressCity == null && nullToAbsent
          ? const Value.absent()
          : Value(addressCity),
      addressState: addressState == null && nullToAbsent
          ? const Value.absent()
          : Value(addressState),
      addressZip: addressZip == null && nullToAbsent
          ? const Value.absent()
          : Value(addressZip),
      mapPoint: mapPoint == null && nullToAbsent
          ? const Value.absent()
          : Value(mapPoint),
      addressPoint: addressPoint == null && nullToAbsent
          ? const Value.absent()
          : Value(addressPoint),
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
      boundary: serializer.fromJson<String?>(json['boundary']),
      locationDescription: serializer.fromJson<String?>(
        json['locationDescription'],
      ),
      legalDescription: serializer.fromJson<String?>(json['legalDescription']),
      additionalCounties: serializer.fromJson<String>(
        json['additionalCounties'],
      ),
      highFence: $PropertiesTable.$converterhighFencen.fromJson(
        serializer.fromJson<String?>(json['highFence']),
      ),
      highFenceNote: serializer.fromJson<String?>(json['highFenceNote']),
      addressStreet: serializer.fromJson<String?>(json['addressStreet']),
      addressCity: serializer.fromJson<String?>(json['addressCity']),
      addressState: serializer.fromJson<String?>(json['addressState']),
      addressZip: serializer.fromJson<String?>(json['addressZip']),
      mapPoint: serializer.fromJson<String?>(json['mapPoint']),
      addressPoint: serializer.fromJson<String?>(json['addressPoint']),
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
      'boundary': serializer.toJson<String?>(boundary),
      'locationDescription': serializer.toJson<String?>(locationDescription),
      'legalDescription': serializer.toJson<String?>(legalDescription),
      'additionalCounties': serializer.toJson<String>(additionalCounties),
      'highFence': serializer.toJson<String?>(
        $PropertiesTable.$converterhighFencen.toJson(highFence),
      ),
      'highFenceNote': serializer.toJson<String?>(highFenceNote),
      'addressStreet': serializer.toJson<String?>(addressStreet),
      'addressCity': serializer.toJson<String?>(addressCity),
      'addressState': serializer.toJson<String?>(addressState),
      'addressZip': serializer.toJson<String?>(addressZip),
      'mapPoint': serializer.toJson<String?>(mapPoint),
      'addressPoint': serializer.toJson<String?>(addressPoint),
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
    Value<String?> boundary = const Value.absent(),
    Value<String?> locationDescription = const Value.absent(),
    Value<String?> legalDescription = const Value.absent(),
    String? additionalCounties,
    Value<HighFence?> highFence = const Value.absent(),
    Value<String?> highFenceNote = const Value.absent(),
    Value<String?> addressStreet = const Value.absent(),
    Value<String?> addressCity = const Value.absent(),
    Value<String?> addressState = const Value.absent(),
    Value<String?> addressZip = const Value.absent(),
    Value<String?> mapPoint = const Value.absent(),
    Value<String?> addressPoint = const Value.absent(),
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
    boundary: boundary.present ? boundary.value : this.boundary,
    locationDescription: locationDescription.present
        ? locationDescription.value
        : this.locationDescription,
    legalDescription: legalDescription.present
        ? legalDescription.value
        : this.legalDescription,
    additionalCounties: additionalCounties ?? this.additionalCounties,
    highFence: highFence.present ? highFence.value : this.highFence,
    highFenceNote: highFenceNote.present
        ? highFenceNote.value
        : this.highFenceNote,
    addressStreet: addressStreet.present
        ? addressStreet.value
        : this.addressStreet,
    addressCity: addressCity.present ? addressCity.value : this.addressCity,
    addressState: addressState.present ? addressState.value : this.addressState,
    addressZip: addressZip.present ? addressZip.value : this.addressZip,
    mapPoint: mapPoint.present ? mapPoint.value : this.mapPoint,
    addressPoint: addressPoint.present ? addressPoint.value : this.addressPoint,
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
      boundary: data.boundary.present ? data.boundary.value : this.boundary,
      locationDescription: data.locationDescription.present
          ? data.locationDescription.value
          : this.locationDescription,
      legalDescription: data.legalDescription.present
          ? data.legalDescription.value
          : this.legalDescription,
      additionalCounties: data.additionalCounties.present
          ? data.additionalCounties.value
          : this.additionalCounties,
      highFence: data.highFence.present ? data.highFence.value : this.highFence,
      highFenceNote: data.highFenceNote.present
          ? data.highFenceNote.value
          : this.highFenceNote,
      addressStreet: data.addressStreet.present
          ? data.addressStreet.value
          : this.addressStreet,
      addressCity: data.addressCity.present
          ? data.addressCity.value
          : this.addressCity,
      addressState: data.addressState.present
          ? data.addressState.value
          : this.addressState,
      addressZip: data.addressZip.present
          ? data.addressZip.value
          : this.addressZip,
      mapPoint: data.mapPoint.present ? data.mapPoint.value : this.mapPoint,
      addressPoint: data.addressPoint.present
          ? data.addressPoint.value
          : this.addressPoint,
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
          ..write('reportDueDay: $reportDueDay, ')
          ..write('boundary: $boundary, ')
          ..write('locationDescription: $locationDescription, ')
          ..write('legalDescription: $legalDescription, ')
          ..write('additionalCounties: $additionalCounties, ')
          ..write('highFence: $highFence, ')
          ..write('highFenceNote: $highFenceNote, ')
          ..write('addressStreet: $addressStreet, ')
          ..write('addressCity: $addressCity, ')
          ..write('addressState: $addressState, ')
          ..write('addressZip: $addressZip, ')
          ..write('mapPoint: $mapPoint, ')
          ..write('addressPoint: $addressPoint')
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
    boundary,
    locationDescription,
    legalDescription,
    additionalCounties,
    highFence,
    highFenceNote,
    addressStreet,
    addressCity,
    addressState,
    addressZip,
    mapPoint,
    addressPoint,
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
          other.reportDueDay == this.reportDueDay &&
          other.boundary == this.boundary &&
          other.locationDescription == this.locationDescription &&
          other.legalDescription == this.legalDescription &&
          other.additionalCounties == this.additionalCounties &&
          other.highFence == this.highFence &&
          other.highFenceNote == this.highFenceNote &&
          other.addressStreet == this.addressStreet &&
          other.addressCity == this.addressCity &&
          other.addressState == this.addressState &&
          other.addressZip == this.addressZip &&
          other.mapPoint == this.mapPoint &&
          other.addressPoint == this.addressPoint);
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
  final Value<String?> boundary;
  final Value<String?> locationDescription;
  final Value<String?> legalDescription;
  final Value<String> additionalCounties;
  final Value<HighFence?> highFence;
  final Value<String?> highFenceNote;
  final Value<String?> addressStreet;
  final Value<String?> addressCity;
  final Value<String?> addressState;
  final Value<String?> addressZip;
  final Value<String?> mapPoint;
  final Value<String?> addressPoint;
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
    this.boundary = const Value.absent(),
    this.locationDescription = const Value.absent(),
    this.legalDescription = const Value.absent(),
    this.additionalCounties = const Value.absent(),
    this.highFence = const Value.absent(),
    this.highFenceNote = const Value.absent(),
    this.addressStreet = const Value.absent(),
    this.addressCity = const Value.absent(),
    this.addressState = const Value.absent(),
    this.addressZip = const Value.absent(),
    this.mapPoint = const Value.absent(),
    this.addressPoint = const Value.absent(),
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
    this.boundary = const Value.absent(),
    this.locationDescription = const Value.absent(),
    this.legalDescription = const Value.absent(),
    this.additionalCounties = const Value.absent(),
    this.highFence = const Value.absent(),
    this.highFenceNote = const Value.absent(),
    this.addressStreet = const Value.absent(),
    this.addressCity = const Value.absent(),
    this.addressState = const Value.absent(),
    this.addressZip = const Value.absent(),
    this.mapPoint = const Value.absent(),
    this.addressPoint = const Value.absent(),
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
    Expression<String>? boundary,
    Expression<String>? locationDescription,
    Expression<String>? legalDescription,
    Expression<String>? additionalCounties,
    Expression<String>? highFence,
    Expression<String>? highFenceNote,
    Expression<String>? addressStreet,
    Expression<String>? addressCity,
    Expression<String>? addressState,
    Expression<String>? addressZip,
    Expression<String>? mapPoint,
    Expression<String>? addressPoint,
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
      if (boundary != null) 'boundary': boundary,
      if (locationDescription != null)
        'location_description': locationDescription,
      if (legalDescription != null) 'legal_description': legalDescription,
      if (additionalCounties != null) 'additional_counties': additionalCounties,
      if (highFence != null) 'high_fence': highFence,
      if (highFenceNote != null) 'high_fence_note': highFenceNote,
      if (addressStreet != null) 'address_street': addressStreet,
      if (addressCity != null) 'address_city': addressCity,
      if (addressState != null) 'address_state': addressState,
      if (addressZip != null) 'address_zip': addressZip,
      if (mapPoint != null) 'map_point': mapPoint,
      if (addressPoint != null) 'address_point': addressPoint,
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
    Value<String?>? boundary,
    Value<String?>? locationDescription,
    Value<String?>? legalDescription,
    Value<String>? additionalCounties,
    Value<HighFence?>? highFence,
    Value<String?>? highFenceNote,
    Value<String?>? addressStreet,
    Value<String?>? addressCity,
    Value<String?>? addressState,
    Value<String?>? addressZip,
    Value<String?>? mapPoint,
    Value<String?>? addressPoint,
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
      boundary: boundary ?? this.boundary,
      locationDescription: locationDescription ?? this.locationDescription,
      legalDescription: legalDescription ?? this.legalDescription,
      additionalCounties: additionalCounties ?? this.additionalCounties,
      highFence: highFence ?? this.highFence,
      highFenceNote: highFenceNote ?? this.highFenceNote,
      addressStreet: addressStreet ?? this.addressStreet,
      addressCity: addressCity ?? this.addressCity,
      addressState: addressState ?? this.addressState,
      addressZip: addressZip ?? this.addressZip,
      mapPoint: mapPoint ?? this.mapPoint,
      addressPoint: addressPoint ?? this.addressPoint,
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
    if (boundary.present) {
      map['boundary'] = Variable<String>(boundary.value);
    }
    if (locationDescription.present) {
      map['location_description'] = Variable<String>(locationDescription.value);
    }
    if (legalDescription.present) {
      map['legal_description'] = Variable<String>(legalDescription.value);
    }
    if (additionalCounties.present) {
      map['additional_counties'] = Variable<String>(additionalCounties.value);
    }
    if (highFence.present) {
      map['high_fence'] = Variable<String>(
        $PropertiesTable.$converterhighFencen.toSql(highFence.value),
      );
    }
    if (highFenceNote.present) {
      map['high_fence_note'] = Variable<String>(highFenceNote.value);
    }
    if (addressStreet.present) {
      map['address_street'] = Variable<String>(addressStreet.value);
    }
    if (addressCity.present) {
      map['address_city'] = Variable<String>(addressCity.value);
    }
    if (addressState.present) {
      map['address_state'] = Variable<String>(addressState.value);
    }
    if (addressZip.present) {
      map['address_zip'] = Variable<String>(addressZip.value);
    }
    if (mapPoint.present) {
      map['map_point'] = Variable<String>(mapPoint.value);
    }
    if (addressPoint.present) {
      map['address_point'] = Variable<String>(addressPoint.value);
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
          ..write('boundary: $boundary, ')
          ..write('locationDescription: $locationDescription, ')
          ..write('legalDescription: $legalDescription, ')
          ..write('additionalCounties: $additionalCounties, ')
          ..write('highFence: $highFence, ')
          ..write('highFenceNote: $highFenceNote, ')
          ..write('addressStreet: $addressStreet, ')
          ..write('addressCity: $addressCity, ')
          ..write('addressState: $addressState, ')
          ..write('addressZip: $addressZip, ')
          ..write('mapPoint: $mapPoint, ')
          ..write('addressPoint: $addressPoint, ')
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
  static const VerificationMeta _loggedLatitudeMeta = const VerificationMeta(
    'loggedLatitude',
  );
  @override
  late final GeneratedColumn<double> loggedLatitude = GeneratedColumn<double>(
    'logged_latitude',
    aliasedName,
    true,
    check: () => ComparableExpr(loggedLatitude).isBetweenValues(-90, 90),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loggedLongitudeMeta = const VerificationMeta(
    'loggedLongitude',
  );
  @override
  late final GeneratedColumn<double> loggedLongitude = GeneratedColumn<double>(
    'logged_longitude',
    aliasedName,
    true,
    check: () => ComparableExpr(loggedLongitude).isBetweenValues(-180, 180),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loggedAccuracyMMeta = const VerificationMeta(
    'loggedAccuracyM',
  );
  @override
  late final GeneratedColumn<double> loggedAccuracyM = GeneratedColumn<double>(
    'logged_accuracy_m',
    aliasedName,
    true,
    check: () => ComparableExpr(loggedAccuracyM).isBiggerOrEqualValue(0),
    type: DriftSqlType.double,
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
    loggedLatitude,
    loggedLongitude,
    loggedAccuracyM,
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
    if (data.containsKey('logged_latitude')) {
      context.handle(
        _loggedLatitudeMeta,
        loggedLatitude.isAcceptableOrUnknown(
          data['logged_latitude']!,
          _loggedLatitudeMeta,
        ),
      );
    }
    if (data.containsKey('logged_longitude')) {
      context.handle(
        _loggedLongitudeMeta,
        loggedLongitude.isAcceptableOrUnknown(
          data['logged_longitude']!,
          _loggedLongitudeMeta,
        ),
      );
    }
    if (data.containsKey('logged_accuracy_m')) {
      context.handle(
        _loggedAccuracyMMeta,
        loggedAccuracyM.isAcceptableOrUnknown(
          data['logged_accuracy_m']!,
          _loggedAccuracyMMeta,
        ),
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
      loggedLatitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}logged_latitude'],
      ),
      loggedLongitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}logged_longitude'],
      ),
      loggedAccuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}logged_accuracy_m'],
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

  /// Where the phone was when the entry was first saved (LOG-14, S03-19),
  /// as the phone reports it (WGS84), never rounded: all three or none, set
  /// once. When it was logged is `created_at` (Q74).
  final double? loggedLatitude;
  final double? loggedLongitude;
  final double? loggedAccuracyM;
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
    this.loggedLatitude,
    this.loggedLongitude,
    this.loggedAccuracyM,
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
    if (!nullToAbsent || loggedLatitude != null) {
      map['logged_latitude'] = Variable<double>(loggedLatitude);
    }
    if (!nullToAbsent || loggedLongitude != null) {
      map['logged_longitude'] = Variable<double>(loggedLongitude);
    }
    if (!nullToAbsent || loggedAccuracyM != null) {
      map['logged_accuracy_m'] = Variable<double>(loggedAccuracyM);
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
      loggedLatitude: loggedLatitude == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedLatitude),
      loggedLongitude: loggedLongitude == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedLongitude),
      loggedAccuracyM: loggedAccuracyM == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAccuracyM),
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
      loggedLatitude: serializer.fromJson<double?>(json['loggedLatitude']),
      loggedLongitude: serializer.fromJson<double?>(json['loggedLongitude']),
      loggedAccuracyM: serializer.fromJson<double?>(json['loggedAccuracyM']),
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
      'loggedLatitude': serializer.toJson<double?>(loggedLatitude),
      'loggedLongitude': serializer.toJson<double?>(loggedLongitude),
      'loggedAccuracyM': serializer.toJson<double?>(loggedAccuracyM),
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
    Value<double?> loggedLatitude = const Value.absent(),
    Value<double?> loggedLongitude = const Value.absent(),
    Value<double?> loggedAccuracyM = const Value.absent(),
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
    loggedLatitude: loggedLatitude.present
        ? loggedLatitude.value
        : this.loggedLatitude,
    loggedLongitude: loggedLongitude.present
        ? loggedLongitude.value
        : this.loggedLongitude,
    loggedAccuracyM: loggedAccuracyM.present
        ? loggedAccuracyM.value
        : this.loggedAccuracyM,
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
      loggedLatitude: data.loggedLatitude.present
          ? data.loggedLatitude.value
          : this.loggedLatitude,
      loggedLongitude: data.loggedLongitude.present
          ? data.loggedLongitude.value
          : this.loggedLongitude,
      loggedAccuracyM: data.loggedAccuracyM.present
          ? data.loggedAccuracyM.value
          : this.loggedAccuracyM,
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
          ..write('notes: $notes, ')
          ..write('loggedLatitude: $loggedLatitude, ')
          ..write('loggedLongitude: $loggedLongitude, ')
          ..write('loggedAccuracyM: $loggedAccuracyM')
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
    loggedLatitude,
    loggedLongitude,
    loggedAccuracyM,
  ]);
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
          other.notes == this.notes &&
          other.loggedLatitude == this.loggedLatitude &&
          other.loggedLongitude == this.loggedLongitude &&
          other.loggedAccuracyM == this.loggedAccuracyM);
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
  final Value<double?> loggedLatitude;
  final Value<double?> loggedLongitude;
  final Value<double?> loggedAccuracyM;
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
    this.loggedLatitude = const Value.absent(),
    this.loggedLongitude = const Value.absent(),
    this.loggedAccuracyM = const Value.absent(),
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
    this.loggedLatitude = const Value.absent(),
    this.loggedLongitude = const Value.absent(),
    this.loggedAccuracyM = const Value.absent(),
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
    Expression<double>? loggedLatitude,
    Expression<double>? loggedLongitude,
    Expression<double>? loggedAccuracyM,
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
      if (loggedLatitude != null) 'logged_latitude': loggedLatitude,
      if (loggedLongitude != null) 'logged_longitude': loggedLongitude,
      if (loggedAccuracyM != null) 'logged_accuracy_m': loggedAccuracyM,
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
    Value<double?>? loggedLatitude,
    Value<double?>? loggedLongitude,
    Value<double?>? loggedAccuracyM,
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
      loggedLatitude: loggedLatitude ?? this.loggedLatitude,
      loggedLongitude: loggedLongitude ?? this.loggedLongitude,
      loggedAccuracyM: loggedAccuracyM ?? this.loggedAccuracyM,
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
    if (loggedLatitude.present) {
      map['logged_latitude'] = Variable<double>(loggedLatitude.value);
    }
    if (loggedLongitude.present) {
      map['logged_longitude'] = Variable<double>(loggedLongitude.value);
    }
    if (loggedAccuracyM.present) {
      map['logged_accuracy_m'] = Variable<double>(loggedAccuracyM.value);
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
          ..write('loggedLatitude: $loggedLatitude, ')
          ..write('loggedLongitude: $loggedLongitude, ')
          ..write('loggedAccuracyM: $loggedAccuracyM, ')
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
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES log_entries (id)',
    ),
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
  @override
  late final GeneratedColumnWithTypeConverter<int?, int> sizeBytes =
      GeneratedColumn<int>(
        'size_bytes',
        aliasedName,
        true,
        type: const StoredSizeBytesType(),
        requiredDuringInsert: false,
      ).withConverter<int?>($DocumentsTable.$convertersizeBytes);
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
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    check: () => contentHash.length.equals(64),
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
    contentHash,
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
    if (data.containsKey('drive_file_id')) {
      context.handle(
        _driveFileIdMeta,
        driveFileId.isAcceptableOrUnknown(
          data['drive_file_id']!,
          _driveFileIdMeta,
        ),
      );
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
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
      sizeBytes: $DocumentsTable.$convertersizeBytes.fromSql(
        attachedDatabase.typeMapping.read(
          const StoredSizeBytesType(),
          data['${effectivePrefix}size_bytes'],
        ),
      ),
      driveFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_file_id'],
      ),
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
    );
  }

  @override
  $DocumentsTable createAlias(String alias) {
    return $DocumentsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DocumentKind, String, String> $converterkind =
      const EnumNameConverter<DocumentKind>(DocumentKind.values);
  static TypeConverter<int?, int?> $convertersizeBytes =
      const StoredSizeBytesConverter();
}

class Document extends DataClass implements Insertable<Document> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The entry it belongs to (receipts, S03-18), or null. A foreign key
  /// since S03-7: S02-5 removed the cycle through `plan_versions`.
  final String? logEntryId;
  final DocumentKind kind;

  /// The original file name, e.g. "Plan 2024.PDF".
  final String fileName;

  /// Path of the local copy, relative to the app documents folder.
  final String localPath;
  final String? mimeType;

  /// The file's size in bytes, or null when unknown. Read tolerantly: a
  /// value that isn't a whole number of zero or more reads as null, never
  /// failing the row (S07-17; D16, D17). Still INTEGER in SQL.
  final int? sizeBytes;

  /// Null until the file is synced.
  final String? driveFileId;

  /// The file's SHA-256 in lowercase hex: with the id, its identity (D12,
  /// F7). Set when the file is saved; documents saved before S03-7 get it
  /// from a pass after the database opens (AC13).
  final String? contentHash;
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
    this.contentHash,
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
      map['size_bytes'] = Variable<int>(
        $DocumentsTable.$convertersizeBytes.toSql(sizeBytes),
        const StoredSizeBytesType(),
      );
    }
    if (!nullToAbsent || driveFileId != null) {
      map['drive_file_id'] = Variable<String>(driveFileId);
    }
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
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
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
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
      contentHash: serializer.fromJson<String?>(json['contentHash']),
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
      'contentHash': serializer.toJson<String?>(contentHash),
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
    Value<String?> contentHash = const Value.absent(),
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
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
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
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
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
          ..write('driveFileId: $driveFileId, ')
          ..write('contentHash: $contentHash')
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
    contentHash,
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
          other.driveFileId == this.driveFileId &&
          other.contentHash == this.contentHash);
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
  final Value<String?> contentHash;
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
    this.contentHash = const Value.absent(),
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
    this.contentHash = const Value.absent(),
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
    Expression<String>? contentHash,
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
      if (contentHash != null) 'content_hash': contentHash,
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
    Value<String?>? contentHash,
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
      contentHash: contentHash ?? this.contentHash,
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
      map['size_bytes'] = Variable<int>(
        $DocumentsTable.$convertersizeBytes.toSql(sizeBytes.value),
        const StoredSizeBytesType(),
      );
    }
    if (driveFileId.present) {
      map['drive_file_id'] = Variable<String>(driveFileId.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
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
          ..write('contentHash: $contentHash, ')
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
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _propertyIdMeta = const VerificationMeta(
    'propertyId',
  );
  @override
  late final GeneratedColumn<String> propertyId = GeneratedColumn<String>(
    'property_id',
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
    deviceId,
    seq,
    propertyId,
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
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('property_id')) {
      context.handle(
        _propertyIdMeta,
        propertyId.isAcceptableOrUnknown(data['property_id']!, _propertyIdMeta),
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
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      ),
      propertyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}property_id'],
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

  /// The phone the change was made on (S03-22's device id; F1, SYN-3).
  /// Null on rows recorded before S03-7.
  final String? deviceId;

  /// The change's number on that phone: a counter that only goes up and
  /// never repeats (`changes.seq` in `local_settings`). Null on old rows.
  final int? seq;

  /// The changed row's property (D14), found through the table registry.
  /// Null on old rows.
  final String? propertyId;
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
    this.deviceId,
    this.seq,
    this.propertyId,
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
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    if (!nullToAbsent || seq != null) {
      map['seq'] = Variable<int>(seq);
    }
    if (!nullToAbsent || propertyId != null) {
      map['property_id'] = Variable<String>(propertyId);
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
      deviceId: deviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceId),
      seq: seq == null && nullToAbsent ? const Value.absent() : Value(seq),
      propertyId: propertyId == null && nullToAbsent
          ? const Value.absent()
          : Value(propertyId),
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
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      seq: serializer.fromJson<int?>(json['seq']),
      propertyId: serializer.fromJson<String?>(json['propertyId']),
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
      'deviceId': serializer.toJson<String?>(deviceId),
      'seq': serializer.toJson<int?>(seq),
      'propertyId': serializer.toJson<String?>(propertyId),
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
    Value<String?> deviceId = const Value.absent(),
    Value<int?> seq = const Value.absent(),
    Value<String?> propertyId = const Value.absent(),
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
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    seq: seq.present ? seq.value : this.seq,
    propertyId: propertyId.present ? propertyId.value : this.propertyId,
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
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      seq: data.seq.present ? data.seq.value : this.seq,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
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
          ..write('newValue: $newValue, ')
          ..write('deviceId: $deviceId, ')
          ..write('seq: $seq, ')
          ..write('propertyId: $propertyId')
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
    deviceId,
    seq,
    propertyId,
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
          other.newValue == this.newValue &&
          other.deviceId == this.deviceId &&
          other.seq == this.seq &&
          other.propertyId == this.propertyId);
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
  final Value<String?> deviceId;
  final Value<int?> seq;
  final Value<String?> propertyId;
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
    this.deviceId = const Value.absent(),
    this.seq = const Value.absent(),
    this.propertyId = const Value.absent(),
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
    this.deviceId = const Value.absent(),
    this.seq = const Value.absent(),
    this.propertyId = const Value.absent(),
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
    Expression<String>? deviceId,
    Expression<int>? seq,
    Expression<String>? propertyId,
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
      if (deviceId != null) 'device_id': deviceId,
      if (seq != null) 'seq': seq,
      if (propertyId != null) 'property_id': propertyId,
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
    Value<String?>? deviceId,
    Value<int?>? seq,
    Value<String?>? propertyId,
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
      deviceId: deviceId ?? this.deviceId,
      seq: seq ?? this.seq,
      propertyId: propertyId ?? this.propertyId,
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
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (propertyId.present) {
      map['property_id'] = Variable<String>(propertyId.value);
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
          ..write('deviceId: $deviceId, ')
          ..write('seq: $seq, ')
          ..write('propertyId: $propertyId, ')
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

class $MapFeaturesTable extends MapFeatures
    with TableInfo<$MapFeaturesTable, MapFeature> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MapFeaturesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _geometryMeta = const VerificationMeta(
    'geometry',
  );
  @override
  late final GeneratedColumn<String> geometry = GeneratedColumn<String>(
    'geometry',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  late final GeneratedColumnWithTypeConverter<Activity?, String> activity =
      GeneratedColumn<String>(
        'activity',
        aliasedName,
        true,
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
        requiredDuringInsert: false,
      ).withConverter<Activity?>($MapFeaturesTable.$converteractivityn);
  static const VerificationMeta _retiredPracticeKeyMeta =
      const VerificationMeta('retiredPracticeKey');
  @override
  late final GeneratedColumn<String> retiredPracticeKey =
      GeneratedColumn<String>(
        'practice_key',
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
    type,
    geometry,
    name,
    notes,
    activity,
    retiredPracticeKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'map_features';
  @override
  VerificationContext validateIntegrity(
    Insertable<MapFeature> instance, {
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
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('geometry')) {
      context.handle(
        _geometryMeta,
        geometry.isAcceptableOrUnknown(data['geometry']!, _geometryMeta),
      );
    } else if (isInserting) {
      context.missing(_geometryMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('practice_key')) {
      context.handle(
        _retiredPracticeKeyMeta,
        retiredPracticeKey.isAcceptableOrUnknown(
          data['practice_key']!,
          _retiredPracticeKeyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MapFeature map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MapFeature(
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
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      geometry: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}geometry'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      activity: $MapFeaturesTable.$converteractivityn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}activity'],
        ),
      ),
      retiredPracticeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}practice_key'],
      ),
    );
  }

  @override
  $MapFeaturesTable createAlias(String alias) {
    return $MapFeaturesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<Activity, String, String> $converteractivity =
      const EnumNameConverter<Activity>(Activity.values);
  static JsonTypeConverter2<Activity?, String?, String?> $converteractivityn =
      JsonTypeConverter2.asNullable($converteractivity);
}

class MapFeature extends DataClass implements Insertable<MapFeature> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The feature type's name (`MapFeatureType.name`), as plain text with no
  /// list CHECK: the list will grow, and a name this version doesn't know
  /// reads as its kind's "other" type and is never rewritten (D16, D17).
  final String type;

  /// The shape as GeoJSON in D15's written form. Plain text with no type
  /// converter, so one unreadable shape can't break a list (D16).
  final String geometry;
  final String name;
  final String? notes;

  /// One of the 7 activities, or null for "No activity" (O10). The 7 are
  /// fixed, so this list keeps its CHECK (D17).
  final Activity? activity;

  /// Retired at version 9: what a place is used for is `feature_practices`
  /// (S15-4, D102), which the upgrade filled from this column. Its stored
  /// name and old values stay (D6), and nothing reads or writes it.
  final String? retiredPracticeKey;
  const MapFeature({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.type,
    required this.geometry,
    required this.name,
    this.notes,
    this.activity,
    this.retiredPracticeKey,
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
    map['type'] = Variable<String>(type);
    map['geometry'] = Variable<String>(geometry);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || activity != null) {
      map['activity'] = Variable<String>(
        $MapFeaturesTable.$converteractivityn.toSql(activity),
      );
    }
    if (!nullToAbsent || retiredPracticeKey != null) {
      map['practice_key'] = Variable<String>(retiredPracticeKey);
    }
    return map;
  }

  MapFeaturesCompanion toCompanion(bool nullToAbsent) {
    return MapFeaturesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      type: Value(type),
      geometry: Value(geometry),
      name: Value(name),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      activity: activity == null && nullToAbsent
          ? const Value.absent()
          : Value(activity),
      retiredPracticeKey: retiredPracticeKey == null && nullToAbsent
          ? const Value.absent()
          : Value(retiredPracticeKey),
    );
  }

  factory MapFeature.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MapFeature(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      type: serializer.fromJson<String>(json['type']),
      geometry: serializer.fromJson<String>(json['geometry']),
      name: serializer.fromJson<String>(json['name']),
      notes: serializer.fromJson<String?>(json['notes']),
      activity: $MapFeaturesTable.$converteractivityn.fromJson(
        serializer.fromJson<String?>(json['activity']),
      ),
      retiredPracticeKey: serializer.fromJson<String?>(
        json['retiredPracticeKey'],
      ),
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
      'type': serializer.toJson<String>(type),
      'geometry': serializer.toJson<String>(geometry),
      'name': serializer.toJson<String>(name),
      'notes': serializer.toJson<String?>(notes),
      'activity': serializer.toJson<String?>(
        $MapFeaturesTable.$converteractivityn.toJson(activity),
      ),
      'retiredPracticeKey': serializer.toJson<String?>(retiredPracticeKey),
    };
  }

  MapFeature copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? type,
    String? geometry,
    String? name,
    Value<String?> notes = const Value.absent(),
    Value<Activity?> activity = const Value.absent(),
    Value<String?> retiredPracticeKey = const Value.absent(),
  }) => MapFeature(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    type: type ?? this.type,
    geometry: geometry ?? this.geometry,
    name: name ?? this.name,
    notes: notes.present ? notes.value : this.notes,
    activity: activity.present ? activity.value : this.activity,
    retiredPracticeKey: retiredPracticeKey.present
        ? retiredPracticeKey.value
        : this.retiredPracticeKey,
  );
  MapFeature copyWithCompanion(MapFeaturesCompanion data) {
    return MapFeature(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      type: data.type.present ? data.type.value : this.type,
      geometry: data.geometry.present ? data.geometry.value : this.geometry,
      name: data.name.present ? data.name.value : this.name,
      notes: data.notes.present ? data.notes.value : this.notes,
      activity: data.activity.present ? data.activity.value : this.activity,
      retiredPracticeKey: data.retiredPracticeKey.present
          ? data.retiredPracticeKey.value
          : this.retiredPracticeKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MapFeature(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('type: $type, ')
          ..write('geometry: $geometry, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('activity: $activity, ')
          ..write('retiredPracticeKey: $retiredPracticeKey')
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
    type,
    geometry,
    name,
    notes,
    activity,
    retiredPracticeKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MapFeature &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.type == this.type &&
          other.geometry == this.geometry &&
          other.name == this.name &&
          other.notes == this.notes &&
          other.activity == this.activity &&
          other.retiredPracticeKey == this.retiredPracticeKey);
}

class MapFeaturesCompanion extends UpdateCompanion<MapFeature> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> type;
  final Value<String> geometry;
  final Value<String> name;
  final Value<String?> notes;
  final Value<Activity?> activity;
  final Value<String?> retiredPracticeKey;
  final Value<int> rowid;
  const MapFeaturesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.type = const Value.absent(),
    this.geometry = const Value.absent(),
    this.name = const Value.absent(),
    this.notes = const Value.absent(),
    this.activity = const Value.absent(),
    this.retiredPracticeKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MapFeaturesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String type,
    required String geometry,
    required String name,
    this.notes = const Value.absent(),
    this.activity = const Value.absent(),
    this.retiredPracticeKey = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       type = Value(type),
       geometry = Value(geometry),
       name = Value(name);
  static Insertable<MapFeature> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? type,
    Expression<String>? geometry,
    Expression<String>? name,
    Expression<String>? notes,
    Expression<String>? activity,
    Expression<String>? retiredPracticeKey,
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
      if (type != null) 'type': type,
      if (geometry != null) 'geometry': geometry,
      if (name != null) 'name': name,
      if (notes != null) 'notes': notes,
      if (activity != null) 'activity': activity,
      if (retiredPracticeKey != null) 'practice_key': retiredPracticeKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MapFeaturesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? type,
    Value<String>? geometry,
    Value<String>? name,
    Value<String?>? notes,
    Value<Activity?>? activity,
    Value<String?>? retiredPracticeKey,
    Value<int>? rowid,
  }) {
    return MapFeaturesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      type: type ?? this.type,
      geometry: geometry ?? this.geometry,
      name: name ?? this.name,
      notes: notes ?? this.notes,
      activity: activity ?? this.activity,
      retiredPracticeKey: retiredPracticeKey ?? this.retiredPracticeKey,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (geometry.present) {
      map['geometry'] = Variable<String>(geometry.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (activity.present) {
      map['activity'] = Variable<String>(
        $MapFeaturesTable.$converteractivityn.toSql(activity.value),
      );
    }
    if (retiredPracticeKey.present) {
      map['practice_key'] = Variable<String>(retiredPracticeKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MapFeaturesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('type: $type, ')
          ..write('geometry: $geometry, ')
          ..write('name: $name, ')
          ..write('notes: $notes, ')
          ..write('activity: $activity, ')
          ..write('retiredPracticeKey: $retiredPracticeKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntryFeaturesTable extends EntryFeatures
    with TableInfo<$EntryFeaturesTable, EntryFeature> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntryFeaturesTable(this.attachedDatabase, [this._alias]);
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES log_entries (id)',
    ),
  );
  static const VerificationMeta _mapFeatureIdMeta = const VerificationMeta(
    'mapFeatureId',
  );
  @override
  late final GeneratedColumn<String> mapFeatureId = GeneratedColumn<String>(
    'map_feature_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES map_features (id)',
    ),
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
    mapFeatureId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry_features';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryFeature> instance, {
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
    } else if (isInserting) {
      context.missing(_logEntryIdMeta);
    }
    if (data.containsKey('map_feature_id')) {
      context.handle(
        _mapFeatureIdMeta,
        mapFeatureId.isAcceptableOrUnknown(
          data['map_feature_id']!,
          _mapFeatureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mapFeatureIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EntryFeature map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryFeature(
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
      )!,
      mapFeatureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_feature_id'],
      )!,
    );
  }

  @override
  $EntryFeaturesTable createAlias(String alias) {
    return $EntryFeaturesTable(attachedDatabase, alias);
  }
}

class EntryFeature extends DataClass implements Insertable<EntryFeature> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String logEntryId;
  final String mapFeatureId;
  const EntryFeature({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.logEntryId,
    required this.mapFeatureId,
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
    map['log_entry_id'] = Variable<String>(logEntryId);
    map['map_feature_id'] = Variable<String>(mapFeatureId);
    return map;
  }

  EntryFeaturesCompanion toCompanion(bool nullToAbsent) {
    return EntryFeaturesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      logEntryId: Value(logEntryId),
      mapFeatureId: Value(mapFeatureId),
    );
  }

  factory EntryFeature.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryFeature(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      logEntryId: serializer.fromJson<String>(json['logEntryId']),
      mapFeatureId: serializer.fromJson<String>(json['mapFeatureId']),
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
      'logEntryId': serializer.toJson<String>(logEntryId),
      'mapFeatureId': serializer.toJson<String>(mapFeatureId),
    };
  }

  EntryFeature copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? logEntryId,
    String? mapFeatureId,
  }) => EntryFeature(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    logEntryId: logEntryId ?? this.logEntryId,
    mapFeatureId: mapFeatureId ?? this.mapFeatureId,
  );
  EntryFeature copyWithCompanion(EntryFeaturesCompanion data) {
    return EntryFeature(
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
      mapFeatureId: data.mapFeatureId.present
          ? data.mapFeatureId.value
          : this.mapFeatureId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryFeature(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('mapFeatureId: $mapFeatureId')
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
    mapFeatureId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryFeature &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.logEntryId == this.logEntryId &&
          other.mapFeatureId == this.mapFeatureId);
}

class EntryFeaturesCompanion extends UpdateCompanion<EntryFeature> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> logEntryId;
  final Value<String> mapFeatureId;
  final Value<int> rowid;
  const EntryFeaturesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.logEntryId = const Value.absent(),
    this.mapFeatureId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntryFeaturesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String logEntryId,
    required String mapFeatureId,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       logEntryId = Value(logEntryId),
       mapFeatureId = Value(mapFeatureId);
  static Insertable<EntryFeature> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? logEntryId,
    Expression<String>? mapFeatureId,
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
      if (mapFeatureId != null) 'map_feature_id': mapFeatureId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntryFeaturesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? logEntryId,
    Value<String>? mapFeatureId,
    Value<int>? rowid,
  }) {
    return EntryFeaturesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      logEntryId: logEntryId ?? this.logEntryId,
      mapFeatureId: mapFeatureId ?? this.mapFeatureId,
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
    if (mapFeatureId.present) {
      map['map_feature_id'] = Variable<String>(mapFeatureId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntryFeaturesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotosTable extends Photos with TableInfo<$PhotosTable, Photo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotosTable(this.attachedDatabase, [this._alias]);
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
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES log_entries (id)',
    ),
  );
  static const VerificationMeta _mapFeatureIdMeta = const VerificationMeta(
    'mapFeatureId',
  );
  @override
  late final GeneratedColumn<String> mapFeatureId = GeneratedColumn<String>(
    'map_feature_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES map_features (id)',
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
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    check: () => origin.isIn(const ['camera', 'gallery']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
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
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    check: () => mimeType.isIn(const [
      'image/jpeg',
      'image/png',
      'image/heic',
      'image/heif',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    check: () => ComparableExpr(sizeBytes).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    check: () => ComparableExpr(width).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    check: () => ComparableExpr(height).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _orientationMeta = const VerificationMeta(
    'orientation',
  );
  @override
  late final GeneratedColumn<int> orientation = GeneratedColumn<int>(
    'orientation',
    aliasedName,
    false,
    check: () => ComparableExpr(orientation).isBetweenValues(1, 8),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    check: () => contentHash.length.equals(64),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _takenAtMeta = const VerificationMeta(
    'takenAt',
  );
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
    'taken_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _takenAtSourceMeta = const VerificationMeta(
    'takenAtSource',
  );
  @override
  late final GeneratedColumn<String> takenAtSource = GeneratedColumn<String>(
    'taken_at_source',
    aliasedName,
    true,
    check: () => takenAtSource.isIn(const ['exif', 'device']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    check: () => ComparableExpr(latitude).isBetweenValues(-90, 90),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    check: () => ComparableExpr(longitude).isBetweenValues(-180, 180),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationSourceMeta = const VerificationMeta(
    'locationSource',
  );
  @override
  late final GeneratedColumn<String> locationSource = GeneratedColumn<String>(
    'location_source',
    aliasedName,
    true,
    check: () => locationSource.isIn(const ['exif', 'device']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationAccuracyMMeta = const VerificationMeta(
    'locationAccuracyM',
  );
  @override
  late final GeneratedColumn<double> locationAccuracyM =
      GeneratedColumn<double>(
        'location_accuracy_m',
        aliasedName,
        true,
        check: () => ComparableExpr(locationAccuracyM).isBiggerOrEqualValue(0),
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _captionMeta = const VerificationMeta(
    'caption',
  );
  @override
  late final GeneratedColumn<String> caption = GeneratedColumn<String>(
    'caption',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _includeInReportMeta = const VerificationMeta(
    'includeInReport',
  );
  @override
  late final GeneratedColumn<bool> includeInReport = GeneratedColumn<bool>(
    'include_in_report',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("include_in_report" IN (0, 1))',
    ),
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
    mapFeatureId,
    position,
    origin,
    fileName,
    mimeType,
    sizeBytes,
    width,
    height,
    orientation,
    contentHash,
    takenAt,
    takenAtSource,
    latitude,
    longitude,
    locationSource,
    locationAccuracyM,
    caption,
    includeInReport,
    driveFileId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Photo> instance, {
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
    if (data.containsKey('map_feature_id')) {
      context.handle(
        _mapFeatureIdMeta,
        mapFeatureId.isAcceptableOrUnknown(
          data['map_feature_id']!,
          _mapFeatureIdMeta,
        ),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('orientation')) {
      context.handle(
        _orientationMeta,
        orientation.isAcceptableOrUnknown(
          data['orientation']!,
          _orientationMeta,
        ),
      );
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(
        _takenAtMeta,
        takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta),
      );
    }
    if (data.containsKey('taken_at_source')) {
      context.handle(
        _takenAtSourceMeta,
        takenAtSource.isAcceptableOrUnknown(
          data['taken_at_source']!,
          _takenAtSourceMeta,
        ),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('location_source')) {
      context.handle(
        _locationSourceMeta,
        locationSource.isAcceptableOrUnknown(
          data['location_source']!,
          _locationSourceMeta,
        ),
      );
    }
    if (data.containsKey('location_accuracy_m')) {
      context.handle(
        _locationAccuracyMMeta,
        locationAccuracyM.isAcceptableOrUnknown(
          data['location_accuracy_m']!,
          _locationAccuracyMMeta,
        ),
      );
    }
    if (data.containsKey('caption')) {
      context.handle(
        _captionMeta,
        caption.isAcceptableOrUnknown(data['caption']!, _captionMeta),
      );
    }
    if (data.containsKey('include_in_report')) {
      context.handle(
        _includeInReportMeta,
        includeInReport.isAcceptableOrUnknown(
          data['include_in_report']!,
          _includeInReportMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_includeInReportMeta);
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
  Photo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Photo(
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
      mapFeatureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_feature_id'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      orientation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}orientation'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
      takenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}taken_at'],
      ),
      takenAtSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}taken_at_source'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      locationSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_source'],
      ),
      locationAccuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}location_accuracy_m'],
      ),
      caption: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caption'],
      ),
      includeInReport: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}include_in_report'],
      )!,
      driveFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_file_id'],
      ),
    );
  }

  @override
  $PhotosTable createAlias(String alias) {
    return $PhotosTable(attachedDatabase, alias);
  }
}

class Photo extends DataClass implements Insertable<Photo> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// What the photo is on: exactly one of these is set. A photo belongs to
  /// one thing, so this is a column, unlike an entry's features (M1).
  final String? logEntryId;
  final String? mapFeatureId;

  /// The photo's place among its entry's or feature's photos, 1 to n. Not
  /// UNIQUE; the repository keeps 1 to n.
  final int position;

  /// `camera` (taken with the app's camera) or `gallery` (PHO-10). Set
  /// once, when the photo is added.
  final String origin;

  /// The name the picker gave.
  final String fileName;
  final String mimeType;

  /// The original's size, unmodified (PHO-3).
  final int sizeBytes;

  /// The original's pixels as stored, before orientation.
  final int? width;
  final int? height;

  /// The EXIF orientation, 1 to 8.
  final int orientation;

  /// The original's SHA-256 in lowercase hex: with the id, the file's
  /// identity (D12).
  final String contentHash;

  /// When the photo was taken (UTC), and where that came from: `exif` or
  /// `device`. Both or neither.
  final DateTime? takenAt;
  final String? takenAtSource;

  /// The photo's own position (WGS84), from EXIF or the phone's GPS when
  /// taken in the app. Both or neither, with `location_source` set exactly
  /// when they are, and an accuracy only from the phone (`device`).
  final double? latitude;
  final double? longitude;
  final String? locationSource;
  final double? locationAccuracyM;
  final String? caption;

  /// Whether the annual report includes it. Its default depends on what the
  /// photo is on (Q68), so the repository always sets it.
  final bool includeInReport;

  /// The file's id in Drive: the same for every account that can see it.
  final String? driveFileId;
  const Photo({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    this.logEntryId,
    this.mapFeatureId,
    required this.position,
    required this.origin,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
    this.width,
    this.height,
    required this.orientation,
    required this.contentHash,
    this.takenAt,
    this.takenAtSource,
    this.latitude,
    this.longitude,
    this.locationSource,
    this.locationAccuracyM,
    this.caption,
    required this.includeInReport,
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
    if (!nullToAbsent || mapFeatureId != null) {
      map['map_feature_id'] = Variable<String>(mapFeatureId);
    }
    map['position'] = Variable<int>(position);
    map['origin'] = Variable<String>(origin);
    map['file_name'] = Variable<String>(fileName);
    map['mime_type'] = Variable<String>(mimeType);
    map['size_bytes'] = Variable<int>(sizeBytes);
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    map['orientation'] = Variable<int>(orientation);
    map['content_hash'] = Variable<String>(contentHash);
    if (!nullToAbsent || takenAt != null) {
      map['taken_at'] = Variable<DateTime>(takenAt);
    }
    if (!nullToAbsent || takenAtSource != null) {
      map['taken_at_source'] = Variable<String>(takenAtSource);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || locationSource != null) {
      map['location_source'] = Variable<String>(locationSource);
    }
    if (!nullToAbsent || locationAccuracyM != null) {
      map['location_accuracy_m'] = Variable<double>(locationAccuracyM);
    }
    if (!nullToAbsent || caption != null) {
      map['caption'] = Variable<String>(caption);
    }
    map['include_in_report'] = Variable<bool>(includeInReport);
    if (!nullToAbsent || driveFileId != null) {
      map['drive_file_id'] = Variable<String>(driveFileId);
    }
    return map;
  }

  PhotosCompanion toCompanion(bool nullToAbsent) {
    return PhotosCompanion(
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
      mapFeatureId: mapFeatureId == null && nullToAbsent
          ? const Value.absent()
          : Value(mapFeatureId),
      position: Value(position),
      origin: Value(origin),
      fileName: Value(fileName),
      mimeType: Value(mimeType),
      sizeBytes: Value(sizeBytes),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      orientation: Value(orientation),
      contentHash: Value(contentHash),
      takenAt: takenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(takenAt),
      takenAtSource: takenAtSource == null && nullToAbsent
          ? const Value.absent()
          : Value(takenAtSource),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      locationSource: locationSource == null && nullToAbsent
          ? const Value.absent()
          : Value(locationSource),
      locationAccuracyM: locationAccuracyM == null && nullToAbsent
          ? const Value.absent()
          : Value(locationAccuracyM),
      caption: caption == null && nullToAbsent
          ? const Value.absent()
          : Value(caption),
      includeInReport: Value(includeInReport),
      driveFileId: driveFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(driveFileId),
    );
  }

  factory Photo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Photo(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      logEntryId: serializer.fromJson<String?>(json['logEntryId']),
      mapFeatureId: serializer.fromJson<String?>(json['mapFeatureId']),
      position: serializer.fromJson<int>(json['position']),
      origin: serializer.fromJson<String>(json['origin']),
      fileName: serializer.fromJson<String>(json['fileName']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      orientation: serializer.fromJson<int>(json['orientation']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      takenAt: serializer.fromJson<DateTime?>(json['takenAt']),
      takenAtSource: serializer.fromJson<String?>(json['takenAtSource']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      locationSource: serializer.fromJson<String?>(json['locationSource']),
      locationAccuracyM: serializer.fromJson<double?>(
        json['locationAccuracyM'],
      ),
      caption: serializer.fromJson<String?>(json['caption']),
      includeInReport: serializer.fromJson<bool>(json['includeInReport']),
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
      'mapFeatureId': serializer.toJson<String?>(mapFeatureId),
      'position': serializer.toJson<int>(position),
      'origin': serializer.toJson<String>(origin),
      'fileName': serializer.toJson<String>(fileName),
      'mimeType': serializer.toJson<String>(mimeType),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'orientation': serializer.toJson<int>(orientation),
      'contentHash': serializer.toJson<String>(contentHash),
      'takenAt': serializer.toJson<DateTime?>(takenAt),
      'takenAtSource': serializer.toJson<String?>(takenAtSource),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'locationSource': serializer.toJson<String?>(locationSource),
      'locationAccuracyM': serializer.toJson<double?>(locationAccuracyM),
      'caption': serializer.toJson<String?>(caption),
      'includeInReport': serializer.toJson<bool>(includeInReport),
      'driveFileId': serializer.toJson<String?>(driveFileId),
    };
  }

  Photo copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    Value<String?> logEntryId = const Value.absent(),
    Value<String?> mapFeatureId = const Value.absent(),
    int? position,
    String? origin,
    String? fileName,
    String? mimeType,
    int? sizeBytes,
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    int? orientation,
    String? contentHash,
    Value<DateTime?> takenAt = const Value.absent(),
    Value<String?> takenAtSource = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> locationSource = const Value.absent(),
    Value<double?> locationAccuracyM = const Value.absent(),
    Value<String?> caption = const Value.absent(),
    bool? includeInReport,
    Value<String?> driveFileId = const Value.absent(),
  }) => Photo(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    logEntryId: logEntryId.present ? logEntryId.value : this.logEntryId,
    mapFeatureId: mapFeatureId.present ? mapFeatureId.value : this.mapFeatureId,
    position: position ?? this.position,
    origin: origin ?? this.origin,
    fileName: fileName ?? this.fileName,
    mimeType: mimeType ?? this.mimeType,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    orientation: orientation ?? this.orientation,
    contentHash: contentHash ?? this.contentHash,
    takenAt: takenAt.present ? takenAt.value : this.takenAt,
    takenAtSource: takenAtSource.present
        ? takenAtSource.value
        : this.takenAtSource,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    locationSource: locationSource.present
        ? locationSource.value
        : this.locationSource,
    locationAccuracyM: locationAccuracyM.present
        ? locationAccuracyM.value
        : this.locationAccuracyM,
    caption: caption.present ? caption.value : this.caption,
    includeInReport: includeInReport ?? this.includeInReport,
    driveFileId: driveFileId.present ? driveFileId.value : this.driveFileId,
  );
  Photo copyWithCompanion(PhotosCompanion data) {
    return Photo(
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
      mapFeatureId: data.mapFeatureId.present
          ? data.mapFeatureId.value
          : this.mapFeatureId,
      position: data.position.present ? data.position.value : this.position,
      origin: data.origin.present ? data.origin.value : this.origin,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      orientation: data.orientation.present
          ? data.orientation.value
          : this.orientation,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      takenAtSource: data.takenAtSource.present
          ? data.takenAtSource.value
          : this.takenAtSource,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      locationSource: data.locationSource.present
          ? data.locationSource.value
          : this.locationSource,
      locationAccuracyM: data.locationAccuracyM.present
          ? data.locationAccuracyM.value
          : this.locationAccuracyM,
      caption: data.caption.present ? data.caption.value : this.caption,
      includeInReport: data.includeInReport.present
          ? data.includeInReport.value
          : this.includeInReport,
      driveFileId: data.driveFileId.present
          ? data.driveFileId.value
          : this.driveFileId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Photo(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('position: $position, ')
          ..write('origin: $origin, ')
          ..write('fileName: $fileName, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('orientation: $orientation, ')
          ..write('contentHash: $contentHash, ')
          ..write('takenAt: $takenAt, ')
          ..write('takenAtSource: $takenAtSource, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('locationSource: $locationSource, ')
          ..write('locationAccuracyM: $locationAccuracyM, ')
          ..write('caption: $caption, ')
          ..write('includeInReport: $includeInReport, ')
          ..write('driveFileId: $driveFileId')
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
    propertyId,
    logEntryId,
    mapFeatureId,
    position,
    origin,
    fileName,
    mimeType,
    sizeBytes,
    width,
    height,
    orientation,
    contentHash,
    takenAt,
    takenAtSource,
    latitude,
    longitude,
    locationSource,
    locationAccuracyM,
    caption,
    includeInReport,
    driveFileId,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Photo &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.logEntryId == this.logEntryId &&
          other.mapFeatureId == this.mapFeatureId &&
          other.position == this.position &&
          other.origin == this.origin &&
          other.fileName == this.fileName &&
          other.mimeType == this.mimeType &&
          other.sizeBytes == this.sizeBytes &&
          other.width == this.width &&
          other.height == this.height &&
          other.orientation == this.orientation &&
          other.contentHash == this.contentHash &&
          other.takenAt == this.takenAt &&
          other.takenAtSource == this.takenAtSource &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.locationSource == this.locationSource &&
          other.locationAccuracyM == this.locationAccuracyM &&
          other.caption == this.caption &&
          other.includeInReport == this.includeInReport &&
          other.driveFileId == this.driveFileId);
}

class PhotosCompanion extends UpdateCompanion<Photo> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String?> logEntryId;
  final Value<String?> mapFeatureId;
  final Value<int> position;
  final Value<String> origin;
  final Value<String> fileName;
  final Value<String> mimeType;
  final Value<int> sizeBytes;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int> orientation;
  final Value<String> contentHash;
  final Value<DateTime?> takenAt;
  final Value<String?> takenAtSource;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> locationSource;
  final Value<double?> locationAccuracyM;
  final Value<String?> caption;
  final Value<bool> includeInReport;
  final Value<String?> driveFileId;
  final Value<int> rowid;
  const PhotosCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.logEntryId = const Value.absent(),
    this.mapFeatureId = const Value.absent(),
    this.position = const Value.absent(),
    this.origin = const Value.absent(),
    this.fileName = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.orientation = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.takenAtSource = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.locationSource = const Value.absent(),
    this.locationAccuracyM = const Value.absent(),
    this.caption = const Value.absent(),
    this.includeInReport = const Value.absent(),
    this.driveFileId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotosCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    this.logEntryId = const Value.absent(),
    this.mapFeatureId = const Value.absent(),
    required int position,
    required String origin,
    required String fileName,
    required String mimeType,
    required int sizeBytes,
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.orientation = const Value.absent(),
    required String contentHash,
    this.takenAt = const Value.absent(),
    this.takenAtSource = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.locationSource = const Value.absent(),
    this.locationAccuracyM = const Value.absent(),
    this.caption = const Value.absent(),
    required bool includeInReport,
    this.driveFileId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       position = Value(position),
       origin = Value(origin),
       fileName = Value(fileName),
       mimeType = Value(mimeType),
       sizeBytes = Value(sizeBytes),
       contentHash = Value(contentHash),
       includeInReport = Value(includeInReport);
  static Insertable<Photo> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? logEntryId,
    Expression<String>? mapFeatureId,
    Expression<int>? position,
    Expression<String>? origin,
    Expression<String>? fileName,
    Expression<String>? mimeType,
    Expression<int>? sizeBytes,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? orientation,
    Expression<String>? contentHash,
    Expression<DateTime>? takenAt,
    Expression<String>? takenAtSource,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? locationSource,
    Expression<double>? locationAccuracyM,
    Expression<String>? caption,
    Expression<bool>? includeInReport,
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
      if (mapFeatureId != null) 'map_feature_id': mapFeatureId,
      if (position != null) 'position': position,
      if (origin != null) 'origin': origin,
      if (fileName != null) 'file_name': fileName,
      if (mimeType != null) 'mime_type': mimeType,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (orientation != null) 'orientation': orientation,
      if (contentHash != null) 'content_hash': contentHash,
      if (takenAt != null) 'taken_at': takenAt,
      if (takenAtSource != null) 'taken_at_source': takenAtSource,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (locationSource != null) 'location_source': locationSource,
      if (locationAccuracyM != null) 'location_accuracy_m': locationAccuracyM,
      if (caption != null) 'caption': caption,
      if (includeInReport != null) 'include_in_report': includeInReport,
      if (driveFileId != null) 'drive_file_id': driveFileId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotosCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String?>? logEntryId,
    Value<String?>? mapFeatureId,
    Value<int>? position,
    Value<String>? origin,
    Value<String>? fileName,
    Value<String>? mimeType,
    Value<int>? sizeBytes,
    Value<int?>? width,
    Value<int?>? height,
    Value<int>? orientation,
    Value<String>? contentHash,
    Value<DateTime?>? takenAt,
    Value<String?>? takenAtSource,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? locationSource,
    Value<double?>? locationAccuracyM,
    Value<String?>? caption,
    Value<bool>? includeInReport,
    Value<String?>? driveFileId,
    Value<int>? rowid,
  }) {
    return PhotosCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      logEntryId: logEntryId ?? this.logEntryId,
      mapFeatureId: mapFeatureId ?? this.mapFeatureId,
      position: position ?? this.position,
      origin: origin ?? this.origin,
      fileName: fileName ?? this.fileName,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      width: width ?? this.width,
      height: height ?? this.height,
      orientation: orientation ?? this.orientation,
      contentHash: contentHash ?? this.contentHash,
      takenAt: takenAt ?? this.takenAt,
      takenAtSource: takenAtSource ?? this.takenAtSource,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationSource: locationSource ?? this.locationSource,
      locationAccuracyM: locationAccuracyM ?? this.locationAccuracyM,
      caption: caption ?? this.caption,
      includeInReport: includeInReport ?? this.includeInReport,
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
    if (mapFeatureId.present) {
      map['map_feature_id'] = Variable<String>(mapFeatureId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (orientation.present) {
      map['orientation'] = Variable<int>(orientation.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (takenAtSource.present) {
      map['taken_at_source'] = Variable<String>(takenAtSource.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (locationSource.present) {
      map['location_source'] = Variable<String>(locationSource.value);
    }
    if (locationAccuracyM.present) {
      map['location_accuracy_m'] = Variable<double>(locationAccuracyM.value);
    }
    if (caption.present) {
      map['caption'] = Variable<String>(caption.value);
    }
    if (includeInReport.present) {
      map['include_in_report'] = Variable<bool>(includeInReport.value);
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
    return (StringBuffer('PhotosCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('position: $position, ')
          ..write('origin: $origin, ')
          ..write('fileName: $fileName, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('orientation: $orientation, ')
          ..write('contentHash: $contentHash, ')
          ..write('takenAt: $takenAt, ')
          ..write('takenAtSource: $takenAtSource, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('locationSource: $locationSource, ')
          ..write('locationAccuracyM: $locationAccuracyM, ')
          ..write('caption: $caption, ')
          ..write('includeInReport: $includeInReport, ')
          ..write('driveFileId: $driveFileId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FileStatesTable extends FileStates
    with TableInfo<$FileStatesTable, FileState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FileStatesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasOriginalMeta = const VerificationMeta(
    'hasOriginal',
  );
  @override
  late final GeneratedColumn<bool> hasOriginal = GeneratedColumn<bool>(
    'has_original',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_original" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasDisplayMeta = const VerificationMeta(
    'hasDisplay',
  );
  @override
  late final GeneratedColumn<bool> hasDisplay = GeneratedColumn<bool>(
    'has_display',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_display" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _displaySizeBytesMeta = const VerificationMeta(
    'displaySizeBytes',
  );
  @override
  late final GeneratedColumn<int> displaySizeBytes = GeneratedColumn<int>(
    'display_size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadStateMeta = const VerificationMeta(
    'uploadState',
  );
  @override
  late final GeneratedColumn<String> uploadState = GeneratedColumn<String>(
    'upload_state',
    aliasedName,
    true,
    check: () => uploadState.isIn(const ['queued', 'uploaded']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _galleryCopyMeta = const VerificationMeta(
    'galleryCopy',
  );
  @override
  late final GeneratedColumn<String> galleryCopy = GeneratedColumn<String>(
    'gallery_copy',
    aliasedName,
    true,
    check: () => galleryCopy.isIn(const ['saved', 'failed']),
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
    fileId,
    kind,
    hasOriginal,
    hasDisplay,
    displaySizeBytes,
    uploadState,
    galleryCopy,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'file_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<FileState> instance, {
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
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('has_original')) {
      context.handle(
        _hasOriginalMeta,
        hasOriginal.isAcceptableOrUnknown(
          data['has_original']!,
          _hasOriginalMeta,
        ),
      );
    }
    if (data.containsKey('has_display')) {
      context.handle(
        _hasDisplayMeta,
        hasDisplay.isAcceptableOrUnknown(data['has_display']!, _hasDisplayMeta),
      );
    }
    if (data.containsKey('display_size_bytes')) {
      context.handle(
        _displaySizeBytesMeta,
        displaySizeBytes.isAcceptableOrUnknown(
          data['display_size_bytes']!,
          _displaySizeBytesMeta,
        ),
      );
    }
    if (data.containsKey('upload_state')) {
      context.handle(
        _uploadStateMeta,
        uploadState.isAcceptableOrUnknown(
          data['upload_state']!,
          _uploadStateMeta,
        ),
      );
    }
    if (data.containsKey('gallery_copy')) {
      context.handle(
        _galleryCopyMeta,
        galleryCopy.isAcceptableOrUnknown(
          data['gallery_copy']!,
          _galleryCopyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FileState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FileState(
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
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      hasOriginal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_original'],
      )!,
      hasDisplay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_display'],
      )!,
      displaySizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}display_size_bytes'],
      ),
      uploadState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upload_state'],
      ),
      galleryCopy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gallery_copy'],
      ),
    );
  }

  @override
  $FileStatesTable createAlias(String alias) {
    return $FileStatesTable(attachedDatabase, alias);
  }
}

class FileState extends DataClass implements Insertable<FileState> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;

  /// The photo's, document's or report's id. UNIQUE, which a local table
  /// may have (D8 is about shared tables); no foreign key, since it can
  /// name any of those tables.
  final String fileId;

  /// `photo`, `document` or `report` (S06-1). From schema 6 the CHECK is
  /// only "not blank" (spaces, tabs and line breaks alone are refused;
  /// D17), so a later kind needs no rebuild.
  final String kind;

  /// Whether this phone has the original, and the display copy.
  final bool hasOriginal;
  final bool hasDisplay;

  /// The display copy's size: set, and above 0, exactly when [hasDisplay].
  final int? displaySizeBytes;

  /// `queued` or `uploaded` (PHO-6); null when this phone has nothing to
  /// upload. The sync sprint may add states.
  final String? uploadState;

  /// Whether a photo taken with the app's camera was also saved to this
  /// phone's gallery: `saved` or `failed` (Q69, Q73). Set for camera photos
  /// and null for gallery ones, by the photo repository's rule.
  final String? galleryCopy;
  const FileState({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.fileId,
    required this.kind,
    required this.hasOriginal,
    required this.hasDisplay,
    this.displaySizeBytes,
    this.uploadState,
    this.galleryCopy,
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
    map['file_id'] = Variable<String>(fileId);
    map['kind'] = Variable<String>(kind);
    map['has_original'] = Variable<bool>(hasOriginal);
    map['has_display'] = Variable<bool>(hasDisplay);
    if (!nullToAbsent || displaySizeBytes != null) {
      map['display_size_bytes'] = Variable<int>(displaySizeBytes);
    }
    if (!nullToAbsent || uploadState != null) {
      map['upload_state'] = Variable<String>(uploadState);
    }
    if (!nullToAbsent || galleryCopy != null) {
      map['gallery_copy'] = Variable<String>(galleryCopy);
    }
    return map;
  }

  FileStatesCompanion toCompanion(bool nullToAbsent) {
    return FileStatesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      fileId: Value(fileId),
      kind: Value(kind),
      hasOriginal: Value(hasOriginal),
      hasDisplay: Value(hasDisplay),
      displaySizeBytes: displaySizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(displaySizeBytes),
      uploadState: uploadState == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadState),
      galleryCopy: galleryCopy == null && nullToAbsent
          ? const Value.absent()
          : Value(galleryCopy),
    );
  }

  factory FileState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FileState(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      fileId: serializer.fromJson<String>(json['fileId']),
      kind: serializer.fromJson<String>(json['kind']),
      hasOriginal: serializer.fromJson<bool>(json['hasOriginal']),
      hasDisplay: serializer.fromJson<bool>(json['hasDisplay']),
      displaySizeBytes: serializer.fromJson<int?>(json['displaySizeBytes']),
      uploadState: serializer.fromJson<String?>(json['uploadState']),
      galleryCopy: serializer.fromJson<String?>(json['galleryCopy']),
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
      'fileId': serializer.toJson<String>(fileId),
      'kind': serializer.toJson<String>(kind),
      'hasOriginal': serializer.toJson<bool>(hasOriginal),
      'hasDisplay': serializer.toJson<bool>(hasDisplay),
      'displaySizeBytes': serializer.toJson<int?>(displaySizeBytes),
      'uploadState': serializer.toJson<String?>(uploadState),
      'galleryCopy': serializer.toJson<String?>(galleryCopy),
    };
  }

  FileState copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? fileId,
    String? kind,
    bool? hasOriginal,
    bool? hasDisplay,
    Value<int?> displaySizeBytes = const Value.absent(),
    Value<String?> uploadState = const Value.absent(),
    Value<String?> galleryCopy = const Value.absent(),
  }) => FileState(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    fileId: fileId ?? this.fileId,
    kind: kind ?? this.kind,
    hasOriginal: hasOriginal ?? this.hasOriginal,
    hasDisplay: hasDisplay ?? this.hasDisplay,
    displaySizeBytes: displaySizeBytes.present
        ? displaySizeBytes.value
        : this.displaySizeBytes,
    uploadState: uploadState.present ? uploadState.value : this.uploadState,
    galleryCopy: galleryCopy.present ? galleryCopy.value : this.galleryCopy,
  );
  FileState copyWithCompanion(FileStatesCompanion data) {
    return FileState(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      kind: data.kind.present ? data.kind.value : this.kind,
      hasOriginal: data.hasOriginal.present
          ? data.hasOriginal.value
          : this.hasOriginal,
      hasDisplay: data.hasDisplay.present
          ? data.hasDisplay.value
          : this.hasDisplay,
      displaySizeBytes: data.displaySizeBytes.present
          ? data.displaySizeBytes.value
          : this.displaySizeBytes,
      uploadState: data.uploadState.present
          ? data.uploadState.value
          : this.uploadState,
      galleryCopy: data.galleryCopy.present
          ? data.galleryCopy.value
          : this.galleryCopy,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FileState(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('fileId: $fileId, ')
          ..write('kind: $kind, ')
          ..write('hasOriginal: $hasOriginal, ')
          ..write('hasDisplay: $hasDisplay, ')
          ..write('displaySizeBytes: $displaySizeBytes, ')
          ..write('uploadState: $uploadState, ')
          ..write('galleryCopy: $galleryCopy')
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
    fileId,
    kind,
    hasOriginal,
    hasDisplay,
    displaySizeBytes,
    uploadState,
    galleryCopy,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FileState &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.fileId == this.fileId &&
          other.kind == this.kind &&
          other.hasOriginal == this.hasOriginal &&
          other.hasDisplay == this.hasDisplay &&
          other.displaySizeBytes == this.displaySizeBytes &&
          other.uploadState == this.uploadState &&
          other.galleryCopy == this.galleryCopy);
}

class FileStatesCompanion extends UpdateCompanion<FileState> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> fileId;
  final Value<String> kind;
  final Value<bool> hasOriginal;
  final Value<bool> hasDisplay;
  final Value<int?> displaySizeBytes;
  final Value<String?> uploadState;
  final Value<String?> galleryCopy;
  final Value<int> rowid;
  const FileStatesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.fileId = const Value.absent(),
    this.kind = const Value.absent(),
    this.hasOriginal = const Value.absent(),
    this.hasDisplay = const Value.absent(),
    this.displaySizeBytes = const Value.absent(),
    this.uploadState = const Value.absent(),
    this.galleryCopy = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FileStatesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String fileId,
    required String kind,
    this.hasOriginal = const Value.absent(),
    this.hasDisplay = const Value.absent(),
    this.displaySizeBytes = const Value.absent(),
    this.uploadState = const Value.absent(),
    this.galleryCopy = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       fileId = Value(fileId),
       kind = Value(kind);
  static Insertable<FileState> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? fileId,
    Expression<String>? kind,
    Expression<bool>? hasOriginal,
    Expression<bool>? hasDisplay,
    Expression<int>? displaySizeBytes,
    Expression<String>? uploadState,
    Expression<String>? galleryCopy,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (createdBy != null) 'created_by': createdBy,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (updatedBy != null) 'updated_by': updatedBy,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (fileId != null) 'file_id': fileId,
      if (kind != null) 'kind': kind,
      if (hasOriginal != null) 'has_original': hasOriginal,
      if (hasDisplay != null) 'has_display': hasDisplay,
      if (displaySizeBytes != null) 'display_size_bytes': displaySizeBytes,
      if (uploadState != null) 'upload_state': uploadState,
      if (galleryCopy != null) 'gallery_copy': galleryCopy,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FileStatesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? fileId,
    Value<String>? kind,
    Value<bool>? hasOriginal,
    Value<bool>? hasDisplay,
    Value<int?>? displaySizeBytes,
    Value<String?>? uploadState,
    Value<String?>? galleryCopy,
    Value<int>? rowid,
  }) {
    return FileStatesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      fileId: fileId ?? this.fileId,
      kind: kind ?? this.kind,
      hasOriginal: hasOriginal ?? this.hasOriginal,
      hasDisplay: hasDisplay ?? this.hasDisplay,
      displaySizeBytes: displaySizeBytes ?? this.displaySizeBytes,
      uploadState: uploadState ?? this.uploadState,
      galleryCopy: galleryCopy ?? this.galleryCopy,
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
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (hasOriginal.present) {
      map['has_original'] = Variable<bool>(hasOriginal.value);
    }
    if (hasDisplay.present) {
      map['has_display'] = Variable<bool>(hasDisplay.value);
    }
    if (displaySizeBytes.present) {
      map['display_size_bytes'] = Variable<int>(displaySizeBytes.value);
    }
    if (uploadState.present) {
      map['upload_state'] = Variable<String>(uploadState.value);
    }
    if (galleryCopy.present) {
      map['gallery_copy'] = Variable<String>(galleryCopy.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FileStatesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('fileId: $fileId, ')
          ..write('kind: $kind, ')
          ..write('hasOriginal: $hasOriginal, ')
          ..write('hasDisplay: $hasDisplay, ')
          ..write('displaySizeBytes: $displaySizeBytes, ')
          ..write('uploadState: $uploadState, ')
          ..write('galleryCopy: $galleryCopy, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PropertyOwnersTable extends PropertyOwners
    with TableInfo<$PropertyOwnersTable, PropertyOwner> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PropertyOwnersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mailingStreetMeta = const VerificationMeta(
    'mailingStreet',
  );
  @override
  late final GeneratedColumn<String> mailingStreet = GeneratedColumn<String>(
    'mailing_street',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mailingCityMeta = const VerificationMeta(
    'mailingCity',
  );
  @override
  late final GeneratedColumn<String> mailingCity = GeneratedColumn<String>(
    'mailing_city',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mailingStateMeta = const VerificationMeta(
    'mailingState',
  );
  @override
  late final GeneratedColumn<String> mailingState = GeneratedColumn<String>(
    'mailing_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mailingZipMeta = const VerificationMeta(
    'mailingZip',
  );
  @override
  late final GeneratedColumn<String> mailingZip = GeneratedColumn<String>(
    'mailing_zip',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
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
    position,
    name,
    mailingStreet,
    mailingCity,
    mailingState,
    mailingZip,
    phone,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'property_owners';
  @override
  VerificationContext validateIntegrity(
    Insertable<PropertyOwner> instance, {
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
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('mailing_street')) {
      context.handle(
        _mailingStreetMeta,
        mailingStreet.isAcceptableOrUnknown(
          data['mailing_street']!,
          _mailingStreetMeta,
        ),
      );
    }
    if (data.containsKey('mailing_city')) {
      context.handle(
        _mailingCityMeta,
        mailingCity.isAcceptableOrUnknown(
          data['mailing_city']!,
          _mailingCityMeta,
        ),
      );
    }
    if (data.containsKey('mailing_state')) {
      context.handle(
        _mailingStateMeta,
        mailingState.isAcceptableOrUnknown(
          data['mailing_state']!,
          _mailingStateMeta,
        ),
      );
    }
    if (data.containsKey('mailing_zip')) {
      context.handle(
        _mailingZipMeta,
        mailingZip.isAcceptableOrUnknown(data['mailing_zip']!, _mailingZipMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PropertyOwner map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PropertyOwner(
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
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      mailingStreet: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mailing_street'],
      ),
      mailingCity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mailing_city'],
      ),
      mailingState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mailing_state'],
      ),
      mailingZip: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mailing_zip'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
    );
  }

  @override
  $PropertyOwnersTable createAlias(String alias) {
    return $PropertyOwnersTable(attachedDatabase, alias);
  }
}

class PropertyOwner extends DataClass implements Insertable<PropertyOwner> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The owner's place in the list, 1 to n. Not UNIQUE (D8); readers order
  /// by position, then `created_at`, then id.
  final int position;
  final String name;
  final String? mailingStreet;
  final String? mailingCity;
  final String? mailingState;
  final String? mailingZip;
  final String? phone;
  const PropertyOwner({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.position,
    required this.name,
    this.mailingStreet,
    this.mailingCity,
    this.mailingState,
    this.mailingZip,
    this.phone,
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
    map['position'] = Variable<int>(position);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || mailingStreet != null) {
      map['mailing_street'] = Variable<String>(mailingStreet);
    }
    if (!nullToAbsent || mailingCity != null) {
      map['mailing_city'] = Variable<String>(mailingCity);
    }
    if (!nullToAbsent || mailingState != null) {
      map['mailing_state'] = Variable<String>(mailingState);
    }
    if (!nullToAbsent || mailingZip != null) {
      map['mailing_zip'] = Variable<String>(mailingZip);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    return map;
  }

  PropertyOwnersCompanion toCompanion(bool nullToAbsent) {
    return PropertyOwnersCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      position: Value(position),
      name: Value(name),
      mailingStreet: mailingStreet == null && nullToAbsent
          ? const Value.absent()
          : Value(mailingStreet),
      mailingCity: mailingCity == null && nullToAbsent
          ? const Value.absent()
          : Value(mailingCity),
      mailingState: mailingState == null && nullToAbsent
          ? const Value.absent()
          : Value(mailingState),
      mailingZip: mailingZip == null && nullToAbsent
          ? const Value.absent()
          : Value(mailingZip),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
    );
  }

  factory PropertyOwner.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PropertyOwner(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      position: serializer.fromJson<int>(json['position']),
      name: serializer.fromJson<String>(json['name']),
      mailingStreet: serializer.fromJson<String?>(json['mailingStreet']),
      mailingCity: serializer.fromJson<String?>(json['mailingCity']),
      mailingState: serializer.fromJson<String?>(json['mailingState']),
      mailingZip: serializer.fromJson<String?>(json['mailingZip']),
      phone: serializer.fromJson<String?>(json['phone']),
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
      'position': serializer.toJson<int>(position),
      'name': serializer.toJson<String>(name),
      'mailingStreet': serializer.toJson<String?>(mailingStreet),
      'mailingCity': serializer.toJson<String?>(mailingCity),
      'mailingState': serializer.toJson<String?>(mailingState),
      'mailingZip': serializer.toJson<String?>(mailingZip),
      'phone': serializer.toJson<String?>(phone),
    };
  }

  PropertyOwner copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    int? position,
    String? name,
    Value<String?> mailingStreet = const Value.absent(),
    Value<String?> mailingCity = const Value.absent(),
    Value<String?> mailingState = const Value.absent(),
    Value<String?> mailingZip = const Value.absent(),
    Value<String?> phone = const Value.absent(),
  }) => PropertyOwner(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    position: position ?? this.position,
    name: name ?? this.name,
    mailingStreet: mailingStreet.present
        ? mailingStreet.value
        : this.mailingStreet,
    mailingCity: mailingCity.present ? mailingCity.value : this.mailingCity,
    mailingState: mailingState.present ? mailingState.value : this.mailingState,
    mailingZip: mailingZip.present ? mailingZip.value : this.mailingZip,
    phone: phone.present ? phone.value : this.phone,
  );
  PropertyOwner copyWithCompanion(PropertyOwnersCompanion data) {
    return PropertyOwner(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      position: data.position.present ? data.position.value : this.position,
      name: data.name.present ? data.name.value : this.name,
      mailingStreet: data.mailingStreet.present
          ? data.mailingStreet.value
          : this.mailingStreet,
      mailingCity: data.mailingCity.present
          ? data.mailingCity.value
          : this.mailingCity,
      mailingState: data.mailingState.present
          ? data.mailingState.value
          : this.mailingState,
      mailingZip: data.mailingZip.present
          ? data.mailingZip.value
          : this.mailingZip,
      phone: data.phone.present ? data.phone.value : this.phone,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PropertyOwner(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('position: $position, ')
          ..write('name: $name, ')
          ..write('mailingStreet: $mailingStreet, ')
          ..write('mailingCity: $mailingCity, ')
          ..write('mailingState: $mailingState, ')
          ..write('mailingZip: $mailingZip, ')
          ..write('phone: $phone')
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
    position,
    name,
    mailingStreet,
    mailingCity,
    mailingState,
    mailingZip,
    phone,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PropertyOwner &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.position == this.position &&
          other.name == this.name &&
          other.mailingStreet == this.mailingStreet &&
          other.mailingCity == this.mailingCity &&
          other.mailingState == this.mailingState &&
          other.mailingZip == this.mailingZip &&
          other.phone == this.phone);
}

class PropertyOwnersCompanion extends UpdateCompanion<PropertyOwner> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<int> position;
  final Value<String> name;
  final Value<String?> mailingStreet;
  final Value<String?> mailingCity;
  final Value<String?> mailingState;
  final Value<String?> mailingZip;
  final Value<String?> phone;
  final Value<int> rowid;
  const PropertyOwnersCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.position = const Value.absent(),
    this.name = const Value.absent(),
    this.mailingStreet = const Value.absent(),
    this.mailingCity = const Value.absent(),
    this.mailingState = const Value.absent(),
    this.mailingZip = const Value.absent(),
    this.phone = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PropertyOwnersCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required int position,
    required String name,
    this.mailingStreet = const Value.absent(),
    this.mailingCity = const Value.absent(),
    this.mailingState = const Value.absent(),
    this.mailingZip = const Value.absent(),
    this.phone = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       position = Value(position),
       name = Value(name);
  static Insertable<PropertyOwner> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<int>? position,
    Expression<String>? name,
    Expression<String>? mailingStreet,
    Expression<String>? mailingCity,
    Expression<String>? mailingState,
    Expression<String>? mailingZip,
    Expression<String>? phone,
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
      if (position != null) 'position': position,
      if (name != null) 'name': name,
      if (mailingStreet != null) 'mailing_street': mailingStreet,
      if (mailingCity != null) 'mailing_city': mailingCity,
      if (mailingState != null) 'mailing_state': mailingState,
      if (mailingZip != null) 'mailing_zip': mailingZip,
      if (phone != null) 'phone': phone,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PropertyOwnersCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<int>? position,
    Value<String>? name,
    Value<String?>? mailingStreet,
    Value<String?>? mailingCity,
    Value<String?>? mailingState,
    Value<String?>? mailingZip,
    Value<String?>? phone,
    Value<int>? rowid,
  }) {
    return PropertyOwnersCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      position: position ?? this.position,
      name: name ?? this.name,
      mailingStreet: mailingStreet ?? this.mailingStreet,
      mailingCity: mailingCity ?? this.mailingCity,
      mailingState: mailingState ?? this.mailingState,
      mailingZip: mailingZip ?? this.mailingZip,
      phone: phone ?? this.phone,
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
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (mailingStreet.present) {
      map['mailing_street'] = Variable<String>(mailingStreet.value);
    }
    if (mailingCity.present) {
      map['mailing_city'] = Variable<String>(mailingCity.value);
    }
    if (mailingState.present) {
      map['mailing_state'] = Variable<String>(mailingState.value);
    }
    if (mailingZip.present) {
      map['mailing_zip'] = Variable<String>(mailingZip.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PropertyOwnersCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('position: $position, ')
          ..write('name: $name, ')
          ..write('mailingStreet: $mailingStreet, ')
          ..write('mailingCity: $mailingCity, ')
          ..write('mailingState: $mailingState, ')
          ..write('mailingZip: $mailingZip, ')
          ..write('phone: $phone, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppraisalAccountsTable extends AppraisalAccounts
    with TableInfo<$AppraisalAccountsTable, AppraisalAccount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppraisalAccountsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _accountNumberMeta = const VerificationMeta(
    'accountNumber',
  );
  @override
  late final GeneratedColumn<String> accountNumber = GeneratedColumn<String>(
    'account_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    position,
    accountNumber,
    countyFips,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appraisal_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppraisalAccount> instance, {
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
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('account_number')) {
      context.handle(
        _accountNumberMeta,
        accountNumber.isAcceptableOrUnknown(
          data['account_number']!,
          _accountNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountNumberMeta);
    }
    if (data.containsKey('county_fips')) {
      context.handle(
        _countyFipsMeta,
        countyFips.isAcceptableOrUnknown(data['county_fips']!, _countyFipsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppraisalAccount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppraisalAccount(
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
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      accountNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_number'],
      )!,
      countyFips: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}county_fips'],
      ),
    );
  }

  @override
  $AppraisalAccountsTable createAlias(String alias) {
    return $AppraisalAccountsTable(attachedDatabase, alias);
  }
}

class AppraisalAccount extends DataClass
    implements Insertable<AppraisalAccount> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The account's place in the property's list, 1 to n. Not UNIQUE (D8);
  /// readers order by position, then `created_at`, then id.
  final int position;
  final String accountNumber;

  /// The county's FIPS code, e.g. "48299"; null when the property's County
  /// has none (Sprint 1's free text, or not set).
  final String? countyFips;
  const AppraisalAccount({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.position,
    required this.accountNumber,
    this.countyFips,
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
    map['position'] = Variable<int>(position);
    map['account_number'] = Variable<String>(accountNumber);
    if (!nullToAbsent || countyFips != null) {
      map['county_fips'] = Variable<String>(countyFips);
    }
    return map;
  }

  AppraisalAccountsCompanion toCompanion(bool nullToAbsent) {
    return AppraisalAccountsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      position: Value(position),
      accountNumber: Value(accountNumber),
      countyFips: countyFips == null && nullToAbsent
          ? const Value.absent()
          : Value(countyFips),
    );
  }

  factory AppraisalAccount.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppraisalAccount(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      position: serializer.fromJson<int>(json['position']),
      accountNumber: serializer.fromJson<String>(json['accountNumber']),
      countyFips: serializer.fromJson<String?>(json['countyFips']),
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
      'position': serializer.toJson<int>(position),
      'accountNumber': serializer.toJson<String>(accountNumber),
      'countyFips': serializer.toJson<String?>(countyFips),
    };
  }

  AppraisalAccount copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    int? position,
    String? accountNumber,
    Value<String?> countyFips = const Value.absent(),
  }) => AppraisalAccount(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    position: position ?? this.position,
    accountNumber: accountNumber ?? this.accountNumber,
    countyFips: countyFips.present ? countyFips.value : this.countyFips,
  );
  AppraisalAccount copyWithCompanion(AppraisalAccountsCompanion data) {
    return AppraisalAccount(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      position: data.position.present ? data.position.value : this.position,
      accountNumber: data.accountNumber.present
          ? data.accountNumber.value
          : this.accountNumber,
      countyFips: data.countyFips.present
          ? data.countyFips.value
          : this.countyFips,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppraisalAccount(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('position: $position, ')
          ..write('accountNumber: $accountNumber, ')
          ..write('countyFips: $countyFips')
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
    position,
    accountNumber,
    countyFips,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppraisalAccount &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.position == this.position &&
          other.accountNumber == this.accountNumber &&
          other.countyFips == this.countyFips);
}

class AppraisalAccountsCompanion extends UpdateCompanion<AppraisalAccount> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<int> position;
  final Value<String> accountNumber;
  final Value<String?> countyFips;
  final Value<int> rowid;
  const AppraisalAccountsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.position = const Value.absent(),
    this.accountNumber = const Value.absent(),
    this.countyFips = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppraisalAccountsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required int position,
    required String accountNumber,
    this.countyFips = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       position = Value(position),
       accountNumber = Value(accountNumber);
  static Insertable<AppraisalAccount> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<int>? position,
    Expression<String>? accountNumber,
    Expression<String>? countyFips,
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
      if (position != null) 'position': position,
      if (accountNumber != null) 'account_number': accountNumber,
      if (countyFips != null) 'county_fips': countyFips,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppraisalAccountsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<int>? position,
    Value<String>? accountNumber,
    Value<String?>? countyFips,
    Value<int>? rowid,
  }) {
    return AppraisalAccountsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      position: position ?? this.position,
      accountNumber: accountNumber ?? this.accountNumber,
      countyFips: countyFips ?? this.countyFips,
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
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (accountNumber.present) {
      map['account_number'] = Variable<String>(accountNumber.value);
    }
    if (countyFips.present) {
      map['county_fips'] = Variable<String>(countyFips.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppraisalAccountsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('position: $position, ')
          ..write('accountNumber: $accountNumber, ')
          ..write('countyFips: $countyFips, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MapSymbolChoicesTable extends MapSymbolChoices
    with TableInfo<$MapSymbolChoicesTable, MapSymbolChoice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MapSymbolChoicesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  @override
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
    'symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pictureMeta = const VerificationMeta(
    'picture',
  );
  @override
  late final GeneratedColumn<String> picture = GeneratedColumn<String>(
    'picture',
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
    symbol,
    picture,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'map_symbol_choices';
  @override
  VerificationContext validateIntegrity(
    Insertable<MapSymbolChoice> instance, {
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
    if (data.containsKey('symbol')) {
      context.handle(
        _symbolMeta,
        symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta),
      );
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    if (data.containsKey('picture')) {
      context.handle(
        _pictureMeta,
        picture.isAcceptableOrUnknown(data['picture']!, _pictureMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MapSymbolChoice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MapSymbolChoice(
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
      symbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol'],
      )!,
      picture: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}picture'],
      ),
    );
  }

  @override
  $MapSymbolChoicesTable createAlias(String alias) {
    return $MapSymbolChoicesTable(attachedDatabase, alias);
  }
}

class MapSymbolChoice extends DataClass implements Insertable<MapSymbolChoice> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The symbol's name (`MapSymbol.name`).
  final String symbol;

  /// The chosen picture's id (`<set>:<name>`), or null for the default.
  final String? picture;
  const MapSymbolChoice({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.symbol,
    this.picture,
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
    map['symbol'] = Variable<String>(symbol);
    if (!nullToAbsent || picture != null) {
      map['picture'] = Variable<String>(picture);
    }
    return map;
  }

  MapSymbolChoicesCompanion toCompanion(bool nullToAbsent) {
    return MapSymbolChoicesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      symbol: Value(symbol),
      picture: picture == null && nullToAbsent
          ? const Value.absent()
          : Value(picture),
    );
  }

  factory MapSymbolChoice.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MapSymbolChoice(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      symbol: serializer.fromJson<String>(json['symbol']),
      picture: serializer.fromJson<String?>(json['picture']),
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
      'symbol': serializer.toJson<String>(symbol),
      'picture': serializer.toJson<String?>(picture),
    };
  }

  MapSymbolChoice copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? symbol,
    Value<String?> picture = const Value.absent(),
  }) => MapSymbolChoice(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    symbol: symbol ?? this.symbol,
    picture: picture.present ? picture.value : this.picture,
  );
  MapSymbolChoice copyWithCompanion(MapSymbolChoicesCompanion data) {
    return MapSymbolChoice(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      picture: data.picture.present ? data.picture.value : this.picture,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MapSymbolChoice(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('symbol: $symbol, ')
          ..write('picture: $picture')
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
    symbol,
    picture,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MapSymbolChoice &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.symbol == this.symbol &&
          other.picture == this.picture);
}

class MapSymbolChoicesCompanion extends UpdateCompanion<MapSymbolChoice> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> symbol;
  final Value<String?> picture;
  final Value<int> rowid;
  const MapSymbolChoicesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.symbol = const Value.absent(),
    this.picture = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MapSymbolChoicesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String symbol,
    this.picture = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       symbol = Value(symbol);
  static Insertable<MapSymbolChoice> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? symbol,
    Expression<String>? picture,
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
      if (symbol != null) 'symbol': symbol,
      if (picture != null) 'picture': picture,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MapSymbolChoicesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? symbol,
    Value<String?>? picture,
    Value<int>? rowid,
  }) {
    return MapSymbolChoicesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      symbol: symbol ?? this.symbol,
      picture: picture ?? this.picture,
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
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (picture.present) {
      map['picture'] = Variable<String>(picture.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MapSymbolChoicesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('symbol: $symbol, ')
          ..write('picture: $picture, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MapFeaturePlacementsTable extends MapFeaturePlacements
    with TableInfo<$MapFeaturePlacementsTable, MapFeaturePlacement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MapFeaturePlacementsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mapFeatureIdMeta = const VerificationMeta(
    'mapFeatureId',
  );
  @override
  late final GeneratedColumn<String> mapFeatureId = GeneratedColumn<String>(
    'map_feature_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES map_features (id)',
    ),
  );
  static const VerificationMeta _effectiveFromMeta = const VerificationMeta(
    'effectiveFrom',
  );
  @override
  late final GeneratedColumn<String> effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _geometryMeta = const VerificationMeta(
    'geometry',
  );
  @override
  late final GeneratedColumn<String> geometry = GeneratedColumn<String>(
    'geometry',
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
    mapFeatureId,
    effectiveFrom,
    geometry,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'map_feature_placements';
  @override
  VerificationContext validateIntegrity(
    Insertable<MapFeaturePlacement> instance, {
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
    if (data.containsKey('map_feature_id')) {
      context.handle(
        _mapFeatureIdMeta,
        mapFeatureId.isAcceptableOrUnknown(
          data['map_feature_id']!,
          _mapFeatureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mapFeatureIdMeta);
    }
    if (data.containsKey('effective_from')) {
      context.handle(
        _effectiveFromMeta,
        effectiveFrom.isAcceptableOrUnknown(
          data['effective_from']!,
          _effectiveFromMeta,
        ),
      );
    }
    if (data.containsKey('geometry')) {
      context.handle(
        _geometryMeta,
        geometry.isAcceptableOrUnknown(data['geometry']!, _geometryMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MapFeaturePlacement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MapFeaturePlacement(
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
      mapFeatureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_feature_id'],
      )!,
      effectiveFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_from'],
      ),
      geometry: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}geometry'],
      ),
    );
  }

  @override
  $MapFeaturePlacementsTable createAlias(String alias) {
    return $MapFeaturePlacementsTable(attachedDatabase, alias);
  }
}

class MapFeaturePlacement extends DataClass
    implements Insertable<MapFeaturePlacement> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String mapFeatureId;

  /// The first day the row holds, a work date `YYYY-MM-DD` (D2), or null
  /// for "from the beginning".
  final String? effectiveFrom;

  /// The shape from that day, as GeoJSON in D15's written form, or null
  /// for "not there from this date".
  final String? geometry;
  const MapFeaturePlacement({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.mapFeatureId,
    this.effectiveFrom,
    this.geometry,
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
    map['map_feature_id'] = Variable<String>(mapFeatureId);
    if (!nullToAbsent || effectiveFrom != null) {
      map['effective_from'] = Variable<String>(effectiveFrom);
    }
    if (!nullToAbsent || geometry != null) {
      map['geometry'] = Variable<String>(geometry);
    }
    return map;
  }

  MapFeaturePlacementsCompanion toCompanion(bool nullToAbsent) {
    return MapFeaturePlacementsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      mapFeatureId: Value(mapFeatureId),
      effectiveFrom: effectiveFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(effectiveFrom),
      geometry: geometry == null && nullToAbsent
          ? const Value.absent()
          : Value(geometry),
    );
  }

  factory MapFeaturePlacement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MapFeaturePlacement(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      mapFeatureId: serializer.fromJson<String>(json['mapFeatureId']),
      effectiveFrom: serializer.fromJson<String?>(json['effectiveFrom']),
      geometry: serializer.fromJson<String?>(json['geometry']),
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
      'mapFeatureId': serializer.toJson<String>(mapFeatureId),
      'effectiveFrom': serializer.toJson<String?>(effectiveFrom),
      'geometry': serializer.toJson<String?>(geometry),
    };
  }

  MapFeaturePlacement copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? mapFeatureId,
    Value<String?> effectiveFrom = const Value.absent(),
    Value<String?> geometry = const Value.absent(),
  }) => MapFeaturePlacement(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    mapFeatureId: mapFeatureId ?? this.mapFeatureId,
    effectiveFrom: effectiveFrom.present
        ? effectiveFrom.value
        : this.effectiveFrom,
    geometry: geometry.present ? geometry.value : this.geometry,
  );
  MapFeaturePlacement copyWithCompanion(MapFeaturePlacementsCompanion data) {
    return MapFeaturePlacement(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      mapFeatureId: data.mapFeatureId.present
          ? data.mapFeatureId.value
          : this.mapFeatureId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      geometry: data.geometry.present ? data.geometry.value : this.geometry,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MapFeaturePlacement(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('geometry: $geometry')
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
    mapFeatureId,
    effectiveFrom,
    geometry,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MapFeaturePlacement &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.mapFeatureId == this.mapFeatureId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.geometry == this.geometry);
}

class MapFeaturePlacementsCompanion
    extends UpdateCompanion<MapFeaturePlacement> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> mapFeatureId;
  final Value<String?> effectiveFrom;
  final Value<String?> geometry;
  final Value<int> rowid;
  const MapFeaturePlacementsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.mapFeatureId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.geometry = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MapFeaturePlacementsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String mapFeatureId,
    this.effectiveFrom = const Value.absent(),
    this.geometry = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       mapFeatureId = Value(mapFeatureId);
  static Insertable<MapFeaturePlacement> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? mapFeatureId,
    Expression<String>? effectiveFrom,
    Expression<String>? geometry,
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
      if (mapFeatureId != null) 'map_feature_id': mapFeatureId,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (geometry != null) 'geometry': geometry,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MapFeaturePlacementsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? mapFeatureId,
    Value<String?>? effectiveFrom,
    Value<String?>? geometry,
    Value<int>? rowid,
  }) {
    return MapFeaturePlacementsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      mapFeatureId: mapFeatureId ?? this.mapFeatureId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      geometry: geometry ?? this.geometry,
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
    if (mapFeatureId.present) {
      map['map_feature_id'] = Variable<String>(mapFeatureId.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(effectiveFrom.value);
    }
    if (geometry.present) {
      map['geometry'] = Variable<String>(geometry.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MapFeaturePlacementsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('geometry: $geometry, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PropertyBoundariesTable extends PropertyBoundaries
    with TableInfo<$PropertyBoundariesTable, PropertyBoundary> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PropertyBoundariesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _effectiveFromMeta = const VerificationMeta(
    'effectiveFrom',
  );
  @override
  late final GeneratedColumn<String> effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _boundaryMeta = const VerificationMeta(
    'boundary',
  );
  @override
  late final GeneratedColumn<String> boundary = GeneratedColumn<String>(
    'boundary',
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
    effectiveFrom,
    boundary,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'property_boundaries';
  @override
  VerificationContext validateIntegrity(
    Insertable<PropertyBoundary> instance, {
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
    if (data.containsKey('effective_from')) {
      context.handle(
        _effectiveFromMeta,
        effectiveFrom.isAcceptableOrUnknown(
          data['effective_from']!,
          _effectiveFromMeta,
        ),
      );
    }
    if (data.containsKey('boundary')) {
      context.handle(
        _boundaryMeta,
        boundary.isAcceptableOrUnknown(data['boundary']!, _boundaryMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PropertyBoundary map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PropertyBoundary(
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
      effectiveFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_from'],
      ),
      boundary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}boundary'],
      ),
    );
  }

  @override
  $PropertyBoundariesTable createAlias(String alias) {
    return $PropertyBoundariesTable(attachedDatabase, alias);
  }
}

class PropertyBoundary extends DataClass
    implements Insertable<PropertyBoundary> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The first day the row holds, a work date `YYYY-MM-DD` (D2), or null
  /// for "from the beginning".
  final String? effectiveFrom;

  /// The outline from that day, a GeoJSON `Polygon` or `MultiPolygon` in
  /// D15's written form, or null for "no boundary from this date".
  final String? boundary;
  const PropertyBoundary({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    this.effectiveFrom,
    this.boundary,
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
    if (!nullToAbsent || effectiveFrom != null) {
      map['effective_from'] = Variable<String>(effectiveFrom);
    }
    if (!nullToAbsent || boundary != null) {
      map['boundary'] = Variable<String>(boundary);
    }
    return map;
  }

  PropertyBoundariesCompanion toCompanion(bool nullToAbsent) {
    return PropertyBoundariesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      effectiveFrom: effectiveFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(effectiveFrom),
      boundary: boundary == null && nullToAbsent
          ? const Value.absent()
          : Value(boundary),
    );
  }

  factory PropertyBoundary.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PropertyBoundary(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      effectiveFrom: serializer.fromJson<String?>(json['effectiveFrom']),
      boundary: serializer.fromJson<String?>(json['boundary']),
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
      'effectiveFrom': serializer.toJson<String?>(effectiveFrom),
      'boundary': serializer.toJson<String?>(boundary),
    };
  }

  PropertyBoundary copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    Value<String?> effectiveFrom = const Value.absent(),
    Value<String?> boundary = const Value.absent(),
  }) => PropertyBoundary(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    effectiveFrom: effectiveFrom.present
        ? effectiveFrom.value
        : this.effectiveFrom,
    boundary: boundary.present ? boundary.value : this.boundary,
  );
  PropertyBoundary copyWithCompanion(PropertyBoundariesCompanion data) {
    return PropertyBoundary(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      boundary: data.boundary.present ? data.boundary.value : this.boundary,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PropertyBoundary(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('boundary: $boundary')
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
    effectiveFrom,
    boundary,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PropertyBoundary &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.boundary == this.boundary);
}

class PropertyBoundariesCompanion extends UpdateCompanion<PropertyBoundary> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String?> effectiveFrom;
  final Value<String?> boundary;
  final Value<int> rowid;
  const PropertyBoundariesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.boundary = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PropertyBoundariesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    this.effectiveFrom = const Value.absent(),
    this.boundary = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId);
  static Insertable<PropertyBoundary> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? effectiveFrom,
    Expression<String>? boundary,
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
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (boundary != null) 'boundary': boundary,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PropertyBoundariesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String?>? effectiveFrom,
    Value<String?>? boundary,
    Value<int>? rowid,
  }) {
    return PropertyBoundariesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      boundary: boundary ?? this.boundary,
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
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(effectiveFrom.value);
    }
    if (boundary.present) {
      map['boundary'] = Variable<String>(boundary.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PropertyBoundariesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('boundary: $boundary, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReportAnswersTable extends ReportAnswers
    with TableInfo<$ReportAnswersTable, ReportAnswer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReportAnswersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldKeyMeta = const VerificationMeta(
    'fieldKey',
  );
  @override
  late final GeneratedColumn<String> fieldKey = GeneratedColumn<String>(
    'field_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _copiedFromYearMeta = const VerificationMeta(
    'copiedFromYear',
  );
  @override
  late final GeneratedColumn<int> copiedFromYear = GeneratedColumn<int>(
    'copied_from_year',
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
    propertyId,
    year,
    fieldKey,
    value,
    copiedFromYear,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'report_answers';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReportAnswer> instance, {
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
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    if (data.containsKey('field_key')) {
      context.handle(
        _fieldKeyMeta,
        fieldKey.isAcceptableOrUnknown(data['field_key']!, _fieldKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldKeyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    if (data.containsKey('copied_from_year')) {
      context.handle(
        _copiedFromYearMeta,
        copiedFromYear.isAcceptableOrUnknown(
          data['copied_from_year']!,
          _copiedFromYearMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReportAnswer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReportAnswer(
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
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      fieldKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
      copiedFromYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}copied_from_year'],
      ),
    );
  }

  @override
  $ReportAnswersTable createAlias(String alias) {
    return $ReportAnswersTable(attachedDatabase, alias);
  }
}

class ReportAnswer extends DataClass implements Insertable<ReportAnswer> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The report's year.
  final int year;

  /// The field's permanent key, such as `pwd888.part3.member`. Never
  /// blank: spaces, tabs and line breaks alone are refused.
  final String fieldKey;

  /// The answer; see the class comment.
  final String? value;

  /// The year "Start from last year" copied the answer from; null once a
  /// person edits or keeps it.
  final int? copiedFromYear;
  const ReportAnswer({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.year,
    required this.fieldKey,
    this.value,
    this.copiedFromYear,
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
    map['year'] = Variable<int>(year);
    map['field_key'] = Variable<String>(fieldKey);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    if (!nullToAbsent || copiedFromYear != null) {
      map['copied_from_year'] = Variable<int>(copiedFromYear);
    }
    return map;
  }

  ReportAnswersCompanion toCompanion(bool nullToAbsent) {
    return ReportAnswersCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      year: Value(year),
      fieldKey: Value(fieldKey),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      copiedFromYear: copiedFromYear == null && nullToAbsent
          ? const Value.absent()
          : Value(copiedFromYear),
    );
  }

  factory ReportAnswer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReportAnswer(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      year: serializer.fromJson<int>(json['year']),
      fieldKey: serializer.fromJson<String>(json['fieldKey']),
      value: serializer.fromJson<String?>(json['value']),
      copiedFromYear: serializer.fromJson<int?>(json['copiedFromYear']),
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
      'year': serializer.toJson<int>(year),
      'fieldKey': serializer.toJson<String>(fieldKey),
      'value': serializer.toJson<String?>(value),
      'copiedFromYear': serializer.toJson<int?>(copiedFromYear),
    };
  }

  ReportAnswer copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    int? year,
    String? fieldKey,
    Value<String?> value = const Value.absent(),
    Value<int?> copiedFromYear = const Value.absent(),
  }) => ReportAnswer(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    year: year ?? this.year,
    fieldKey: fieldKey ?? this.fieldKey,
    value: value.present ? value.value : this.value,
    copiedFromYear: copiedFromYear.present
        ? copiedFromYear.value
        : this.copiedFromYear,
  );
  ReportAnswer copyWithCompanion(ReportAnswersCompanion data) {
    return ReportAnswer(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      year: data.year.present ? data.year.value : this.year,
      fieldKey: data.fieldKey.present ? data.fieldKey.value : this.fieldKey,
      value: data.value.present ? data.value.value : this.value,
      copiedFromYear: data.copiedFromYear.present
          ? data.copiedFromYear.value
          : this.copiedFromYear,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReportAnswer(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('year: $year, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('value: $value, ')
          ..write('copiedFromYear: $copiedFromYear')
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
    year,
    fieldKey,
    value,
    copiedFromYear,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReportAnswer &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.year == this.year &&
          other.fieldKey == this.fieldKey &&
          other.value == this.value &&
          other.copiedFromYear == this.copiedFromYear);
}

class ReportAnswersCompanion extends UpdateCompanion<ReportAnswer> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<int> year;
  final Value<String> fieldKey;
  final Value<String?> value;
  final Value<int?> copiedFromYear;
  final Value<int> rowid;
  const ReportAnswersCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.year = const Value.absent(),
    this.fieldKey = const Value.absent(),
    this.value = const Value.absent(),
    this.copiedFromYear = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReportAnswersCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required int year,
    required String fieldKey,
    this.value = const Value.absent(),
    this.copiedFromYear = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       year = Value(year),
       fieldKey = Value(fieldKey);
  static Insertable<ReportAnswer> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<int>? year,
    Expression<String>? fieldKey,
    Expression<String>? value,
    Expression<int>? copiedFromYear,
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
      if (year != null) 'year': year,
      if (fieldKey != null) 'field_key': fieldKey,
      if (value != null) 'value': value,
      if (copiedFromYear != null) 'copied_from_year': copiedFromYear,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReportAnswersCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<int>? year,
    Value<String>? fieldKey,
    Value<String?>? value,
    Value<int?>? copiedFromYear,
    Value<int>? rowid,
  }) {
    return ReportAnswersCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      year: year ?? this.year,
      fieldKey: fieldKey ?? this.fieldKey,
      value: value ?? this.value,
      copiedFromYear: copiedFromYear ?? this.copiedFromYear,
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
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (fieldKey.present) {
      map['field_key'] = Variable<String>(fieldKey.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (copiedFromYear.present) {
      map['copied_from_year'] = Variable<int>(copiedFromYear.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReportAnswersCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('year: $year, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('value: $value, ')
          ..write('copiedFromYear: $copiedFromYear, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReportsTable extends Reports with TableInfo<$ReportsTable, Report> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReportsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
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
  static const VerificationMeta _appVersionMeta = const VerificationMeta(
    'appVersion',
  );
  @override
  late final GeneratedColumn<String> appVersion = GeneratedColumn<String>(
    'app_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formRevisionMeta = const VerificationMeta(
    'formRevision',
  );
  @override
  late final GeneratedColumn<String> formRevision = GeneratedColumn<String>(
    'form_revision',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sectionsMeta = const VerificationMeta(
    'sections',
  );
  @override
  late final GeneratedColumn<String> sections = GeneratedColumn<String>(
    'sections',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta(
    'pageCount',
  );
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filedOnMeta = const VerificationMeta(
    'filedOn',
  );
  @override
  late final GeneratedColumn<String> filedOn = GeneratedColumn<String>(
    'filed_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
    year,
    planVersionId,
    appVersion,
    formRevision,
    sections,
    pageCount,
    sizeBytes,
    contentHash,
    filedOn,
    driveFileId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<Report> instance, {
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
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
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
    if (data.containsKey('app_version')) {
      context.handle(
        _appVersionMeta,
        appVersion.isAcceptableOrUnknown(data['app_version']!, _appVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_appVersionMeta);
    }
    if (data.containsKey('form_revision')) {
      context.handle(
        _formRevisionMeta,
        formRevision.isAcceptableOrUnknown(
          data['form_revision']!,
          _formRevisionMeta,
        ),
      );
    }
    if (data.containsKey('sections')) {
      context.handle(
        _sectionsMeta,
        sections.isAcceptableOrUnknown(data['sections']!, _sectionsMeta),
      );
    } else if (isInserting) {
      context.missing(_sectionsMeta);
    }
    if (data.containsKey('page_count')) {
      context.handle(
        _pageCountMeta,
        pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta),
      );
    } else if (isInserting) {
      context.missing(_pageCountMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('filed_on')) {
      context.handle(
        _filedOnMeta,
        filedOn.isAcceptableOrUnknown(data['filed_on']!, _filedOnMeta),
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
  Report map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Report(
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
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      planVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_version_id'],
      ),
      appVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_version'],
      )!,
      formRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}form_revision'],
      ),
      sections: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sections'],
      )!,
      pageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_count'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
      filedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filed_on'],
      ),
      driveFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_file_id'],
      ),
    );
  }

  @override
  $ReportsTable createAlias(String alias) {
    return $ReportsTable(attachedDatabase, alias);
  }
}

class Report extends DataClass implements Insertable<Report> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The report's year.
  final int year;

  /// The plan version that counts for the year (`versionForYear`); null
  /// with no plan in effect.
  final String? planVersionId;

  /// The app's version that built it (`appVersion`).
  final String appVersion;

  /// The form's revision as its file gives it ("07/08"). Every build sets
  /// it (O68); null only in a row this build didn't write.
  final String? formRevision;

  /// The package's section keys, in order, as a JSON list.
  final String sections;
  final int pageCount;
  final int sizeBytes;

  /// The file's SHA-256 in lowercase hex: with the id, its identity (D12).
  final String contentHash;

  /// When the report was filed ("Mark as filed"), a work date
  /// `YYYY-MM-DD` (D2), or null.
  final String? filedOn;

  /// The file's id in Drive, as `photos.drive_file_id`.
  final String? driveFileId;
  const Report({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.year,
    this.planVersionId,
    required this.appVersion,
    this.formRevision,
    required this.sections,
    required this.pageCount,
    required this.sizeBytes,
    required this.contentHash,
    this.filedOn,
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
    map['year'] = Variable<int>(year);
    if (!nullToAbsent || planVersionId != null) {
      map['plan_version_id'] = Variable<String>(planVersionId);
    }
    map['app_version'] = Variable<String>(appVersion);
    if (!nullToAbsent || formRevision != null) {
      map['form_revision'] = Variable<String>(formRevision);
    }
    map['sections'] = Variable<String>(sections);
    map['page_count'] = Variable<int>(pageCount);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['content_hash'] = Variable<String>(contentHash);
    if (!nullToAbsent || filedOn != null) {
      map['filed_on'] = Variable<String>(filedOn);
    }
    if (!nullToAbsent || driveFileId != null) {
      map['drive_file_id'] = Variable<String>(driveFileId);
    }
    return map;
  }

  ReportsCompanion toCompanion(bool nullToAbsent) {
    return ReportsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      year: Value(year),
      planVersionId: planVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(planVersionId),
      appVersion: Value(appVersion),
      formRevision: formRevision == null && nullToAbsent
          ? const Value.absent()
          : Value(formRevision),
      sections: Value(sections),
      pageCount: Value(pageCount),
      sizeBytes: Value(sizeBytes),
      contentHash: Value(contentHash),
      filedOn: filedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(filedOn),
      driveFileId: driveFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(driveFileId),
    );
  }

  factory Report.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Report(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      year: serializer.fromJson<int>(json['year']),
      planVersionId: serializer.fromJson<String?>(json['planVersionId']),
      appVersion: serializer.fromJson<String>(json['appVersion']),
      formRevision: serializer.fromJson<String?>(json['formRevision']),
      sections: serializer.fromJson<String>(json['sections']),
      pageCount: serializer.fromJson<int>(json['pageCount']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      filedOn: serializer.fromJson<String?>(json['filedOn']),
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
      'year': serializer.toJson<int>(year),
      'planVersionId': serializer.toJson<String?>(planVersionId),
      'appVersion': serializer.toJson<String>(appVersion),
      'formRevision': serializer.toJson<String?>(formRevision),
      'sections': serializer.toJson<String>(sections),
      'pageCount': serializer.toJson<int>(pageCount),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'contentHash': serializer.toJson<String>(contentHash),
      'filedOn': serializer.toJson<String?>(filedOn),
      'driveFileId': serializer.toJson<String?>(driveFileId),
    };
  }

  Report copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    int? year,
    Value<String?> planVersionId = const Value.absent(),
    String? appVersion,
    Value<String?> formRevision = const Value.absent(),
    String? sections,
    int? pageCount,
    int? sizeBytes,
    String? contentHash,
    Value<String?> filedOn = const Value.absent(),
    Value<String?> driveFileId = const Value.absent(),
  }) => Report(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    year: year ?? this.year,
    planVersionId: planVersionId.present
        ? planVersionId.value
        : this.planVersionId,
    appVersion: appVersion ?? this.appVersion,
    formRevision: formRevision.present ? formRevision.value : this.formRevision,
    sections: sections ?? this.sections,
    pageCount: pageCount ?? this.pageCount,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    contentHash: contentHash ?? this.contentHash,
    filedOn: filedOn.present ? filedOn.value : this.filedOn,
    driveFileId: driveFileId.present ? driveFileId.value : this.driveFileId,
  );
  Report copyWithCompanion(ReportsCompanion data) {
    return Report(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      year: data.year.present ? data.year.value : this.year,
      planVersionId: data.planVersionId.present
          ? data.planVersionId.value
          : this.planVersionId,
      appVersion: data.appVersion.present
          ? data.appVersion.value
          : this.appVersion,
      formRevision: data.formRevision.present
          ? data.formRevision.value
          : this.formRevision,
      sections: data.sections.present ? data.sections.value : this.sections,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      filedOn: data.filedOn.present ? data.filedOn.value : this.filedOn,
      driveFileId: data.driveFileId.present
          ? data.driveFileId.value
          : this.driveFileId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Report(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('year: $year, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('appVersion: $appVersion, ')
          ..write('formRevision: $formRevision, ')
          ..write('sections: $sections, ')
          ..write('pageCount: $pageCount, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('contentHash: $contentHash, ')
          ..write('filedOn: $filedOn, ')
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
    year,
    planVersionId,
    appVersion,
    formRevision,
    sections,
    pageCount,
    sizeBytes,
    contentHash,
    filedOn,
    driveFileId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Report &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.year == this.year &&
          other.planVersionId == this.planVersionId &&
          other.appVersion == this.appVersion &&
          other.formRevision == this.formRevision &&
          other.sections == this.sections &&
          other.pageCount == this.pageCount &&
          other.sizeBytes == this.sizeBytes &&
          other.contentHash == this.contentHash &&
          other.filedOn == this.filedOn &&
          other.driveFileId == this.driveFileId);
}

class ReportsCompanion extends UpdateCompanion<Report> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<int> year;
  final Value<String?> planVersionId;
  final Value<String> appVersion;
  final Value<String?> formRevision;
  final Value<String> sections;
  final Value<int> pageCount;
  final Value<int> sizeBytes;
  final Value<String> contentHash;
  final Value<String?> filedOn;
  final Value<String?> driveFileId;
  final Value<int> rowid;
  const ReportsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.year = const Value.absent(),
    this.planVersionId = const Value.absent(),
    this.appVersion = const Value.absent(),
    this.formRevision = const Value.absent(),
    this.sections = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.filedOn = const Value.absent(),
    this.driveFileId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReportsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required int year,
    this.planVersionId = const Value.absent(),
    required String appVersion,
    this.formRevision = const Value.absent(),
    required String sections,
    required int pageCount,
    required int sizeBytes,
    required String contentHash,
    this.filedOn = const Value.absent(),
    this.driveFileId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       year = Value(year),
       appVersion = Value(appVersion),
       sections = Value(sections),
       pageCount = Value(pageCount),
       sizeBytes = Value(sizeBytes),
       contentHash = Value(contentHash);
  static Insertable<Report> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<int>? year,
    Expression<String>? planVersionId,
    Expression<String>? appVersion,
    Expression<String>? formRevision,
    Expression<String>? sections,
    Expression<int>? pageCount,
    Expression<int>? sizeBytes,
    Expression<String>? contentHash,
    Expression<String>? filedOn,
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
      if (year != null) 'year': year,
      if (planVersionId != null) 'plan_version_id': planVersionId,
      if (appVersion != null) 'app_version': appVersion,
      if (formRevision != null) 'form_revision': formRevision,
      if (sections != null) 'sections': sections,
      if (pageCount != null) 'page_count': pageCount,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (contentHash != null) 'content_hash': contentHash,
      if (filedOn != null) 'filed_on': filedOn,
      if (driveFileId != null) 'drive_file_id': driveFileId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReportsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<int>? year,
    Value<String?>? planVersionId,
    Value<String>? appVersion,
    Value<String?>? formRevision,
    Value<String>? sections,
    Value<int>? pageCount,
    Value<int>? sizeBytes,
    Value<String>? contentHash,
    Value<String?>? filedOn,
    Value<String?>? driveFileId,
    Value<int>? rowid,
  }) {
    return ReportsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      year: year ?? this.year,
      planVersionId: planVersionId ?? this.planVersionId,
      appVersion: appVersion ?? this.appVersion,
      formRevision: formRevision ?? this.formRevision,
      sections: sections ?? this.sections,
      pageCount: pageCount ?? this.pageCount,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      contentHash: contentHash ?? this.contentHash,
      filedOn: filedOn ?? this.filedOn,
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
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (planVersionId.present) {
      map['plan_version_id'] = Variable<String>(planVersionId.value);
    }
    if (appVersion.present) {
      map['app_version'] = Variable<String>(appVersion.value);
    }
    if (formRevision.present) {
      map['form_revision'] = Variable<String>(formRevision.value);
    }
    if (sections.present) {
      map['sections'] = Variable<String>(sections.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (filedOn.present) {
      map['filed_on'] = Variable<String>(filedOn.value);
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
    return (StringBuffer('ReportsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('year: $year, ')
          ..write('planVersionId: $planVersionId, ')
          ..write('appVersion: $appVersion, ')
          ..write('formRevision: $formRevision, ')
          ..write('sections: $sections, ')
          ..write('pageCount: $pageCount, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('contentHash: $contentHash, ')
          ..write('filedOn: $filedOn, ')
          ..write('driveFileId: $driveFileId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CensusSurveysTable extends CensusSurveys
    with TableInfo<$CensusSurveysTable, CensusSurvey> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CensusSurveysTable(this.attachedDatabase, [this._alias]);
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES log_entries (id)',
    ),
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodNameMeta = const VerificationMeta(
    'methodName',
  );
  @override
  late final GeneratedColumn<String> methodName = GeneratedColumn<String>(
    'method_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startMinuteMeta = const VerificationMeta(
    'startMinute',
  );
  @override
  late final GeneratedColumn<int> startMinute = GeneratedColumn<int>(
    'start_minute',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endMinuteMeta = const VerificationMeta(
    'endMinute',
  );
  @override
  late final GeneratedColumn<int> endMinute = GeneratedColumn<int>(
    'end_minute',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observedFromMeta = const VerificationMeta(
    'observedFrom',
  );
  @override
  late final GeneratedColumn<String> observedFrom = GeneratedColumn<String>(
    'observed_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _temperatureFMeta = const VerificationMeta(
    'temperatureF',
  );
  @override
  late final GeneratedColumn<int> temperatureF = GeneratedColumn<int>(
    'temperature_f',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _windMphMeta = const VerificationMeta(
    'windMph',
  );
  @override
  late final GeneratedColumn<int> windMph = GeneratedColumn<int>(
    'wind_mph',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _windDirectionMeta = const VerificationMeta(
    'windDirection',
  );
  @override
  late final GeneratedColumn<String> windDirection = GeneratedColumn<String>(
    'wind_direction',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cloudCoverPctMeta = const VerificationMeta(
    'cloudCoverPct',
  );
  @override
  late final GeneratedColumn<int> cloudCoverPct = GeneratedColumn<int>(
    'cloud_cover_pct',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weatherNotesMeta = const VerificationMeta(
    'weatherNotes',
  );
  @override
  late final GeneratedColumn<String> weatherNotes = GeneratedColumn<String>(
    'weather_notes',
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
    method,
    methodName,
    startMinute,
    endMinute,
    observedFrom,
    temperatureF,
    windMph,
    windDirection,
    cloudCoverPct,
    weatherNotes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'census_surveys';
  @override
  VerificationContext validateIntegrity(
    Insertable<CensusSurvey> instance, {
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
    } else if (isInserting) {
      context.missing(_logEntryIdMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('method_name')) {
      context.handle(
        _methodNameMeta,
        methodName.isAcceptableOrUnknown(data['method_name']!, _methodNameMeta),
      );
    }
    if (data.containsKey('start_minute')) {
      context.handle(
        _startMinuteMeta,
        startMinute.isAcceptableOrUnknown(
          data['start_minute']!,
          _startMinuteMeta,
        ),
      );
    }
    if (data.containsKey('end_minute')) {
      context.handle(
        _endMinuteMeta,
        endMinute.isAcceptableOrUnknown(data['end_minute']!, _endMinuteMeta),
      );
    }
    if (data.containsKey('observed_from')) {
      context.handle(
        _observedFromMeta,
        observedFrom.isAcceptableOrUnknown(
          data['observed_from']!,
          _observedFromMeta,
        ),
      );
    }
    if (data.containsKey('temperature_f')) {
      context.handle(
        _temperatureFMeta,
        temperatureF.isAcceptableOrUnknown(
          data['temperature_f']!,
          _temperatureFMeta,
        ),
      );
    }
    if (data.containsKey('wind_mph')) {
      context.handle(
        _windMphMeta,
        windMph.isAcceptableOrUnknown(data['wind_mph']!, _windMphMeta),
      );
    }
    if (data.containsKey('wind_direction')) {
      context.handle(
        _windDirectionMeta,
        windDirection.isAcceptableOrUnknown(
          data['wind_direction']!,
          _windDirectionMeta,
        ),
      );
    }
    if (data.containsKey('cloud_cover_pct')) {
      context.handle(
        _cloudCoverPctMeta,
        cloudCoverPct.isAcceptableOrUnknown(
          data['cloud_cover_pct']!,
          _cloudCoverPctMeta,
        ),
      );
    }
    if (data.containsKey('weather_notes')) {
      context.handle(
        _weatherNotesMeta,
        weatherNotes.isAcceptableOrUnknown(
          data['weather_notes']!,
          _weatherNotesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CensusSurvey map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CensusSurvey(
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
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      )!,
      methodName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method_name'],
      ),
      startMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_minute'],
      ),
      endMinute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_minute'],
      ),
      observedFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observed_from'],
      ),
      temperatureF: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}temperature_f'],
      ),
      windMph: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wind_mph'],
      ),
      windDirection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wind_direction'],
      ),
      cloudCoverPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cloud_cover_pct'],
      ),
      weatherNotes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weather_notes'],
      ),
    );
  }

  @override
  $CensusSurveysTable createAlias(String alias) {
    return $CensusSurveysTable(attachedDatabase, alias);
  }
}

class CensusSurvey extends DataClass implements Insertable<CensusSurvey> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String logEntryId;

  /// `spotlight`, `incidental` or `custom` in v0.7.0 (CensusMethods).
  final String method;

  /// A custom survey's name.
  final String? methodName;

  /// When the survey started and ended, in minutes after midnight (D2).
  /// An end before the start is a count that ended after midnight (O78).
  final int? startMinute;
  final int? endMinute;

  /// Where an observation was made from (ObservedFromWords).
  final String? observedFrom;
  final int? temperatureF;
  final int? windMph;

  /// A compass point, `calm` or `variable` (WindDirections).
  final String? windDirection;
  final int? cloudCoverPct;
  final String? weatherNotes;
  const CensusSurvey({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.logEntryId,
    required this.method,
    this.methodName,
    this.startMinute,
    this.endMinute,
    this.observedFrom,
    this.temperatureF,
    this.windMph,
    this.windDirection,
    this.cloudCoverPct,
    this.weatherNotes,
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
    map['log_entry_id'] = Variable<String>(logEntryId);
    map['method'] = Variable<String>(method);
    if (!nullToAbsent || methodName != null) {
      map['method_name'] = Variable<String>(methodName);
    }
    if (!nullToAbsent || startMinute != null) {
      map['start_minute'] = Variable<int>(startMinute);
    }
    if (!nullToAbsent || endMinute != null) {
      map['end_minute'] = Variable<int>(endMinute);
    }
    if (!nullToAbsent || observedFrom != null) {
      map['observed_from'] = Variable<String>(observedFrom);
    }
    if (!nullToAbsent || temperatureF != null) {
      map['temperature_f'] = Variable<int>(temperatureF);
    }
    if (!nullToAbsent || windMph != null) {
      map['wind_mph'] = Variable<int>(windMph);
    }
    if (!nullToAbsent || windDirection != null) {
      map['wind_direction'] = Variable<String>(windDirection);
    }
    if (!nullToAbsent || cloudCoverPct != null) {
      map['cloud_cover_pct'] = Variable<int>(cloudCoverPct);
    }
    if (!nullToAbsent || weatherNotes != null) {
      map['weather_notes'] = Variable<String>(weatherNotes);
    }
    return map;
  }

  CensusSurveysCompanion toCompanion(bool nullToAbsent) {
    return CensusSurveysCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      logEntryId: Value(logEntryId),
      method: Value(method),
      methodName: methodName == null && nullToAbsent
          ? const Value.absent()
          : Value(methodName),
      startMinute: startMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(startMinute),
      endMinute: endMinute == null && nullToAbsent
          ? const Value.absent()
          : Value(endMinute),
      observedFrom: observedFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(observedFrom),
      temperatureF: temperatureF == null && nullToAbsent
          ? const Value.absent()
          : Value(temperatureF),
      windMph: windMph == null && nullToAbsent
          ? const Value.absent()
          : Value(windMph),
      windDirection: windDirection == null && nullToAbsent
          ? const Value.absent()
          : Value(windDirection),
      cloudCoverPct: cloudCoverPct == null && nullToAbsent
          ? const Value.absent()
          : Value(cloudCoverPct),
      weatherNotes: weatherNotes == null && nullToAbsent
          ? const Value.absent()
          : Value(weatherNotes),
    );
  }

  factory CensusSurvey.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CensusSurvey(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      logEntryId: serializer.fromJson<String>(json['logEntryId']),
      method: serializer.fromJson<String>(json['method']),
      methodName: serializer.fromJson<String?>(json['methodName']),
      startMinute: serializer.fromJson<int?>(json['startMinute']),
      endMinute: serializer.fromJson<int?>(json['endMinute']),
      observedFrom: serializer.fromJson<String?>(json['observedFrom']),
      temperatureF: serializer.fromJson<int?>(json['temperatureF']),
      windMph: serializer.fromJson<int?>(json['windMph']),
      windDirection: serializer.fromJson<String?>(json['windDirection']),
      cloudCoverPct: serializer.fromJson<int?>(json['cloudCoverPct']),
      weatherNotes: serializer.fromJson<String?>(json['weatherNotes']),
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
      'logEntryId': serializer.toJson<String>(logEntryId),
      'method': serializer.toJson<String>(method),
      'methodName': serializer.toJson<String?>(methodName),
      'startMinute': serializer.toJson<int?>(startMinute),
      'endMinute': serializer.toJson<int?>(endMinute),
      'observedFrom': serializer.toJson<String?>(observedFrom),
      'temperatureF': serializer.toJson<int?>(temperatureF),
      'windMph': serializer.toJson<int?>(windMph),
      'windDirection': serializer.toJson<String?>(windDirection),
      'cloudCoverPct': serializer.toJson<int?>(cloudCoverPct),
      'weatherNotes': serializer.toJson<String?>(weatherNotes),
    };
  }

  CensusSurvey copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? logEntryId,
    String? method,
    Value<String?> methodName = const Value.absent(),
    Value<int?> startMinute = const Value.absent(),
    Value<int?> endMinute = const Value.absent(),
    Value<String?> observedFrom = const Value.absent(),
    Value<int?> temperatureF = const Value.absent(),
    Value<int?> windMph = const Value.absent(),
    Value<String?> windDirection = const Value.absent(),
    Value<int?> cloudCoverPct = const Value.absent(),
    Value<String?> weatherNotes = const Value.absent(),
  }) => CensusSurvey(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    logEntryId: logEntryId ?? this.logEntryId,
    method: method ?? this.method,
    methodName: methodName.present ? methodName.value : this.methodName,
    startMinute: startMinute.present ? startMinute.value : this.startMinute,
    endMinute: endMinute.present ? endMinute.value : this.endMinute,
    observedFrom: observedFrom.present ? observedFrom.value : this.observedFrom,
    temperatureF: temperatureF.present ? temperatureF.value : this.temperatureF,
    windMph: windMph.present ? windMph.value : this.windMph,
    windDirection: windDirection.present
        ? windDirection.value
        : this.windDirection,
    cloudCoverPct: cloudCoverPct.present
        ? cloudCoverPct.value
        : this.cloudCoverPct,
    weatherNotes: weatherNotes.present ? weatherNotes.value : this.weatherNotes,
  );
  CensusSurvey copyWithCompanion(CensusSurveysCompanion data) {
    return CensusSurvey(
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
      method: data.method.present ? data.method.value : this.method,
      methodName: data.methodName.present
          ? data.methodName.value
          : this.methodName,
      startMinute: data.startMinute.present
          ? data.startMinute.value
          : this.startMinute,
      endMinute: data.endMinute.present ? data.endMinute.value : this.endMinute,
      observedFrom: data.observedFrom.present
          ? data.observedFrom.value
          : this.observedFrom,
      temperatureF: data.temperatureF.present
          ? data.temperatureF.value
          : this.temperatureF,
      windMph: data.windMph.present ? data.windMph.value : this.windMph,
      windDirection: data.windDirection.present
          ? data.windDirection.value
          : this.windDirection,
      cloudCoverPct: data.cloudCoverPct.present
          ? data.cloudCoverPct.value
          : this.cloudCoverPct,
      weatherNotes: data.weatherNotes.present
          ? data.weatherNotes.value
          : this.weatherNotes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CensusSurvey(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('method: $method, ')
          ..write('methodName: $methodName, ')
          ..write('startMinute: $startMinute, ')
          ..write('endMinute: $endMinute, ')
          ..write('observedFrom: $observedFrom, ')
          ..write('temperatureF: $temperatureF, ')
          ..write('windMph: $windMph, ')
          ..write('windDirection: $windDirection, ')
          ..write('cloudCoverPct: $cloudCoverPct, ')
          ..write('weatherNotes: $weatherNotes')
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
    method,
    methodName,
    startMinute,
    endMinute,
    observedFrom,
    temperatureF,
    windMph,
    windDirection,
    cloudCoverPct,
    weatherNotes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CensusSurvey &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.logEntryId == this.logEntryId &&
          other.method == this.method &&
          other.methodName == this.methodName &&
          other.startMinute == this.startMinute &&
          other.endMinute == this.endMinute &&
          other.observedFrom == this.observedFrom &&
          other.temperatureF == this.temperatureF &&
          other.windMph == this.windMph &&
          other.windDirection == this.windDirection &&
          other.cloudCoverPct == this.cloudCoverPct &&
          other.weatherNotes == this.weatherNotes);
}

class CensusSurveysCompanion extends UpdateCompanion<CensusSurvey> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> logEntryId;
  final Value<String> method;
  final Value<String?> methodName;
  final Value<int?> startMinute;
  final Value<int?> endMinute;
  final Value<String?> observedFrom;
  final Value<int?> temperatureF;
  final Value<int?> windMph;
  final Value<String?> windDirection;
  final Value<int?> cloudCoverPct;
  final Value<String?> weatherNotes;
  final Value<int> rowid;
  const CensusSurveysCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.logEntryId = const Value.absent(),
    this.method = const Value.absent(),
    this.methodName = const Value.absent(),
    this.startMinute = const Value.absent(),
    this.endMinute = const Value.absent(),
    this.observedFrom = const Value.absent(),
    this.temperatureF = const Value.absent(),
    this.windMph = const Value.absent(),
    this.windDirection = const Value.absent(),
    this.cloudCoverPct = const Value.absent(),
    this.weatherNotes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CensusSurveysCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String logEntryId,
    required String method,
    this.methodName = const Value.absent(),
    this.startMinute = const Value.absent(),
    this.endMinute = const Value.absent(),
    this.observedFrom = const Value.absent(),
    this.temperatureF = const Value.absent(),
    this.windMph = const Value.absent(),
    this.windDirection = const Value.absent(),
    this.cloudCoverPct = const Value.absent(),
    this.weatherNotes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       logEntryId = Value(logEntryId),
       method = Value(method);
  static Insertable<CensusSurvey> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? logEntryId,
    Expression<String>? method,
    Expression<String>? methodName,
    Expression<int>? startMinute,
    Expression<int>? endMinute,
    Expression<String>? observedFrom,
    Expression<int>? temperatureF,
    Expression<int>? windMph,
    Expression<String>? windDirection,
    Expression<int>? cloudCoverPct,
    Expression<String>? weatherNotes,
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
      if (method != null) 'method': method,
      if (methodName != null) 'method_name': methodName,
      if (startMinute != null) 'start_minute': startMinute,
      if (endMinute != null) 'end_minute': endMinute,
      if (observedFrom != null) 'observed_from': observedFrom,
      if (temperatureF != null) 'temperature_f': temperatureF,
      if (windMph != null) 'wind_mph': windMph,
      if (windDirection != null) 'wind_direction': windDirection,
      if (cloudCoverPct != null) 'cloud_cover_pct': cloudCoverPct,
      if (weatherNotes != null) 'weather_notes': weatherNotes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CensusSurveysCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? logEntryId,
    Value<String>? method,
    Value<String?>? methodName,
    Value<int?>? startMinute,
    Value<int?>? endMinute,
    Value<String?>? observedFrom,
    Value<int?>? temperatureF,
    Value<int?>? windMph,
    Value<String?>? windDirection,
    Value<int?>? cloudCoverPct,
    Value<String?>? weatherNotes,
    Value<int>? rowid,
  }) {
    return CensusSurveysCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      logEntryId: logEntryId ?? this.logEntryId,
      method: method ?? this.method,
      methodName: methodName ?? this.methodName,
      startMinute: startMinute ?? this.startMinute,
      endMinute: endMinute ?? this.endMinute,
      observedFrom: observedFrom ?? this.observedFrom,
      temperatureF: temperatureF ?? this.temperatureF,
      windMph: windMph ?? this.windMph,
      windDirection: windDirection ?? this.windDirection,
      cloudCoverPct: cloudCoverPct ?? this.cloudCoverPct,
      weatherNotes: weatherNotes ?? this.weatherNotes,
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
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (methodName.present) {
      map['method_name'] = Variable<String>(methodName.value);
    }
    if (startMinute.present) {
      map['start_minute'] = Variable<int>(startMinute.value);
    }
    if (endMinute.present) {
      map['end_minute'] = Variable<int>(endMinute.value);
    }
    if (observedFrom.present) {
      map['observed_from'] = Variable<String>(observedFrom.value);
    }
    if (temperatureF.present) {
      map['temperature_f'] = Variable<int>(temperatureF.value);
    }
    if (windMph.present) {
      map['wind_mph'] = Variable<int>(windMph.value);
    }
    if (windDirection.present) {
      map['wind_direction'] = Variable<String>(windDirection.value);
    }
    if (cloudCoverPct.present) {
      map['cloud_cover_pct'] = Variable<int>(cloudCoverPct.value);
    }
    if (weatherNotes.present) {
      map['weather_notes'] = Variable<String>(weatherNotes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CensusSurveysCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('method: $method, ')
          ..write('methodName: $methodName, ')
          ..write('startMinute: $startMinute, ')
          ..write('endMinute: $endMinute, ')
          ..write('observedFrom: $observedFrom, ')
          ..write('temperatureF: $temperatureF, ')
          ..write('windMph: $windMph, ')
          ..write('windDirection: $windDirection, ')
          ..write('cloudCoverPct: $cloudCoverPct, ')
          ..write('weatherNotes: $weatherNotes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CensusCountsTable extends CensusCounts
    with TableInfo<$CensusCountsTable, CensusCount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CensusCountsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _surveyIdMeta = const VerificationMeta(
    'surveyId',
  );
  @override
  late final GeneratedColumn<String> surveyId = GeneratedColumn<String>(
    'survey_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES census_surveys (id)',
    ),
  );
  static const VerificationMeta _speciesKeyMeta = const VerificationMeta(
    'speciesKey',
  );
  @override
  late final GeneratedColumn<String> speciesKey = GeneratedColumn<String>(
    'species_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _classKeyMeta = const VerificationMeta(
    'classKey',
  );
  @override
  late final GeneratedColumn<String> classKey = GeneratedColumn<String>(
    'class_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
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
    surveyId,
    speciesKey,
    classKey,
    count,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'census_counts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CensusCount> instance, {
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
    if (data.containsKey('survey_id')) {
      context.handle(
        _surveyIdMeta,
        surveyId.isAcceptableOrUnknown(data['survey_id']!, _surveyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_surveyIdMeta);
    }
    if (data.containsKey('species_key')) {
      context.handle(
        _speciesKeyMeta,
        speciesKey.isAcceptableOrUnknown(data['species_key']!, _speciesKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_speciesKeyMeta);
    }
    if (data.containsKey('class_key')) {
      context.handle(
        _classKeyMeta,
        classKey.isAcceptableOrUnknown(data['class_key']!, _classKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_classKeyMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CensusCount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CensusCount(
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
      surveyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}survey_id'],
      )!,
      speciesKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_key'],
      )!,
      classKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}class_key'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
    );
  }

  @override
  $CensusCountsTable createAlias(String alias) {
    return $CensusCountsTable(attachedDatabase, alias);
  }
}

class CensusCount extends DataClass implements Insertable<CensusCount> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String surveyId;
  final String speciesKey;
  final String classKey;
  final int count;
  const CensusCount({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.surveyId,
    required this.speciesKey,
    required this.classKey,
    required this.count,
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
    map['survey_id'] = Variable<String>(surveyId);
    map['species_key'] = Variable<String>(speciesKey);
    map['class_key'] = Variable<String>(classKey);
    map['count'] = Variable<int>(count);
    return map;
  }

  CensusCountsCompanion toCompanion(bool nullToAbsent) {
    return CensusCountsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      surveyId: Value(surveyId),
      speciesKey: Value(speciesKey),
      classKey: Value(classKey),
      count: Value(count),
    );
  }

  factory CensusCount.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CensusCount(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      surveyId: serializer.fromJson<String>(json['surveyId']),
      speciesKey: serializer.fromJson<String>(json['speciesKey']),
      classKey: serializer.fromJson<String>(json['classKey']),
      count: serializer.fromJson<int>(json['count']),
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
      'surveyId': serializer.toJson<String>(surveyId),
      'speciesKey': serializer.toJson<String>(speciesKey),
      'classKey': serializer.toJson<String>(classKey),
      'count': serializer.toJson<int>(count),
    };
  }

  CensusCount copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? surveyId,
    String? speciesKey,
    String? classKey,
    int? count,
  }) => CensusCount(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    surveyId: surveyId ?? this.surveyId,
    speciesKey: speciesKey ?? this.speciesKey,
    classKey: classKey ?? this.classKey,
    count: count ?? this.count,
  );
  CensusCount copyWithCompanion(CensusCountsCompanion data) {
    return CensusCount(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      surveyId: data.surveyId.present ? data.surveyId.value : this.surveyId,
      speciesKey: data.speciesKey.present
          ? data.speciesKey.value
          : this.speciesKey,
      classKey: data.classKey.present ? data.classKey.value : this.classKey,
      count: data.count.present ? data.count.value : this.count,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CensusCount(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('surveyId: $surveyId, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('classKey: $classKey, ')
          ..write('count: $count')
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
    surveyId,
    speciesKey,
    classKey,
    count,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CensusCount &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.surveyId == this.surveyId &&
          other.speciesKey == this.speciesKey &&
          other.classKey == this.classKey &&
          other.count == this.count);
}

class CensusCountsCompanion extends UpdateCompanion<CensusCount> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> surveyId;
  final Value<String> speciesKey;
  final Value<String> classKey;
  final Value<int> count;
  final Value<int> rowid;
  const CensusCountsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.surveyId = const Value.absent(),
    this.speciesKey = const Value.absent(),
    this.classKey = const Value.absent(),
    this.count = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CensusCountsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String surveyId,
    required String speciesKey,
    required String classKey,
    required int count,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       surveyId = Value(surveyId),
       speciesKey = Value(speciesKey),
       classKey = Value(classKey),
       count = Value(count);
  static Insertable<CensusCount> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? surveyId,
    Expression<String>? speciesKey,
    Expression<String>? classKey,
    Expression<int>? count,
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
      if (surveyId != null) 'survey_id': surveyId,
      if (speciesKey != null) 'species_key': speciesKey,
      if (classKey != null) 'class_key': classKey,
      if (count != null) 'count': count,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CensusCountsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? surveyId,
    Value<String>? speciesKey,
    Value<String>? classKey,
    Value<int>? count,
    Value<int>? rowid,
  }) {
    return CensusCountsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      surveyId: surveyId ?? this.surveyId,
      speciesKey: speciesKey ?? this.speciesKey,
      classKey: classKey ?? this.classKey,
      count: count ?? this.count,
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
    if (surveyId.present) {
      map['survey_id'] = Variable<String>(surveyId.value);
    }
    if (speciesKey.present) {
      map['species_key'] = Variable<String>(speciesKey.value);
    }
    if (classKey.present) {
      map['class_key'] = Variable<String>(classKey.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CensusCountsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('surveyId: $surveyId, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('classKey: $classKey, ')
          ..write('count: $count, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HarvestRecordsTable extends HarvestRecords
    with TableInfo<$HarvestRecordsTable, HarvestRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HarvestRecordsTable(this.attachedDatabase, [this._alias]);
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES log_entries (id)',
    ),
  );
  static const VerificationMeta _speciesKeyMeta = const VerificationMeta(
    'speciesKey',
  );
  @override
  late final GeneratedColumn<String> speciesKey = GeneratedColumn<String>(
    'species_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  @override
  late final GeneratedColumn<String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ageYearsMeta = const VerificationMeta(
    'ageYears',
  );
  @override
  late final GeneratedColumn<double> ageYears = GeneratedColumn<double>(
    'age_years',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ageClassMeta = const VerificationMeta(
    'ageClass',
  );
  @override
  late final GeneratedColumn<String> ageClass = GeneratedColumn<String>(
    'age_class',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weightLbMeta = const VerificationMeta(
    'weightLb',
  );
  @override
  late final GeneratedColumn<double> weightLb = GeneratedColumn<double>(
    'weight_lb',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weightKindMeta = const VerificationMeta(
    'weightKind',
  );
  @override
  late final GeneratedColumn<String> weightKind = GeneratedColumn<String>(
    'weight_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lactatingMeta = const VerificationMeta(
    'lactating',
  );
  @override
  late final GeneratedColumn<int> lactating = GeneratedColumn<int>(
    'lactating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _measurementsMeta = const VerificationMeta(
    'measurements',
  );
  @override
  late final GeneratedColumn<String> measurements = GeneratedColumn<String>(
    'measurements',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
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
    speciesKey,
    quantity,
    sex,
    ageYears,
    ageClass,
    weightLb,
    weightKind,
    lactating,
    measurements,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'harvest_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HarvestRecord> instance, {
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
    } else if (isInserting) {
      context.missing(_logEntryIdMeta);
    }
    if (data.containsKey('species_key')) {
      context.handle(
        _speciesKeyMeta,
        speciesKey.isAcceptableOrUnknown(data['species_key']!, _speciesKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_speciesKeyMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    }
    if (data.containsKey('age_years')) {
      context.handle(
        _ageYearsMeta,
        ageYears.isAcceptableOrUnknown(data['age_years']!, _ageYearsMeta),
      );
    }
    if (data.containsKey('age_class')) {
      context.handle(
        _ageClassMeta,
        ageClass.isAcceptableOrUnknown(data['age_class']!, _ageClassMeta),
      );
    }
    if (data.containsKey('weight_lb')) {
      context.handle(
        _weightLbMeta,
        weightLb.isAcceptableOrUnknown(data['weight_lb']!, _weightLbMeta),
      );
    }
    if (data.containsKey('weight_kind')) {
      context.handle(
        _weightKindMeta,
        weightKind.isAcceptableOrUnknown(data['weight_kind']!, _weightKindMeta),
      );
    }
    if (data.containsKey('lactating')) {
      context.handle(
        _lactatingMeta,
        lactating.isAcceptableOrUnknown(data['lactating']!, _lactatingMeta),
      );
    }
    if (data.containsKey('measurements')) {
      context.handle(
        _measurementsMeta,
        measurements.isAcceptableOrUnknown(
          data['measurements']!,
          _measurementsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HarvestRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HarvestRecord(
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
      )!,
      speciesKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_key'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      )!,
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sex'],
      ),
      ageYears: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}age_years'],
      ),
      ageClass: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}age_class'],
      ),
      weightLb: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight_lb'],
      ),
      weightKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weight_kind'],
      ),
      lactating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lactating'],
      ),
      measurements: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}measurements'],
      )!,
    );
  }

  @override
  $HarvestRecordsTable createAlias(String alias) {
    return $HarvestRecordsTable(attachedDatabase, alias);
  }
}

class HarvestRecord extends DataClass implements Insertable<HarvestRecord> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String logEntryId;
  final String speciesKey;

  /// How many were taken: one deer, or a bag of birds of one kind.
  final int quantity;

  /// `male` or `female`; null is not recorded.
  final String? sex;
  final double? ageYears;
  final String? ageClass;
  final double? weightLb;
  final String? weightKind;

  /// 1 yes, 0 no, null not recorded (O80).
  final int? lactating;

  /// A JSON object of numbers by key, `{}` with none.
  final String measurements;
  const HarvestRecord({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.logEntryId,
    required this.speciesKey,
    required this.quantity,
    this.sex,
    this.ageYears,
    this.ageClass,
    this.weightLb,
    this.weightKind,
    this.lactating,
    required this.measurements,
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
    map['log_entry_id'] = Variable<String>(logEntryId);
    map['species_key'] = Variable<String>(speciesKey);
    map['quantity'] = Variable<int>(quantity);
    if (!nullToAbsent || sex != null) {
      map['sex'] = Variable<String>(sex);
    }
    if (!nullToAbsent || ageYears != null) {
      map['age_years'] = Variable<double>(ageYears);
    }
    if (!nullToAbsent || ageClass != null) {
      map['age_class'] = Variable<String>(ageClass);
    }
    if (!nullToAbsent || weightLb != null) {
      map['weight_lb'] = Variable<double>(weightLb);
    }
    if (!nullToAbsent || weightKind != null) {
      map['weight_kind'] = Variable<String>(weightKind);
    }
    if (!nullToAbsent || lactating != null) {
      map['lactating'] = Variable<int>(lactating);
    }
    map['measurements'] = Variable<String>(measurements);
    return map;
  }

  HarvestRecordsCompanion toCompanion(bool nullToAbsent) {
    return HarvestRecordsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      logEntryId: Value(logEntryId),
      speciesKey: Value(speciesKey),
      quantity: Value(quantity),
      sex: sex == null && nullToAbsent ? const Value.absent() : Value(sex),
      ageYears: ageYears == null && nullToAbsent
          ? const Value.absent()
          : Value(ageYears),
      ageClass: ageClass == null && nullToAbsent
          ? const Value.absent()
          : Value(ageClass),
      weightLb: weightLb == null && nullToAbsent
          ? const Value.absent()
          : Value(weightLb),
      weightKind: weightKind == null && nullToAbsent
          ? const Value.absent()
          : Value(weightKind),
      lactating: lactating == null && nullToAbsent
          ? const Value.absent()
          : Value(lactating),
      measurements: Value(measurements),
    );
  }

  factory HarvestRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HarvestRecord(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      logEntryId: serializer.fromJson<String>(json['logEntryId']),
      speciesKey: serializer.fromJson<String>(json['speciesKey']),
      quantity: serializer.fromJson<int>(json['quantity']),
      sex: serializer.fromJson<String?>(json['sex']),
      ageYears: serializer.fromJson<double?>(json['ageYears']),
      ageClass: serializer.fromJson<String?>(json['ageClass']),
      weightLb: serializer.fromJson<double?>(json['weightLb']),
      weightKind: serializer.fromJson<String?>(json['weightKind']),
      lactating: serializer.fromJson<int?>(json['lactating']),
      measurements: serializer.fromJson<String>(json['measurements']),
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
      'logEntryId': serializer.toJson<String>(logEntryId),
      'speciesKey': serializer.toJson<String>(speciesKey),
      'quantity': serializer.toJson<int>(quantity),
      'sex': serializer.toJson<String?>(sex),
      'ageYears': serializer.toJson<double?>(ageYears),
      'ageClass': serializer.toJson<String?>(ageClass),
      'weightLb': serializer.toJson<double?>(weightLb),
      'weightKind': serializer.toJson<String?>(weightKind),
      'lactating': serializer.toJson<int?>(lactating),
      'measurements': serializer.toJson<String>(measurements),
    };
  }

  HarvestRecord copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? logEntryId,
    String? speciesKey,
    int? quantity,
    Value<String?> sex = const Value.absent(),
    Value<double?> ageYears = const Value.absent(),
    Value<String?> ageClass = const Value.absent(),
    Value<double?> weightLb = const Value.absent(),
    Value<String?> weightKind = const Value.absent(),
    Value<int?> lactating = const Value.absent(),
    String? measurements,
  }) => HarvestRecord(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    logEntryId: logEntryId ?? this.logEntryId,
    speciesKey: speciesKey ?? this.speciesKey,
    quantity: quantity ?? this.quantity,
    sex: sex.present ? sex.value : this.sex,
    ageYears: ageYears.present ? ageYears.value : this.ageYears,
    ageClass: ageClass.present ? ageClass.value : this.ageClass,
    weightLb: weightLb.present ? weightLb.value : this.weightLb,
    weightKind: weightKind.present ? weightKind.value : this.weightKind,
    lactating: lactating.present ? lactating.value : this.lactating,
    measurements: measurements ?? this.measurements,
  );
  HarvestRecord copyWithCompanion(HarvestRecordsCompanion data) {
    return HarvestRecord(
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
      speciesKey: data.speciesKey.present
          ? data.speciesKey.value
          : this.speciesKey,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      sex: data.sex.present ? data.sex.value : this.sex,
      ageYears: data.ageYears.present ? data.ageYears.value : this.ageYears,
      ageClass: data.ageClass.present ? data.ageClass.value : this.ageClass,
      weightLb: data.weightLb.present ? data.weightLb.value : this.weightLb,
      weightKind: data.weightKind.present
          ? data.weightKind.value
          : this.weightKind,
      lactating: data.lactating.present ? data.lactating.value : this.lactating,
      measurements: data.measurements.present
          ? data.measurements.value
          : this.measurements,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HarvestRecord(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('quantity: $quantity, ')
          ..write('sex: $sex, ')
          ..write('ageYears: $ageYears, ')
          ..write('ageClass: $ageClass, ')
          ..write('weightLb: $weightLb, ')
          ..write('weightKind: $weightKind, ')
          ..write('lactating: $lactating, ')
          ..write('measurements: $measurements')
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
    speciesKey,
    quantity,
    sex,
    ageYears,
    ageClass,
    weightLb,
    weightKind,
    lactating,
    measurements,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HarvestRecord &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.logEntryId == this.logEntryId &&
          other.speciesKey == this.speciesKey &&
          other.quantity == this.quantity &&
          other.sex == this.sex &&
          other.ageYears == this.ageYears &&
          other.ageClass == this.ageClass &&
          other.weightLb == this.weightLb &&
          other.weightKind == this.weightKind &&
          other.lactating == this.lactating &&
          other.measurements == this.measurements);
}

class HarvestRecordsCompanion extends UpdateCompanion<HarvestRecord> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> logEntryId;
  final Value<String> speciesKey;
  final Value<int> quantity;
  final Value<String?> sex;
  final Value<double?> ageYears;
  final Value<String?> ageClass;
  final Value<double?> weightLb;
  final Value<String?> weightKind;
  final Value<int?> lactating;
  final Value<String> measurements;
  final Value<int> rowid;
  const HarvestRecordsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.logEntryId = const Value.absent(),
    this.speciesKey = const Value.absent(),
    this.quantity = const Value.absent(),
    this.sex = const Value.absent(),
    this.ageYears = const Value.absent(),
    this.ageClass = const Value.absent(),
    this.weightLb = const Value.absent(),
    this.weightKind = const Value.absent(),
    this.lactating = const Value.absent(),
    this.measurements = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HarvestRecordsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String logEntryId,
    required String speciesKey,
    this.quantity = const Value.absent(),
    this.sex = const Value.absent(),
    this.ageYears = const Value.absent(),
    this.ageClass = const Value.absent(),
    this.weightLb = const Value.absent(),
    this.weightKind = const Value.absent(),
    this.lactating = const Value.absent(),
    this.measurements = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       logEntryId = Value(logEntryId),
       speciesKey = Value(speciesKey);
  static Insertable<HarvestRecord> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? logEntryId,
    Expression<String>? speciesKey,
    Expression<int>? quantity,
    Expression<String>? sex,
    Expression<double>? ageYears,
    Expression<String>? ageClass,
    Expression<double>? weightLb,
    Expression<String>? weightKind,
    Expression<int>? lactating,
    Expression<String>? measurements,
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
      if (speciesKey != null) 'species_key': speciesKey,
      if (quantity != null) 'quantity': quantity,
      if (sex != null) 'sex': sex,
      if (ageYears != null) 'age_years': ageYears,
      if (ageClass != null) 'age_class': ageClass,
      if (weightLb != null) 'weight_lb': weightLb,
      if (weightKind != null) 'weight_kind': weightKind,
      if (lactating != null) 'lactating': lactating,
      if (measurements != null) 'measurements': measurements,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HarvestRecordsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? logEntryId,
    Value<String>? speciesKey,
    Value<int>? quantity,
    Value<String?>? sex,
    Value<double?>? ageYears,
    Value<String?>? ageClass,
    Value<double?>? weightLb,
    Value<String?>? weightKind,
    Value<int?>? lactating,
    Value<String>? measurements,
    Value<int>? rowid,
  }) {
    return HarvestRecordsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      logEntryId: logEntryId ?? this.logEntryId,
      speciesKey: speciesKey ?? this.speciesKey,
      quantity: quantity ?? this.quantity,
      sex: sex ?? this.sex,
      ageYears: ageYears ?? this.ageYears,
      ageClass: ageClass ?? this.ageClass,
      weightLb: weightLb ?? this.weightLb,
      weightKind: weightKind ?? this.weightKind,
      lactating: lactating ?? this.lactating,
      measurements: measurements ?? this.measurements,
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
    if (speciesKey.present) {
      map['species_key'] = Variable<String>(speciesKey.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>(sex.value);
    }
    if (ageYears.present) {
      map['age_years'] = Variable<double>(ageYears.value);
    }
    if (ageClass.present) {
      map['age_class'] = Variable<String>(ageClass.value);
    }
    if (weightLb.present) {
      map['weight_lb'] = Variable<double>(weightLb.value);
    }
    if (weightKind.present) {
      map['weight_kind'] = Variable<String>(weightKind.value);
    }
    if (lactating.present) {
      map['lactating'] = Variable<int>(lactating.value);
    }
    if (measurements.present) {
      map['measurements'] = Variable<String>(measurements.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HarvestRecordsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('quantity: $quantity, ')
          ..write('sex: $sex, ')
          ..write('ageYears: $ageYears, ')
          ..write('ageClass: $ageClass, ')
          ..write('weightLb: $weightLb, ')
          ..write('weightKind: $weightKind, ')
          ..write('lactating: $lactating, ')
          ..write('measurements: $measurements, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RouteVisibilityTable extends RouteVisibility
    with TableInfo<$RouteVisibilityTable, RouteVisibilityRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RouteVisibilityTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mapFeatureIdMeta = const VerificationMeta(
    'mapFeatureId',
  );
  @override
  late final GeneratedColumn<String> mapFeatureId = GeneratedColumn<String>(
    'map_feature_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES map_features (id)',
    ),
  );
  static const VerificationMeta _effectiveFromMeta = const VerificationMeta(
    'effectiveFrom',
  );
  @override
  late final GeneratedColumn<String> effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _visibleAcresMeta = const VerificationMeta(
    'visibleAcres',
  );
  @override
  late final GeneratedColumn<double> visibleAcres = GeneratedColumn<double>(
    'visible_acres',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readingsMeta = const VerificationMeta(
    'readings',
  );
  @override
  late final GeneratedColumn<String> readings = GeneratedColumn<String>(
    'readings',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _routeMilesMeta = const VerificationMeta(
    'routeMiles',
  );
  @override
  late final GeneratedColumn<double> routeMiles = GeneratedColumn<double>(
    'route_miles',
    aliasedName,
    true,
    type: DriftSqlType.double,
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
    mapFeatureId,
    effectiveFrom,
    visibleAcres,
    readings,
    routeMiles,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'route_visibility';
  @override
  VerificationContext validateIntegrity(
    Insertable<RouteVisibilityRow> instance, {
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
    if (data.containsKey('map_feature_id')) {
      context.handle(
        _mapFeatureIdMeta,
        mapFeatureId.isAcceptableOrUnknown(
          data['map_feature_id']!,
          _mapFeatureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mapFeatureIdMeta);
    }
    if (data.containsKey('effective_from')) {
      context.handle(
        _effectiveFromMeta,
        effectiveFrom.isAcceptableOrUnknown(
          data['effective_from']!,
          _effectiveFromMeta,
        ),
      );
    }
    if (data.containsKey('visible_acres')) {
      context.handle(
        _visibleAcresMeta,
        visibleAcres.isAcceptableOrUnknown(
          data['visible_acres']!,
          _visibleAcresMeta,
        ),
      );
    }
    if (data.containsKey('readings')) {
      context.handle(
        _readingsMeta,
        readings.isAcceptableOrUnknown(data['readings']!, _readingsMeta),
      );
    }
    if (data.containsKey('route_miles')) {
      context.handle(
        _routeMilesMeta,
        routeMiles.isAcceptableOrUnknown(data['route_miles']!, _routeMilesMeta),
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
  RouteVisibilityRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RouteVisibilityRow(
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
      mapFeatureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_feature_id'],
      )!,
      effectiveFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_from'],
      ),
      visibleAcres: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}visible_acres'],
      ),
      readings: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}readings'],
      ),
      routeMiles: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}route_miles'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $RouteVisibilityTable createAlias(String alias) {
    return $RouteVisibilityTable(attachedDatabase, alias);
  }
}

class RouteVisibilityRow extends DataClass
    implements Insertable<RouteVisibilityRow> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;

  /// The route, a line.
  final String mapFeatureId;

  /// The first day the row holds, a work date `YYYY-MM-DD` (D2), or null
  /// for "from the beginning".
  final String? effectiveFrom;
  final double? visibleAcres;
  final String? readings;

  /// The miles driven while reading.
  final double? routeMiles;
  final String? notes;
  const RouteVisibilityRow({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.mapFeatureId,
    this.effectiveFrom,
    this.visibleAcres,
    this.readings,
    this.routeMiles,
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
    map['map_feature_id'] = Variable<String>(mapFeatureId);
    if (!nullToAbsent || effectiveFrom != null) {
      map['effective_from'] = Variable<String>(effectiveFrom);
    }
    if (!nullToAbsent || visibleAcres != null) {
      map['visible_acres'] = Variable<double>(visibleAcres);
    }
    if (!nullToAbsent || readings != null) {
      map['readings'] = Variable<String>(readings);
    }
    if (!nullToAbsent || routeMiles != null) {
      map['route_miles'] = Variable<double>(routeMiles);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  RouteVisibilityCompanion toCompanion(bool nullToAbsent) {
    return RouteVisibilityCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      mapFeatureId: Value(mapFeatureId),
      effectiveFrom: effectiveFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(effectiveFrom),
      visibleAcres: visibleAcres == null && nullToAbsent
          ? const Value.absent()
          : Value(visibleAcres),
      readings: readings == null && nullToAbsent
          ? const Value.absent()
          : Value(readings),
      routeMiles: routeMiles == null && nullToAbsent
          ? const Value.absent()
          : Value(routeMiles),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory RouteVisibilityRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RouteVisibilityRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      mapFeatureId: serializer.fromJson<String>(json['mapFeatureId']),
      effectiveFrom: serializer.fromJson<String?>(json['effectiveFrom']),
      visibleAcres: serializer.fromJson<double?>(json['visibleAcres']),
      readings: serializer.fromJson<String?>(json['readings']),
      routeMiles: serializer.fromJson<double?>(json['routeMiles']),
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
      'mapFeatureId': serializer.toJson<String>(mapFeatureId),
      'effectiveFrom': serializer.toJson<String?>(effectiveFrom),
      'visibleAcres': serializer.toJson<double?>(visibleAcres),
      'readings': serializer.toJson<String?>(readings),
      'routeMiles': serializer.toJson<double?>(routeMiles),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  RouteVisibilityRow copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? mapFeatureId,
    Value<String?> effectiveFrom = const Value.absent(),
    Value<double?> visibleAcres = const Value.absent(),
    Value<String?> readings = const Value.absent(),
    Value<double?> routeMiles = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) => RouteVisibilityRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    mapFeatureId: mapFeatureId ?? this.mapFeatureId,
    effectiveFrom: effectiveFrom.present
        ? effectiveFrom.value
        : this.effectiveFrom,
    visibleAcres: visibleAcres.present ? visibleAcres.value : this.visibleAcres,
    readings: readings.present ? readings.value : this.readings,
    routeMiles: routeMiles.present ? routeMiles.value : this.routeMiles,
    notes: notes.present ? notes.value : this.notes,
  );
  RouteVisibilityRow copyWithCompanion(RouteVisibilityCompanion data) {
    return RouteVisibilityRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      mapFeatureId: data.mapFeatureId.present
          ? data.mapFeatureId.value
          : this.mapFeatureId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      visibleAcres: data.visibleAcres.present
          ? data.visibleAcres.value
          : this.visibleAcres,
      readings: data.readings.present ? data.readings.value : this.readings,
      routeMiles: data.routeMiles.present
          ? data.routeMiles.value
          : this.routeMiles,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RouteVisibilityRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('visibleAcres: $visibleAcres, ')
          ..write('readings: $readings, ')
          ..write('routeMiles: $routeMiles, ')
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
    mapFeatureId,
    effectiveFrom,
    visibleAcres,
    readings,
    routeMiles,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RouteVisibilityRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.mapFeatureId == this.mapFeatureId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.visibleAcres == this.visibleAcres &&
          other.readings == this.readings &&
          other.routeMiles == this.routeMiles &&
          other.notes == this.notes);
}

class RouteVisibilityCompanion extends UpdateCompanion<RouteVisibilityRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> mapFeatureId;
  final Value<String?> effectiveFrom;
  final Value<double?> visibleAcres;
  final Value<String?> readings;
  final Value<double?> routeMiles;
  final Value<String?> notes;
  final Value<int> rowid;
  const RouteVisibilityCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.mapFeatureId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.visibleAcres = const Value.absent(),
    this.readings = const Value.absent(),
    this.routeMiles = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RouteVisibilityCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String mapFeatureId,
    this.effectiveFrom = const Value.absent(),
    this.visibleAcres = const Value.absent(),
    this.readings = const Value.absent(),
    this.routeMiles = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       mapFeatureId = Value(mapFeatureId);
  static Insertable<RouteVisibilityRow> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? mapFeatureId,
    Expression<String>? effectiveFrom,
    Expression<double>? visibleAcres,
    Expression<String>? readings,
    Expression<double>? routeMiles,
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
      if (mapFeatureId != null) 'map_feature_id': mapFeatureId,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (visibleAcres != null) 'visible_acres': visibleAcres,
      if (readings != null) 'readings': readings,
      if (routeMiles != null) 'route_miles': routeMiles,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RouteVisibilityCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? mapFeatureId,
    Value<String?>? effectiveFrom,
    Value<double?>? visibleAcres,
    Value<String?>? readings,
    Value<double?>? routeMiles,
    Value<String?>? notes,
    Value<int>? rowid,
  }) {
    return RouteVisibilityCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      mapFeatureId: mapFeatureId ?? this.mapFeatureId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      visibleAcres: visibleAcres ?? this.visibleAcres,
      readings: readings ?? this.readings,
      routeMiles: routeMiles ?? this.routeMiles,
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
    if (mapFeatureId.present) {
      map['map_feature_id'] = Variable<String>(mapFeatureId.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(effectiveFrom.value);
    }
    if (visibleAcres.present) {
      map['visible_acres'] = Variable<double>(visibleAcres.value);
    }
    if (readings.present) {
      map['readings'] = Variable<String>(readings.value);
    }
    if (routeMiles.present) {
      map['route_miles'] = Variable<double>(routeMiles.value);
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
    return (StringBuffer('RouteVisibilityCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('visibleAcres: $visibleAcres, ')
          ..write('readings: $readings, ')
          ..write('routeMiles: $routeMiles, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PropertySpeciesTable extends PropertySpecies
    with TableInfo<$PropertySpeciesTable, PropertySpeciesRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PropertySpeciesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _speciesKeyMeta = const VerificationMeta(
    'speciesKey',
  );
  @override
  late final GeneratedColumn<String> speciesKey = GeneratedColumn<String>(
    'species_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speciesGroupMeta = const VerificationMeta(
    'speciesGroup',
  );
  @override
  late final GeneratedColumn<String> speciesGroup = GeneratedColumn<String>(
    'species_group',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _listedMeta = const VerificationMeta('listed');
  @override
  late final GeneratedColumn<int> listed = GeneratedColumn<int>(
    'listed',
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
    propertyId,
    speciesKey,
    name,
    speciesGroup,
    listed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'property_species';
  @override
  VerificationContext validateIntegrity(
    Insertable<PropertySpeciesRow> instance, {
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
    if (data.containsKey('species_key')) {
      context.handle(
        _speciesKeyMeta,
        speciesKey.isAcceptableOrUnknown(data['species_key']!, _speciesKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_speciesKeyMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('species_group')) {
      context.handle(
        _speciesGroupMeta,
        speciesGroup.isAcceptableOrUnknown(
          data['species_group']!,
          _speciesGroupMeta,
        ),
      );
    }
    if (data.containsKey('listed')) {
      context.handle(
        _listedMeta,
        listed.isAcceptableOrUnknown(data['listed']!, _listedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PropertySpeciesRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PropertySpeciesRow(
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
      speciesKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_key'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      speciesGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_group'],
      ),
      listed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}listed'],
      ),
    );
  }

  @override
  $PropertySpeciesTable createAlias(String alias) {
    return $PropertySpeciesTable(attachedDatabase, alias);
  }
}

class PropertySpeciesRow extends DataClass
    implements Insertable<PropertySpeciesRow> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String speciesKey;

  /// A custom species' name; null for a catalog species, whose name is the
  /// file's and never stored.
  final String? name;

  /// A custom species' kind, a group key of the species file; null for a
  /// catalog species.
  final String? speciesGroup;

  /// 1 shown in pickers, 0 not; null means the file's default.
  final int? listed;
  const PropertySpeciesRow({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.speciesKey,
    this.name,
    this.speciesGroup,
    this.listed,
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
    map['species_key'] = Variable<String>(speciesKey);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || speciesGroup != null) {
      map['species_group'] = Variable<String>(speciesGroup);
    }
    if (!nullToAbsent || listed != null) {
      map['listed'] = Variable<int>(listed);
    }
    return map;
  }

  PropertySpeciesCompanion toCompanion(bool nullToAbsent) {
    return PropertySpeciesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      speciesKey: Value(speciesKey),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      speciesGroup: speciesGroup == null && nullToAbsent
          ? const Value.absent()
          : Value(speciesGroup),
      listed: listed == null && nullToAbsent
          ? const Value.absent()
          : Value(listed),
    );
  }

  factory PropertySpeciesRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PropertySpeciesRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      speciesKey: serializer.fromJson<String>(json['speciesKey']),
      name: serializer.fromJson<String?>(json['name']),
      speciesGroup: serializer.fromJson<String?>(json['speciesGroup']),
      listed: serializer.fromJson<int?>(json['listed']),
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
      'speciesKey': serializer.toJson<String>(speciesKey),
      'name': serializer.toJson<String?>(name),
      'speciesGroup': serializer.toJson<String?>(speciesGroup),
      'listed': serializer.toJson<int?>(listed),
    };
  }

  PropertySpeciesRow copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? speciesKey,
    Value<String?> name = const Value.absent(),
    Value<String?> speciesGroup = const Value.absent(),
    Value<int?> listed = const Value.absent(),
  }) => PropertySpeciesRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    speciesKey: speciesKey ?? this.speciesKey,
    name: name.present ? name.value : this.name,
    speciesGroup: speciesGroup.present ? speciesGroup.value : this.speciesGroup,
    listed: listed.present ? listed.value : this.listed,
  );
  PropertySpeciesRow copyWithCompanion(PropertySpeciesCompanion data) {
    return PropertySpeciesRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      speciesKey: data.speciesKey.present
          ? data.speciesKey.value
          : this.speciesKey,
      name: data.name.present ? data.name.value : this.name,
      speciesGroup: data.speciesGroup.present
          ? data.speciesGroup.value
          : this.speciesGroup,
      listed: data.listed.present ? data.listed.value : this.listed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PropertySpeciesRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('name: $name, ')
          ..write('speciesGroup: $speciesGroup, ')
          ..write('listed: $listed')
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
    speciesKey,
    name,
    speciesGroup,
    listed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PropertySpeciesRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.speciesKey == this.speciesKey &&
          other.name == this.name &&
          other.speciesGroup == this.speciesGroup &&
          other.listed == this.listed);
}

class PropertySpeciesCompanion extends UpdateCompanion<PropertySpeciesRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> speciesKey;
  final Value<String?> name;
  final Value<String?> speciesGroup;
  final Value<int?> listed;
  final Value<int> rowid;
  const PropertySpeciesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.speciesKey = const Value.absent(),
    this.name = const Value.absent(),
    this.speciesGroup = const Value.absent(),
    this.listed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PropertySpeciesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String speciesKey,
    this.name = const Value.absent(),
    this.speciesGroup = const Value.absent(),
    this.listed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       speciesKey = Value(speciesKey);
  static Insertable<PropertySpeciesRow> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? speciesKey,
    Expression<String>? name,
    Expression<String>? speciesGroup,
    Expression<int>? listed,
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
      if (speciesKey != null) 'species_key': speciesKey,
      if (name != null) 'name': name,
      if (speciesGroup != null) 'species_group': speciesGroup,
      if (listed != null) 'listed': listed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PropertySpeciesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? speciesKey,
    Value<String?>? name,
    Value<String?>? speciesGroup,
    Value<int?>? listed,
    Value<int>? rowid,
  }) {
    return PropertySpeciesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      speciesKey: speciesKey ?? this.speciesKey,
      name: name ?? this.name,
      speciesGroup: speciesGroup ?? this.speciesGroup,
      listed: listed ?? this.listed,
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
    if (speciesKey.present) {
      map['species_key'] = Variable<String>(speciesKey.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (speciesGroup.present) {
      map['species_group'] = Variable<String>(speciesGroup.value);
    }
    if (listed.present) {
      map['listed'] = Variable<int>(listed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PropertySpeciesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('name: $name, ')
          ..write('speciesGroup: $speciesGroup, ')
          ..write('listed: $listed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntryDetailsTable extends EntryDetails
    with TableInfo<$EntryDetailsTable, EntryDetailRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntryDetailsTable(this.attachedDatabase, [this._alias]);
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES log_entries (id)',
    ),
  );
  static const VerificationMeta _detailKeyMeta = const VerificationMeta(
    'detailKey',
  );
  @override
  late final GeneratedColumn<String> detailKey = GeneratedColumn<String>(
    'detail_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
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
    detailKey,
    value,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryDetailRow> instance, {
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
    } else if (isInserting) {
      context.missing(_logEntryIdMeta);
    }
    if (data.containsKey('detail_key')) {
      context.handle(
        _detailKeyMeta,
        detailKey.isAcceptableOrUnknown(data['detail_key']!, _detailKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_detailKeyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EntryDetailRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryDetailRow(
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
      )!,
      detailKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $EntryDetailsTable createAlias(String alias) {
    return $EntryDetailsTable(attachedDatabase, alias);
  }
}

class EntryDetailRow extends DataClass implements Insertable<EntryDetailRow> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;

  /// The entry's property (D14).
  final String propertyId;
  final String logEntryId;

  /// The question's permanent key, `<set>.<question>`, such as
  /// `food_plot.crops`. Never blank: spaces, tabs and line breaks alone are
  /// refused.
  final String detailKey;

  /// The answer; see the class comment.
  final String? value;
  const EntryDetailRow({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.logEntryId,
    required this.detailKey,
    this.value,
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
    map['log_entry_id'] = Variable<String>(logEntryId);
    map['detail_key'] = Variable<String>(detailKey);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    return map;
  }

  EntryDetailsCompanion toCompanion(bool nullToAbsent) {
    return EntryDetailsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      logEntryId: Value(logEntryId),
      detailKey: Value(detailKey),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
    );
  }

  factory EntryDetailRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryDetailRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      logEntryId: serializer.fromJson<String>(json['logEntryId']),
      detailKey: serializer.fromJson<String>(json['detailKey']),
      value: serializer.fromJson<String?>(json['value']),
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
      'logEntryId': serializer.toJson<String>(logEntryId),
      'detailKey': serializer.toJson<String>(detailKey),
      'value': serializer.toJson<String?>(value),
    };
  }

  EntryDetailRow copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? logEntryId,
    String? detailKey,
    Value<String?> value = const Value.absent(),
  }) => EntryDetailRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    logEntryId: logEntryId ?? this.logEntryId,
    detailKey: detailKey ?? this.detailKey,
    value: value.present ? value.value : this.value,
  );
  EntryDetailRow copyWithCompanion(EntryDetailsCompanion data) {
    return EntryDetailRow(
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
      detailKey: data.detailKey.present ? data.detailKey.value : this.detailKey,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryDetailRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('detailKey: $detailKey, ')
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
    propertyId,
    logEntryId,
    detailKey,
    value,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryDetailRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.logEntryId == this.logEntryId &&
          other.detailKey == this.detailKey &&
          other.value == this.value);
}

class EntryDetailsCompanion extends UpdateCompanion<EntryDetailRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> logEntryId;
  final Value<String> detailKey;
  final Value<String?> value;
  final Value<int> rowid;
  const EntryDetailsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.logEntryId = const Value.absent(),
    this.detailKey = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntryDetailsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String logEntryId,
    required String detailKey,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       logEntryId = Value(logEntryId),
       detailKey = Value(detailKey);
  static Insertable<EntryDetailRow> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? logEntryId,
    Expression<String>? detailKey,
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
      if (propertyId != null) 'property_id': propertyId,
      if (logEntryId != null) 'log_entry_id': logEntryId,
      if (detailKey != null) 'detail_key': detailKey,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntryDetailsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? logEntryId,
    Value<String>? detailKey,
    Value<String?>? value,
    Value<int>? rowid,
  }) {
    return EntryDetailsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      logEntryId: logEntryId ?? this.logEntryId,
      detailKey: detailKey ?? this.detailKey,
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
    if (propertyId.present) {
      map['property_id'] = Variable<String>(propertyId.value);
    }
    if (logEntryId.present) {
      map['log_entry_id'] = Variable<String>(logEntryId.value);
    }
    if (detailKey.present) {
      map['detail_key'] = Variable<String>(detailKey.value);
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
    return (StringBuffer('EntryDetailsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('logEntryId: $logEntryId, ')
          ..write('detailKey: $detailKey, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FeaturePracticesTable extends FeaturePractices
    with TableInfo<$FeaturePracticesTable, FeaturePractice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeaturePracticesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mapFeatureIdMeta = const VerificationMeta(
    'mapFeatureId',
  );
  @override
  late final GeneratedColumn<String> mapFeatureId = GeneratedColumn<String>(
    'map_feature_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES map_features (id)',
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
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    createdBy,
    updatedAt,
    updatedBy,
    deletedAt,
    propertyId,
    mapFeatureId,
    practiceKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feature_practices';
  @override
  VerificationContext validateIntegrity(
    Insertable<FeaturePractice> instance, {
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
    if (data.containsKey('map_feature_id')) {
      context.handle(
        _mapFeatureIdMeta,
        mapFeatureId.isAcceptableOrUnknown(
          data['map_feature_id']!,
          _mapFeatureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mapFeatureIdMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FeaturePractice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FeaturePractice(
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
      mapFeatureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_feature_id'],
      )!,
      practiceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}practice_key'],
      )!,
    );
  }

  @override
  $FeaturePracticesTable createAlias(String alias) {
    return $FeaturePracticesTable(attachedDatabase, alias);
  }
}

class FeaturePractice extends DataClass implements Insertable<FeaturePractice> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;
  final String propertyId;
  final String mapFeatureId;

  /// The planned practice's stable key.
  final String practiceKey;
  const FeaturePractice({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.mapFeatureId,
    required this.practiceKey,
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
    map['map_feature_id'] = Variable<String>(mapFeatureId);
    map['practice_key'] = Variable<String>(practiceKey);
    return map;
  }

  FeaturePracticesCompanion toCompanion(bool nullToAbsent) {
    return FeaturePracticesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      mapFeatureId: Value(mapFeatureId),
      practiceKey: Value(practiceKey),
    );
  }

  factory FeaturePractice.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FeaturePractice(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      mapFeatureId: serializer.fromJson<String>(json['mapFeatureId']),
      practiceKey: serializer.fromJson<String>(json['practiceKey']),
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
      'mapFeatureId': serializer.toJson<String>(mapFeatureId),
      'practiceKey': serializer.toJson<String>(practiceKey),
    };
  }

  FeaturePractice copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? mapFeatureId,
    String? practiceKey,
  }) => FeaturePractice(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    mapFeatureId: mapFeatureId ?? this.mapFeatureId,
    practiceKey: practiceKey ?? this.practiceKey,
  );
  FeaturePractice copyWithCompanion(FeaturePracticesCompanion data) {
    return FeaturePractice(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      mapFeatureId: data.mapFeatureId.present
          ? data.mapFeatureId.value
          : this.mapFeatureId,
      practiceKey: data.practiceKey.present
          ? data.practiceKey.value
          : this.practiceKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FeaturePractice(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('practiceKey: $practiceKey')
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
    mapFeatureId,
    practiceKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FeaturePractice &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.mapFeatureId == this.mapFeatureId &&
          other.practiceKey == this.practiceKey);
}

class FeaturePracticesCompanion extends UpdateCompanion<FeaturePractice> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> mapFeatureId;
  final Value<String> practiceKey;
  final Value<int> rowid;
  const FeaturePracticesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.mapFeatureId = const Value.absent(),
    this.practiceKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FeaturePracticesCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String mapFeatureId,
    required String practiceKey,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       mapFeatureId = Value(mapFeatureId),
       practiceKey = Value(practiceKey);
  static Insertable<FeaturePractice> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? mapFeatureId,
    Expression<String>? practiceKey,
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
      if (mapFeatureId != null) 'map_feature_id': mapFeatureId,
      if (practiceKey != null) 'practice_key': practiceKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FeaturePracticesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? mapFeatureId,
    Value<String>? practiceKey,
    Value<int>? rowid,
  }) {
    return FeaturePracticesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      mapFeatureId: mapFeatureId ?? this.mapFeatureId,
      practiceKey: practiceKey ?? this.practiceKey,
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
    if (mapFeatureId.present) {
      map['map_feature_id'] = Variable<String>(mapFeatureId.value);
    }
    if (practiceKey.present) {
      map['practice_key'] = Variable<String>(practiceKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FeaturePracticesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('practiceKey: $practiceKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NestBoxChecksTable extends NestBoxChecks
    with TableInfo<$NestBoxChecksTable, NestBoxCheckRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NestBoxChecksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _entryFeatureIdMeta = const VerificationMeta(
    'entryFeatureId',
  );
  @override
  late final GeneratedColumn<String> entryFeatureId = GeneratedColumn<String>(
    'entry_feature_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entry_features (id)',
    ),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speciesKeyMeta = const VerificationMeta(
    'speciesKey',
  );
  @override
  late final GeneratedColumn<String> speciesKey = GeneratedColumn<String>(
    'species_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adultsMeta = const VerificationMeta('adults');
  @override
  late final GeneratedColumn<int> adults = GeneratedColumn<int>(
    'adults',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eggsMeta = const VerificationMeta('eggs');
  @override
  late final GeneratedColumn<int> eggs = GeneratedColumn<int>(
    'eggs',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _youngMeta = const VerificationMeta('young');
  @override
  late final GeneratedColumn<int> young = GeneratedColumn<int>(
    'young',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actionsMeta = const VerificationMeta(
    'actions',
  );
  @override
  late final GeneratedColumn<String> actions = GeneratedColumn<String>(
    'actions',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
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
    entryFeatureId,
    status,
    speciesKey,
    adults,
    eggs,
    young,
    actions,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nest_box_checks';
  @override
  VerificationContext validateIntegrity(
    Insertable<NestBoxCheckRow> instance, {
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
    if (data.containsKey('entry_feature_id')) {
      context.handle(
        _entryFeatureIdMeta,
        entryFeatureId.isAcceptableOrUnknown(
          data['entry_feature_id']!,
          _entryFeatureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_entryFeatureIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('species_key')) {
      context.handle(
        _speciesKeyMeta,
        speciesKey.isAcceptableOrUnknown(data['species_key']!, _speciesKeyMeta),
      );
    }
    if (data.containsKey('adults')) {
      context.handle(
        _adultsMeta,
        adults.isAcceptableOrUnknown(data['adults']!, _adultsMeta),
      );
    }
    if (data.containsKey('eggs')) {
      context.handle(
        _eggsMeta,
        eggs.isAcceptableOrUnknown(data['eggs']!, _eggsMeta),
      );
    }
    if (data.containsKey('young')) {
      context.handle(
        _youngMeta,
        young.isAcceptableOrUnknown(data['young']!, _youngMeta),
      );
    }
    if (data.containsKey('actions')) {
      context.handle(
        _actionsMeta,
        actions.isAcceptableOrUnknown(data['actions']!, _actionsMeta),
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
  NestBoxCheckRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NestBoxCheckRow(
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
      entryFeatureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_feature_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      speciesKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}species_key'],
      ),
      adults: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}adults'],
      ),
      eggs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}eggs'],
      ),
      young: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}young'],
      ),
      actions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actions'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $NestBoxChecksTable createAlias(String alias) {
    return $NestBoxChecksTable(attachedDatabase, alias);
  }
}

class NestBoxCheckRow extends DataClass implements Insertable<NestBoxCheckRow> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;

  /// The link's property (D14).
  final String propertyId;
  final String entryFeatureId;

  /// What is in the box, never blank.
  final String status;

  /// A catalog or custom species key (D59); null for "Not sure" and an
  /// empty box.
  final String? speciesKey;
  final int? adults;
  final int? eggs;
  final int? young;

  /// What was done at the box: a JSON list of words, `[]` with none.
  final String actions;
  final String? notes;
  const NestBoxCheckRow({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.entryFeatureId,
    required this.status,
    this.speciesKey,
    this.adults,
    this.eggs,
    this.young,
    required this.actions,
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
    map['entry_feature_id'] = Variable<String>(entryFeatureId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || speciesKey != null) {
      map['species_key'] = Variable<String>(speciesKey);
    }
    if (!nullToAbsent || adults != null) {
      map['adults'] = Variable<int>(adults);
    }
    if (!nullToAbsent || eggs != null) {
      map['eggs'] = Variable<int>(eggs);
    }
    if (!nullToAbsent || young != null) {
      map['young'] = Variable<int>(young);
    }
    map['actions'] = Variable<String>(actions);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  NestBoxChecksCompanion toCompanion(bool nullToAbsent) {
    return NestBoxChecksCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      entryFeatureId: Value(entryFeatureId),
      status: Value(status),
      speciesKey: speciesKey == null && nullToAbsent
          ? const Value.absent()
          : Value(speciesKey),
      adults: adults == null && nullToAbsent
          ? const Value.absent()
          : Value(adults),
      eggs: eggs == null && nullToAbsent ? const Value.absent() : Value(eggs),
      young: young == null && nullToAbsent
          ? const Value.absent()
          : Value(young),
      actions: Value(actions),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory NestBoxCheckRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NestBoxCheckRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      entryFeatureId: serializer.fromJson<String>(json['entryFeatureId']),
      status: serializer.fromJson<String>(json['status']),
      speciesKey: serializer.fromJson<String?>(json['speciesKey']),
      adults: serializer.fromJson<int?>(json['adults']),
      eggs: serializer.fromJson<int?>(json['eggs']),
      young: serializer.fromJson<int?>(json['young']),
      actions: serializer.fromJson<String>(json['actions']),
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
      'entryFeatureId': serializer.toJson<String>(entryFeatureId),
      'status': serializer.toJson<String>(status),
      'speciesKey': serializer.toJson<String?>(speciesKey),
      'adults': serializer.toJson<int?>(adults),
      'eggs': serializer.toJson<int?>(eggs),
      'young': serializer.toJson<int?>(young),
      'actions': serializer.toJson<String>(actions),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  NestBoxCheckRow copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? entryFeatureId,
    String? status,
    Value<String?> speciesKey = const Value.absent(),
    Value<int?> adults = const Value.absent(),
    Value<int?> eggs = const Value.absent(),
    Value<int?> young = const Value.absent(),
    String? actions,
    Value<String?> notes = const Value.absent(),
  }) => NestBoxCheckRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    entryFeatureId: entryFeatureId ?? this.entryFeatureId,
    status: status ?? this.status,
    speciesKey: speciesKey.present ? speciesKey.value : this.speciesKey,
    adults: adults.present ? adults.value : this.adults,
    eggs: eggs.present ? eggs.value : this.eggs,
    young: young.present ? young.value : this.young,
    actions: actions ?? this.actions,
    notes: notes.present ? notes.value : this.notes,
  );
  NestBoxCheckRow copyWithCompanion(NestBoxChecksCompanion data) {
    return NestBoxCheckRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      entryFeatureId: data.entryFeatureId.present
          ? data.entryFeatureId.value
          : this.entryFeatureId,
      status: data.status.present ? data.status.value : this.status,
      speciesKey: data.speciesKey.present
          ? data.speciesKey.value
          : this.speciesKey,
      adults: data.adults.present ? data.adults.value : this.adults,
      eggs: data.eggs.present ? data.eggs.value : this.eggs,
      young: data.young.present ? data.young.value : this.young,
      actions: data.actions.present ? data.actions.value : this.actions,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NestBoxCheckRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('entryFeatureId: $entryFeatureId, ')
          ..write('status: $status, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('adults: $adults, ')
          ..write('eggs: $eggs, ')
          ..write('young: $young, ')
          ..write('actions: $actions, ')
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
    entryFeatureId,
    status,
    speciesKey,
    adults,
    eggs,
    young,
    actions,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NestBoxCheckRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.entryFeatureId == this.entryFeatureId &&
          other.status == this.status &&
          other.speciesKey == this.speciesKey &&
          other.adults == this.adults &&
          other.eggs == this.eggs &&
          other.young == this.young &&
          other.actions == this.actions &&
          other.notes == this.notes);
}

class NestBoxChecksCompanion extends UpdateCompanion<NestBoxCheckRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> entryFeatureId;
  final Value<String> status;
  final Value<String?> speciesKey;
  final Value<int?> adults;
  final Value<int?> eggs;
  final Value<int?> young;
  final Value<String> actions;
  final Value<String?> notes;
  final Value<int> rowid;
  const NestBoxChecksCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.entryFeatureId = const Value.absent(),
    this.status = const Value.absent(),
    this.speciesKey = const Value.absent(),
    this.adults = const Value.absent(),
    this.eggs = const Value.absent(),
    this.young = const Value.absent(),
    this.actions = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NestBoxChecksCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String entryFeatureId,
    required String status,
    this.speciesKey = const Value.absent(),
    this.adults = const Value.absent(),
    this.eggs = const Value.absent(),
    this.young = const Value.absent(),
    this.actions = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       entryFeatureId = Value(entryFeatureId),
       status = Value(status);
  static Insertable<NestBoxCheckRow> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? entryFeatureId,
    Expression<String>? status,
    Expression<String>? speciesKey,
    Expression<int>? adults,
    Expression<int>? eggs,
    Expression<int>? young,
    Expression<String>? actions,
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
      if (entryFeatureId != null) 'entry_feature_id': entryFeatureId,
      if (status != null) 'status': status,
      if (speciesKey != null) 'species_key': speciesKey,
      if (adults != null) 'adults': adults,
      if (eggs != null) 'eggs': eggs,
      if (young != null) 'young': young,
      if (actions != null) 'actions': actions,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NestBoxChecksCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? entryFeatureId,
    Value<String>? status,
    Value<String?>? speciesKey,
    Value<int?>? adults,
    Value<int?>? eggs,
    Value<int?>? young,
    Value<String>? actions,
    Value<String?>? notes,
    Value<int>? rowid,
  }) {
    return NestBoxChecksCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      entryFeatureId: entryFeatureId ?? this.entryFeatureId,
      status: status ?? this.status,
      speciesKey: speciesKey ?? this.speciesKey,
      adults: adults ?? this.adults,
      eggs: eggs ?? this.eggs,
      young: young ?? this.young,
      actions: actions ?? this.actions,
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
    if (entryFeatureId.present) {
      map['entry_feature_id'] = Variable<String>(entryFeatureId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (speciesKey.present) {
      map['species_key'] = Variable<String>(speciesKey.value);
    }
    if (adults.present) {
      map['adults'] = Variable<int>(adults.value);
    }
    if (eggs.present) {
      map['eggs'] = Variable<int>(eggs.value);
    }
    if (young.present) {
      map['young'] = Variable<int>(young.value);
    }
    if (actions.present) {
      map['actions'] = Variable<String>(actions.value);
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
    return (StringBuffer('NestBoxChecksCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('entryFeatureId: $entryFeatureId, ')
          ..write('status: $status, ')
          ..write('speciesKey: $speciesKey, ')
          ..write('adults: $adults, ')
          ..write('eggs: $eggs, ')
          ..write('young: $young, ')
          ..write('actions: $actions, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FeatureFactsTable extends FeatureFacts
    with TableInfo<$FeatureFactsTable, FeatureFactRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeatureFactsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _mapFeatureIdMeta = const VerificationMeta(
    'mapFeatureId',
  );
  @override
  late final GeneratedColumn<String> mapFeatureId = GeneratedColumn<String>(
    'map_feature_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES map_features (id)',
    ),
  );
  static const VerificationMeta _factKeyMeta = const VerificationMeta(
    'factKey',
  );
  @override
  late final GeneratedColumn<String> factKey = GeneratedColumn<String>(
    'fact_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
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
    mapFeatureId,
    factKey,
    value,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feature_facts';
  @override
  VerificationContext validateIntegrity(
    Insertable<FeatureFactRow> instance, {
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
    if (data.containsKey('map_feature_id')) {
      context.handle(
        _mapFeatureIdMeta,
        mapFeatureId.isAcceptableOrUnknown(
          data['map_feature_id']!,
          _mapFeatureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mapFeatureIdMeta);
    }
    if (data.containsKey('fact_key')) {
      context.handle(
        _factKeyMeta,
        factKey.isAcceptableOrUnknown(data['fact_key']!, _factKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_factKeyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FeatureFactRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FeatureFactRow(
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
      mapFeatureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_feature_id'],
      )!,
      factKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fact_key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $FeatureFactsTable createAlias(String alias) {
    return $FeatureFactsTable(attachedDatabase, alias);
  }
}

class FeatureFactRow extends DataClass implements Insertable<FeatureFactRow> {
  final String id;
  final DateTime createdAt;
  final String createdBy;
  final DateTime updatedAt;
  final String updatedBy;
  final DateTime? deletedAt;

  /// The feature's property (D14).
  final String propertyId;
  final String mapFeatureId;

  /// The fact's permanent key, `<set>.<fact>`. Never blank.
  final String factKey;
  final String? value;
  const FeatureFactRow({
    required this.id,
    required this.createdAt,
    required this.createdBy,
    required this.updatedAt,
    required this.updatedBy,
    this.deletedAt,
    required this.propertyId,
    required this.mapFeatureId,
    required this.factKey,
    this.value,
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
    map['map_feature_id'] = Variable<String>(mapFeatureId);
    map['fact_key'] = Variable<String>(factKey);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    return map;
  }

  FeatureFactsCompanion toCompanion(bool nullToAbsent) {
    return FeatureFactsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      createdBy: Value(createdBy),
      updatedAt: Value(updatedAt),
      updatedBy: Value(updatedBy),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      propertyId: Value(propertyId),
      mapFeatureId: Value(mapFeatureId),
      factKey: Value(factKey),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
    );
  }

  factory FeatureFactRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FeatureFactRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      updatedBy: serializer.fromJson<String>(json['updatedBy']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      propertyId: serializer.fromJson<String>(json['propertyId']),
      mapFeatureId: serializer.fromJson<String>(json['mapFeatureId']),
      factKey: serializer.fromJson<String>(json['factKey']),
      value: serializer.fromJson<String?>(json['value']),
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
      'mapFeatureId': serializer.toJson<String>(mapFeatureId),
      'factKey': serializer.toJson<String>(factKey),
      'value': serializer.toJson<String?>(value),
    };
  }

  FeatureFactRow copyWith({
    String? id,
    DateTime? createdAt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? propertyId,
    String? mapFeatureId,
    String? factKey,
    Value<String?> value = const Value.absent(),
  }) => FeatureFactRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    propertyId: propertyId ?? this.propertyId,
    mapFeatureId: mapFeatureId ?? this.mapFeatureId,
    factKey: factKey ?? this.factKey,
    value: value.present ? value.value : this.value,
  );
  FeatureFactRow copyWithCompanion(FeatureFactsCompanion data) {
    return FeatureFactRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      updatedBy: data.updatedBy.present ? data.updatedBy.value : this.updatedBy,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      propertyId: data.propertyId.present
          ? data.propertyId.value
          : this.propertyId,
      mapFeatureId: data.mapFeatureId.present
          ? data.mapFeatureId.value
          : this.mapFeatureId,
      factKey: data.factKey.present ? data.factKey.value : this.factKey,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FeatureFactRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('factKey: $factKey, ')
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
    propertyId,
    mapFeatureId,
    factKey,
    value,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FeatureFactRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.createdBy == this.createdBy &&
          other.updatedAt == this.updatedAt &&
          other.updatedBy == this.updatedBy &&
          other.deletedAt == this.deletedAt &&
          other.propertyId == this.propertyId &&
          other.mapFeatureId == this.mapFeatureId &&
          other.factKey == this.factKey &&
          other.value == this.value);
}

class FeatureFactsCompanion extends UpdateCompanion<FeatureFactRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String> createdBy;
  final Value<DateTime> updatedAt;
  final Value<String> updatedBy;
  final Value<DateTime?> deletedAt;
  final Value<String> propertyId;
  final Value<String> mapFeatureId;
  final Value<String> factKey;
  final Value<String?> value;
  final Value<int> rowid;
  const FeatureFactsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.updatedBy = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.propertyId = const Value.absent(),
    this.mapFeatureId = const Value.absent(),
    this.factKey = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FeatureFactsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required String createdBy,
    required DateTime updatedAt,
    required String updatedBy,
    this.deletedAt = const Value.absent(),
    required String propertyId,
    required String mapFeatureId,
    required String factKey,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       createdBy = Value(createdBy),
       updatedAt = Value(updatedAt),
       updatedBy = Value(updatedBy),
       propertyId = Value(propertyId),
       mapFeatureId = Value(mapFeatureId),
       factKey = Value(factKey);
  static Insertable<FeatureFactRow> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? createdBy,
    Expression<DateTime>? updatedAt,
    Expression<String>? updatedBy,
    Expression<DateTime>? deletedAt,
    Expression<String>? propertyId,
    Expression<String>? mapFeatureId,
    Expression<String>? factKey,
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
      if (propertyId != null) 'property_id': propertyId,
      if (mapFeatureId != null) 'map_feature_id': mapFeatureId,
      if (factKey != null) 'fact_key': factKey,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FeatureFactsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String>? createdBy,
    Value<DateTime>? updatedAt,
    Value<String>? updatedBy,
    Value<DateTime?>? deletedAt,
    Value<String>? propertyId,
    Value<String>? mapFeatureId,
    Value<String>? factKey,
    Value<String?>? value,
    Value<int>? rowid,
  }) {
    return FeatureFactsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      propertyId: propertyId ?? this.propertyId,
      mapFeatureId: mapFeatureId ?? this.mapFeatureId,
      factKey: factKey ?? this.factKey,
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
    if (propertyId.present) {
      map['property_id'] = Variable<String>(propertyId.value);
    }
    if (mapFeatureId.present) {
      map['map_feature_id'] = Variable<String>(mapFeatureId.value);
    }
    if (factKey.present) {
      map['fact_key'] = Variable<String>(factKey.value);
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
    return (StringBuffer('FeatureFactsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdBy: $createdBy, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('updatedBy: $updatedBy, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('propertyId: $propertyId, ')
          ..write('mapFeatureId: $mapFeatureId, ')
          ..write('factKey: $factKey, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final $PropertiesTable properties = $PropertiesTable(this);
  late final $PlanVersionsTable planVersions = $PlanVersionsTable(this);
  late final $LogEntriesTable logEntries = $LogEntriesTable(this);
  late final $DocumentsTable documents = $DocumentsTable(this);
  late final $PlannedPracticesTable plannedPractices = $PlannedPracticesTable(
    this,
  );
  late final $PracticeCompletionsTable practiceCompletions =
      $PracticeCompletionsTable(this);
  late final $LocalSettingsTable localSettings = $LocalSettingsTable(this);
  late final $PlanDocumentsTable planDocuments = $PlanDocumentsTable(this);
  late final $ChangesTable changes = $ChangesTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  late final $MapFeaturesTable mapFeatures = $MapFeaturesTable(this);
  late final $EntryFeaturesTable entryFeatures = $EntryFeaturesTable(this);
  late final $PhotosTable photos = $PhotosTable(this);
  late final $FileStatesTable fileStates = $FileStatesTable(this);
  late final $PropertyOwnersTable propertyOwners = $PropertyOwnersTable(this);
  late final $AppraisalAccountsTable appraisalAccounts =
      $AppraisalAccountsTable(this);
  late final $MapSymbolChoicesTable mapSymbolChoices = $MapSymbolChoicesTable(
    this,
  );
  late final $MapFeaturePlacementsTable mapFeaturePlacements =
      $MapFeaturePlacementsTable(this);
  late final $PropertyBoundariesTable propertyBoundaries =
      $PropertyBoundariesTable(this);
  late final $ReportAnswersTable reportAnswers = $ReportAnswersTable(this);
  late final $ReportsTable reports = $ReportsTable(this);
  late final $CensusSurveysTable censusSurveys = $CensusSurveysTable(this);
  late final $CensusCountsTable censusCounts = $CensusCountsTable(this);
  late final $HarvestRecordsTable harvestRecords = $HarvestRecordsTable(this);
  late final $RouteVisibilityTable routeVisibility = $RouteVisibilityTable(
    this,
  );
  late final $PropertySpeciesTable propertySpecies = $PropertySpeciesTable(
    this,
  );
  late final $EntryDetailsTable entryDetails = $EntryDetailsTable(this);
  late final $FeaturePracticesTable featurePractices = $FeaturePracticesTable(
    this,
  );
  late final $NestBoxChecksTable nestBoxChecks = $NestBoxChecksTable(this);
  late final $FeatureFactsTable featureFacts = $FeatureFactsTable(this);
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
  late final Index changesDeviceSeq = Index(
    'changes_device_seq',
    'CREATE INDEX changes_device_seq ON changes (device_id, seq)',
  );
  late final Index mapFeaturesProperty = Index(
    'map_features_property',
    'CREATE INDEX map_features_property ON map_features (property_id)',
  );
  late final Index entryFeaturesEntry = Index(
    'entry_features_entry',
    'CREATE INDEX entry_features_entry ON entry_features (log_entry_id)',
  );
  late final Index entryFeaturesFeature = Index(
    'entry_features_feature',
    'CREATE INDEX entry_features_feature ON entry_features (map_feature_id)',
  );
  late final Index photosEntryPosition = Index(
    'photos_entry_position',
    'CREATE INDEX photos_entry_position ON photos (log_entry_id, position)',
  );
  late final Index photosFeaturePosition = Index(
    'photos_feature_position',
    'CREATE INDEX photos_feature_position ON photos (map_feature_id, position)',
  );
  late final Index photosProperty = Index(
    'photos_property',
    'CREATE INDEX photos_property ON photos (property_id)',
  );
  late final Index propertyOwnersProperty = Index(
    'property_owners_property',
    'CREATE INDEX property_owners_property ON property_owners (property_id)',
  );
  late final Index appraisalAccountsProperty = Index(
    'appraisal_accounts_property',
    'CREATE INDEX appraisal_accounts_property ON appraisal_accounts (property_id)',
  );
  late final Index mapSymbolChoicesProperty = Index(
    'map_symbol_choices_property',
    'CREATE INDEX map_symbol_choices_property ON map_symbol_choices (property_id)',
  );
  late final Index mapFeaturePlacementsProperty = Index(
    'map_feature_placements_property',
    'CREATE INDEX map_feature_placements_property ON map_feature_placements (property_id)',
  );
  late final Index mapFeaturePlacementsFeature = Index(
    'map_feature_placements_feature',
    'CREATE INDEX map_feature_placements_feature ON map_feature_placements (map_feature_id)',
  );
  late final Index propertyBoundariesProperty = Index(
    'property_boundaries_property',
    'CREATE INDEX property_boundaries_property ON property_boundaries (property_id)',
  );
  late final Index reportAnswersPropertyYear = Index(
    'report_answers_property_year',
    'CREATE INDEX report_answers_property_year ON report_answers (property_id, year)',
  );
  late final Index reportsPropertyYear = Index(
    'reports_property_year',
    'CREATE INDEX reports_property_year ON reports (property_id, year)',
  );
  late final Index censusSurveysEntry = Index(
    'census_surveys_entry',
    'CREATE INDEX census_surveys_entry ON census_surveys (log_entry_id)',
  );
  late final Index censusSurveysProperty = Index(
    'census_surveys_property',
    'CREATE INDEX census_surveys_property ON census_surveys (property_id)',
  );
  late final Index censusCountsSurvey = Index(
    'census_counts_survey',
    'CREATE INDEX census_counts_survey ON census_counts (survey_id)',
  );
  late final Index harvestRecordsEntry = Index(
    'harvest_records_entry',
    'CREATE INDEX harvest_records_entry ON harvest_records (log_entry_id)',
  );
  late final Index harvestRecordsProperty = Index(
    'harvest_records_property',
    'CREATE INDEX harvest_records_property ON harvest_records (property_id)',
  );
  late final Index routeVisibilityFeature = Index(
    'route_visibility_feature',
    'CREATE INDEX route_visibility_feature ON route_visibility (map_feature_id)',
  );
  late final Index propertySpeciesProperty = Index(
    'property_species_property',
    'CREATE INDEX property_species_property ON property_species (property_id)',
  );
  late final Index entryDetailsEntry = Index(
    'entry_details_entry',
    'CREATE INDEX entry_details_entry ON entry_details (log_entry_id)',
  );
  late final Index entryDetailsProperty = Index(
    'entry_details_property',
    'CREATE INDEX entry_details_property ON entry_details (property_id)',
  );
  late final Index featurePracticesProperty = Index(
    'feature_practices_property',
    'CREATE INDEX feature_practices_property ON feature_practices (property_id)',
  );
  late final Index featurePracticesFeature = Index(
    'feature_practices_feature',
    'CREATE INDEX feature_practices_feature ON feature_practices (map_feature_id)',
  );
  late final Index nestBoxChecksLink = Index(
    'nest_box_checks_link',
    'CREATE INDEX nest_box_checks_link ON nest_box_checks (entry_feature_id)',
  );
  late final Index nestBoxChecksProperty = Index(
    'nest_box_checks_property',
    'CREATE INDEX nest_box_checks_property ON nest_box_checks (property_id)',
  );
  late final Index featureFactsFeature = Index(
    'feature_facts_feature',
    'CREATE INDEX feature_facts_feature ON feature_facts (map_feature_id)',
  );
  late final Index featureFactsProperty = Index(
    'feature_facts_property',
    'CREATE INDEX feature_facts_property ON feature_facts (property_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    properties,
    planVersions,
    logEntries,
    documents,
    plannedPractices,
    practiceCompletions,
    localSettings,
    planDocuments,
    changes,
    reminders,
    mapFeatures,
    entryFeatures,
    photos,
    fileStates,
    propertyOwners,
    appraisalAccounts,
    mapSymbolChoices,
    mapFeaturePlacements,
    propertyBoundaries,
    reportAnswers,
    reports,
    censusSurveys,
    censusCounts,
    harvestRecords,
    routeVisibility,
    propertySpecies,
    entryDetails,
    featurePractices,
    nestBoxChecks,
    featureFacts,
    logEntriesPropertyStart,
    planDocumentsVersionPosition,
    changesTableRow,
    changesDeviceSeq,
    mapFeaturesProperty,
    entryFeaturesEntry,
    entryFeaturesFeature,
    photosEntryPosition,
    photosFeaturePosition,
    photosProperty,
    propertyOwnersProperty,
    appraisalAccountsProperty,
    mapSymbolChoicesProperty,
    mapFeaturePlacementsProperty,
    mapFeaturePlacementsFeature,
    propertyBoundariesProperty,
    reportAnswersPropertyYear,
    reportsPropertyYear,
    censusSurveysEntry,
    censusSurveysProperty,
    censusCountsSurvey,
    harvestRecordsEntry,
    harvestRecordsProperty,
    routeVisibilityFeature,
    propertySpeciesProperty,
    entryDetailsEntry,
    entryDetailsProperty,
    featurePracticesProperty,
    featurePracticesFeature,
    nestBoxChecksLink,
    nestBoxChecksProperty,
    featureFactsFeature,
    featureFactsProperty,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}
