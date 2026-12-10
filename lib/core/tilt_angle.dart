import 'dart:math' as math;

/// Circular mean of angles accumulated as running [sumSin]/[sumCos] totals.
/// Correct across the ±pi wrap a forehead hold pose can sit right next to.
double circularMeanAngle(double sumSin, double sumCos) =>
    math.atan2(sumSin, sumCos);

/// Pitch of the gravity reading ([x],[y],[z], device frame) measured from the
/// calibrated hold pose: the angle of world "up" between the screen plane and
/// the screen normal, referenced to the in-plane "up" direction captured when
/// the hold pose was locked ([holdUpAngle] in device-frame terms — pi/2 means
/// world up points along device +y, the portrait top edge; 0/pi means it
/// points along a device long edge, i.e. either landscape edge).
///
/// Deriving the reference from gravity at calibration (instead of a fixed
/// axis pair like atan2(y, z)) makes the same head nod produce the same signed
/// angle in portrait and in both landscape edges, because the accelerometer
/// frame never rotates with the UI.
double pitchAboutHoldPose({
  required double x,
  required double y,
  required double z,
  required double holdUpAngle,
}) {
  final upX = math.cos(holdUpAngle);
  final upY = math.sin(holdUpAngle);
  return math.atan2(x * upX + y * upY, z);
}

// Signed shortest angular distance from [from] to [to], within (-pi, pi).
double shortestAngleDelta(double from, double to) =>
    math.atan2(math.sin(to - from), math.cos(to - from));
