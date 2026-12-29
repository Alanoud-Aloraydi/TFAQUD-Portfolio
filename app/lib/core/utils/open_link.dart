import 'package:url_launcher/url_launcher.dart';

Future<void> openLink(String address) =>
    launchUrl(Uri.parse(address), mode: LaunchMode.externalApplication);
