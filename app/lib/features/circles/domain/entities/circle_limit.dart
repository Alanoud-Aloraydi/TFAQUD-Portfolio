/// The server refuses one more circle with too_many_circles
abstract final class CircleLimit {
  static const int perPerson = 6;

  static bool reached(int circles, int waitingRequests) =>
      circles + waitingRequests >= perPerson;
}
