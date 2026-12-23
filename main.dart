import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const gold = Color(0xFFD4AF37);
const ink = Color(0xFF090909);
const panel = Color(0xFF171717);

void main() => runApp(const StudioZEApp());

class StudioZEApp extends StatelessWidget {
  const StudioZEApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Studio ZE Creation',
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: ink,
      colorScheme: const ColorScheme.dark(primary: gold, secondary: gold),
      appBarTheme: const AppBarTheme(backgroundColor: ink, foregroundColor: gold),
      sliderTheme: const SliderThemeData(activeTrackColor: gold, thumbColor: gold),
    ),
    home: const EditorHome(),
  );
}

class PhotoPreset {
  final String name;
  final double widthMm, heightMm;
  const PhotoPreset(this.name, this.widthMm, this.heightMm);
  int get pxW => (widthMm / 25.4 * 300).round();
  int get pxH => (heightMm / 25.4 * 300).round();
}
const presets = <PhotoPreset>[
  PhotoPreset('35 × 45 mm', 35, 45),
  PhotoPreset('2 × 2 inch', 50.8, 50.8),
  PhotoPreset('25 × 30 mm', 25, 30),
];

class EditorHome extends StatefulWidget {
  const EditorHome({super.key});
  @override State<EditorHome> createState() => _EditorHomeState();
}
class _EditorHomeState extends State<EditorHome> {
  final picker = ImagePicker();
  File? sourceFile;
  Uint8List? originalBytes;
  Uint8List? previewBytes;
  PhotoPreset selected = presets.first;
  double brightness = 0;
  bool busy = false;
  String status = 'Choose a photo to begin';

