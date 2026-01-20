import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/organization_provider.dart';
import '../../data/models/department_model.dart';
import '../../data/repositories/department_repository.dart';

class DepartmentsPage extends ConsumerStatefulWidget {
  const DepartmentsPage({super.key});

  @override
  ConsumerState<DepartmentsPage> createState() => _DepartmentsPageState();
}

class _DepartmentsPageState extends ConsumerState<DepartmentsPage> {
  @override
  Widget build(BuildContext context) {
    final departmentsAsync = ref.watch(departmentsProvider);
    final positionsAsync = ref.watch(positionsProvider);
    final permissions = ref.watch(currentUserPermissionsProvider);
    final isMobile = MediaQuery.of(context).size.width < 600;
    
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      floatingActionButton: (isMobile && permissions.canManageDepartments)
          ? FloatingActionButton(
              onPressed: () => _showDepartmentDialog(),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add, color: AppColors.darkBackground),
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Отделы',
                    style: (isMobile 
                        ? Theme.of(context).textTheme.headlineMedium 
                        : Theme.of(context).textTheme.displayMedium)?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (!isMobile && permissions.canManageDepartments)
                    ElevatedButton.icon(
                      onPressed: () => _showDepartmentDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить отдел'),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              
              // Departments and Positions
              Expanded(
                child: departmentsAsync.when(
                  data: (departments) {
                    if (departments.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.business_outlined,
                              size: 80,
                              color: AppColors.textMuted.withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Отделы не найдены',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Нажмите + чтобы добавить',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      );
                    }
                    
                    return ListView(
                      children: [
                        // Departments section
                        Text(
                          'Отделы (${departments.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        ...departments.map((dept) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _DepartmentCard(
                            department: dept,
                            onEdit: permissions.canManageDepartments 
                                ? () => _showDepartmentDialog(department: dept) 
                                : null,
                            onDelete: permissions.canManageDepartments 
                                ? () => _deleteDepartment(dept) 
                                : null,
                          ),
                        )),
                        
                        const SizedBox(height: 32),
                        
                        // Positions section
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            positionsAsync.when(
                              data: (positions) => Text(
                                'Должности (${positions.length})',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              loading: () => Text(
                                'Должности',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              error: (_, __) => const SizedBox.shrink(),
                            ),
                            if (permissions.canManageDepartments)
                              TextButton.icon(
                                onPressed: () => _showPositionDialog(departments),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Добавить'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        positionsAsync.when(
                          data: (positions) {
                            if (positions.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.all(32),
                                decoration: BoxDecoration(
                                  color: AppColors.darkCard,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Center(
                                  child: Text(
                                    'Должности не добавлены',
                                    style: TextStyle(color: AppColors.textMuted),
                                  ),
                                ),
                              );
                            }
                            
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: positions.map((pos) => _PositionChip(
                                position: pos,
                                departments: departments,
                                onEdit: permissions.canManageDepartments 
                                    ? () => _showPositionDialog(departments, position: pos) 
                                    : null,
                                onDelete: permissions.canManageDepartments 
                                    ? () => _deletePosition(pos) 
                                    : null,
                              )).toList(),
                            );
                          },
                          loading: () => const Center(
                            child: CircularProgressIndicator(color: AppColors.primary),
                          ),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                        
                        SizedBox(height: isMobile ? 80 : 24),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (error, _) => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 60, color: AppColors.error),
                        const SizedBox(height: 16),
                        Text('Ошибка загрузки', style: Theme.of(context).textTheme.titleLarge),
                        TextButton(
                          onPressed: () => ref.invalidate(departmentsProvider),
                          child: const Text('Попробовать снова'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDepartmentDialog({DepartmentModel? department}) {
    final isEditing = department != null;
    final nameController = TextEditingController(text: department?.name ?? '');
    final codeController = TextEditingController(text: department?.code ?? '');
    final descController = TextEditingController(text: department?.description ?? '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: Text(isEditing ? 'Редактировать отдел' : 'Новый отдел'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Название *',
                  hintText: 'Например: IT отдел',
                ),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                decoration: const InputDecoration(
                  labelText: 'Код *',
                  hintText: 'Например: IT, HR, FIN',
                ),
                textCapitalization: TextCapitalization.characters,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descController,
                decoration: const InputDecoration(
                  labelText: 'Описание',
                  hintText: 'Краткое описание отдела',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty || codeController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Заполните название и код'),
                    backgroundColor: AppColors.error,
                  ),
                );
                return;
              }
              
              try {
                final repo = ref.read(departmentRepositoryProvider);
                final data = {
                  'name': nameController.text,
                  'code': codeController.text.toUpperCase(),
                  'description': descController.text.isEmpty ? null : descController.text,
                };
                
                if (isEditing) {
                  await repo.updateDepartment(department.id, data);
                } else {
                  await repo.createDepartment(data);
                }
                
                ref.invalidate(departmentsProvider);
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ошибка: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            child: Text(isEditing ? 'Сохранить' : 'Создать'),
          ),
        ],
      ),
    );
  }

  void _deleteDepartment(DepartmentModel department) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Удалить отдел?'),
        content: Text('Удалить отдел "${department.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final repo = ref.read(departmentRepositoryProvider);
              await repo.deleteDepartment(department.id);
              ref.invalidate(departmentsProvider);
              if (mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  void _showPositionDialog(List<DepartmentModel> departments, {PositionModel? position}) {
    final isEditing = position != null;
    final titleController = TextEditingController(text: position?.title ?? '');
    final descController = TextEditingController(text: position?.description ?? '');
    final minSalaryController = TextEditingController(
      text: position?.minSalary?.toStringAsFixed(0) ?? '',
    );
    final maxSalaryController = TextEditingController(
      text: position?.maxSalary?.toStringAsFixed(0) ?? '',
    );
    String? selectedDeptId = position?.departmentId ?? departments.firstOrNull?.id;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.darkCard,
          title: Text(isEditing ? 'Редактировать должность' : 'Новая должность'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Название должности *',
                    hintText: 'Например: Разработчик',
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedDeptId,
                  decoration: const InputDecoration(labelText: 'Отдел'),
                  items: departments.map((d) => DropdownMenuItem(
                    value: d.id,
                    child: Text(d.name),
                  )).toList(),
                  onChanged: (v) => setState(() => selectedDeptId = v),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minSalaryController,
                        decoration: const InputDecoration(
                          labelText: 'Мин. зарплата',
                          suffixText: '₽',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: maxSalaryController,
                        decoration: const InputDecoration(
                          labelText: 'Макс. зарплата',
                          suffixText: '₽',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Описание',
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Введите название должности'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }
                
                final repo = ref.read(departmentRepositoryProvider);
                final data = {
                  'title': titleController.text,
                  'departmentId': selectedDeptId,
                  'description': descController.text.isEmpty ? null : descController.text,
                  'minSalary': minSalaryController.text.isEmpty 
                      ? null 
                      : double.tryParse(minSalaryController.text),
                  'maxSalary': maxSalaryController.text.isEmpty 
                      ? null 
                      : double.tryParse(maxSalaryController.text),
                };
                
                if (isEditing) {
                  await repo.updatePosition(position.id, data);
                } else {
                  await repo.createPosition(data);
                }
                
                ref.invalidate(positionsProvider);
                if (mounted) Navigator.pop(context);
              },
              child: Text(isEditing ? 'Сохранить' : 'Создать'),
            ),
          ],
        ),
      ),
    );
  }

  void _deletePosition(PositionModel position) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Удалить должность?'),
        content: Text('Удалить должность "${position.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final repo = ref.read(departmentRepositoryProvider);
              await repo.deletePosition(position.id);
              ref.invalidate(positionsProvider);
              if (mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }
}

class _DepartmentCard extends StatelessWidget {
  final DepartmentModel department;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  
  const _DepartmentCard({
    required this.department,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: AppColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.business,
                  color: AppColors.darkBackground,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      department.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        department.code,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (onEdit != null || onDelete != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onEdit != null)
                      IconButton(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        color: AppColors.textMuted,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Редактировать',
                      ),
                    if (onDelete != null)
                      IconButton(
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        color: AppColors.error,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Удалить',
                      ),
                  ],
                ),
            ],
          ),
          if (department.description != null && department.description!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              department.description!,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

class _PositionChip extends StatelessWidget {
  final PositionModel position;
  final List<DepartmentModel> departments;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  
  const _PositionChip({
    required this.position,
    required this.departments,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dept = departments.where((d) => d.id == position.departmentId).firstOrNull;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.work_outline, size: 16, color: AppColors.secondary),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                position.title,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              if (dept != null)
                Text(
                  dept.name,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          if (onEdit != null || onDelete != null) ...[
            const SizedBox(width: 8),
            if (onEdit != null)
              InkWell(
                onTap: onEdit,
                child: Icon(Icons.edit_outlined, size: 14, color: AppColors.textMuted),
              ),
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: onDelete,
                child: Icon(Icons.close, size: 14, color: AppColors.error),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
