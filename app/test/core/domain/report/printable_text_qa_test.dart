// QA (Sprint 6): core/domain/report/printable_text.dart. S06-21 made
// `printableText` build a new text only when it replaces a character; these
// tests hold its results to the code it replaced (S06-10 AC9's, kept here
// as the reference) over a wide range of text, in every bundled face.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/printable_text.dart';

import '../../../support/forms/form_fonts.dart';

/// `printableText` as S06-10 built it, before S06-21 (the reference).
PrintableText referencePrintableText(String text, FontMetrics font) {
  final out = StringBuffer();
  final replaced = <UnprintableCharacter>[];
  var index = 0;
  for (final rune in text.runes) {
    final character = String.fromCharCode(rune);
    if (rune == 0x0A || rune == 0x0D || font.has(rune)) {
      out.write(character);
    } else {
      out.write(unprintableReplacement);
      replaced.add(UnprintableCharacter(index, character));
    }
    index += character.length;
  }
  return PrintableText(replaced.isEmpty ? text : out.toString(), replaced);
}

void main() {
  group('QA S06-21 AC5 (round 10): printableText as before', () {
    final fonts = bundledFormFonts();

    /// Whether [text] gives the reference's result in every face: the same
    /// text (the same string when nothing is replaced) and the same
    /// replaced characters at the same indexes.
    void expectAsBefore(String text) {
      for (final file in FormFontFile.values) {
        final font = fonts[file];
        final now = printableText(text, font);
        final before = referencePrintableText(text, font);
        final shown = text.runes
            .map((r) => r.toRadixString(16).toUpperCase())
            .join(' ');
        expect(now.text, before.text, reason: '${file.name}: $shown');
        expect(now.replaced, before.replaced, reason: '${file.name}: $shown');
        if (before.replaced.isEmpty) {
          expect(now.text, same(text), reason: '${file.name}: $shown');
        }
      }
    }

    test('QA S06-21 AC5 (round 10): every code point of the Basic '
        'Multilingual Plane, lone surrogates included, in runs of 64 and '
        'alone between letters', () {
      for (var start = 0; start < 0x10000; start += 64) {
        final run = [for (var c = start; c < start + 64; c++) c];
        // A run of surrogates pairs some of them; that is a case too.
        expectAsBefore(String.fromCharCodes(run));
      }
      for (var c = 0; c < 0x10000; c += 7) {
        expectAsBefore('a${String.fromCharCode(c)}b');
      }
    });

    test('QA S06-21 AC5 (round 10): the supplementary planes: every emoji '
        'block whole, and a step through the rest', () {
      for (var start = 0x1F000; start < 0x1FB00; start += 32) {
        expectAsBefore(
          String.fromCharCodes([for (var c = start; c < start + 32; c++) c]),
        );
      }
      for (var c = 0x10000; c <= 0x10FFFF; c += 0x3FF) {
        expectAsBefore('x${String.fromCharCode(c)}y');
        expectAsBefore(String.fromCharCode(c));
      }
    });

    test('QA S06-21 AC5 (round 10): emoji sequences, variation selectors '
        'U+FE0E and U+FE0F, combining marks, line breaks and S06-11 AC6\'s '
        'characters', () {
      const cases = [
        '',
        '?',
        '??',
        '\n',
        '\r\n',
        'Line one\r\nline two\n',
        // S06-11 AC6 and O71's characters.
        'O’Brien Ranch',
        'Home Ranch',
        'Oak Hollow 🦌',
        '🦌',
        '😀',
        '⌚',
        '⌚︎',
        '⌚️',
        '🦌︎',
        '🦌️',
        '🇺🇸',
        '🇺',
        '🏽',
        '❤️',
        '❤︎',
        '✔️',
        '™️',
        '™︎',
        '☺️',
        '🏳️‍🌈',
        '⛹🏽',
        '1️⃣',
        '#️⃣',
        '*⃣',
        '👨‍👩‍👧‍👦',
        '👍🏿',
        // Combining marks: on a letter, stacked, on a space, alone.
        'é',
        'Café north',
        'à́̂̃',
        ' ̲',
        '́',
        'ñö',
        'ẛ̣',
        // Other scripts and the replacement character.
        '中文 text',
        'Ελληνικά',
        'Кириллица',
        'עברית',
        'العربية',
        'देवनागरी',
        '�',
        '﻿',
        '‍',
        '​',
        // Surrogates alone, reversed, and at either end.
        '\uD83E',
        '\uDD8C',
        '\uDD8C\uD83E',
        '\uD83Ea',
        'a\uD83E',
        '\uDD8Ca🦌\uD83E',
        // Side by side, at the start and the end.
        '🦌🦌🦌',
        '🦌a🦌',
        'a🦌',
        '🦌a',
      ];
      for (final text in cases) {
        expectAsBefore(text);
        expectAsBefore('Saw $text by the tank');
        expectAsBefore('$text$text');
      }
    });

    test('QA S06-21 AC5 (round 10): 20,000 seeded random texts from every '
        'kind of character', () {
      final random = Random(20261211);
      int pick() => switch (random.nextInt(9)) {
        0 => 0x20 + random.nextInt(0x5F),
        1 => 0xA0 + random.nextInt(0x160),
        2 => random.nextInt(0x10000),
        3 => 0xD800 + random.nextInt(0x800),
        4 => 0x1F300 + random.nextInt(0x700),
        5 => 0x10000 + random.nextInt(0x100000),
        6 => [0x0A, 0x0D, 0xFE0E, 0xFE0F, 0x200D, 0x20E3][random.nextInt(6)],
        7 => 0x0300 + random.nextInt(0x70),
        _ => 0x2600 + random.nextInt(0x200),
      };
      for (var i = 0; i < 20000; i++) {
        final length = random.nextInt(24);
        final codes = <int>[];
        for (var k = 0; k < length; k++) {
          final c = pick();
          if (c > 0xFFFF) {
            final v = c - 0x10000;
            codes
              ..add(0xD800 + (v >> 10))
              ..add(0xDC00 + (v & 0x3FF));
          } else {
            codes.add(c);
          }
        }
        expectAsBefore(String.fromCharCodes(codes));
      }
    });
  });
}
