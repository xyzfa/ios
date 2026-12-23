
import 'package:flutter/material.dart';

// Warna utama Reloop
const Color reloopGreen = Color(0xFF00A86B);
const Color darkGreen = Color(0xFF2C4533);
const Color sageGreen = Color(0xFFCEE4D3);
const Color pageBg = Color(0xFFF4F4F4);
const Color softPink = Color(0xFFED8DA0);

// Tema global aplikasi
final ThemeData reloopTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'Poppins',
  scaffoldBackgroundColor: pageBg,
  colorScheme: ColorScheme.fromSeed(
    seedColor: reloopGreen,
    primary: reloopGreen,
    secondary: softPink,
    surface: Colors.white,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: darkGreen,
    iconTheme: IconThemeData(color: reloopGreen),
    surfaceTintColor: Colors.white,
    elevation: 0,
    centerTitle: false,
    toolbarHeight: 56,
    titleSpacing: 16,
    titleTextStyle: TextStyle(
      fontFamily: 'Poppins',
      color: darkGreen,
      fontSize: 16,
      fontWeight: FontWeight.w400,
    ),
  ),
);
