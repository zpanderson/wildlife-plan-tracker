"""What the PWD-885's fields are called and what each fills (S14-1;
plan-reading design 3 and 6.3). Written by hand from the form.

- `HAND` names the fields outside Part VIII, by their number among the Word
  file's 556: Parts I to VII, Part IX, the certification and the preparer.
- Part VIII is the PWD-888's Part IV with the same items, boxes and blanks
  in the same order (`measure_pwd885.py` holds each to it), so its keys and
  labels are `pwd_888.json`'s (D97). `AMOUNTS`, `DATES` and `NARROWED` say
  what its blanks mean.

A target is one of:

- `fill`: the app's fields the answer goes in, as table.column, with
  `option`, the value a tick stands for;
- `beside`: a practice's words, shown beside its `dates`, as its `notes`
  or as other `words`, and filling nothing.

A field with no target fills nothing: the app has no field for it.
"""

# Part VIII's field n is the PWD-888's field n - 74.
PART8_OFFSET = 74
PART8 = (101, 543)

PARTS = [
    ('part1', 'Part I. Owner Information'),
    ('part2', 'Part II. Property Description'),
    ('part3', 'III. Species targeted for management.'),
    ('part4', 'Part IV. Management Plan Goals and Objectives'),
    ('part5', 'Part V. Qualifying Wildlife Management Activities'),
    ('part6', 'Part VI. White tail Deer and Mule Deer Population Management'),
    ('part7', 'Part VII. Wildlife Management Association Membership'),
    ('part8', 'Part VIII. Wildlife Management Activities'),
    ('part8.habitat', '1. HABITAT CONTROL'),
    ('part8.erosion', '2. EROSION CONTROL'),
    ('part8.predator', '3. PREDATOR CONTROL'),
    ('part8.water', '4. SUPPLEMENTAL WATER'),
    ('part8.food', '5. PROVIDING SUPPLEMENTAL FOOD'),
    ('part8.shelter', '6. PROVIDING SUPPLEMENTAL SHELTER'),
    ('part8.census', '7. CENSUS'),
    ('part9', 'IX. Additional Supporting Information. (Optional)'),
    ('certification',
     'I certify that the above information provided by me in this '
     'application is to the best of my knowledge and belief, true and '
     'complete.'),
    ('preparer',
     'This area for use only if the wildlife management plan was prepared '
     'for the above landowner for a fee by a wildlife professional or '
     'consultant. *'),
]


def fill(*fields, **more):
    return dict(fill=list(fields), **more)


def _species(name):
    return fill('plan.targetSpecies', option=name)


def _activity(name):
    return fill('plan.activities', option=name)


FENCE = 'Is Acreage under high fence:'
HABITAT = 'Habitat Types and Amounts of Acres:'
HUNTING = 'Is hunting to be a part of this wildlife management plan?'
HUNT_TYPE = 'If YES, type of hunting:'
HARVEST = 'List deer harvest for past three seasons:'
GOALS = 'Population Management Goals:'
MANAGEMENT = ('Are you a member of a wildlife management association '
              '(co-op)?')
PROPERTY = 'Are you a member of a wildlife property association?'

