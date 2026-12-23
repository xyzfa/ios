class Kategori 
{
  final int id;
  final String nama;
  final String? deskripsi;

  const Kategori({
    required this.id,
    required this.nama,
    this.deskripsi,
  });

  factory Kategori.fromJson(Map<String, dynamic> json) 
  {
    return Kategori(
      id: json['kategori_id'] as int,
      nama: json['nama_kategori'] as String,
      deskripsi: json['deskripsi'] as String?,
    );
  }
}