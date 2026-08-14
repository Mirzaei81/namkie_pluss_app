import 'dart:io';

import 'package:flutter/material.dart';
import 'package:namaki_plus/theme/app_theme.dart';

enum OverlayOptions { add, remove, edit }

class ImageProgressController {
  final ValueNotifier<List<double>> progress = ValueNotifier<List<double>>([]);

  void updateProgress(double value, int index) {
    progress.value[index] = value;
  }

  void addProgress(double value) {
    progress.value.add(value);
  }

  void dispose() {
    progress.dispose();
  }
}

class ImageUploadWidget extends StatelessWidget {
  final List<File> images;
  final Function(int, OverlayOptions) onUploadMore;
  final ImageProgressController controller;

  const ImageUploadWidget({
    Key? key,
    required this.images,
    required this.onUploadMore,
    required this.controller,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${images.length} تصویر',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Image Grid
          images.isEmpty ? _buildEmptyState() : _buildImageGrid(),

          const SizedBox(height: 12),

          // Upload More Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => onUploadMore(images.length, OverlayOptions.add),
              icon: const Icon(Icons.add_photo_alternate),
              label: const Text('عکس جدید'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, size: 40, color: Colors.grey),
            SizedBox(height: 8),
            Text(
              'هیچ تصویری انتخاب نشده',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        return Stack(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    images[index],
                    fit: BoxFit.fill,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade200,
                        child: const Icon(
                          Icons.broken_image,
                          color: Colors.grey,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            // Overlay container with gradient background
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.3),
                      Colors.transparent,
                      Colors.black.withOpacity(0.3),
                    ],
                  ),
                ),
                child: Center(
                  child: ValueListenableBuilder<List<double>>(
                    valueListenable: controller.progress,
                    builder: (ctx, progress, child) =>
                        CircularProgressIndicator(value: progress[index]),
                  ),
                ),
              ),
            ),
            // Close button - top right
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: () => onCloseTap(index),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 16),
                ),
              ),
            ),
            // Edit button - top left
            Positioned(
              top: 4,
              left: 4,
              child: GestureDetector(
                onTap: () => onEditTap(index),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.edit, color: Colors.white, size: 16),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void onCloseTap(int index) {
    onUploadMore(index, OverlayOptions.remove);
  }

  void onEditTap(int index) {
    onUploadMore(index, OverlayOptions.edit);
  }
}
