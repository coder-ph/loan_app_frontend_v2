import 'package:flutter/material.dart';
import 'package:loan_app/core/services/installation_service.dart';
import 'package:loan_app/core/widgets/primary_button.dart';
import 'package:url_launcher/url_launcher.dart';

class InstallationScreen extends StatelessWidget {
  const InstallationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Install LoanPro'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // App Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Text(
                  'LP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            const Text(
              'Share LoanPro',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 10),
            
            const Text(
              'Invite others to use LoanPro for smart loan management',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            
            const SizedBox(height: 30),
            
            // Installation Methods
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.android, color: Colors.green),
                      title: const Text('Android APK'),
                      subtitle: const Text('Direct download and install'),
                      trailing: const Icon(Icons.download),
                      onTap: () => InstallationService.launchDownloadPage(),
                    ),
                    
                    const Divider(),
                    
                    ListTile(
                      leading: const Icon(Icons.language, color: Colors.blue),
                      title: const Text('Web App (PWA)'),
                      subtitle: const Text('Use in browser or install as app'),
                      trailing: const Icon(Icons.open_in_browser),
                      onTap: () => launchUrl(Uri.parse('https://yourdomain.com/')),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Share Buttons
            PrimaryButton(
              text: 'Share Download Link',
              onPressed: () => InstallationService.shareAppLink(),
            ),
            
            const SizedBox(height: 10),
            
            OutlinedButton(
              onPressed: () => InstallationService.launchDownloadPage(),
              child: const Text('Open Download Page'),
            ),
            
            const Spacer(),
            
            // Installation Info
            FutureBuilder<Map<String, dynamic>>(
              future: InstallationService.getAppInfo(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  final info = snapshot.data!;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'App Version: ${info['version']} (${info['buildNumber']})',
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Installation: ${info['installationMethod']?.toUpperCase()}',
                          style: const TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                return const CircularProgressIndicator();
              },
            ),
          ],
        ),
      ),
    );
  }
}