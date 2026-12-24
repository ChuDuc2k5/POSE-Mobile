/// Details read from the wording of a listing. The query values are shared with
/// the server; a listing that does not mention a detail never matches it.
enum HomeDirection {
  east('East', 'Đông'),
  west('West', 'Tây'),
  south('South', 'Nam'),
  north('North', 'Bắc'),
  southEast('SouthEast', 'Đông Nam'),
  northEast('NorthEast', 'Đông Bắc'),
  southWest('SouthWest', 'Tây Nam'),
  northWest('NorthWest', 'Tây Bắc');

  const HomeDirection(this.query, this.label);

  final String query;
  final String label;
}

enum LegalPaper {
  pinkBook('PinkBook', 'Sổ hồng'),
  redBook('RedBook', 'Sổ đỏ'),
  saleContract('SaleContract', 'Hợp đồng mua bán'),
  sharedBook('SharedBook', 'Sổ chung');

  const LegalPaper(this.query, this.label);

  final String query;
  final String label;
}

enum FurnitureLevel {
  full('Full', 'Đầy đủ nội thất'),
  basic('Basic', 'Nội thất cơ bản'),
  none('None', 'Không nội thất');

  const FurnitureLevel(this.query, this.label);

  final String query;
  final String label;
}
