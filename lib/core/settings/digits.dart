/// Converts Western digits to Arabic-Indic when requested. Display only:
/// stored and computed values always stay Western/ASCII.
enum DigitStyle { western, arabicIndic }

String formatDigits(String input, DigitStyle style) {
  if (style == DigitStyle.western) return input;
  const map = {
    '0': '٠',
    '1': '١',
    '2': '٢',
    '3': '٣',
    '4': '٤',
    '5': '٥',
    '6': '٦',
    '7': '٧',
    '8': '٨',
    '9': '٩',
    '.': '٫',
    ',': '٬',
  };
  return input.split('').map((c) => map[c] ?? c).join();
}
