import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/category.dart';
import '../../providers/app_state.dart';
import '../../widgets/common_widgets.dart';

const _uuid = Uuid();

const _categoryIconKeys = [
  'market', 'food', 'transport', 'health', 'home', 'services',
  'internet', 'fun', 'clothes', 'edu', 'cashea', 'coffee',
  'car', 'pet', 'gym', 'baby', 'tech', 'music',
  'movie', 'flight', 'beauty', 'work', 'savings', 'gift',
  'salary', 'freelance', 'remittance',
];

const _categoryColors = [
  0xFF6D4AFF, 0xFF22C55E, 0xFFF97316, 0xFF3B82F6,
  0xFFEF4444, 0xFF8B5CF6, 0xFFEAB308, 0xFF06B6D4,
  0xFFEC4899, 0xFF14B8A6, 0xFF6366F1, 0xFFF59E0B,
];

Future<FinanceCategory?> showCategoryEditorSheet(
  BuildContext context,
  WidgetRef ref, {
  FinanceCategory? existing,
  bool defaultIncome = false,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  var iconKey = existing?.iconKey ?? (defaultIncome ? 'work' : 'market');
  var colorVal = existing?.colorValue ?? _categoryColors.first;
  var isIncome = existing?.isIncome ?? defaultIncome;

  return showModalBottomSheet<FinanceCategory>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          14,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: EpColors.muted(ctx).withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                existing == null ? 'Nueva categoría' : 'Editar categoría',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: EpColors.text(ctx),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  CategoryIconBox(iconKey: iconKey, color: Color(colorVal), size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: nameCtrl,
                      autofocus: existing == null,
                      decoration: const InputDecoration(hintText: 'Ej. Mascotas, Gimnasio, Café…'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (existing == null) ...[
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Gasto')),
                    ButtonSegment(value: true, label: Text('Ingreso')),
                  ],
                  selected: {isIncome},
                  onSelectionChanged: (s) => setS(() => isIncome = s.first),
                ),
                const SizedBox(height: 14),
              ],
              Text('Color', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: EpColors.muted(ctx))),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categoryColors.map((c) {
                  final sel = c == colorVal;
                  return GestureDetector(
                    onTap: () => setS(() => colorVal = c),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: sel
                            ? Border.all(color: EpColors.text(ctx), width: 2.5)
                            : null,
                      ),
                      child: sel ? const Icon(Icons.check_rounded, size: 17, color: Colors.white) : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('Icono', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: EpColors.muted(ctx))),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categoryIconKeys.map((k) {
                  final sel = k == iconKey;
                  return GestureDetector(
                    onTap: () => setS(() => iconKey = k),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: sel ? Color(colorVal).withValues(alpha: 0.22) : EpColors.card2(ctx),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: sel ? Color(colorVal) : EpColors.line(ctx),
                          width: sel ? 1.6 : 1,
                        ),
                      ),
                      child: Icon(
                        categoryIconData(k),
                        size: 20,
                        color: sel ? Color(colorVal) : EpColors.muted(ctx),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (existing != null && existing.id != 'cat_transfer')
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: OutlinedButton(
                          onPressed: () {
                            ref.read(appStateProvider.notifier).deleteCategory(existing.id);
                            Navigator.of(ctx).pop();
                          },
                          child: Text('Eliminar', style: TextStyle(color: EpColors.dangerColor(ctx))),
                        ),
                      ),
                    ),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        final cat = existing != null
                            ? existing.copyWith(name: name, iconKey: iconKey, colorValue: colorVal)
                            : FinanceCategory(
                                id: 'cat_${_uuid.v4().substring(0, 8)}',
                                name: name,
                                iconKey: iconKey,
                                colorValue: colorVal,
                                isIncome: isIncome,
                              );
                        if (existing != null) {
                          ref.read(appStateProvider.notifier).updateCategory(cat);
                        } else {
                          ref.read(appStateProvider.notifier).addCategory(cat);
                        }
                        Navigator.of(ctx).pop(cat);
                      },
                      child: Text(existing == null ? 'Crear categoría' : 'Guardar cambios'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  bool _showIncome = false;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appStateProvider);
    final list = data.categories
        .where((c) => c.isIncome == _showIncome && c.id != 'cat_transfer')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías'),
        actions: [
          IconButton(
            tooltip: 'Nueva categoría',
            onPressed: () => showCategoryEditorSheet(
              context,
              ref,
              defaultIncome: _showIncome,
            ),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: EpColors.card(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: EpColors.line(context)),
            ),
            child: Row(
              children: [
                _tab(false, 'Gastos'),
                _tab(true, 'Ingresos'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...list.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => showCategoryEditorSheet(context, ref, existing: c),
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: EpColors.card(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: EpColors.line(context)),
                  ),
                  child: Row(
                    children: [
                      CategoryIconBox(iconKey: c.iconKey, color: Color(c.colorValue), size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          c.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: EpColors.text(context),
                          ),
                        ),
                      ),
                      Icon(Icons.edit_outlined, size: 18, color: EpColors.muted(context)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () => showCategoryEditorSheet(
                context,
                ref,
                defaultIncome: _showIncome,
              ),
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('Crear categoría personalizada'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(bool isIncome, String label) {
    final active = _showIncome == isIncome;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _showIncome = isIncome),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? EpColors.accent(context) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : EpColors.muted(context),
            ),
          ),
        ),
      ),
    );
  }
}
