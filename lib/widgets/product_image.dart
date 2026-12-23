import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../models/produk.dart';

class ProductImage extends StatelessWidget {
  final Produk product;
  final BoxFit fit;

  const ProductImage({
    super.key,
    required this.product,
    this.fit = BoxFit.cover,
  });

  String? get _fallbackAsset {
    final name = product.nama.toLowerCase();
    const assets = <String, String>{
      'alat tulis': 'alat tulis.jpeg',
      'blouse': 'blouse.jpeg',
      'celana jeans': 'celana_jeans.jpeg',
      'charger': 'charger.jpeg',
      'dress': 'dress.jpeg',
      'headphone': 'headphone.jpeg',
      'hp': 'hp.jpeg',
      'kalkulus': 'kalkulus.jpeg',
      'lampu': 'lampu.jpeg',
      'laptop': 'laptop.jpeg',
      'novel': 'novel.jpeg',
      'panci': 'panci.jpeg',
      'rak': 'rak.jpeg',
      'seprai': 'seprai.jpeg',
      'sweater': 'sweater.jpeg',
    };
    for (final entry in assets.entries) {
      if (name.contains(entry.key)) return 'assets/images/${entry.value}';
    }
    return null;
  }

  String? get _seedImageUrl {
    if (product.nama.toLowerCase().contains('buku kuliah')) {
      return ApiConfig.storageImageUrl('produk/seed/buku_kuliah.jpg');
    }
    return null;
  }

  Widget _placeholder() => const ColoredBox(
    color: Color(0xFFE8E5DF),
    child: Center(
      child: Icon(Icons.image_not_supported_outlined, color: Color(0xFFB7AFA4)),
    ),
  );

  Widget _networkImage(
    List<String> urls,
    int index,
    Widget Function() fallback,
  ) {
    if (index >= urls.length) return fallback();
    return Image.network(
      urls[index],
      fit: fit,
      headers: ApiConfig.imageRequestHeaders(urls[index]),
      errorBuilder: (_, _, _) => _networkImage(urls, index + 1, fallback),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asset = _fallbackAsset;
    Widget fallback() => asset == null
        ? _placeholder()
        : Image.asset(
            asset,
            fit: fit,
            errorBuilder: (_, _, _) => _placeholder(),
          );

    final urls = <String>{
      if (product.gambarUrl?.isNotEmpty == true) product.gambarUrl!,
      ?_seedImageUrl,
    }.toList();
    return _networkImage(urls, 0, fallback);
  }
}
