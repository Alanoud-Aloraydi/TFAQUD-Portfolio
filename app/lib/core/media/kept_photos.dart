/// The photos that stay on the phone so they open offline
abstract interface class KeptPhotos {
  // Nothing of the person who signed out stays
  Future<void> forget();
}
