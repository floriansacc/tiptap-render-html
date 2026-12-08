import 'allow_lists.g.dart' as allow_lists;
import 'css_named_colors.dart';

/// The value checks of the JS renderer (src/values.ts), for a Dart or Flutter
/// renderer of the same Tiptap JSON.
///
/// The JSON comes from the database, so nothing from `attrs` is trusted: a
/// value the web would drop is dropped here too. The allow-lists are shared
/// with the JS renderer (data/allow-lists.json), and fixtures/*.json run
/// against both.
abstract final class RichTextValues {
  // ------------------------------
  // numbers
  // ------------------------------

  // a plain decimal number: no hex, `Infinity`, `NaN`…
  static final RegExp _decimal = RegExp(
    r'^[+-]?(\d+\.?\d*|\.\d+)(e[+-]?\d+)?$',
    caseSensitive: false,
  );

  /// A positive number, or null (also for "", null, true, "100px", 0, -1…),
  /// like `toPositiveNumber`.
  static double? positiveNumber(Object? value) {
    final double? number = switch (value) {
      num v => v.toDouble(),
      String v when _decimal.hasMatch(v.trim()) => double.tryParse(v.trim()),
      _ => null,
    };

    return number != null && number.isFinite && number > 0 ? number : null;
  }

  // ------------------------------
  // colors
  // ------------------------------

  // the colors the web accepts (`CSS_COLOR`): hex, rgb(a), hsl(a) or a name
  static final RegExp _hex = RegExp(
    r'^#([0-9a-f]{3,8})$',
    caseSensitive: false,
  );
  static final RegExp _rgb = RegExp(
    r'^rgba?\(([\d.%\s,/]+)\)$',
    caseSensitive: false,
  );
  static final RegExp _hsl = RegExp(
    r'^hsla?\(([\d.%\s,/deg]+)\)$',
    caseSensitive: false,
  );

  /// A `textStyle` color as 0xAARRGGBB (`Color(value)` in Flutter), or null
  /// when the web wouldn't show one (not a color, `url()`, a value the
  /// browser ignores…).
  static int? color(Object? value) {
    if (value is! String) return null;
    final String color = value.trim();

    final RegExpMatch? hex = _hex.firstMatch(color);
    if (hex != null) return _hexColor(hex.group(1)!);

    final RegExpMatch? rgb = _rgb.firstMatch(color);
    if (rgb != null) return _rgbColor(_cssArgs(rgb.group(1)!));

    final RegExpMatch? hsl = _hsl.firstMatch(color);
    if (hsl != null) return _hslColor(_cssArgs(hsl.group(1)!));

    final int? named = cssNamedColors[color.toLowerCase()];
    if (named != null) return 0xFF000000 | named;

    return color.toLowerCase() == 'transparent' ? 0x00000000 : null;
  }

  // #rgb, #rgba, #rrggbb, #rrggbbaa (5 and 7 digits are invalid in css)
  static int? _hexColor(String hex) {
    String digits = hex;
    if (digits.length == 3 || digits.length == 4) {
      digits = digits.split('').map((c) => '$c$c').join();
    }
    if (digits.length != 6 && digits.length != 8) return null;

    final int? value = int.tryParse(digits, radix: 16);
    if (value == null) return null;

    return digits.length == 6
        ? 0xFF000000 | value
        // css puts the alpha last, ARGB first
        : ((value & 0xFF) << 24) | (value >> 8);
  }

  // "46, 46, 46" / "46 46 46 / 50%" / "0, 0, 0, .5"
  static List<String> _cssArgs(String args) =>
      args.split(RegExp(r'[\s,/]+')).where((e) => e.isNotEmpty).toList();

  static int? _rgbColor(List<String> args) {
    if (args.length != 3 && args.length != 4) return null;

    final List<double?> channels = [
      for (final String arg in args.take(3))
        arg.endsWith('%')
            ? _number(arg.substring(0, arg.length - 1), (v) => v * 2.55)
            : _number(arg, (v) => v),
    ];
    final double? alpha = args.length == 4 ? _alpha(args[3]) : 1;
    if (channels.contains(null) || alpha == null) return null;

    return _argb(alpha, channels[0]!, channels[1]!, channels[2]!);
  }

  static int? _hslColor(List<String> args) {
    if (args.length != 3 && args.length != 4) return null;

    final String hue = args[0].toLowerCase();
    final double? h = _number(
      hue.endsWith('deg') ? hue.substring(0, hue.length - 3) : hue,
      (v) => v % 360,
    );
    final double? s = _percent(args[1]);
    final double? l = _percent(args[2]);
    final double? alpha = args.length == 4 ? _alpha(args[3]) : 1;
    if (h == null || s == null || l == null || alpha == null) return null;

    // same as Flutter's HSLColor.toColor
    final double chroma = (1 - (2 * l - 1).abs()) * s;
    final double secondary = chroma * (1 - ((h / 60) % 2 - 1).abs());
    final double match = l - chroma / 2;
    final (double r, double g, double b) = switch (h) {
      < 60 => (chroma, secondary, 0.0),
      < 120 => (secondary, chroma, 0.0),
      < 180 => (0.0, chroma, secondary),
      < 240 => (0.0, secondary, chroma),
      < 300 => (secondary, 0.0, chroma),
      _ => (chroma, 0.0, secondary),
    };

    return _argb(
      alpha,
      (r + match) * 255,
      (g + match) * 255,
      (b + match) * 255,
    );
  }

