import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/employee_model.dart';
import '../providers/employees_provider.dart';

class EmployeeDetailPage extends ConsumerWidget {
  final String employeeId;
  
  const EmployeeDetailPage({super.key, required this.employeeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employeeAsync = ref.watch(employeeProvider(employeeId));
    
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: employeeAsync.when(
          data: (employee) => _buildContent(context, ref, employee),
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: AppColors.error),
                  const SizedBox(height: 16),
                  Text('Ошибка загрузки', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    style: TextStyle(color: AppColors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () => context.go('/employees'),
                        child: const Text('Назад'),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(employeeProvider(employeeId)),
                        child: const Text('Попробовать снова'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, EmployeeModel employee) {
    final isMobile = MediaQuery.of(context).size.width < 800;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back button and actions
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => context.go('/employees'),
                    icon: const Icon(Icons.arrow_back),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.darkCard,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Профиль',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.go('/employees/${employee.id}/edit'),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(isMobile ? '' : 'Редактировать'),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _showDeleteDialog(context, ref, employee),
                    icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                    label: Text(
                      isMobile ? '' : 'Удалить',
                      style: const TextStyle(color: AppColors.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          if (isMobile) ...[
            // Mobile layout
            _buildMainInfoCard(context, employee),
            const SizedBox(height: 16),
            _buildQuickStats(context, employee),
            const SizedBox(height: 16),
            _buildPersonalDataCard(context, employee),
            if (employee.notes != null && employee.notes!.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildNotesCard(context, employee),
            ],
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: _buildMainInfoCard(context, employee),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    children: [
                      _buildQuickStats(context, employee),
                      const SizedBox(height: 16),
                      _buildPersonalDataCard(context, employee),
                      if (employee.notes != null && employee.notes!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildNotesCard(context, employee),
                      ],
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildMainInfoCard(BuildContext context, EmployeeModel employee) {
    final isMobile = MediaQuery.of(context).size.width < 800;
    
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          if (isMobile)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: AppColors.gradientPrimary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          '${employee.firstName[0]}${employee.lastName[0]}',
                          style: const TextStyle(
                            color: AppColors.darkBackground,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            employee.fullName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            employee.position.title,
                            style: TextStyle(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      employee.department.name,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    const Spacer(),
                    _buildStatusBadge(employee.employmentStatus),
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradientPrimary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Text(
                      '${employee.firstName[0]}${employee.lastName[0]}',
                      style: const TextStyle(
                        color: AppColors.darkBackground,
                        fontWeight: FontWeight.bold,
                        fontSize: 28,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        employee.fullName,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        employee.position.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        employee.department.name,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(employee.employmentStatus),
              ],
            ),
          
          const SizedBox(height: 20),
          const Divider(color: AppColors.darkCardHover),
          const SizedBox(height: 20),
          
          // Contact info
          Text(
            'Контактная информация',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(Icons.email_outlined, 'Email', employee.email),
          if (employee.phone != null)
            _buildInfoRow(Icons.phone_outlined, 'Телефон', employee.phone!),
          if (employee.address != null)
            _buildInfoRow(Icons.location_on_outlined, 'Адрес', employee.address!),
          
          const SizedBox(height: 20),
          const Divider(color: AppColors.darkCardHover),
          const SizedBox(height: 20),
          
          // Employment info
          Text(
            'Информация о занятости',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(Icons.badge_outlined, 'ID', employee.visibleId),
          _buildInfoRow(Icons.calendar_today_outlined, 'Дата найма', 
            DateFormat('dd.MM.yyyy').format(employee.hireDate)),
          _buildInfoRow(Icons.work_outline, 'Тип', 
            employee.employmentType.displayName),
          if (employee.salary != null)
            _buildInfoRow(Icons.payments_outlined, 'Зарплата', 
              '${NumberFormat('#,###', 'ru').format(employee.salary)} ₽'),
        ],
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context, EmployeeModel employee) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.gradientPrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.access_time,
            color: AppColors.darkBackground,
            size: 32,
          ),
          const SizedBox(height: 12),
          Text(
            _calculateWorkDuration(employee.hireDate),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.darkBackground,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Стаж работы',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.darkBackground.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalDataCard(BuildContext context, EmployeeModel employee) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Личные данные',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          if (employee.dateOfBirth != null)
            _buildInfoRow(Icons.cake_outlined, 'День рождения',
              DateFormat('dd.MM.yyyy').format(employee.dateOfBirth!))
          else
            Text('Не указано', style: TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _buildNotesCard(BuildContext context, EmployeeModel employee) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Заметки',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Text(
            employee.notes!,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(EmploymentStatus status) {
    Color color;
    switch (status) {
      case EmploymentStatus.active:
        color = AppColors.success;
        break;
      case EmploymentStatus.onLeave:
        color = AppColors.warning;
        break;
      case EmploymentStatus.probation:
        color = AppColors.primary;
        break;
      case EmploymentStatus.terminated:
        color = AppColors.error;
        break;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 14),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  TextSpan(
                    text: value,
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _calculateWorkDuration(DateTime hireDate) {
    final now = DateTime.now();
    final diff = now.difference(hireDate);
    final years = diff.inDays ~/ 365;
    final months = (diff.inDays % 365) ~/ 30;
    
    if (years > 0) {
      return '$years ${_pluralize(years, 'год', 'года', 'лет')}';
    } else if (months > 0) {
      return '$months ${_pluralize(months, 'месяц', 'месяца', 'месяцев')}';
    } else {
      final days = diff.inDays;
      if (days <= 0) return '1 день';
      return '$days ${_pluralize(days, 'день', 'дня', 'дней')}';
    }
  }

  String _pluralize(int n, String one, String few, String many) {
    if (n % 10 == 1 && n % 100 != 11) return one;
    if (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 10 || n % 100 >= 20)) return few;
    return many;
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, EmployeeModel employee) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Удалить сотрудника?'),
        content: Text('Вы уверены, что хотите удалить ${employee.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ref.read(employeeActionsProvider.notifier).delete(employee.id);
              if (context.mounted) {
                Navigator.pop(context);
                context.go('/employees');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }
}
