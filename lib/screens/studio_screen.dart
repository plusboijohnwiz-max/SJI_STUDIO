import 'dart:io';

import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:camera/camera.dart';
import 'package:video_player/video_player.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:permission_handler/permission_handler.dart';
import 'camera_screen.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  final Record _recorder = Record();
  final AudioPlayer _player = AudioPlayer();

  String? recordedAudioPath;
  String? selectedBeatPath;
  String? recordedVideoPath;
  bool isRecordingAudio = false;
  bool isPlaying = false;
  String songTitle = "Untitled Track - SJI";
  String genre = "Afrobeat";
  double bpm = 120.0;

  final TextEditingController _titleController = TextEditingController();

  List<Map<String, String>> freeBeats = [
    {"name": "Afrobeat Groove", "path": "assets/beats/afro1.mp3"},
    {"name": "Amapiano Vibes", "path": "assets/beats/ama1.mp3"},
    // Add more assets in assets/beats/ and list them here or load dynamically.
  ];

  @override
  void initState() {
    super.initState();
    _titleController.text = songTitle;
  }

  Future<void> _requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      throw Exception('Microphone permission not granted');
    }
  }

  Future<void> startAudioRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        await _requestMicrophonePermission();
      }

      final dir = await getApplicationDocumentsDirectory();
      recordedAudioPath = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorder.start(path: recordedAudioPath, encoder: AudioEncoder.aacLc);
      setState(() => isRecordingAudio = true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Recording failed: $e')));
    }
  }

  Future<void> stopAudioRecording() async {
    try {
      final path = await _recorder.stop();
      // path can be null if nothing was recorded
      if (path != null) recordedAudioPath = path;
      setState(() => isRecordingAudio = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Voice recorded. AI Processing...")));
      // TODO: Call AI API here for alignment, mastering, voice-to-song
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Stop failed: $e')));
    }
  }

  Future<void> pickBeat() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.audio);
      if (result != null && result.files.single.path != null) {
        setState(() => selectedBeatPath = result.files.single.path);
        await _player.setFilePath(selectedBeatPath!);
        _player.play();
        setState(() => isPlaying = true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pick beat failed: $e')));
    }
  }

  Future<void> recordVideo() async {
    // Request camera permission first
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Camera permission is required')));
      return;
    }

    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No camera found')));
      return;
    }

    // Navigate to a dedicated camera screen that handles recording
    final result = await Navigator.of(context).push<String?>(MaterialPageRoute(
      builder: (_) => CameraScreen(camera: cameras.first),
    ));

    if (result != null) {
      setState(() => recordedVideoPath = result);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video recorded')));
    }
  }

  Future<void> uploadToCloud() async {
    if (recordedAudioPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No recorded audio to upload')));
      return;
    }

    try {
      final file = File(recordedAudioPath!);
      final ref = FirebaseStorage.instance.ref('songs/${DateTime.now().millisecondsSinceEpoch}.m4a');
      await ref.putFile(file);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Uploaded to SJI Cloud")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('iOS Studio - SJI')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: "Song Title"),
              onChanged: (val) => songTitle = val,
              controller: _titleController,
            ),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: genre,
              items: ["Afrobeat", "Amapiano", "Hip-Hop", "Street Gospel", "Alternative"].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (val) => setState(() => genre = val!),
            ),
            Slider(value: bpm, min: 60, max: 180, onChanged: (v) => setState(() => bpm = v)),
            Text("BPM: ${bpm.toInt()}"),

            const SizedBox(height: 20),

            // Recording Buttons
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: isRecordingAudio ? stopAudioRecording : startAudioRecording,
                  icon: Icon(isRecordingAudio ? Icons.stop : Icons.mic),
                  label: Text(isRecordingAudio ? "Stop Voice" : "Record Voice"),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: recordVideo,
                  icon: const Icon(Icons.videocam),
                  label: const Text("Record Video"),
                ),
              ],
            ),

            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: pickBeat,
              icon: const Icon(Icons.music_note),
              label: const Text("Add Beat from Phone"),
            ),

            ElevatedButton.icon(
              onPressed: () => _showBeatBrowser(context),
              icon: const Icon(Icons.search),
              label: const Text("Browse Free Beats (sample list)"),
            ),

            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: uploadToCloud,
              icon: const Icon(Icons.cloud_upload),
              label: const Text("AI Master & Upload"),
            ),

            const SizedBox(height: 12),
            if (recordedAudioPath != null) Text("Voice: ${recordedAudioPath!.split('/').last}"),
            if (selectedBeatPath != null) Text("Beat: ${selectedBeatPath!.split('/').last}"),
            if (recordedVideoPath != null) Text("Video: ${recordedVideoPath!.split('/').last}"),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          try {
            if (_player.playing) {
              await _player.pause();
              setState(() {});
            } else {
              // If nothing is loaded but we have a selected beat or recorded audio, load it
              if (!_player.playing && _player.sequenceState == null) {
                if (selectedBeatPath != null) {
                  await _player.setFilePath(selectedBeatPath!);
                } else if (recordedAudioPath != null) {
                  await _player.setFilePath(recordedAudioPath!);
                }
              }
              await _player.play();
              setState(() {});
            }
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Player error: $e')));
          }
        },
        child: StreamBuilder<PlayerState>(
          stream: _player.playerStateStream,
          builder: (context, snapshot) {
            final playing = snapshot.data?.playing ?? false;
            return Icon(playing ? Icons.pause : Icons.play_arrow);
          },
        ),
      ),
    );
  }

  void _showBeatBrowser(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: freeBeats.length,
        itemBuilder: (ctx, i) => ListTile(
          title: Text(freeBeats[i]["name"]!),
          trailing: const Icon(Icons.play_arrow),
          onTap: () async {
            // Play asset beat
            final assetPath = freeBeats[i]["path"]!;
            try {
              await _player.setAsset(assetPath);
              await _player.play();
              setState(() => selectedBeatPath = assetPath);
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Play asset failed: $e')));
            }
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _player.dispose();
    // _recorder does not require dispose in latest package; if it does in your version, call it here.
    _titleController.dispose();
    super.dispose();
  }
}
