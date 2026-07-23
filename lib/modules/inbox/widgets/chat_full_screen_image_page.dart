import 'dart:io';

import 'package:carpooling/core/l10n_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;

import '../../../core/app_credentials.dart';
import '../../../core/app_storage.dart';

class ChatFullScreenImagePage extends StatelessWidget {
  const ChatFullScreenImagePage({
    super.key,
    this.networkUrl,
    this.localPath,
  });

  final String? networkUrl;
  final String? localPath;

  ImageProvider get _imageProvider {
    if (localPath != null && File(localPath!).existsSync()) {
      return FileImage(File(localPath!));
    }
    return NetworkImage(networkUrl!);
  }

  Future<void> _saveImage(BuildContext context) async {
    final hasNetwork =
        networkUrl != null && networkUrl!.startsWith('http');
    final hasLocal =
        localPath != null && File(localPath!).existsSync();

    try {
      // iOS needs Photos access. Android 10+ saves via MediaStore without
      // READ_MEDIA_* (Play Photo/Video policy).
      if (Platform.isIOS) {
        if (!await Gal.hasAccess(toAlbum: true)) {
          await Gal.requestAccess(toAlbum: true);
        }
        if (!await Gal.hasAccess(toAlbum: true)) {
          throw Exception('Gallery permission denied');
        }
      }

      if (hasLocal) {
        await Gal.putImage(localPath!);
      } else if (hasNetwork) {
        final token = await AppStorage.getAccessToken();
        final fullUrl = networkUrl!.startsWith('http')
            ? networkUrl!
            : '${AppCredentials.domain}$networkUrl';

        final response = await http.get(
          Uri.parse(fullUrl),
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
          },
        );

        if (response.statusCode != 200) {
          throw Exception('Download failed: HTTP ${response.statusCode}');
        }

        await Gal.putImageBytes(response.bodyBytes);
      } else {
        throw Exception('No image found');
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.imageSavedToGallery)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.failedWithError(e.toString()))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                clipBehavior: Clip.none,
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  child: Image(
                    image: _imageProvider,
                    fit: BoxFit.contain,
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(
                        Icons.download_outlined,
                        color: Colors.white,
                      ),
                      onPressed: () => _saveImage(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
