import 'package:carpooling/models/profile_model.dart';
import 'package:carpooling/services/profile_service.dart';
import 'package:flutter/material.dart';

import 'edit_profile_screen.dart';

class EditProfileEntryScreen extends StatefulWidget {
  const EditProfileEntryScreen({super.key});

  @override
  State<EditProfileEntryScreen> createState() => _EditProfileEntryScreenState();
}

class _EditProfileEntryScreenState extends State<EditProfileEntryScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ProfileService.getProfile();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final res = snap.data!;
        if (res['success'] != true) {
          return Scaffold(
            body: Center(
              child: Text(res['message']?.toString() ?? 'Failed to load profile'),
            ),
          );
        }

        final profile = ProfileModel.fromJson(res);
        return EditProfileScreen(profile: profile);
      },
    );
  }
}

