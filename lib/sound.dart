import 'package:audioplayers/audioplayers.dart';

import 'app_state.dart';

/// Short feedback sounds: one when an item goes into the cart, a scanner
/// beep when a barcode finds a product. Both follow the Sounds setting.
class Sounds {
  Sounds._();
  static final _add = AudioPlayer();
  static final _scan = AudioPlayer();

  static Future<void> _play(AudioPlayer p, String file) async {
    if (!app.soundOn) return;
    try {
      await p.stop();
      await p.play(AssetSource('sounds/$file'));
    } catch (_) {
      // A missing audio device must never break a sale.
    }
  }

  static void add() => _play(_add, 'add.wav');
  static void scan() => _play(_scan, 'scan.wav');
}
