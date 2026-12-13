/// A mirror has exactly two states, and a tap flips between them.
enum MirrorState {
  /// '/' - bounces north to east, east to north, south to west, west to south.
  slash,

  /// '\' - bounces north to west, west to north, south to east, east to south.
  backslash;

  MirrorState get toggled =>
      this == MirrorState.slash ? MirrorState.backslash : MirrorState.slash;

  int get id => index;

  String get glyph => this == MirrorState.slash ? '/' : r'\';

  static MirrorState fromId(int id) =>
      id == MirrorState.backslash.index ? MirrorState.backslash : MirrorState.slash;

  static MirrorState? tryParse(String? raw) {
    switch (raw) {
      case '/':
      case '(':
      case 'slash':
        return MirrorState.slash;
      case r'\':
      case ')':
      case 'backslash':
        return MirrorState.backslash;
      default:
        return null;
    }
  }
}
