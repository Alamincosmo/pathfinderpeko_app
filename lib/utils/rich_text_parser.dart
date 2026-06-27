// lib/utils/rich_text_parser.dart

import 'package:flutter/material.dart';

class RichTextParser {
  /// Parses custom HTML-like tags into a TextSpan.
  /// Supported tags:
  /// <c-#RRGGBB>...</c> for text color
  /// <f-b>...</f-b> for bold font
  /// <bg-#RRGGBB>...</bg> for background color
  /// <BR> for new line
  /// It ignores <p-...> and <r-...> tags for now to keep inline text rendering smooth.
  static TextSpan parse(String text, {TextStyle? defaultStyle}) {
    text = text.replaceAll('<BR>', '\n');
    
    // We will use a regex to tokenize the string into text and tags.
    final RegExp tagRegex = RegExp(r'(</?[^>]+>)');
    final Iterable<RegExpMatch> matches = tagRegex.allMatches(text);
    
    if (matches.isEmpty) {
      return TextSpan(text: text, style: defaultStyle);
    }

    int currentIndex = 0;
    List<TextSpan> spans = [];
    
    // Stack to keep track of current styles
    List<TextStyle> styleStack = [defaultStyle ?? const TextStyle()];

    for (final match in matches) {
      // Add preceding text
      if (match.start > currentIndex) {
        final precedingText = text.substring(currentIndex, match.start);
        spans.add(TextSpan(text: precedingText, style: styleStack.last));
      }

      final tag = match.group(0)!;
      if (tag.startsWith('</')) {
        // Closing tag, pop style if stack has more than 1
        if (styleStack.length > 1) {
          styleStack.removeLast();
        }
      } else {
        // Opening tag, push new style
        TextStyle currentStyle = styleStack.last;
        TextStyle newStyle = currentStyle;

        if (tag.startsWith('<c-')) {
          final hex = tag.substring(3, tag.length - 1); // e.g., #ef4444
          newStyle = newStyle.copyWith(color: _hexToColor(hex));
        } else if (tag.startsWith('<bg-')) {
          final hex = tag.substring(4, tag.length - 1);
          newStyle = newStyle.copyWith(backgroundColor: _hexToColor(hex).withValues(alpha: 0.3)); // 30% opacity for bg to not blind user in dark theme
        } else if (tag == '<f-b>') {
          newStyle = newStyle.copyWith(fontWeight: FontWeight.bold);
        } else {
          // Ignore other tags like <p-..>, <r-..>
        }
        
        styleStack.add(newStyle);
      }

      currentIndex = match.end;
    }

    // Add remaining text
    if (currentIndex < text.length) {
      spans.add(TextSpan(text: text.substring(currentIndex), style: styleStack.last));
    }

    return TextSpan(children: spans);
  }

  static Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    try {
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return Colors.white; // fallback
    }
  }
}
