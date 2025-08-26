class AuctionItem {
  final String? namaBarang;
  final String? deskripsi;
  final String? kategori;
  final String? kondisi;
  final String? merek;
  final String? lokasi;
  final dynamic hargaAwal;
  final String? status;
  final dynamic waktuMulai;
  final dynamic waktuSelesai;
  final dynamic gambar;

  AuctionItem({
    this.namaBarang,
    this.deskripsi,
    this.kategori,
    this.kondisi,
    this.merek,
    this.lokasi,
    this.hargaAwal,
    this.status,
    this.waktuMulai,
    this.waktuSelesai,
    this.gambar,
  });

  factory AuctionItem.fromJson(Map<String, dynamic> json) {
    return AuctionItem(
      namaBarang: json['nama_barang'],
      deskripsi: json['deskripsi'],
      kategori: (json['nama_kategori'] != null &&
              json['nama_kategori'].toString().trim().isNotEmpty)
          ? json['nama_kategori'].toString()
          : 'Tidak ada kategori',
      kondisi: json['kondisi'],
      merek: json['merek'],
      lokasi: json['lokasi'],
      hargaAwal: json['harga_awal'],
      status: json['status'],
      waktuMulai: json['waktu_mulai'],
      waktuSelesai: json['waktu_selesai'],
      gambar: json['gambar'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nama_barang': namaBarang,
      'deskripsi': deskripsi,
      'nama_kategori': kategori,
      'kondisi': kondisi,
      'merek': merek,
      'lokasi': lokasi,
      'harga_awal': hargaAwal,
      'status': status,
      'waktu_mulai': waktuMulai,
      'waktu_selesai': waktuSelesai,
      'gambar': gambar,
    };
  }

  String get imageUrl {
    if (gambar == null) return '';
    if (gambar is String) return gambar;
    if (gambar is List && (gambar as List).isNotEmpty) {
      return (gambar as List)[0].toString();
    }
    return '';
  }

  bool get isActive =>
      status?.toLowerCase() == 'aktif' || status?.toLowerCase() == 'active';

  bool get isExpired =>
      status?.toLowerCase() == 'berakhir' || status?.toLowerCase() == 'expired';

  bool get isPending =>
      status?.toLowerCase() == 'menunggu' || status?.toLowerCase() == 'pending';

  String get formattedPrice {
    if (hargaAwal == null) return '0';
    final int value = int.tryParse(hargaAwal.toString()) ?? 0;
    return value.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  @override
  String toString() {
    return 'AuctionItem(namaBarang: $namaBarang, status: $status, hargaAwal: $hargaAwal)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuctionItem &&
        other.namaBarang == namaBarang &&
        other.status == status &&
        other.hargaAwal == hargaAwal;
  }

  @override
  int get hashCode =>
      namaBarang.hashCode ^ status.hashCode ^ hargaAwal.hashCode;

  get hargaSaatIni => null;

  get penawarCount => null;

  get jumlahPenawar => null;

  AuctionItem copyWith({
    String? namaBarang,
    String? deskripsi,
    String? kategori,
    String? kondisi,
    String? merek,
    String? lokasi,
    dynamic hargaAwal,
    String? status,
    dynamic waktuMulai,
    dynamic waktuSelesai,
    dynamic gambar,
  }) {
    return AuctionItem(
      namaBarang: namaBarang ?? this.namaBarang,
      deskripsi: deskripsi ?? this.deskripsi,
      kategori: kategori ?? this.kategori,
      kondisi: kondisi ?? this.kondisi,
      merek: merek ?? this.merek,
      lokasi: lokasi ?? this.lokasi,
      hargaAwal: hargaAwal ?? this.hargaAwal,
      status: status ?? this.status,
      waktuMulai: waktuMulai ?? this.waktuMulai,
      waktuSelesai: waktuSelesai ?? this.waktuSelesai,
      gambar: gambar ?? this.gambar,
    );
  }
}