  // alpha 0-1, channels 0-255 (clamped)
  static int _argb(double alpha, double r, double g, double b) {
    int channel(double v) => v.clamp(0, 255).round();
    return (channel(alpha * 255) << 24) |
        (channel(r) << 16) |
        (channel(g) << 8) |
        channel(b);
  }

  static double? _number(String value, double Function(double) map) {
    final double? number = double.tryParse(value);
    return number == null || !number.isFinite ? null : map(number);
  }

  // 0-1, or a percentage
  static double? _alpha(String value) => value.endsWith('%')
      ? _percent(value)
      : _number(value, (v) => v.clamp(0, 1).toDouble());

  static double? _percent(String value) => value.endsWith('%')
      ? _number(
          value.substring(0, value.length - 1),
          (v) => (v / 100).clamp(0, 1).toDouble(),
        )
      : null;

  // ------------------------------
  // urls
  // ------------------------------

  /// The schemes of a link href (data/allow-lists.json).
  static const List<String> linkSchemes = allow_lists.linkSchemes;

  /// The schemes of an image src (data/allow-lists.json).
  static const List<String> imageSchemes = allow_lists.imageSchemes;

  // browsers ignore whitespace and control characters inside a scheme
  // (`java\tscript:` runs), so the scheme is read without them
  static final RegExp _ignoredInScheme = RegExp('[\u0000- \u007f]');
  static final RegExp _scheme = RegExp(
    r'^([a-z][a-z\d+.-]*):',
    caseSensitive: false,
  );
  static final RegExp _dataImage = RegExp(
    r'^data:image/',
    caseSensitive: false,
  );

  /// The url if its scheme is allowed, null otherwise (`javascript:`,
  /// `data:`…), like `sanitizeUrl`. A relative url (/path, ?query, //host)
  /// is resolved against [base] (only called then): the web site, where the
  /// web renders it.
  static Uri? url(
    Object? value, {
    required List<String> schemes,
    required Uri Function() base,
    bool allowDataImage = false,
  }) {
    if (value is! String) return null;
    final String url = value.trim();
    final String compact = url.replaceAll(_ignoredInScheme, '');
    if (compact.isEmpty) return null;

    // pasted images can be inlined as base64
    if (allowDataImage && _dataImage.hasMatch(compact)) {
      return Uri.tryParse(url);
    }

    final String? scheme = _scheme.firstMatch(compact)?.group(1);
    if (scheme == null) {
      final Uri? relative = Uri.tryParse(url);
      return relative == null ? null : base().resolveUri(relative);
    }

    return schemes.contains(scheme.toLowerCase()) ? Uri.tryParse(url) : null;
  }

  // ------------------------------
  // youtube
  // ------------------------------

  static final RegExp _youtubePath = RegExp(r'^/(?:embed|shorts|live)/([^/]+)');
  static final RegExp _youtubeId = RegExp(r'^[\w-]{1,64}$');

  /// The video id of a youtube url (watch, youtu.be, embed, shorts, live),
  /// null if it's not one, like `getYoutubeVideoId`.
  static String? youtubeVideoId(Object? src) {
    if (src is! String) return null;

    final Uri? uri = Uri.tryParse(src.trim());
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }

    final String host = uri.host.toLowerCase();
    if (!allow_lists.youtubeHosts.contains(host)) return null;

    final String? id = host == 'youtu.be'
        ? uri.path.isEmpty
            ? null
            : uri.path.substring(1)
        : uri.path == '/watch'
            ? uri.queryParametersAll['v']?.firstOrNull
            : _youtubePath.firstMatch(uri.path)?.group(1);

    return id != null && _youtubeId.hasMatch(id) ? id : null;
  }

  // ------------------------------
  // image styles
  // ------------------------------

  static final RegExp _cssDimension = RegExp(
    r'^(-?\d+(\.\d+)?(px|em|rem|%|vw|vh)|0|auto)$',
    caseSensitive: false,
  );

  static bool _isDimensions(String value) =>
      value.split(RegExp(r'\s+')).every(_cssDimension.hasMatch);

  // the properties tiptap-extension-resize-image writes in `wrapperStyle` /
  // `containerStyle` (data/allow-lists.json): "dimensions", or the allowed
  // keywords
  static bool _isValidImageStyle(String property, String value) =>
      switch (allow_lists.imageStyleProperties[property]) {
        'dimensions' => _isDimensions(value),
        List<String> allowed => allowed.contains(value.toLowerCase()),
        _ => false,
      };

  /// The allowed declarations of a resize image style, like
  /// `imageStyleDeclarations`: property → value, the last one wins.
  static Map<String, String> imageStyle(Object? value) {
    if (value is! String) return const {};

    final Map<String, String> declarations = {};
    for (final String declaration in value.split(';')) {
      final int colon = declaration.indexOf(':');
      if (colon == -1) continue;

      final String property =
          declaration.substring(0, colon).trim().toLowerCase();
      final String propertyValue = declaration.substring(colon + 1).trim();
      if (propertyValue.isNotEmpty &&
          _isValidImageStyle(property, propertyValue)) {
        declarations[property] = propertyValue;
      }
    }

    return declarations;
  }
}
