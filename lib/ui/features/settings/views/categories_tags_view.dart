import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/category.dart';
import '../../../../domain/models/tag.dart';
import '../../../core/app_state.dart';
import '../../../core/icon_catalog.dart';

/// Manage expense/income categories and transaction tags.
class CategoriesTagsView extends StatelessWidget {
  const CategoriesTagsView({super.key});

  static const Uuid _uuid = Uuid();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final expenseCats = appState.allCategories
        .where((c) => c.type == CategoryType.expense)
        .toList();
    final incomeCats = appState.allCategories
        .where((c) => c.type == CategoryType.income)
        .toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Categories & Tags'),
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Expenses'),
              Tab(text: 'Income'),
              Tab(text: 'Tags'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _CategoryListTab(
              categories: expenseCats,
              type: CategoryType.expense,
              onAdd: () => _showCategoryForm(
                context,
                appState,
                type: CategoryType.expense,
              ),
              onEdit: (cat) => _showCategoryForm(
                context,
                appState,
                type: cat.type,
                existing: cat,
              ),
            ),
            _CategoryListTab(
              categories: incomeCats,
              type: CategoryType.income,
              onAdd: () => _showCategoryForm(
                context,
                appState,
                type: CategoryType.income,
              ),
              onEdit: (cat) => _showCategoryForm(
                context,
                appState,
                type: cat.type,
                existing: cat,
              ),
            ),
            _TagsTab(
              tags: appState.tags,
              onAdd: () => _showTagForm(context, appState),
              onDelete: (tag) => appState.deleteTag(tag.id),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCategoryForm(
    BuildContext context,
    AppState appState, {
    required CategoryType type,
    Category? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existing?.name ?? '');
    var iconCode =
        existing?.iconCode ?? IconCatalog.categoryIcons.first.codePoint;
    var colorValue = existing?.colorValue ?? IconCatalog.paletteColors.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final inset = MediaQuery.of(ctx).viewInsets.bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, inset + 24),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            existing == null
                                ? 'New ${type.label} Category'
                                : 'Edit Category',
                            style: Theme.of(ctx).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (existing != null)
                            TextButton(
                              onPressed: () async {
                                Navigator.pop(sheetCtx);
                                await appState.toggleArchiveCategory(existing);
                              },
                              child: Text(
                                existing.isArchived ? 'Unarchive' : 'Archive',
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Category Name',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter a name'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Text('Icon', style: Theme.of(ctx).textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: IconCatalog.categoryIcons.map((icon) {
                          return ChoiceChip(
                            selected: iconCode == icon.codePoint,
                            label: Icon(icon, size: 18),
                            onSelected: (_) =>
                                setSheetState(() => iconCode = icon.codePoint),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Text('Color', style: Theme.of(ctx).textTheme.labelLarge),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: IconCatalog.paletteColors.map((c) {
                          final selected = colorValue == c;
                          return GestureDetector(
                            onTap: () => setSheetState(() => colorValue = c),
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor: Color(c),
                              child: selected
                                  ? const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final cat = Category(
                            id: existing?.id ?? 'cat_${_uuid.v4()}',
                            name: nameController.text.trim(),
                            type: type,
                            iconCode: iconCode,
                            colorValue: colorValue,
                            isArchived: existing?.isArchived ?? false,
                            sortOrder:
                                existing?.sortOrder ??
                                appState.allCategories.length,
                          );
                          Navigator.pop(sheetCtx);
                          await appState.saveCategory(cat);
                        },
                        child: const Text('Save Category'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    nameController.dispose();
  }

  Future<void> _showTagForm(BuildContext context, AppState appState) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('New Tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Tag name'),
          onSubmitted: (val) => Navigator.pop(dialogCtx, val),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    final color = IconCatalog
        .paletteColors[appState.tags.length % IconCatalog.paletteColors.length];
    await appState.createTag(name.trim(), color);
  }
}

class _CategoryListTab extends StatelessWidget {
  const _CategoryListTab({
    required this.categories,
    required this.type,
    required this.onAdd,
    required this.onEdit,
  });

  final List<Category> categories;
  final CategoryType type;
  final VoidCallback onAdd;
  final ValueChanged<Category> onEdit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAdd,
        icon: const Icon(Icons.add),
        label: Text('New ${type.label}'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final color = Color(cat.colorValue);
          return Card(
            child: ListTile(
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(IconCatalog.byCode(cat.iconCode), color: color),
              ),
              title: Text(cat.isArchived ? '${cat.name} (Archived)' : cat.name),
              trailing: const Icon(Icons.edit_outlined, size: 18),
              onTap: () => onEdit(cat),
            ),
          );
        },
      ),
    );
  }
}

class _TagsTab extends StatelessWidget {
  const _TagsTab({
    required this.tags,
    required this.onAdd,
    required this.onDelete,
  });

  final List<Tag> tags;
  final VoidCallback onAdd;
  final ValueChanged<Tag> onDelete;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAdd,
        icon: const Icon(Icons.add),
        label: const Text('New Tag'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: tags.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final tag = tags[index];
          final color = Color(tag.colorValue);
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: color.withValues(alpha: 0.16),
                child: Icon(Icons.tag, size: 16, color: color),
              ),
              title: Text('#${tag.name}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => onDelete(tag),
              ),
            ),
          );
        },
      ),
    );
  }
}
