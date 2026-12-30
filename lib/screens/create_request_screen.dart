import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:namaki_plus/models/category.dart';
import 'package:namaki_plus/models/recycle_request.dart';
import 'package:namaki_plus/services/api_client.dart';
import 'package:namaki_plus/services/error_reporter.dart';
import 'package:namaki_plus/services/map_service.dart';
import 'package:namaki_plus/services/requests_service.dart';
import 'package:namaki_plus/utils.dart';
import 'package:namaki_plus/widget/image_picker_widget.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/widgets.dart';
import 'verification_screen.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  Category? _category;
  String? _subtype;
  String? _subtypeId;
  final _weight = TextEditingController();
  final _price = TextEditingController();
  final _address = List.generate(10, (_) => TextEditingController());
  final _note = TextEditingController();
  List<double> _lat = List.filled(10, 0);
  List<double> _lng = List.filled(10, 0);
  List<Timer?> _debounceTimer = List.filled(10, null);
  final List<bool> _locked = List.filled(10, false);
  int size = 1;
  bool _loading = false;

  @override
  void initState() {
    for (var i = 0; i < 10; i++) {
      _debounceTimer[i] = Timer(Duration(seconds: 5), () async {
        if (_address[i].text.isNotEmpty && _lat[i] == 0 && _lng[i] == 0) {
          LatLng pos = await MapService.instance.requestLatLng(
            _address[i].text.trim(),
          );
          _lat[i] = pos.latitude;
          _lng[i] = pos.longitude;
        }
      });
    }
    setState(() {
      _loading = false;
    });
    super.initState();
  }

  @override
  void dispose() {
    _weight.dispose();
    _price.dispose();
    for (var addres in _address) {
      addres.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  Future<void> handleMapDiag(BuildContext context, int idx) async {
    if (context.mounted && _address[idx]!.text.isEmpty && !_locked[idx]) {
      setState(() {
        _locked[idx] = true;
      });

      var loc = await MapService.instance.getCurrentLocation();
      if (!mounted) return;
      if (!loc.$2) {
        ScaffoldMessenger.of(
          // ignore: use_build_context_synchronously
          context,
        ).showSnackBar(SnackBar(content: Text('خطا در دریافت مختصات')));
        setState(() {
          _locked[idx] = false;
        });
        return;
      }
      MapService.instance.showMapDialog(
        // ignore: use_build_context_synchronously
        context,
        loc.$1,
        callback: (context, loc) async {
          Navigator.of(context).pop();

          setState(() {
            _locked[idx] = false;
          });
          if (loc != null) {
            _address[idx].text = "در حال دریافت آدرس";
            try {
              var result = await MapService.instance.requestAddress(loc);
              _address[idx].text = result.address;
              _lat[idx] = loc.latitude;
              _lng[idx] = loc.longitude;
            } catch (e, s) {
              ErrorReporter.instance.reportError(
                e,
                stackTrace: s,
                context: 'CreateRequestScreen: requestAddress',
              );
              if (context.mounted) {
                _address[idx].text = "ادرس برسی شود";
              }
              print(e);
            }
          }
        },
      );
    }
  }

  void removeAddress(int idx) {
    setState(() {
      size -= 1;
      _loading = false;
    });
  }

  void addNewAddress() {
    setState(() {
      size += 1;
      _loading = false;
    });
  }

  num get _total {
    final w = num.tryParse(_weight.text.trim()) ?? 0;
    return w * (_category?.basePrice ?? 0);
  }

  Future<void> _submit() async {
    final app = context.read<AppState>();
    final u = app.user!;
    if (_category == null) {
      _toast('یک دسته بازیافت انتخاب کنید');
      return;
    }
    if (_subtype == null) {
      _toast('یک زیردسته بازیافت انتخاب کنید');
      return;
    }
    print(_subtypeId);
    if (_subtype == null || _subtype == null) {
      _toast('نوع بازیافت را مشخص کنید');
      return;
    }
    final w = num.tryParse(_weight.text.trim());
    if (w == null || w <= 0) {
      _toast('مقدار را به‌درستی وارد کنید');
      return;
    }
    if (_address.sublist(0, size).any((e) => (e.text.trim().length < 6))) {
      _toast('آدرس را کامل وارد کنید');
      return;
    }
    if (kDebugMode) {
      _lat[0] = 35.6997;
      _lng[0] = 51.3372;
    }
    if (_lat.length != _address.length ||
        _lng.length != _address.length ||
        _lat[0] == 0) {
      _toast('لطفاً موقعیت مکانی را روی نقشه مشخص کنید');
      return;
    }
    setState(() => _loading = true);
    var item = RecycleRequestItem(
      categoryId: _category!.id,
      subCategoryId: _subtypeId!,
      categoryName: "",
      categoryIcon: "",
      quantity: 1,
      unitWeight: num.tryParse(_weight.text) ?? 0,
      unitPrice: num.tryParse(_price.text) ?? 0,
      total: num.tryParse(_price.text) ?? 0,
      subCategoryName: '',
    );
    var req = RecycleRequest(
      id: "t",
      address: _address.sublist(0, size).map((t) => t.text).toSet(),
      title: '',
      userId: app.user!.id,
      status: 'pending',
      latitude: _lat.sublist(0, size).toSet() as LinkedHashSet<double>,
      longitude: _lng.sublist(0, size).toSet() as LinkedHashSet<double>,
      totalAmount: double.tryParse(_price.text) ?? 0,
      commission: 0,
      netAmount: double.tryParse(_price.text) ?? 0,
      items: {item},
      offers: {},
      photos: _uploadedFileUrls,
    );
    try {
      app.newRequest(
        await RequestsService.instance.create(req, items: [item.toJson()]),
      );
    } on ApiException catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'CreateRequestScreen: createRequest',
      );
      print(s);
      _toast(e.message);
      setState(() {
        _loading = false;
      });
      return;
    } on Exception catch (e, s) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: s,
        context: 'CreateRequestScreen: createRequest',
      );
      print("$e, $s");
      _toast("خطا در ثبت محصول");
      setState(() {
        _loading = false;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
    });
    setState(() {
      if (!kDebugMode) {
        _category = null;
        _subtype = null;
        _weight.clear();
        _address.forEach((a) => a.clear());
        _note.clear();
        _lat = List.filled(10, 0);
        _lng = List.filled(10, 0);
        _uploadedFileUrls.clear();
        _images.clear();
      }
    });
    await Provider.of<AppState>(context, listen: false).loadAllRequests();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('درخواست جمع‌آوری با موفقیت ثبت شد ✅'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  final ImageProgressController _progressController = ImageProgressController();
  List<String> _uploadedFileUrls = [];
  List<Either<File, String>> _images = [];
  final ImagePicker _picker = ImagePicker();
  Future<void> _pickImage(int index, OverlayOptions option) async {
    if (option == OverlayOptions.remove) {
      setState(() {
        _images.removeAt(index);
      });
      return;
    }
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        final file = File(image.path);
        setState(() {
          if (option == OverlayOptions.edit) {
            _images[index] = Left(file);
            _progressController.updateProgress(0, index);
          } else {
            _images.add(Left(file));
            _progressController.addProgress(0);
          }
        });
        final i = _images.length - 1;
        final fileSize = await file.length();
        try {
          final url = await RequestsService.instance.upload(file, (prog) {
            final data = jsonDecode(prog) as Map<String, dynamic>;
            if (data.containsKey("url")) {
              if (option == OverlayOptions.edit) {
                setState(() => _uploadedFileUrls[index] = data["url"]);
              } else {
                setState(() => _uploadedFileUrls.add(data["url"]));
              }
            } else {
              _progressController.updateProgress(
                data["chunkIndex"] / (data["chunkSize"] / fileSize),
                i,
              );
            }
          });
        } catch (e, st) {
          ErrorReporter.instance.reportError(
            e,
            stackTrace: st,
            context: 'CreateRequestScreen: upload image',
          );
          debugPrint(e.toString());
          debugPrint(st.toString());
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text(
                'خطا در ارسال: $e',
                style: TextStyle(color: AppColors.errorSoft),
              ),
            ),
          );
        }
      }
    } catch (e, st) {
      ErrorReporter.instance.reportError(
        e,
        stackTrace: st,
        context: 'CreateRequestScreen: pick/upload image',
      );
      print(e);
    }
  }

  void _toast(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(m), backgroundColor: AppColors.error));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final verified = app.user?.isVerified == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ثبت درخواست جمع‌آوری'),
        automaticallyImplyLeading: false,
      ),
      body: !verified
          ? _needVerify(context)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeader(
                    title: 'دسته بازیافت',
                    icon: Icons.category_rounded,
                  ),
                  const SizedBox(height: 12),
                  _categoryGrid(),
                  if (_category != null) ...[
                    const SizedBox(height: 20),
                    const SectionHeader(
                      title: 'نوع بازیافت',
                      icon: Icons.label_rounded,
                    ),
                    const SizedBox(height: 12),
                    _subtypeChips(),
                  ],
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'مقدار',
                    icon: Icons.scale_rounded,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _weight,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      hintText: 'مقدار ',
                      prefixIcon: const Icon(Icons.scale_rounded),
                      suffixText: 'لطفا بیش از یک کیلو ',
                    ),
                  ),
                  // const SizedBox(height: 20),
                  // const SectionHeader(
                  //   title: 'قیمت',
                  //   icon: Icons.attach_money_outlined,
                  // ),
                  // const SizedBox(height: 12),
                  // TextField(
                  //   controller: _price,
                  //   keyboardType: TextInputType.number,
                  //   style: const TextStyle(
                  //     fontSize: 18,
                  //     color: Colors.black,
                  //     fontWeight: FontWeight.w700,
                  //     letterSpacing: 1.5,
                  //   ),

                  //   inputFormatters: [
                  //     FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  //   ],
                  //   decoration: InputDecoration(
                  //     hintText: 'قیمت',
                  //     prefixIcon: const Icon(Icons.attach_money_outlined),
                  //     suffixText: 'تومان',
                  //   ),
                  // ),
                  if (_category != null && _total > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.payments_rounded,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'قیمت تخمینی: ',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${formatPrice(_total)} ریال',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'آدرس و موقعیت',
                    icon: Icons.location_on_rounded,
                  ),
                  const SizedBox(height: 12),
                  for (int i = 0; i < size; i++)
                    Column(children: [_locationCard(i), SizedBox(height: 8)]),
                  const SizedBox(height: 20),
                  size == 10
                      ? SizedBox.shrink()
                      : ElevatedButton(
                          onPressed: addNewAddress,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("اضافه کردن ادرس جدید"),
                              SizedBox(width: 4),
                              Icon(Icons.add, size: 24),
                            ],
                          ),
                        ),
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'تصاویر (اختیاری)',
                    icon: Icons.image,
                  ),
                  ImageUploadWidget(
                    images: _images,
                    onUploadMore: _pickImage,
                    controller: _progressController,
                    editMode: true,
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader(
                    title: 'توضیحات (اختیاری)',
                    icon: Icons.notes_rounded,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _note,
                    maxLines: 2,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'توضیحات اضافی درباره ضایعات',
                    ),
                  ),
                  const SizedBox(height: 24),
                  GradientButton(
                    label: 'ثبت درخواست',
                    icon: Icons.check_circle_rounded,
                    loading: _loading,
                    onPressed: _loading ? null : _submit,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  Widget _categoryGrid() {
    final cats = Provider.of<AppState>(context).categories;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cats.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, i) {
        final c = cats[i];
        final selected = _category?.id == c.id;
        return GestureDetector(
          onTap: () => setState(() {
            _category = c;
            _subtype = null;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selected ? AppColors.primarySoft : Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.divider,
                width: selected ? 1.8 : 1,
              ),
              boxShadow: selected ? null : AppShadows.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(c.icon, style: GoogleFonts.notoColorEmoji(fontSize: 24)),
                const SizedBox(height: 6),
                Text(
                  c.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.primaryDark : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _subtypeChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _category!.subcats.map((s) {
        final selected = _subtype == s.name;
        return GestureDetector(
          onTap: () => setState(() {
            _subtype = s.name;
            _subtypeId = s.id;
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.divider,
              ),
            ),
            child: Text(
              s.name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textMuted,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _locationCard(int idx) {
    return Stack(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () async {
            await handleMapDiag(context, idx);
          },
          child: AbsorbPointer(
            absorbing: _address[idx].text.isEmpty,
            child: TextField(
              controller: _address[idx],
              maxLines: 2,
              style: TextStyle(color: Colors.black),
              decoration: InputDecoration(
                hintText: 'آدرس محل تحویل',
                prefixIcon: GestureDetector(
                  onTap: () async {
                    await handleMapDiag(context, idx);
                  },
                  child: !_locked[idx]
                      ? Icon(Icons.location_on)
                      : const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
        idx == 0
            ? SizedBox.shrink()
            : Positioned(
                top: 0,
                left: 0,
                child: GestureDetector(
                  onTap: () => removeAddress(idx),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red,
                    ),
                    child: Icon(Icons.remove, color: Colors.white, size: 16),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _needVerify(BuildContext context) {
    return EmptyState(
      icon: Icons.verified_user_rounded,
      title: 'ابتدا احراز هویت کنید',
      subtitle:
          'برای ثبت درخواست جمع‌آوری، باید اطلاعات هویتی خود را تأیید کنید.',
      action: SizedBox(
        width: 220,
        child: GradientButton(
          label: 'شروع احراز هویت',
          icon: Icons.shield_rounded,
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const VerificationScreen()),
            );
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }
}