  Future<void> choose(ImageSource source) async {
    try {
      final x = await picker.pickImage(source: source, imageQuality: 100);
      if (x == null) return;
      final bytes = await File(x.path).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) throw Exception('এই ছবিটি পড়া যাচ্ছে না।');
      setState(() {
        sourceFile = File(x.path);
        originalBytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 96));
        brightness = 0;
        previewBytes = originalBytes;
        status = 'Photo loaded · ${decoded.width} × ${decoded.height}px';
      });
    } catch (e) {
      _message('Photo load failed: $e');
    }
  }

  Future<void> cropPhoto() async {
    if (sourceFile == null) return;
    try {
      final result = await ImageCropper().cropImage(
        sourcePath: sourceFile!.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Photo',
            toolbarColor: ink,
            toolbarWidgetColor: gold,
            activeControlsWidgetColor: gold,
            backgroundColor: ink,
            lockAspectRatio: false,
          ),
        ],
      );
      if (result == null) return;
      final bytes = await File(result.path).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return;
      setState(() {
        sourceFile = File(result.path);
        originalBytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 96));
        brightness = 0;
        previewBytes = originalBytes;
        status = 'Crop applied · ${decoded.width} × ${decoded.height}px';
      });
    } catch (e) {
      _message('Crop failed: $e');
    }
  }

  void updateBrightness(double value) {
    if (originalBytes == null) return;
    final decoded = img.decodeImage(originalBytes!);
    if (decoded == null) return;
    final adjusted = img.adjustColor(decoded, brightness: 1 + value);
    setState(() {
      brightness = value;
      previewBytes = Uint8List.fromList(img.encodeJpg(adjusted, quality: 92));
      status = 'Brightness ${value >= 0 ? '+' : ''}${(value * 100).round()}%';
    });
  }

  Future<void> exportPassportSheet() async {
    if (previewBytes == null) return;
    setState(() { busy = true; status = 'Preparing 300-DPI A4 sheet…'; });
    try {
      final decoded = img.decodeImage(previewBytes!);
      if (decoded == null) throw Exception('Invalid image');
      const dpi = 300;
      final sheetW = (210 / 25.4 * dpi).round();
      final sheetH = (297 / 25.4 * dpi).round();
      final photoW = selected.pxW;
      final photoH = selected.pxH;
      const margin = 90;
      const gap = 35;
      final cols = ((sheetW - 2 * margin + gap) / (photoW + gap)).floor();
      final rows = ((sheetH - 2 * margin + gap) / (photoH + gap)).floor();
      if (cols < 1 || rows < 1) throw Exception('Selected size is too large for A4.');
      final sheet = img.Image(width: sheetW, height: sheetH, numChannels: 3);
      img.fill(sheet, color: img.ColorRgb8(255, 255, 255));
      final fitted = img.copyResize(decoded, width: photoW, height: photoH,
          interpolation: img.Interpolation.average);
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final x = margin + c * (photoW + gap);
          final y = margin + r * (photoH + gap);
          img.compositeImage(sheet, fitted, dstX: x, dstY: y);
        }
      }
      final bytes = Uint8List.fromList(img.encodeJpg(sheet, quality: 96));
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/ZE_A4_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes, flush: true);
      setState(() { status = 'Saved A4 sheet · ${cols * rows} photos · 300 DPI'; });
      await Share.shareXFiles([XFile(file.path)], text: 'Studio ZE Creation · A4 Passport Photo Sheet');
    } catch (e) {
      _message('Export failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> exportSingle() async {
    if (previewBytes == null) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/ZE_Photo_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(previewBytes!, flush: true);
      setState(() => status = 'Edited photo saved');
      await Share.shareXFiles([XFile(file.path)], text: 'Edited by Studio ZE Creation');
    } catch (e) { _message('Save failed: $e'); }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('ZE  |  PHOTO STUDIO', style: TextStyle(letterSpacing: 1.5, fontWeight: FontWeight.w800)),
      actions: [IconButton(tooltip: 'Reset brightness', onPressed: originalBytes == null ? null : () => updateBrightness(0), icon: const Icon(Icons.restart_alt))],
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(colors: [Color(0xFF2B230E), Color(0xFF151515)]),
          border: Border.all(color: gold.withOpacity(.55)),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('STUDIO ZE CREATION', style: TextStyle(color: gold, letterSpacing: 2, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Passport Photo Maker', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          SizedBox(height: 4),
          Text('Edit • Size • Arrange • Export', style: TextStyle(color: Colors.white70)),
        ]),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _action('Gallery', Icons.photo_library_outlined, () => choose(ImageSource.gallery))),
        const SizedBox(width: 10),
        Expanded(child: _action('Camera', Icons.camera_alt_outlined, () => choose(ImageSource.camera))),
      ]),
      const SizedBox(height: 16),
      Container(
        height: 270, alignment: Alignment.center,
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
        child: previewBytes == null
          ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate_outlined, size: 48, color: gold), SizedBox(height: 10), Text('Select a photo to preview', style: TextStyle(color: Colors.white60))])
          : ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(previewBytes!, fit: BoxFit.contain, width: double.infinity, height: 260)),
      ),
      const SizedBox(height: 10),
      Text(status, style: const TextStyle(color: Colors.white60, fontSize: 12)),
      const SizedBox(height: 18),
      const Text('EDIT PHOTO', style: TextStyle(color: gold, letterSpacing: 1.4, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _action('Crop', Icons.crop, cropPhoto, enabled: previewBytes != null)),
        const SizedBox(width: 10),
        Expanded(child: _action('Rotate 90°', Icons.rotate_right, () {
          if (originalBytes == null) return;
          final decoded = img.decodeImage(originalBytes!);
          if (decoded == null) return;
          final rotated = img.copyRotate(decoded, angle: 90);
          final rotatedBytes = Uint8List.fromList(img.encodeJpg(rotated));
          final adjusted = img.adjustColor(rotated, brightness: 1 + brightness);
          setState(() {
            originalBytes = rotatedBytes;
            previewBytes = Uint8List.fromList(img.encodeJpg(adjusted, quality: 92));
            status = 'Rotated 90°';
          });
        }, enabled: previewBytes != null)),
      ]),
      const SizedBox(height: 14),
      Text('Brightness  ${(brightness * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w600)),
      Slider(value: brightness, min: -0.5, max: 0.5, onChanged: previewBytes == null ? null : updateBrightness),
      const Divider(color: Colors.white12, height: 28),
      const Text('PASSPORT PHOTO SIZE', style: TextStyle(color: gold, letterSpacing: 1.4, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      DropdownButtonFormField<PhotoPreset>(
        value: selected,
        dropdownColor: panel,
        decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Choose photo size'),
        items: presets.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
        onChanged: (p) => setState(() => selected = p ?? presets.first),
      ),
      const SizedBox(height: 8),
      Text('Export target: ${selected.pxW} × ${selected.pxH} px at 300 DPI', style: const TextStyle(color: Colors.white60, fontSize: 12)),
      const SizedBox(height: 14),
      FilledButton.icon(
        onPressed: previewBytes == null || busy ? null : exportPassportSheet,
        icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.grid_view),
        label: const Text('Create A4 Print Sheet'),
        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: ink, padding: const EdgeInsets.all(15)),
      ),
      const SizedBox(height: 9),
      OutlinedButton.icon(
        onPressed: previewBytes == null ? null : exportSingle,
        icon: const Icon(Icons.save_alt), label: const Text('Save / Share Edited Photo'),
        style: OutlinedButton.styleFrom(foregroundColor: gold, side: const BorderSide(color: gold), padding: const EdgeInsets.all(14)),
      ),
      const SizedBox(height: 14),
      const Text('Note: A4 sheet uses the selected size and fits the original photo to that rectangle. Confirm official passport/visa photo rules before printing.', style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.4)),
    ])),
  );

  Widget _action(String label, IconData icon, VoidCallback onTap, {bool enabled = true}) => OutlinedButton.icon(
    onPressed: enabled ? onTap : null, icon: Icon(icon, size: 18), label: Text(label),
    style: OutlinedButton.styleFrom(foregroundColor: gold, side: BorderSide(color: gold.withOpacity(.65)), padding: const EdgeInsets.symmetric(vertical: 13)),
  );
}