# n: (part, key within it, label as printed, what it is printed under,
# target). The one-point fields have no row: they print nothing and take no
# answer (`measure_pwd885.py` names them by the wording before them).
HAND = {
    1: ('part1', 'year', 'Wildlife Management Plan for the Year(s)', None,
        fill('plan.startYear', 'plan.endYear')),
    2: ('part1', 'account_number', 'Account Number:', None,
        fill('account.accountNumber')),
    4: ('part1', 'owner_name', 'Owner’s Name:', None, fill('owner.name')),
    5: ('part1', 'mailing_address', 'Current mailing address:', None,
        fill('owner.mailingStreet')),
    6: ('part1', 'city_state_zip',
        'City, town, post office, state and zip code:', None,
        fill('owner.mailingCity', 'owner.mailingState', 'owner.mailingZip')),
    7: ('part1', 'phone', 'Phone number:', None, fill('owner.phone')),
    8: ('part1', 'tract_name', 'Tract Name:', None, fill('property.name')),
    9: ('part1', 'majority_county', 'Majority County:', None,
        fill('property.county')),
    10: ('part1', 'additional_counties', 'Additional Counties (if any):',
         None, fill('property.additionalCounties')),
    12: ('part2', 'legal_description', 'Legal Description of Property:',
         None, fill('property.legalDescription')),
    13: ('part2', 'location',
         'Location of Property (distance and direction from nearest town; '
         'specify highway/road numbers):', None,
         fill('property.locationDescription')),
    14: ('part2', 'high_fence.yes', 'Yes', FENCE,
         fill('property.highFence', option='yes')),
    15: ('part2', 'high_fence.no', 'No', FENCE,
         fill('property.highFence', option='no')),
    16: ('part2', 'high_fence.partial', 'Partial: (Describe)', FENCE,
         fill('property.highFence', option='partial')),
    17: ('part2', 'high_fence.partial.describe', 'Partial: (Describe)',
         FENCE, fill('property.highFenceNote')),
    18: ('part2', 'total_acreage', 'Total Acreage:', None,
         fill('property.totalAcres')),
    19: ('part2', 'ecoregion', 'Ecoregion', None,
         fill('property.ecoregion')),
    22: ('part2', 'cropland', 'Cropland', HABITAT, None),
    23: ('part2', 'cropland.acres', 'Cropland', HABITAT, None),
    24: ('part2', 'bottomland', 'Bottomland/Riparian', HABITAT, None),
    25: ('part2', 'bottomland.acres', 'Bottomland/Riparian', HABITAT, None),
    26: ('part2', 'wetlands', 'wetlands', HABITAT, None),
    27: ('part2', 'wetlands.acres', 'wetlands', HABITAT, None),
    28: ('part2', 'non_native_pasture', 'Non-native Pasture', HABITAT, None),
    29: ('part2', 'non_native_pasture.acres', 'Non-native Pasture', HABITAT,
         None),
    30: ('part2', 'native_pasture', 'Native Pasture/Grassland', HABITAT,
         None),
    31: ('part2', 'native_pasture.acres', 'Native Pasture/Grassland',
         HABITAT, None),
    32: ('part2', 'timberlands', 'timberlands', HABITAT, None),
    33: ('part2', 'timberlands.acres', 'timberlands', HABITAT, None),
    34: ('part2', 'native_range', 'Native Range/Brush', HABITAT, None),
    35: ('part2', 'native_range.acres', 'Native Range/Brush', HABITAT, None),
    36: ('part2', 'other_habitat', 'Other (describe)', HABITAT, None),
    37: ('part2', 'other_habitat.describe', 'Other (describe)', HABITAT,
         None),
    39: ('part3', 'deer', 'Deer', None, _species('Deer')),
    40: ('part3', 'turkey', 'turkey', None, _species('Turkey')),
    41: ('part3', 'quail', 'quail', None, _species('Quail')),
    42: ('part3', 'songbirds', 'songbirds', None, _species('Songbirds')),
    43: ('part3', 'waterfowl', 'waterfowl', None, _species('Waterfowl')),
    44: ('part3', 'doves', 'doves', None, _species('Doves')),
    45: ('part3', 'bats', 'bats', None, _species('Bats')),
    # A list's own box fills nothing: what is listed is what is filled.
    46: ('part3', 'neotropical_songbirds', 'Neotropical songbirds (List)',
         None, None),
    47: ('part3', 'neotropical_songbirds.list',
         'Neotropical songbirds (List)', None, fill('plan.targetSpecies')),
    48: ('part3', 'reptiles', 'Reptiles (list)', None, None),
    49: ('part3', 'reptiles.list', 'Reptiles (list)', None,
         fill('plan.targetSpecies')),
    50: ('part3', 'amphibians', 'Amphibians (list)', None, None),
    51: ('part3', 'amphibians.list', 'Amphibians (list)', None,
         fill('plan.targetSpecies')),
    52: ('part3', 'small_mammals', 'Small mammals (list)', None, None),
    53: ('part3', 'small_mammals.list', 'Small mammals (list)', None,
         fill('plan.targetSpecies')),
    54: ('part3', 'insects', 'Insects (list)', None, None),
    55: ('part3', 'insects.list', 'Insects (list)', None,
         fill('plan.targetSpecies')),
    56: ('part3', 'species_of_concern',
         'Identified species of concern (List)', None, None),
    57: ('part3', 'species_of_concern.list',
         'Identified species of concern (List)', None,
         fill('plan.targetSpecies')),
    58: ('part3', 'other_species', 'Other (List)', None, None),
    59: ('part3', 'other_species.list', 'Other (List)', None,
         fill('plan.targetSpecies')),
    61: ('part4', 'goals',
         'Describe the wildlife management goals (what you want the property '
         'to look like, or want to be able to do with it) and objectives '
         '(how you intend to achieve these goals) for this piece of '
         'property.', None, None),
    64: ('part5', 'habitat_control', 'Habitat control', None,
         _activity('habitatControl')),
    65: ('part5', 'supplemental_water',
         'Provide supplemental supplies of water', None,
         _activity('supplementalWater')),
    66: ('part5', 'erosion_control', 'Erosion control', None,
         _activity('erosionControl')),
    67: ('part5', 'supplemental_food',
         'Provide supplemental supplies of food', None,
         _activity('supplementalFood')),
    68: ('part5', 'predator_control', 'Predator control', None,
         _activity('predatorControl')),
    69: ('part5', 'supplemental_shelter', 'Provide shelters', None,
         _activity('supplementalShelter')),
    70: ('part5', 'census', 'Making census counts to determine population.',
         None, _activity('census')),
    71: ('part6', 'hunting.yes', 'Yes', HUNTING, None),
    72: ('part6', 'hunting.no', 'No', HUNTING, None),
    73: ('part6', 'hunting_type.lease', 'Lease hunting', HUNT_TYPE, None),
    74: ('part6', 'hunting_type.family', 'Family/guests only', HUNT_TYPE,
         None),
    75: ('part6', 'hunting_type.both', 'Both', HUNT_TYPE, None),
    77: ('part6', 'harvest_1.year', 'Year:', HARVEST, None),
    78: ('part6', 'harvest_1.bucks', 'Bucks:', HARVEST, None),
    79: ('part6', 'harvest_1.does', 'Does:', HARVEST, None),
    80: ('part6', 'harvest_2.year', 'Year:', HARVEST, None),
    81: ('part6', 'harvest_2.bucks', 'Bucks:', HARVEST, None),
    82: ('part6', 'harvest_2.does', 'Does:', HARVEST, None),
    83: ('part6', 'harvest_3.year', 'Year:', HARVEST, None),
    84: ('part6', 'harvest_3.bucks', 'Bucks:', HARVEST, None),
    85: ('part6', 'harvest_3.does', 'Does:', HARVEST, None),
    87: ('part6', 'target_density',
         'Target Density for Pre-season Deer Population (fall density)',
         GOALS, None),
    88: ('part6', 'target_sex_ratio', 'Target Sex Ratio (does/buck):', GOALS,
         None),
    89: ('part6', 'target_production', 'Target Production (fawns/doe):',
         GOALS, None),
    90: ('part6', 'other_goals',
         'Other (may be age, weight, antler measurements, browse '
         'conditions, etc.', GOALS, None),
    91: ('part6', 'harvest_strategy',
         'Deer Harvest Strategy (numbers, types of deer to be harvested to '
         'achieve goals):', None, None),
    93: ('part7', 'management_association.yes', 'Yes', MANAGEMENT, None),
    94: ('part7', 'management_association.no', 'No', MANAGEMENT, None),
    95: ('part7', 'property_association.yes', 'Yes', PROPERTY, None),
    96: ('part7', 'property_association.no', 'No', PROPERTY, None),
    97: ('part7', 'association_name',
         'Name of wildlife property co-op/association, if YES is checked.',
         None, None),
    547: ('certification', 'date', 'Date', None, None),
    551: ('preparer', 'date', 'Date', None, None),
    552: ('preparer', 'company', 'Company', None, fill('plan.preparer')),
    553: ('preparer', 'phone', 'Phone Number', None, None),
}

