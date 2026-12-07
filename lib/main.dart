import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final bool isFirstLaunch = !(prefs.getBool('onboarding_done') ?? false);
  runApp(MyBeautyApp(isFirstLaunch: isFirstLaunch));
}

class MyBeautyApp extends StatelessWidget {
  final bool isFirstLaunch;
  const MyBeautyApp({super.key, required this.isFirstLaunch});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'МОЙ бьюти',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE91E63),
          surface: const Color(0xFFFFF8FA),
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: isFirstLaunch
          ? const OnboardingScreen(isFromSettings: false)
          : const HomeCalendarScreen(),
    );
  }
}

class BeautyProduct {
  String id;
  String category; // 'face' или 'hair'
  String brand;
  String name;
  String step;
  String timeOfDay;
  String activeIngredient;
  String startDate;
  String expiryDate;
  String feedbackStatus;
  String maskEffect;

  BeautyProduct({
    required this.id,
    this.category = 'face',
    required this.brand,
    required this.name,
    required this.step,
    required this.timeOfDay,
    this.activeIngredient = '',
    this.startDate = '',
    this.expiryDate = '',
    this.feedbackStatus = '',
    this.maskEffect = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'brand': brand,
        'name': name,
        'step': step,
        'timeOfDay': timeOfDay,
        'activeIngredient': activeIngredient,
        'startDate': startDate,
        'expiryDate': expiryDate,
        'feedbackStatus': feedbackStatus,
        'maskEffect': maskEffect,
      };

  factory BeautyProduct.fromJson(Map<String, dynamic> json) => BeautyProduct(
        id: (json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString()).toString(),
        category: (json['category'] ?? 'face').toString(),
        brand: (json['brand'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        step: (json['step'] ?? 'крем').toString(),
        timeOfDay: (json['timeOfDay'] ?? 'оба').toString(),
        activeIngredient: (json['activeIngredient'] ?? '').toString(),
        startDate: (json['startDate'] ?? '').toString(),
        expiryDate: (json['expiryDate'] ?? '').toString(),
        feedbackStatus: (json['feedbackStatus'] ?? '').toString(),
        maskEffect: (json['maskEffect'] ?? '').toString(),
      );
}

class StorageService {
  static const String _productsKey = 'beauty_products_list';
  static const String _tasksKey = 'selected_skin_tasks';
  static const String _checksKey = 'completed_checks_map';
  static const String _hairModeKey = 'hair_conditioner_mode_map';

  static Future<List<BeautyProduct>> loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_productsKey);
    if (raw == null) return [];
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => BeautyProduct.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> saveProducts(List<BeautyProduct> products) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(products.map((e) => e.toJson()).toList());
    await prefs.setString(_productsKey, encoded);
  }

  static Future<List<String>> loadSkinTasks() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_tasksKey) ?? <String>['Увлажнение и сияние'];
  }

  static Future<void> saveSkinTasks(List<String> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_tasksKey, tasks);
    await prefs.setBool('onboarding_done', true);
  }

  static Future<Map<String, bool>> loadCompletedChecks() async {
    final prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_checksKey);
    if (raw == null) return <String, bool>{};
    final Map<String, dynamic> decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, v == true));
  }

  static Future<void> saveCompletedChecks(Map<String, bool> checks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_checksKey, jsonEncode(checks));
  }

  static Future<Map<String, String>> loadHairModes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_hairModeKey);
    if (raw == null) return <String, String>{};
    final Map<String, dynamic> decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, v.toString()));
  }

  static Future<void> saveHairModes(Map<String, String> modes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_hairModeKey, jsonEncode(modes));
  }
}

class OnboardingScreen extends StatefulWidget {
  final bool isFromSettings;
  const OnboardingScreen({super.key, required this.isFromSettings});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final List<String> allTasks = const <String>[
    'Увлажнение и сияние',
    'Антивозрастной уход (лифтинг)',
    'Борьба с высыпаниями и акне',
    'Ровный тон и пигментация',
    'Успокоение и восстановление барьера',
    'Сужение пор и матирование',
  ];

