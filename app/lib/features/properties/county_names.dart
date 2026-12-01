import '../../core/catalog/county_directory.dart';
import '../../core/domain/property_input.dart';

/// "Burnet County" for [fips] when [directory] has it, else null.
String? countyNameIn(CountyDirectory? directory, String fips) =>
    directory?.byFips(fips)?.displayName;

/// "Burnet County", or "County 48999" for a code [directory] doesn't have
/// (or with no directory).
String countyDisplayName(CountyDirectory? directory, String fips) =>
    accountCountyName(fips, countyNameIn(directory, fips));
