import '../models/ac_protocol.dart';

const _gree = [AcProtocol.gree, AcProtocol.greeYbofb];

/// Brands that the IRremoteESP8266 sources list for each protocol.
const acBrandProtocols = <String, List<AcProtocol>>{
  'Airwell': [AcProtocol.coolix],
  'Amana': _gree,
  'Beko': [AcProtocol.coolix],
  'Bosch': [AcProtocol.coolix],
  'Comfee': [AcProtocol.midea, AcProtocol.coolix],
  'Cooper & Hunter': _gree,
  'Daikin': [AcProtocol.daikin],
  'EKOKAI': _gree,
  'Fisher': [AcProtocol.coolix],
  'Gree': _gree,
  'Green': _gree,
  'Kastron': [AcProtocol.coolix],
  'Kaysun': [AcProtocol.midea, AcProtocol.coolix],
  'Keystone': [AcProtocol.midea],
  'Lennox': [AcProtocol.midea],
  'LG': [
    AcProtocol.lgAkb74955603,
    AcProtocol.lgAkb73757604,
    AcProtocol.lg6711a20083v,
  ],
  'Midea': [AcProtocol.midea, AcProtocol.coolix],
  'Mitsubishi': [AcProtocol.mitsubishi],
  'MrCool': [AcProtocol.midea],
  'Pioneer': [AcProtocol.midea],
  'RusClimate': _gree,
  'Samsung': [AcProtocol.samsung],
  'Soleus Air': _gree,
  'Tokio': [AcProtocol.coolix],
  'Toshiba': [AcProtocol.coolix],
  'Trotec': [AcProtocol.midea],
  'Ultimate': _gree,
  'Vaillant': _gree,
  'Vestel': [AcProtocol.vestel],
};

/// Protocols of a sister brand: worth trying, but not confirmed by any source.
const suggestedAcBrandProtocols = <String, List<AcProtocol>>{
  'Altus': [AcProtocol.coolix, AcProtocol.midea],
  'Arçelik': [AcProtocol.coolix, AcProtocol.midea],
  'Regal': [AcProtocol.vestel],
};