  List<String> selectedTasks = <String>[];

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final saved = await StorageService.loadSkinTasks();
    if (mounted && widget.isFromSettings) {
      setState(() => selectedTasks = List<String>.from(saved));
    }
  }

  Future<void> _continue() async {
    if (selectedTasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите хотя бы одну задачу ухода')),
      );
      return;
    }
    await StorageService.saveSkinTasks(selectedTasks);
    if (!mounted) return;
    if (widget.isFromSettings) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => const HomeCalendarScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F8),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.pink.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  size: 72,
                  color: Color(0xFFD81B60),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Привет, Натали!\nЭто твой ежедневный бьюти план',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4A1525),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Выбери главные задачи для твоей кожи:',
                style: TextStyle(fontSize: 15, color: Colors.black54),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  itemCount: allTasks.length,
                  itemBuilder: (context, index) {
                    final task = allTasks[index];
                    final isSelected = selectedTasks.contains(task);
                    return Card(
                      elevation: 0,
                      color: isSelected ? const Color(0xFFFCE4EC) : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isSelected
                              ? const Color(0xFFD81B60)
                              : Colors.grey.shade200,
                        ),
                      ),
                      child: CheckboxListTile(
                        title: Text(
                          task,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        activeColor: const Color(0xFFD81B60),
                        value: isSelected,
                        onChanged: (bool? val) {
                          setState(() {
                            if (val == true) {
                              selectedTasks.add(task);
                            } else {
                              selectedTasks.remove(task);
                            }
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD81B60),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _continue,
                  child: Text(
                    widget.isFromSettings ? 'Сохранить изменения' : 'Начать уход',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddProductScreen extends StatefulWidget {
  final BeautyProduct? existingProduct;
  final bool isMaskMode;
  final String initialCategory;

  const AddProductScreen({
    super.key,
    this.existingProduct,
    this.isMaskMode = false,
    this.initialCategory = 'face',
  });

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _brandController;
  late TextEditingController _nameController;
  late TextEditingController _activeController;
  late TextEditingController _startDateController;
  late TextEditingController _expiryDateController;

  String selectedCategory = 'face';
  String selectedStep = 'пенка/гель';
  String selectedTime = 'оба';
  String selectedMaskEffect = 'Увлажнение и восстановление';

  final List<String> faceStepsList = const <String>[
    'демакияж / гидрофильное масло',
    'пенка/гель',
    'энзимная пудра',
    'тонер',
    'сыворотка',
    'крем вокруг глаз',
    'крем',
    'spf защита',
    'маска',
  ];

  final List<String> hairStepsList = const <String>[
    'шампунь',
    'тоник для кожи головы',
    'бальзам',
    'маска для волос',
    'масло для волос',
  ];

  final List<String> timeOptions = const <String>['утро', 'вечер', 'оба'];

  final List<String> maskEffects = const <String>[
    'Увлажнение и восстановление',
    'Сияние и ровный тон',
    'Очищение и сужение пор',
    'Лифтинг и питание',
    'Успокаивающий SOS-эффект',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _brandController = TextEditingController(text: p?.brand ?? '');
    _nameController = TextEditingController(text: p?.name ?? '');
    _activeController = TextEditingController(text: p?.activeIngredient ?? '');
    _startDateController = TextEditingController(text: p?.startDate ?? '');
    _expiryDateController = TextEditingController(text: p?.expiryDate ?? '');

    if (p != null) {
      selectedCategory = p.category;
      final currentList = selectedCategory == 'hair' ? hairStepsList : faceStepsList;
      selectedStep = currentList.contains(p.step) ? p.step : currentList.first;
      selectedTime = timeOptions.contains(p.timeOfDay) ? p.timeOfDay : 'оба';
      if (p.maskEffect.isNotEmpty) selectedMaskEffect = p.maskEffect;
    } else {
      selectedCategory = widget.initialCategory;
      if (widget.isMaskMode) {
        selectedCategory = 'face';
        selectedStep = 'маска';
        selectedTime = 'вечер';
      } else {
        selectedStep = selectedCategory == 'hair' ? 'шампунь' : 'пенка/гель';
      }
    }
  }

  @override
  void dispose() {
    _brandController.dispose();
    _nameController.dispose();
    _activeController.dispose();
    _startDateController.dispose();
    _expiryDateController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final product = BeautyProduct(
      id: widget.existingProduct?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      category: selectedCategory,
      brand: _brandController.text.trim(),
      name: _nameController.text.trim(),
      step: selectedStep,
      timeOfDay: selectedCategory == 'hair' ? 'оба' : selectedTime,
      activeIngredient: _activeController.text.trim(),
      startDate: _startDateController.text.trim(),
      expiryDate: _expiryDateController.text.trim(),
      feedbackStatus: widget.existingProduct?.feedbackStatus ?? '',
      maskEffect: selectedStep == 'маска' ? selectedMaskEffect : '',
    );

    Navigator.pop(context, product);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingProduct != null;
    final stepsList = selectedCategory == 'hair' ? hairStepsList : faceStepsList;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isMaskMode
              ? 'Добавить маску для лица'
              : (isEditing ? 'Редактировать средство' : 'Новое средство'),
        ),
        backgroundColor: const Color(0xFFFFF8FA),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!widget.isMaskMode) ...[
              SegmentedButton<String>(
                segments: const <ButtonSegment<String>>[
                  ButtonSegment<String>(
                    value: 'face',
                    label: Text('Лицо'),
                    icon: Icon(Icons.face_outlined),
                  ),
                  ButtonSegment<String>(
                    value: 'hair',
                    label: Text('Волосы и голова'),
                    icon: Icon(Icons.content_cut_outlined),
                  ),
                ],
                selected: <String>{selectedCategory},
                onSelectionChanged: (Set<String> newSelection) {
                  setState(() {
                    selectedCategory = newSelection.first;
                    selectedStep = selectedCategory == 'hair'
                        ? hairStepsList.first
                        : faceStepsList.first;
                  });
                },
              ),
              const SizedBox(height: 16),
            ],
            DropdownButtonFormField<String>(
              value: stepsList.contains(selectedStep) ? selectedStep : stepsList.first,
              decoration: const InputDecoration(
                labelText: 'Этап / тип средства',
                border: OutlineInputBorder(),
              ),
              items: stepsList
                  .map((String s) => DropdownMenuItem<String>(value: s, child: Text(s)))
                  .toList(),
              onChanged: (String? val) {
                if (val != null) setState(() => selectedStep = val);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _brandController,
              decoration: const InputDecoration(
                labelText: 'Бренд (например, La Roche, Kerastase)',
                border: OutlineInputBorder(),
              ),
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Укажите бренд' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Название средства',
                border: OutlineInputBorder(),
              ),
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty) ? 'Укажите название' : null,
            ),
            const SizedBox(height: 14),
            if (selectedCategory == 'face') ...[
              DropdownButtonFormField<String>(
                value: selectedTime,
                decoration: const InputDecoration(
                  labelText: 'Время применения',
                  border: OutlineInputBorder(),
                ),
                items: timeOptions
                    .map((String t) => DropdownMenuItem<String>(value: t, child: Text(t)))
                    .toList(),
                onChanged: (String? val) {
                  if (val != null) setState(() => selectedTime = val);
                },
              ),
              const SizedBox(height: 14),
            ],
            if (selectedStep == 'маска') ...[
              DropdownButtonFormField<String>(
                value: selectedMaskEffect,
                decoration: const InputDecoration(
                  labelText: 'Ожидаемый эффект маски',
                  border: OutlineInputBorder(),
                ),
                items: maskEffects
                    .map((String m) => DropdownMenuItem<String>(value: m, child: Text(m)))
                    .toList(),
                onChanged: (String? val) {
                  if (val != null) setState(() => selectedMaskEffect = val);
                },
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _activeController,
              decoration: const InputDecoration(
                labelText: 'Активный компонент (ретинол, кислоты, витамин С, ниацинамид)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _startDateController,
                    decoration: const InputDecoration(
                      labelText: 'Дата открытия',
                      hintText: '01.12.2026',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _expiryDateController,
                    decoration: const InputDecoration(
                      labelText: 'Срок годности до',
                      hintText: '01.06.2027',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD81B60),
                  foregroundColor: Colors.white,
                ),
                onPressed: _save,
                child: const Text(
                  'Сохранить в косметичку',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeCalendarScreen extends StatefulWidget {
  const HomeCalendarScreen({super.key});

  @override
  State<HomeCalendarScreen> createState() => _HomeCalendarScreenState();
}

class _HomeCalendarScreenState extends State<HomeCalendarScreen> {
  int _currentTab = 0; // 0 - Лицо, 1 - Волосы, 2 - Календарь, 3 - Косметичка
  DateTime selectedDate = DateTime.now();
  DateTime calendarMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  List<BeautyProduct> products = <BeautyProduct>[];
  List<String> skinTasks = <String>[];
  Map<String, bool> completedChecks = <String, bool>{};
  Map<String, String> hairModes = <String, String>{};
  bool isLoading = true;

  final List<String> faceStepOrder = const <String>[
    'демакияж / гидрофильное масло',
    'пенка/гель',
    'энзимная пудра',
    'тонер',
    'сыворотка',
    'крем вокруг глаз',
    'крем',
    'маска',
    'spf защита',
  ];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    final loadedProducts = await StorageService.loadProducts();
    final loadedTasks = await StorageService.loadSkinTasks();
    final loadedChecks = await StorageService.loadCompletedChecks();
    final loadedHairModes = await StorageService.loadHairModes();
    if (mounted) {
      setState(() {
        products = loadedProducts;
        skinTasks = loadedTasks;
        completedChecks = loadedChecks;
        hairModes = loadedHairModes;
        isLoading = false;
      });
    }
  }

  String _dateKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  String _getHairModeForDate(DateTime dt) {
    return hairModes[_dateKey(dt)] ?? 'бальзам';
  }

  Future<void> _setHairModeForDate(DateTime dt, String mode) async {
    setState(() {
      hairModes[_dateKey(dt)] = mode;
    });
    await StorageService.saveHairModes(hairModes);
  }

  Future<void> _toggleCheck(String checkId, bool val) async {
    setState(() {
      completedChecks[checkId] = val;
    });
    await StorageService.saveCompletedChecks(completedChecks);
  }

  Future<void> _openAddProduct({
    BeautyProduct? editProduct,
    bool isMask = false,
    String initialCategory = 'face',
  }) async {
    final result = await Navigator.push<BeautyProduct>(
      context,
      MaterialPageRoute<BeautyProduct>(
        builder: (_) => AddProductScreen(
          existingProduct: editProduct,
          isMaskMode: isMask,
          initialCategory: initialCategory,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        final idx = products.indexWhere((BeautyProduct p) => p.id == result.id);
        if (idx >= 0) {
          products[idx] = result;
        } else {
          products.add(result);
        }
      });
      await StorageService.saveProducts(products);

      if (isMask && mounted) {
        _showAdviceDialog(
          title: 'Анализ маски: ${result.name}',
          message:
              'Эффект: ${result.maskEffect}.\nМаска добавлена в ваш вечерний уход. Убедитесь, что в этот вечер не используются агрессивные кислоты или ретинол.',
          onRemove: () async {
            setState(() => products.removeWhere((BeautyProduct p) => p.id == result.id));
            await StorageService.saveProducts(products);
          },
        );
      }
    }
  }

  Future<void> _deleteProduct(BeautyProduct product) async {
    setState(() {
      products.removeWhere((BeautyProduct p) => p.id == product.id);
    });
    await StorageService.saveProducts(products);
  }

  Future<void> _setFeedback(BeautyProduct product, String status) async {
    setState(() {
      product.feedbackStatus = (product.feedbackStatus == status) ? '' : status;
    });
    await StorageService.saveProducts(products);
  }

  void _showAdviceDialog({
    required String title,
    required String message,
    required VoidCallback onRemove,
  }) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              onRemove();
              Navigator.pop(ctx);
            },
            child: const Text(
              'Не наносить',
              style: TextStyle(color: Colors.red),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Оставь'),
          ),
        ],
      ),
    );
  }

  String _getApplicationTip(BeautyProduct p) {
    final active = p.activeIngredient.toLowerCase();
    if (active.contains('ретинол') || active.contains('retinol')) {
      return 'Наносить только вечером на сухую кожу. Не сочетать в один вечер с кислотами (AHA/BHA) и витамином С. Утром обязательно SPF!';
    }
    if (active.contains('кислот') ||
        active.contains('aha') ||
        active.contains('bha') ||
        active.contains('салицил')) {
      return 'Наносить на чистую сухую кожу, избегая зоны вокруг глаз. Не совмещать с ретинолом. Утром обязательно защита SPF.';
    }
    if (active.contains('витамин с') || active.contains('vitamin c')) {
      return 'Отлично работает утром под SPF для защиты от свободных радикалов. Не смешивать в одном нанесении с ретинолом и кислотами.';
    }
    switch (p.step) {
      case 'демакияж / гидрофильное масло':
        return 'Наносить сухими руками на сухое лицо, помассировать 1 минуту, затем добавить воды для эмульгирования и смыть пенкой.';
      case 'пенка/гель':
        return 'Вспенить в ладонях с водой и мягко очистить кожу в течение 30–40 секунд, смыть тёплой водой.';
      case 'энзимная пудра':
        return 'Использовать 1–2 раза в неделю вместо умывания. Не совмещать в один день с кислотами и ретинолом.';
      case 'тонер':
        return 'Нанести сразу после умывания похлопывающими движениями ладоней, чтобы восстановить pH и подготовить кожу к сыворотке.';
      case 'сыворотка':
        return 'Нанести 2–3 капли на слегка увлажнённую тонером кожу (если нет ретинола/кислот) и закрыть кремом.';
      case 'крем вокруг глаз':
        return 'Наносить безымянным пальцем лёгкими похлопывающими движениями по орбитальной косточке, не заходя на подвижное веко.';
      case 'крем':
        return 'Завершающий этап для запечатывания влаги. Вечером наносить за 30–40 минут до сна.';
      case 'spf защита':
        return 'Наносить утром за 15–20 минут до выхода на улицу (правило двух пальцев), даже в пасмурную погоду.';
      case 'маска':
        return 'Нанести на очищенную кожу на 10–15 минут, остатки смыть или распределить по коже согласно инструкции.';
      default:
        return 'Наносить по массажным линиям на очищенную кожу.';
    }
  }

  List<String> _detectConflicts(List<BeautyProduct> periodItems) {
    final List<String> warnings = <String>[];
    bool hasRetinol = false;
    bool hasAcids = false;
    bool hasVitC = false;

    for (final p in periodItems) {
      final a = p.activeIngredient.toLowerCase();
      if (a.contains('ретинол') || a.contains('retinol')) hasRetinol = true;
      if (a.contains('кислот') ||
          a.contains('aha') ||
          a.contains('bha') ||
          a.contains('салицил') ||
          p.step == 'энзимная пудра') {
        hasAcids = true;
      }
      if (a.contains('витамин с') || a.contains('vitamin c')) hasVitC = true;
    }

    if (hasRetinol && hasAcids) {
      warnings.add('Конфликт активов: Ретинол + Кислоты/Энзимы в одном уходе могут вызвать раздражение. Разнесите их по разным дням.');
    }
    if (hasRetinol && hasVitC) {
      warnings.add('Конфликт активов: Ретинол и Витамин С лучше разделить (Витамин С — утром, Ретинол — вечером).');
    }
    return warnings;
  }

  bool _needsSpfReminder() {
    for (final p in products) {
      if (p.category != 'face' || p.feedbackStatus.isNotEmpty) continue;
      final a = p.activeIngredient.toLowerCase();
      if (a.contains('ретинол') ||
          a.contains('кислот') ||
          a.contains('aha') ||
          a.contains('bha') ||
          a.contains('витамин с')) {
        return true;
      }
    }
    return false;
  }

  void _triggerSosDialog() {
    final actives = products
        .where((BeautyProduct p) =>
            p.category == 'face' &&
            p.activeIngredient.isNotEmpty &&
            p.feedbackStatus.isEmpty)
        .map((BeautyProduct p) => '${p.name} (${p.activeIngredient})')
        .toList();

    final conflictText = actives.isEmpty
        ? 'В косметичке нет конфликтующих активов. Можно нанести успокаивающий SOS-крем или пантенол.'
        : 'Внимание! В вашем уходе есть активы: ${actives.join(', ')}. При SOS-восстановлении рекомендуется временно отменить кислоты и ретинол.';

    _showAdviceDialog(
      title: 'SOS-помощь коже',
      message: conflictText,
      onRemove: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('SOS-средство пропущено')),
        );
      },
    );
  }

  List<BeautyProduct> _getFaceRoutineProducts(String period) {
    final activeProducts = products.where((BeautyProduct p) {
      final isFace = p.category == 'face';
      final matchesTime = p.timeOfDay == period || p.timeOfDay == 'оба';
      final isNotRejected = p.feedbackStatus != 'Вызвало раздражение' &&
          p.feedbackStatus != 'Надоело, отдала мужу';
      return isFace && matchesTime && isNotRejected;
    }).toList();

    activeProducts.sort((BeautyProduct a, BeautyProduct b) {
      int idxA = faceStepOrder.indexOf(a.step);
      int idxB = faceStepOrder.indexOf(b.step);
      if (idxA == -1) idxA = 99;
      if (idxB == -1) idxB = 99;
      return idxA.compareTo(idxB);
    });
    return activeProducts;
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    Widget currentBody;
    switch (_currentTab) {
      case 0:
        currentBody = _buildFaceTab();
        break;
      case 1:
        currentBody = _buildHairTab();
        break;
      case 2:
        currentBody = _buildCalendarTab();
        break;
      default:
        currentBody = _buildVanityTab();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.spa_rounded, color: Color(0xFFD81B60)),
            SizedBox(width: 8),
            Text('МОЙ бьюти', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Настройки задач кожи',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute<bool>(
                  builder: (_) => const OnboardingScreen(isFromSettings: true),
                ),
              );
              if (updated == true) _initData();
            },
          ),
        ],
      ),
      body: currentBody,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (int idx) => setState(() => _currentTab = idx),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.face_outlined),
            selectedIcon: Icon(Icons.face),
            label: 'Лицо',
          ),
          NavigationDestination(
            icon: Icon(Icons.content_cut_outlined),
            selectedIcon: Icon(Icons.content_cut),
            label: 'Волосы',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Календарь',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Косметичка',
          ),
        ],
      ),
    );
  }

  Widget _buildDateAndAddHeader({required String defaultCategory}) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFCE4EC).withOpacity(0.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
                  icon: const Icon(Icons.chevron_left, size: 22),
                  onPressed: () => setState(() =>
                      selectedDate = selectedDate.subtract(const Duration(days: 1))),
                ),
                Flexible(
                  child: Text(
                    '${selectedDate.day.toString().padLeft(2, '0')}.${selectedDate.month.toString().padLeft(2, '0')}.${selectedDate.year}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
                  icon: const Icon(Icons.chevron_right, size: 22),
                  onPressed: () => setState(() =>
                      selectedDate = selectedDate.add(const Duration(days: 1))),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 44,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD81B60),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => _openAddProduct(initialCategory: defaultCategory),
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'Средство',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFaceTab() {
    final morningList = _getFaceRoutineProducts('утро');
    final eveningList = _getFaceRoutineProducts('вечер');
    final morningConflicts = _detectConflicts(morningList);
    final eveningConflicts = _detectConflicts(eveningList);
    final showSpf = _needsSpfReminder();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _buildDateAndAddHeader(defaultCategory: 'face'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade300),
                ),
                onPressed: _triggerSosDialog,
                icon: const Icon(Icons.healing, size: 18),
                label: const Text('SOS-уход'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD81B60),
                  side: const BorderSide(color: Color(0xFFD81B60)),
                ),
                onPressed: () => _openAddProduct(isMask: true),
                icon: const Icon(Icons.face_retouching_natural, size: 18),
                label: const Text('+ Маска'),
              ),
            ),
          ],
        ),
        if (showSpf) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade300),
            ),
            child: const Row(
              children: [
                Icon(Icons.wb_sunny_rounded, color: Colors.orange, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Напоминание про SPF: в вашем уходе есть ретинол, кислоты или витамин С — утром обязательно нанесите солнцезащитный крем!',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF5D4037)),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _buildFacePeriodSection(
          'Утренний уход',
          'утро',
          morningList,
          morningConflicts,
        ),
        const SizedBox(height: 14),
        _buildFacePeriodSection(
          'Вечерний уход',
          'вечер',
          eveningList,
          eveningConflicts,
        ),
      ],
    );
  }

  Widget _buildFacePeriodSection(
    String title,
    String period,
    List<BeautyProduct> items,
    List<String> conflicts,
  ) {
    final dKey = _dateKey(selectedDate);
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A1525),
              ),
            ),
            const Divider(),
            if (conflicts.isNotEmpty)
              ...conflicts.map((String w) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: Colors.red, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            w,
                            style: TextStyle(
                                fontSize: 12, color: Colors.red.shade900),
                          ),
                        ),
                      ],
                    ),
                  )),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Нет добавленных средств для этого времени суток.',
                  style: TextStyle(color: Colors.black54),
                ),
              )
            else
              ...items.map((BeautyProduct product) {
                final checkId = '${dKey}_face_${period}_${product.id}';
                final isChecked = completedChecks[checkId] ?? false;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _toggleCheck(checkId, !isChecked),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${product.step}: ${product.brand} ${product.name}',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  decoration: isChecked
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              if (product.activeIngredient.isNotEmpty)
                                Text(
                                  'Актив: ${product.activeIngredient}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54),
                                ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Как наносить',
                        icon: const Icon(Icons.lightbulb_outline,
                            color: Color(0xFFD81B60), size: 20),
                        onPressed: () {
                          showDialog<void>(
                            context: context,
                            builder: (BuildContext ctx) => AlertDialog(
                              title: Text('${product.brand} — ${product.name}'),
                              content: Text(_getApplicationTip(product)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Понятно'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      Checkbox(
                        value: isChecked,
                        activeColor: const Color(0xFFD81B60),
                        onChanged: (bool? val) =>
                            _toggleCheck(checkId, val ?? false),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildHairTab() {
    final dKey = _dateKey(selectedDate);
    final selectedMode = _getHairModeForDate(selectedDate);
    final List<String> hairChecklist = <String>[
      'шампунь',
      'тоник для кожи головы',
      selectedMode, // либо 'бальзам', либо 'маска для волос'
      'масло для волос',
    ];

    final hairProducts = products
        .where((BeautyProduct p) =>
            p.category == 'hair' &&
            p.feedbackStatus != 'Вызвало раздражение' &&
            p.feedbackStatus != 'Надоело, отдала мужу')
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _buildDateAndAddHeader(defaultCategory: 'hair'),
        const SizedBox(height: 14),
        Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Уход за волосами и кожей головы',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A1525),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'После мытья:',
                        style: TextStyle(fontSize: 13.5, color: Colors.black54),
                      ),
                    ),
                    PopupMenuButton<String>(
                      initialValue: selectedMode,
                      onSelected: (String value) {
                        _setHairModeForDate(selectedDate, value);
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      itemBuilder: (BuildContext context) =>
                          const <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(
                          value: 'бальзам',
                          child: Row(
                            children: [
                              Icon(Icons.water_drop_outlined,
                                  size: 18, color: Color(0xFFD81B60)),
                              SizedBox(width: 8),
                              Text('Бальзам'),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'маска для волос',
                          child: Row(
                            children: [
                              Icon(Icons.spa_outlined,
                                  size: 18, color: Color(0xFFD81B60)),
                              SizedBox(width: 8),
                              Text('Маска для волос'),
                            ],
                          ),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCE4EC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFD81B60).withOpacity(0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              selectedMode == 'бальзам'
                                  ? 'Бальзам'
                                  : 'Маска для волос',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4A1525),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: Color(0xFFD81B60),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                ...hairChecklist.map((String stepName) {
                  final checkId = '${dKey}_hair_$stepName';
                  final isChecked = completedChecks[checkId] ?? false;

                  final matching = hairProducts
                      .where((BeautyProduct p) => p.step == stepName)
                      .map((BeautyProduct p) => '${p.brand} ${p.name}')
                      .join(', ');

                  String displayTitle;
                  switch (stepName) {
                    case 'шампунь':
                      displayTitle = 'Шампунь';
                      break;
                    case 'тоник для кожи головы':
                      displayTitle = 'Тоник для кожи головы';
                      break;
                    case 'бальзам':
                      displayTitle = 'Бальзам';
                      break;
                    case 'маска для волос':
                      displayTitle = 'Маска для волос';
                      break;
                    default:
                      displayTitle = 'Масло для волос';
                  }

                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isChecked,
                    activeColor: const Color(0xFFD81B60),
                    title: Text(
                      displayTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration:
                            isChecked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text(
                      matching.isNotEmpty
                          ? matching
                          : 'Средство не добавлено в косметичку',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: matching.isNotEmpty
                            ? const Color(0xFFD81B60)
                            : Colors.black45,
                      ),
                    ),
                    onChanged: (bool? val) =>
                        _toggleCheck(checkId, val ?? false),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarTab() {
    final firstDayOfMonth = DateTime(calendarMonth.year, calendarMonth.month, 1);
    final daysInMonth =
        DateTime(calendarMonth.year, calendarMonth.month + 1, 0).day;
    final int startWeekday = firstDayOfMonth.weekday; // 1 = Пн, 7 = Вс
    final int leadingEmpty = startWeekday - 1;

    final List<String> monthNames = const <String>[
      'Январь',
      'Февраль',
      'Март',
      'Апрель',
      'Май',
      'Июнь',
      'Июль',
      'Август',
      'Сентябрь',
      'Октябрь',
      'Ноябрь',
      'Декабрь',
    ];

    final selectedKey = _dateKey(selectedDate);
    final List<String> doneFace = <String>[];
    final List<String> doneHair = <String>[];

    completedChecks.forEach((String k, bool v) {
      if (v && k.startsWith('${selectedKey}_face_')) {
        final parts = k.split('_');
        final prodId = parts.last;
        final found =
            products.where((BeautyProduct p) => p.id == prodId).toList();
        final label = found.isNotEmpty
            ? '${found.first.step}: ${found.first.brand} ${found.first.name}'
            : 'Уход за лицом';
        if (!doneFace.contains(label)) doneFace.add(label);
      } else if (v && k.startsWith('${selectedKey}_hair_')) {
        final step = k.replaceFirst('${selectedKey}_hair_', '');
        doneHair.add(step);
      }
    });

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(() {
                        calendarMonth = DateTime(
                            calendarMonth.year, calendarMonth.month - 1, 1);
                      }),
                    ),
                    Text(
                      '${monthNames[calendarMonth.month - 1]} ${calendarMonth.year}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => setState(() {
                        calendarMonth = DateTime(
                            calendarMonth.year, calendarMonth.month + 1, 1);
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('Пн', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Вт', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Ср', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Чт', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Пт', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Сб',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.pink)),
                    Text('Вс',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.pink)),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: leadingEmpty + daysInMonth,
                  itemBuilder: (BuildContext context, int index) {
                    if (index < leadingEmpty) return const SizedBox.shrink();
                    final day = index - leadingEmpty + 1;
                    final cellDate =
                        DateTime(calendarMonth.year, calendarMonth.month, day);
                    final cellKey = _dateKey(cellDate);
                    final isSelected = _dateKey(selectedDate) == cellKey;

                    final bool hasFace = completedChecks.entries.any(
                        (MapEntry<String, bool> e) =>
                            e.value && e.key.startsWith('${cellKey}_face_'));
                    final bool hasHair = completedChecks.entries.any(
                        (MapEntry<String, bool> e) =>
                            e.value && e.key.startsWith('${cellKey}_hair_'));

                    return GestureDetector(
                      onTap: () => setState(() => selectedDate = cellDate),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFD81B60)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFFD81B60)
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color:
                                    isSelected ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasFace)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 1),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFFD81B60),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (hasHair)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 1),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.amberAccent
                                          : Colors.teal,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.circle, size: 8, color: Color(0xFFD81B60)),
                    SizedBox(width: 4),
                    Text('Лицо', style: TextStyle(fontSize: 12)),
                    SizedBox(width: 16),
                    Icon(Icons.circle, size: 8, color: Colors.teal),
                    SizedBox(width: 4),
                    Text('Волосы', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Отчёт за ${selectedDate.day.toString().padLeft(2, '0')}.${selectedDate.month.toString().padLeft(2, '0')}.${selectedDate.year}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A1525),
                  ),
                ),
                const Divider(),
                const Text('Лицо:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                if (doneFace.isEmpty)
                  const Text('Нет отмеченных процедур',
                      style: TextStyle(color: Colors.black54))
                else
                  ...doneFace.map((String item) => Text('• $item')),
                const SizedBox(height: 10),
                const Text('Волосы:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                if (doneHair.isEmpty)
                  const Text('Нет отмеченных процедур',
                      style: TextStyle(color: Colors.black54))
                else
                  ...doneHair.map((String item) => Text('• $item')),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVanityTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD81B60),
                foregroundColor: Colors.white,
              ),
              onPressed: () => _openAddProduct(initialCategory: 'face'),
              icon: const Icon(Icons.add),
              label: const Text('Добавить средство в косметичку'),
            ),
          ),
        ),
        Expanded(
          child: products.isEmpty
              ? const Center(
                  child: Text(
                    'Косметичка пока пуста.\nДобавьте средства для лица или волос.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: products.length,
                  itemBuilder: (BuildContext context, int index) {
                    final p = products[index];
                    final isFaded = p.feedbackStatus.isNotEmpty;

                    return Opacity(
                      opacity: isFaded ? 0.55 : 1.0,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    p.category == 'hair'
                                        ? Icons.content_cut
                                        : Icons.face,
                                    size: 18,
                                    color: const Color(0xFFD81B60),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${p.brand} — ${p.name}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 20),
                                    onPressed: () =>
                                        _openAddProduct(editProduct: p),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 20, color: Colors.red),
                                    onPressed: () => _deleteProduct(p),
                                  ),
                                ],
                              ),
                              Text(
                                p.category == 'hair'
                                    ? 'Волосы • ${p.step}'
                                    : 'Лицо • ${p.step} (${p.timeOfDay})',
                              ),
                              if (p.startDate.isNotEmpty ||
                                  p.expiryDate.isNotEmpty)
                                Text(
                                  'Открыто: ${p.startDate.isEmpty ? "-" : p.startDate} | Годен до: ${p.expiryDate.isEmpty ? "-" : p.expiryDate}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54),
                                ),
                              if (p.feedbackStatus.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Статус: ${p.feedbackStatus}',
                                    style: const TextStyle(
                                      color: Color(0xFFD81B60),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: <String>[
                                  'Не поняла эффект',
                                  'Вызвало раздражение',
                                  'Надоело, отдала мужу',
                                ].map((String status) {
                                  final selected = p.feedbackStatus == status;
                                  return ChoiceChip(
                                    label: Text(status,
                                        style: const TextStyle(fontSize: 11)),
                                    selected: selected,
                                    onSelected: (bool _) =>
                                        _setFeedback(p, status),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
