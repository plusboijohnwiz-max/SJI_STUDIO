import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SJI Studio')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.music_note),
              label: const Text('Open Studio'),
              onPressed: () => Navigator.of(context).pushNamed('/studio'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.library_music),
              label: const Text('Library'),
              onPressed: () => Navigator.of(context).pushNamed('/library'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.group),
              label: const Text('Community'),
              onPressed: () => Navigator.of(context).pushNamed('/community'),
            ),
          ],
        ),
      ),
    );
  }
}
