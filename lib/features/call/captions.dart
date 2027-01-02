/// When each caption of a call appears.
///
/// The files do not say, so the call's length is shared out by how long each
/// line takes to say.
List<Duration> captionStarts(List<String> lines, Duration total) {
  // A breath before the first word.
  final lead = Duration(milliseconds: (total.inMilliseconds * 0.04).round());
  // Every line has a pause after it, which counts like a few letters.
  final weights = [for (final line in lines) line.length + 8];
  final sum = weights.fold(0, (a, b) => a + b);
  final speech = total - lead;
  final starts = <Duration>[];
  var said = 0;
  for (final weight in weights) {
    starts.add(lead + speech * (said / sum));
    said += weight;
  }
  return starts;
}
