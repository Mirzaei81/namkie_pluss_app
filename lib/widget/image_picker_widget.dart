import 'dart:io';

import 'package:flutter/material.dart';
import 'package:namaki_plus/config/api_config.dart';
import 'package:namaki_plus/theme/app_theme.dart';
import 'package:namaki_plus/utils.dart';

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
  final List<Either<File, String>> images;
  final Function(int, OverlayOptions) onUploadMore;
  final ImageProgressController controller;
  final bool editMode;

  const ImageUploadWidget({
    Key? key,
    required this.images,
    required this.onUploadMore,
    required this.controller,
    this.editMode = false,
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
          editMode
              ? SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        onUploadMore(images.length, OverlayOptions.add),
                    icon: const Icon(Icons.add_photo_alternate),
                    label: const Text('عکس جدید'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                )
              : SizedBox.shrink(),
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
        return GestureDetector(
          onTapDown: (_) => showFullScreen(context, index),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                    color: Colors.transparent,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: images[index].fold(
                      (left) => Image.file(
                        left,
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
                      (right) => Image.network(
                        ApiConfig.isSupabase
                            ? 'https://trnnpjiialscjqpphhee.supabase.co/storage/v1/object/public/$right'
                            : '${ApiConfig.baseUrl}/$right',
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
              ),
              // Overlay container with gradient backgr},                                                            ound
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
                  child: editMode
                      ? Center(
                          child: ValueListenableBuilder<List<double>>(
                            valueListenable: controller.progress,
                            builder: (ctx, progress, child) =>
                                (0 < progress[index] && progress[index] < 1)
                                ? CircularProgressIndicator(
                                    value: progress[index],
                                  )
                                : SizedBox.shrink(),
                          ),
                        )
                      : SizedBox.shrink(),
                ),
              ),
              // Close button - top right
              if (editMode) ...[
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
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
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
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<dynamic> showFullScreen(BuildContext context, int i) {
    var index = i;
    return showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        child: StatefulBuilder(
          builder: (BuildContext context, setStateM) => Stack(
            children: [
              Positioned.fill(
                child: Container(
                  margin: EdgeInsets.all(48),
                  color: Colors.transparent,
                  child: images[index].fold(
                    (left) => Image.file(
                      left,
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
                    (right) => Image.network(
                      ApiConfig.isSupabase
                          ? 'https://trnnpjiialscjqpphhee.supabase.co/storage/v1/object/public/$right'
                          : '${ApiConfig.baseUrl}/$right',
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

              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Icon(Icons.close, color: Colors.white, size: 32),
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).size.height / 2,
                right: 10,
                child: GestureDetector(
                  onTap: () => setStateM(() {
                    index = (index - 1) % images.length;
                  }),
                  child: Icon(Icons.arrow_back, color: Colors.white, size: 32),
                ),
              ),
              Positioned(
                top: MediaQuery.of(context).size.height / 2,
                left: 10,
                child: GestureDetector(
                  onTap: () => setStateM(() {
                    index = (index + 1) % images.length;
                  }),
                  child: Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void onCloseTap(int index) {
    onUploadMore(index, OverlayOptions.remove);
  }

  void onEditTap(int index) {
    onUploadMore(index, OverlayOptions.edit);
  }
}
