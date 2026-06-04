import 'dart:math';

class MinterService {
  static final MinterService _instance = MinterService._internal();
  factory MinterService() => _instance;
  MinterService._internal();

  // ─── Multi-Country Telco Prefix Registry ─────────────────────────────────
  final Map<String, Map<String, dynamic>> _countryRegistry = {
    'Nigeria': {
      'code': '+234',
      'telcos': {
        'MTN': ['0803', '0806', '0810', '0813', '0814', '0816', '0903', '0906', '0913', '0916'],
        'Airtel': ['0802', '0808', '0812', '0701', '0708', '0901', '0902', '0904', '0907', '0912'],
        'Glo': ['0805', '0807', '0811', '0815', '0705', '0905', '0915'],
        '9mobile': ['0809', '0817', '0818', '0908', '0909'],
      },
      'suffix_length': 7,
      'strip_leading_zero': true,
    },
    'United States': {
      'code': '+1',
      'telcos': {
        'AT&T': ['404', '415', '212', '310'],
        'Verizon': ['201', '302', '312', '646'],
        'T-Mobile': ['206', '305', '702', '808'],
      },
      'suffix_length': 7,
      'strip_leading_zero': false,
    },
    'United Kingdom': {
      'code': '+44',
      'telcos': {
        'EE': ['077', '078', '079'],
        'O2': ['073', '074', '075'],
        'Vodafone': ['074', '077'],
      },
      'suffix_length': 7,
      'strip_leading_zero': true,
    },
    'India': {
      'code': '+91',
      'telcos': {
        'Jio': ['70', '79', '89', '99'],
        'Airtel': ['98', '99', '97'],
        'Vi': ['98', '97', '96'],
      },
      'suffix_length': 8,
      'strip_leading_zero': false,
    },
    'South Africa': {
      'code': '+27',
      'telcos': {
        'Vodacom': ['082', '072', '076'],
        'MTN': ['083', '073', '078'],
        'Cell C': ['084', '074'],
      },
      'suffix_length': 7,
      'strip_leading_zero': true,
    },
    'Kenya': {
      'code': '+254',
      'telcos': {
        'Safaricom': ['070', '071', '072', '079'],
        'Airtel': ['073', '078'],
      },
      'suffix_length': 7,
      'strip_leading_zero': true,
    },
    'Australia': {
      'code': '+61',
      'telcos': {
        'Telstra': ['040', '041'],
        'Optus': ['042', '043'],
        'Vodafone': ['041', '045'],
      },
      'suffix_length': 6,
      'strip_leading_zero': true,
    },
  };

  Map<String, Map<String, dynamic>> get countryRegistry => _countryRegistry;

  List<String> getAvailableCountries() => _countryRegistry.keys.toList();
  
  Map<String, List<String>> getTelcosForCountry(String country) {
    return _countryRegistry[country]?['telcos'] ?? {};
  }

  /// Generates random phone numbers across a specific prefix or all prefixes.
  List<String> mintNumbers({
    required String country,
    required String telco,
    String? prefix, // If null, generate across all prefixes
    required int count,
  }) {
    final List<String> results = [];
    final random = Random();
    
    final countryData = _countryRegistry[country];
    if (countryData == null) return results;

    final String countryCode = countryData['code'];
    final int suffixLen = countryData['suffix_length'];
    final bool stripZero = countryData['strip_leading_zero'];
    final List<String> availablePrefixes = (countryData['telcos'][telco] as List<String>);
    
    final List<String> targetPrefixes = prefix == 'ALL' || prefix == null 
        ? availablePrefixes 
        : [prefix];

    if (targetPrefixes.isEmpty) return results;

    for (int i = 0; i < count; i++) {
      // Pick a random prefix if generating across all
      String selPrefix = targetPrefixes[random.nextInt(targetPrefixes.length)];
      final cleanPrefix = (stripZero && selPrefix.startsWith('0')) ? selPrefix.substring(1) : selPrefix;

      String suffix = '';
      for (int j = 0; j < suffixLen; j++) {
        suffix += random.nextInt(10).toString();
      }
      results.add('$countryCode$cleanPrefix$suffix');
    }

    return results;
  }

  /// Scraper Placeholder: Extract Map/Web data.
  Future<List<Map<String, String>>> scrapeLeads(String keyword, String location) async {
    await Future.delayed(const Duration(seconds: 2));
    return [
      {'name': 'Business Lead A', 'phone': '+2348030000001'},
    ];
  }
}