# The last field of each part outside Part VIII, for the one-point fields'
# part (a hand-named field says its own).
PART_ENDS = [(10, 'part1'), (37, 'part2'), (59, 'part3'), (61, 'part4'),
             (70, 'part5'), (91, 'part6'), (97, 'part7'), (99, 'part8'),
             (545, 'part9'), (548, 'certification'), (556, 'preparer')]

# Blanks beside no label on their line: the label printed over the blank
# (`under` it), or below the line that is signed on (`over` it).
UNDER = (13, 61, 90, 91, 108)
OVER = (547, 551, 552, 553)

# Part VIII's blanks that hold a practice's amount, in its catalog unit:
# item and field, unit, whether the form's own wording says that unit, and
# the item's practices the amount is for when it isn't all of them. An
# item's amounts add up (two lengths of changed fence, ten kinds of
# watering facility, two kinds of box).
#
# Left out because the number isn't the practice's amount: a pond's surface
# acres, yards and dam length (ponds are counted), a gully's acres in all
# (the annual ones are filled), acres mowed (part of the acres treated),
# raptor poles (boxes are counted), brush piles and snags per acre, a
# spotlight route's length and the number of stands (counts are counted).
AMOUNTS = {
    'habitat.prescribed_burning.acres': ('acres', True, None),
    'habitat.range_enhancement.acres': ('acres', True, None),
    'habitat.brush_management.acres': ('acres', True, None),
    'habitat.fence_modification.replace_sections.miles': (
        'miles', True, None),
    'habitat.fence_modification.replace_entire.miles': ('miles', True, None),
    'erosion.gully_shaping.acres_annually': ('acres', True, None),
    'food.food_plots.size': ('acres', False, None),
    'food.feeders_minerals.feeders': ('each', True, None),
    'shelter.nest_boxes.cavity.number': ('each', True, None),
    'shelter.nest_boxes.bat_boxes.number': ('each', True, None),
    'shelter.fence_line.length': ('miles', False, None),
    'shelter.hay_meadow.acres': ('acres', True, None),
    'shelter.half_cutting.acreage': ('acres', True, None),
    'shelter.woody_plant.acreage': ('acres', False, None),
}
AMOUNTS.update({
    'water.watering_facilities.%s.number' % kind: (
        'each', True, ['troughs_and_drinkers'])
    for kind in ('pvc_pipe', 'drum', 'small_game_guzzler', 'pipe_dripper',
                 'plastic_container', 'bowl_trough', 'big_game_guzzler',
                 'umbrella_guzzler', 'flying_saucer_guzzler',
                 'ranch_specialties_guzzler')})

# Part VIII's fields that say when, besides the ones whose PWD-888 rule
# writes the work's dates.
DATES = {
    'habitat.riparian_management.deferment.season',
    'food.feeders_minerals.year_round.yes',
    'food.feeders_minerals.year_round.no',
    'food.feeders_minerals.when',
    'shelter.hay_meadow.deferred_mowing.period',
    'census.incidental.dates',
    'census.stand_counts.dates',
    'census.protected_species.method_dates',
    'census.nongame.method_dates',
}
DATE_RULES = {'workDate', 'workDates'}

# Part VIII's fields that speak for one of their item's practices. The app's
# one practice for "Miscellaneous Counts" is the camera survey, which only
# this one of its kinds of count is.
NARROWED = {
    'food.food_plots.cool_season': ['food_plots_cool_season'],
    'food.food_plots.cool_season.crops': ['food_plots_cool_season'],
    'food.food_plots.warm_season': ['food_plots_warm_season'],
    'food.food_plots.warm_season.crops': ['food_plots_warm_season'],
    'census.miscellaneous.remote_detection': ['camera_survey'],
}
