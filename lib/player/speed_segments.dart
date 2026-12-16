/// Common playback rates shown as the frost speed segments in the player
/// settings panel and as the TV speed submenu.
abstract final class PlaybackSpeedSegments {
  static const rates = [.5, .75, 1.0, 1.25, 1.5, 2.0];

  static String format(double rate) =>
      rate == rate.roundToDouble() ? rate.toStringAsFixed(1) : '$rate';
}
