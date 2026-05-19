enum PartnerRole { manufacturer, distributor, retailer }

extension PartnerRoleX on PartnerRole {
  String get jwtValue {
    return switch (this) {
      PartnerRole.manufacturer => 'MANUFACTURER',
      PartnerRole.distributor => 'DISTRIBUTOR',
      PartnerRole.retailer => 'RETAILER',
    };
  }

  String get label {
    return switch (this) {
      PartnerRole.manufacturer => 'Manufacturer',
      PartnerRole.distributor => 'Distributor',
      PartnerRole.retailer => 'Retailer',
    };
  }

  static PartnerRole? fromJwt(String jwtRole) {
    final r = jwtRole.trim().toUpperCase();
    return switch (r) {
      'MANUFACTURER' => PartnerRole.manufacturer,
      'DISTRIBUTOR' => PartnerRole.distributor,
      'RETAILER' => PartnerRole.retailer,
      _ => null,
    };
  }
}

