/// Country calling codes and national trunk prefixes by ISO 3166 region, for
/// BR-CONTACT-04. Deliberately small and dependency-free (no libphonenumber):
/// it covers turning a national number into E.164, not validating it. A
/// region missing here leaves national numbers un-normalized.
///
/// `trunk` is the prefix dialled before a national number and dropped in
/// international format (`0` in the UK, `8` in Russia, `1` in NANP); null
/// where the leading digit belongs to the number (Greece, Italy, Spain…).
const phoneRegions = <String, ({String code, String? trunk})>{
  // Europe
  'GR': (code: '30', trunk: null),
  'CY': (code: '357', trunk: null),
  'IT': (code: '39', trunk: null),
  'ES': (code: '34', trunk: null),
  'PT': (code: '351', trunk: null),
  'FR': (code: '33', trunk: '0'),
  'DE': (code: '49', trunk: '0'),
  'AT': (code: '43', trunk: '0'),
  'CH': (code: '41', trunk: '0'),
  'NL': (code: '31', trunk: '0'),
  'BE': (code: '32', trunk: '0'),
  'LU': (code: '352', trunk: null),
  'GB': (code: '44', trunk: '0'),
  'IE': (code: '353', trunk: '0'),
  'DK': (code: '45', trunk: null),
  'NO': (code: '47', trunk: null),
  'SE': (code: '46', trunk: '0'),
  'FI': (code: '358', trunk: '0'),
  'IS': (code: '354', trunk: null),
  'PL': (code: '48', trunk: null),
  'CZ': (code: '420', trunk: null),
  'SK': (code: '421', trunk: '0'),
  'HU': (code: '36', trunk: '06'),
  'RO': (code: '40', trunk: '0'),
  'BG': (code: '359', trunk: '0'),
  'HR': (code: '385', trunk: '0'),
  'SI': (code: '386', trunk: '0'),
  'RS': (code: '381', trunk: '0'),
  'AL': (code: '355', trunk: '0'),
  'MK': (code: '389', trunk: '0'),
  'MT': (code: '356', trunk: null),
  'EE': (code: '372', trunk: null),
  'LV': (code: '371', trunk: null),
  'LT': (code: '370', trunk: '8'),
  'UA': (code: '380', trunk: '0'),
  'RU': (code: '7', trunk: '8'),
  'TR': (code: '90', trunk: '0'),
  // Americas (NANP shares +1 and trunk 1)
  'US': (code: '1', trunk: '1'),
  'CA': (code: '1', trunk: '1'),
  'MX': (code: '52', trunk: null),
  'BR': (code: '55', trunk: '0'),
  'AR': (code: '54', trunk: '0'),
  'CL': (code: '56', trunk: null),
  'CO': (code: '57', trunk: null),
  // Middle East, Africa
  'IL': (code: '972', trunk: '0'),
  'AE': (code: '971', trunk: '0'),
  'SA': (code: '966', trunk: '0'),
  'EG': (code: '20', trunk: '0'),
  'ZA': (code: '27', trunk: '0'),
  'NG': (code: '234', trunk: '0'),
  'MA': (code: '212', trunk: '0'),
  // Asia, Oceania
  'IN': (code: '91', trunk: '0'),
  'CN': (code: '86', trunk: '0'),
  'JP': (code: '81', trunk: '0'),
  'KR': (code: '82', trunk: '0'),
  'SG': (code: '65', trunk: null),
  'PH': (code: '63', trunk: '0'),
  'TH': (code: '66', trunk: '0'),
  'ID': (code: '62', trunk: '0'),
  'AU': (code: '61', trunk: '0'),
  'NZ': (code: '64', trunk: '0'),
};

/// Regions that dial `011` (not `00`) for international calls.
const nanpRegions = {'US', 'CA'};
