abstract class MedicalOptions {
  MedicalOptions._();

  static const String none = 'none';

  static const String other = 'other';

  static const int otherMaxLength = 100;

  static const List<String> bloodTypes = <String>[
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  static const List<String> conditions = <String>[
    'diabetes',
    'hypertension',
    'cholesterol',
    'heart',
    'stroke',
    'asthma',
    'kidney',
    'thyroid',
    'arthritis',
    'osteoporosis',
    'dementia',
    'depression_anxiety',
    'cancer',
  ];

  static const List<String> medications = <String>[
    'penicillin',
    'sulfa',
    'cephalosporins',
    'quinolones',
    'aspirin',
    'nsaids',
    'opioids',
    'contrast_media',
    'anesthesia',
  ];

  static const List<String> foods = <String>[
    'milk',
    'eggs',
    'fish',
    'shellfish',
    'tree_nuts',
    'peanuts',
    'wheat',
    'soy',
    'sesame',
  ];

  static const List<String> contactRelations = <String>[
    'son',
    'daughter',
    'husband',
    'wife',
    other,
  ];

  static const int contactNameMaxLength = 50;

  static const int contactRelationMaxLength = 30;
}
