import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class InstallationService {
  static Future<bool> isPWA() async {
    // Check if running as PWA
    return await Future(() {
      return false; // This would be true for web PWA
    });
  }
  
  static Future<String> getInstallationMethod() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.packageName.contains('web') ? 'pwa' : 'apk';
  }
  
  static Future<void> launchDownloadPage() async {
    const url = 'https://yourdomain.com/download.html';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }
  
  static Future<void> shareAppLink() async {
    const url = 'https://yourdomain.com/download.html';
    const text = 'Check out LoanPro - Smart Loan Management App!';
    
    final shareUrl = 'whatsapp://send?text=${Uri.encodeComponent('$text $url')}';
    
    if (await canLaunchUrl(Uri.parse(shareUrl))) {
      await launchUrl(Uri.parse(shareUrl));
    } else {
      // Fallback to generic share
      await launchUrl(Uri.parse('https://yourdomain.com/download.html'));
    }
  }
  
  static Future<Map<String, dynamic>> getAppInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return {
      'version': packageInfo.version,
      'buildNumber': packageInfo.buildNumber,
      'packageName': packageInfo.packageName,
      'installationMethod': await getInstallationMethod(),
    };
  }
}