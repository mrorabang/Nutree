import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/tdee_calculator.dart';
import '../../models/nutrition_models.dart';
import '../../state/app_controller.dart';
import '../theme/nutree_theme.dart';

class BodyProgressScreen extends StatefulWidget {
  const BodyProgressScreen({
    super.key,
    required this.controller,
    this.openScanTab = false,
  });

  final AppController controller;
  final bool openScanTab;

  @override
  State<BodyProgressScreen> createState() => _BodyProgressScreenState();
}

class _BodyProgressScreenState extends State<BodyProgressScreen> {
  final _picker = ImagePicker();
  late int _tabIndex; // 0 = Ảnh tiến độ, 1 = Body Scan số đo

  String? _frontScanPath;
  String? _sideScanPath;
  late TextEditingController _neckCtrl;
  late TextEditingController _waistCtrl;
  late TextEditingController _hipCtrl;
  late TextEditingController _weightCtrl;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.openScanTab ? 1 : 0;
    final last = widget.controller.bodyMeasurements.isNotEmpty
        ? widget.controller.bodyMeasurements.first
        : null;
    _neckCtrl =
        TextEditingController(text: (last?.neckCm ?? 37.0).toStringAsFixed(1));
    _waistCtrl =
        TextEditingController(text: (last?.waistCm ?? 78.0).toStringAsFixed(1));
    _hipCtrl =
        TextEditingController(text: (last?.hipCm ?? 94.0).toStringAsFixed(1));
    _weightCtrl = TextEditingController(
        text: widget.controller.profile.weightKg.toStringAsFixed(1));
  }

  @override
  void dispose() {
    _neckCtrl.dispose();
    _waistCtrl.dispose();
    _hipCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  Future<String> _saveLocalPhoto(String sourcePath, String prefix) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'body_photos'));
    if (!await folder.exists()) await folder.create(recursive: true);
    final dest = p.join(
      folder.path,
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await File(sourcePath).copy(dest);
    return dest;
  }

  Future<void> _addProgressPhoto(String angle, ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return;
    final saved = await _saveLocalPhoto(picked.path, 'progress_$angle');
    await widget.controller.addBodyPhoto(
      BodyProgressPhoto(
        takenAt: DateTime.now(),
        angle: angle,
        imagePath: saved,
        weightKg: widget.controller.profile.weightKg,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu ảnh tiến độ trên máy')),
      );
    }
  }

  Future<void> _pickBodyScanPose(bool isFront) async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1400,
      imageQuality: 85,
    );
    if (picked == null) return;
    final saved =
        await _saveLocalPhoto(picked.path, isFront ? 'scan_front' : 'scan_side');
    setState(() {
      if (isFront) {
        _frontScanPath = saved;
      } else {
        _sideScanPath = saved;
      }
    });
  }

  Future<void> _saveBodyMeasurement() async {
    final neck = double.tryParse(_neckCtrl.text.replaceAll(',', '.')) ?? 37.0;
    final waist = double.tryParse(_waistCtrl.text.replaceAll(',', '.')) ?? 78.0;
    final hip = double.tryParse(_hipCtrl.text.replaceAll(',', '.'));
    final weight = double.tryParse(_weightCtrl.text.replaceAll(',', '.')) ??
        widget.controller.profile.weightKg;
    final profile = widget.controller.profile;

    final bf = TdeeCalculator.estimateBodyFatNavy(
      sex: profile.sex,
      heightCm: profile.heightCm,
      neckCm: neck,
      waistCm: waist,
      hipCm: hip,
    );

    await widget.controller.addBodyMeasurement(
      BodyMeasurement(
        measuredAt: DateTime.now(),
        heightCm: profile.heightCm,
        weightKg: weight,
        neckCm: neck,
        waistCm: waist,
        hipCm: hip,
        estimatedBodyFatPct: double.parse(bf.toStringAsFixed(1)),
        frontImagePath: _frontScanPath,
        sideImagePath: _sideScanPath,
      ),
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Đã lưu Body Scan: ~${bf.toStringAsFixed(1)}% mỡ cơ thể'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final photos = widget.controller.bodyPhotos;
        final measurements = widget.controller.bodyMeasurements;

        return Scaffold(
          backgroundColor: NutreeColors.background,
          appBar: AppBar(
            title: const Text(
              'Cơ thể & Body Scan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7E3DA),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _segBtn(0, 'Ảnh tiến độ'),
                    _segBtn(1, 'Body Scan'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_tabIndex == 0) ...[
                _buildBeforeAfterCard(photos),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            _addProgressPhoto('front', ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Chụp ảnh mới'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _addProgressPhoto('front', ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Từ thư viện'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Lịch sử ảnh (Lưu 100% trên máy)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (photos.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: nutreeCardDecoration(),
                    child: const Text(
                      'Chưa có ảnh tiến độ. Chụp ảnh đầu tiên để theo dõi sự thay đổi vóc dáng.',
                      style: TextStyle(color: NutreeColors.inkMuted),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: photos.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.78,
                    ),
                    itemBuilder: (_, idx) {
                      final ph = photos[idx];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              File(ph.imagePath),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: NutreeColors.surfaceMuted,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                            Positioned(
                              left: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.58),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${DateFormat('dd/MM').format(ph.takenAt)}${ph.weightKg != null ? ' • ${ph.weightKg!.toStringAsFixed(1)}kg' : ''}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 4,
                              top: 4,
                              child: IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.45),
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(Icons.delete_outline, size: 17),
                                onPressed: ph.id == null
                                    ? null
                                    : () => widget.controller
                                        .deleteBodyPhoto(ph.id!),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ] else ...[
                _buildBodyScanGuideCard(measurements),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _segBtn(int idx, String label) {
    final active = _tabIndex == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tabIndex = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? NutreeColors.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: active ? Colors.white : NutreeColors.ink,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBeforeAfterCard(List<BodyProgressPhoto> photos) {
    final before = photos.isNotEmpty ? photos.last : null;
    final after = photos.length >= 2 ? photos.first : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: nutreeCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'So sánh Trước & Sau',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _photoSlot('Trước', before)),
              const SizedBox(width: 10),
              Expanded(child: _photoSlot('Sau', after ?? before)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _photoSlot(String label, BodyProgressPhoto? photo) {
    return AspectRatio(
      aspectRatio: 0.78,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: photo == null
            ? Container(
                color: NutreeColors.surfaceSoft,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/body_scan/woman_day_one.webp',
                      height: 80,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.person_outline, size: 42),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: NutreeColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(photo.imagePath), fit: BoxFit.cover),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$label, ${DateFormat('dd/MM').format(photo.takenAt)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildBodyScanGuideCard(List<BodyMeasurement> measurements) {
    final isMale = widget.controller.profile.sex == Sex.male;
    final frontArt = isMale
        ? 'assets/images/body_scan/man_front.webp'
        : 'assets/images/body_scan/woman_front.webp';
    final sideArt = isMale
        ? 'assets/images/body_scan/man_side.webp'
        : 'assets/images/body_scan/woman_side.webp';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: nutreeCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Số đo cơ thể, chỉ cần điện thoại',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: NutreeColors.forest,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '2 tư thế: mặt trước & mặt nghiêng. Ảnh chỉ nằm trên máy bạn.',
                style: TextStyle(fontSize: 13, color: NutreeColors.inkMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _pickBodyScanPose(true),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: NutreeColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: NutreeColors.border),
                        ),
                        child: Column(
                          children: [
                            if (_frontScanPath != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  File(_frontScanPath!),
                                  height: 110,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Image.asset(frontArt, height: 110),
                            const SizedBox(height: 6),
                            const Text('1. Mặt trước',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _pickBodyScanPose(false),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: NutreeColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: NutreeColors.border),
                        ),
                        child: Column(
                          children: [
                            if (_sideScanPath != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  File(_sideScanPath!),
                                  height: 110,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Image.asset(sideArt, height: 110),
                            const SizedBox(height: 6),
                            const Text('2. Mặt nghiêng',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Nhập số đo ước tính % mỡ (U.S. Navy)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weightCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Cân (kg)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _neckCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Cổ (cm)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _waistCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Eo (cm)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _hipCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Hông (cm)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saveBodyMeasurement,
                  child: const Text('Tính % mỡ & Lưu Body Scan'),
                ),
              ),
            ],
          ),
        ),
        if (measurements.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Lịch sử Body Scan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ...measurements.map(
            (m) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: nutreeCardDecoration(radius: 18),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: NutreeColors.tealSoft,
                  child: Icon(Icons.accessibility_new,
                      color: NutreeColors.teal),
                ),
                title: Text(
                  '~${m.estimatedBodyFatPct.toStringAsFixed(1)}% mỡ • Eo ${m.waistCm.toStringAsFixed(0)} cm',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${DateFormat('dd/MM/yyyy').format(m.measuredAt)} • ${m.weightKg.toStringAsFixed(1)} kg',
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
