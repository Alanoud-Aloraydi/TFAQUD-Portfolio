import 'package:app/core/network/api_endpoints.dart';
import 'package:url_launcher/url_launcher.dart';

enum LegalPage {
  privacy('privacy'),
  terms('terms'),
  support('support');

  const LegalPage(this.path);

  final String path;

  Uri get uri {
    final String api = ApiEndpoints.baseUrl;
    final String host = api.substring(
      0,
      api.length - ApiEndpoints.prefix.length,
    );
    return Uri.parse('$host/$path');
  }

  Future<bool> open() => launchUrl(uri, mode: LaunchMode.inAppBrowserView);
}
