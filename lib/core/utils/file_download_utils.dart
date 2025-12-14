import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:permission_handler/permission_handler.dart';

class FileDownloadUtils {
  static Future<bool> requestStoragePermission() async {
    final status = await Permission.storage.request();
    return status.isGranted;
  }

  static Future<String?> getDownloadsDirectory() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final directory = await getExternalStorageDirectory();
      return directory?.path;
    } else {
      final directory = await getDownloadsDirectory();
      return directory?.path;
    }
  }

  static Future<bool> downloadFile({
    required String url,
    required String fileName,
    required Function(double) onProgress,
  }) async {
    try {
      // Request storage permission
      final hasPermission = await requestStoragePermission();
      if (!hasPermission) {
        throw Exception('Storage permission denied');
      }

      // Get downloads directory
      final directoryPath = await getDownloadsDirectory();
      if (directoryPath == null) {
        throw Exception('Could not access downloads directory');
      }

      // Create file path
      final filePath = '$directoryPath/$fileName';
      final file = File(filePath);

      // Download file
      final dio = Dio();
      await dio.download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            final progress = received / total;
            onProgress(progress);
          }
        },
        options: Options(
          headers: {
            'Accept': '*/*',
          },
        ),
      );

      // Verify download
      if (await file.exists()) {
        return true;
      } else {
        throw Exception('Downloaded file not found');
      }
    } catch (error) {
      print('File download error: $error');
      return false;
    }
  }

  static Future<bool> openFile(String filePath) async {
    try {
      final result = await OpenFile.open(filePath);
      return result.type == ResultType.done;
    } catch (error) {
      print('Error opening file: $error');
      return false;
    }
  }

  static Future<bool> saveTextToFile(String content, String fileName) async {
    try {
      final directoryPath = await getDownloadsDirectory();
      if (directoryPath == null) {
        throw Exception('Could not access downloads directory');
      }

      final filePath = '$directoryPath/$fileName';
      final file = File(filePath);
      await file.writeAsString(content);

      return await file.exists();
    } catch (error) {
      print('Error saving text file: $error');
      return false;
    }
  }
}