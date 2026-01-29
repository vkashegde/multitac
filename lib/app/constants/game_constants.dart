import 'package:flutter/material.dart';

const symbols = ['X', 'O', 'A', 'B'];
const botName = 'AI Bot';
const boardSize = 3;
const turnSeconds = 10;

const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

Color? symbolColor(String? symbol) {
  switch (symbol) {
    case 'X':
      return Colors.cyanAccent;
    case 'O':
      return Colors.pinkAccent;
    case 'A':
      return Colors.amberAccent;
    case 'B':
      return Colors.limeAccent;
    default:
      return null;
  }
}
