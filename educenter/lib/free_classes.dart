import 'package:flutter/material.dart';

class FreeClass {
  final String title;
  final String subject;
  final String url;
  final String date;
  final Color color;

  const FreeClass({
    required this.title,
    required this.subject,
    required this.url,
    required this.date,
    required this.color,
  });
}

// Add more free classes by copying one FreeClass(...) block
const List<FreeClass> freeClasses = [
  FreeClass(
    title: 'গতি',
    subject: 'পদার্থবিজ্ঞান',
    url: 'https://youtu.be/FHDmarOslJA',
    date: '১৩ নভেম্বর',
    color: Color(0xFFEC4899),
  ),
];