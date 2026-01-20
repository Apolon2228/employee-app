import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../employees/data/models/employee_model.dart';
import '../../../employees/presentation/providers/employees_provider.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(employeeStatsProvider);
    final employeesAsync = ref.watch(employeesProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 900;
    
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome header
              Text(
                'Панель управления',
                style: (isMobile 
                    ? Theme.of(context).textTheme.headlineMedium 
                    : Theme.of(context).textTheme.displayMedium)?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Обзор системы управления сотрудниками',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              SizedBox(height: isMobile ? 20 : 32),
              
              // Stats cards
              statsAsync.when(
                data: (stats) => GridView.count(
                  crossAxisCount: isMobile ? 2 : (isTablet ? 2 : 4),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: isMobile ? 12 : 16,
                  crossAxisSpacing: isMobile ? 12 : 16,
                  childAspectRatio: isMobile ? 1.2 : (isTablet ? 1.5 : 1.8),
                  children: [
                    _StatCard(
                      title: 'Всего сотрудников',
                      value: stats.totalEmployees.toString(),
                      icon: Icons.people,
                      gradient: AppColors.gradientPrimary,
                      isMobile: isMobile,
                    ),
                    _StatCard(
                      title: 'Активные',
                      value: stats.activeEmployees.toString(),
                      icon: Icons.check_circle,
                      color: AppColors.success,
                      isMobile: isMobile,
                    ),
                    _StatCard(
                      title: 'Отделов',
                      value: stats.departmentsCount.toString(),
                      icon: Icons.business,
                      color: AppColors.accent,
                      isMobile: isMobile,
                    ),
                    _StatCard(
                      title: 'Наняты в этом месяце',
                      value: stats.hiredThisMonth.toString(),
                      icon: Icons.trending_up,
                      color: AppColors.secondary,
                      isMobile: isMobile,
                    ),
                  ],
                ),
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (_, __) => const SizedBox.shrink(),
              ),
              
              SizedBox(height: isMobile ? 20 : 32),
              
              // Content section - Column on mobile, Row on desktop
              if (isMobile) ...[
                // Recent employees
                _RecentEmployeesCard(employeesAsync: employeesAsync),
                const SizedBox(height: 16),
                // Status breakdown
                _StatusBreakdownCard(statsAsync: statsAsync),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: _RecentEmployeesCard(employeesAsync: employeesAsync),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: _StatusBreakdownCard(statsAsync: statsAsync),
                    ),
                  ],
                ),
              
              SizedBox(height: isMobile ? 20 : 32),
              
              // Quick actions
              Container(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                decoration: BoxDecoration(
                  color: AppColors.darkCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.darkCardHover),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Быстрые действия',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    if (isMobile)
                      Column(
                        children: [
                          _ActionCard(
                            icon: Icons.person_add,
                            title: 'Добавить сотрудника',
                            subtitle: 'Создать новую запись',
                            onTap: () => context.go('/employees/new'),
                            gradient: AppColors.gradientPrimary,
                            isMobile: true,
                          ),
                          const SizedBox(height: 12),
                          _ActionCard(
                            icon: Icons.business_center,
                            title: 'Управление отделами',
                            subtitle: 'Настроить структуру',
                            onTap: () => context.go('/departments'),
                            gradient: AppColors.gradientSecondary,
                            isMobile: true,
                          ),
                          const SizedBox(height: 12),
                          _ActionCard(
                            icon: Icons.search,
                            title: 'Поиск сотрудников',
                            subtitle: 'Найти по фильтрам',
                            onTap: () => context.go('/employees'),
                            color: AppColors.accent,
                            isMobile: true,
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: _ActionCard(
                              icon: Icons.person_add,
                              title: 'Добавить сотрудника',
                              subtitle: 'Создать новую запись',
                              onTap: () => context.go('/employees/new'),
                              gradient: AppColors.gradientPrimary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ActionCard(
                              icon: Icons.business_center,
                              title: 'Управление отделами',
                              subtitle: 'Настроить структуру',
                              onTap: () => context.go('/departments'),
                              gradient: AppColors.gradientSecondary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ActionCard(
                              icon: Icons.search,
                              title: 'Поиск сотрудников',
                              subtitle: 'Найти по фильтрам',
                              onTap: () => context.go('/employees'),
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentEmployeesCard extends ConsumerWidget {
  final AsyncValue<EmployeeListResponse> employeesAsync;
  
  const _RecentEmployeesCard({required this.employeesAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Последние сотрудники',
                  style: Theme.of(context).textTheme.titleLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/employees'),
                child: const Text('Все'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          employeesAsync.when(
            data: (data) {
              if (data.items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'Нет сотрудников',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                );
              }
              
              return Column(
                children: data.items.take(isMobile ? 3 : 5).map((emp) => 
                  _EmployeeListTile(employee: emp, isMobile: isMobile)
                ).toList(),
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
            error: (_, __) => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text('Ошибка загрузки', 
                  style: TextStyle(color: AppColors.error)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  final AsyncValue<EmployeeStats> statsAsync;
  
  const _StatusBreakdownCard({required this.statsAsync});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    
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
          Text(
            'По статусу',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 24),
          statsAsync.when(
            data: (stats) => Column(
              children: [
                _StatusRow(
                  label: 'Активные',
                  value: stats.activeEmployees,
                  total: stats.totalEmployees,
                  color: AppColors.success,
                ),
                const SizedBox(height: 16),
                _StatusRow(
                  label: 'В отпуске',
                  value: stats.onLeave,
                  total: stats.totalEmployees,
                  color: AppColors.warning,
                ),
                const SizedBox(height: 16),
                _StatusRow(
                  label: 'Испытательный',
                  value: stats.onProbation,
                  total: stats.totalEmployees,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 16),
                _StatusRow(
                  label: 'Уволены',
                  value: stats.terminated,
                  total: stats.totalEmployees,
                  color: AppColors.error,
                ),
              ],
            ),
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? color;
  final Gradient? gradient;
  final bool isMobile;
  
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    this.color,
    this.gradient,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 10),
            decoration: BoxDecoration(
              gradient: gradient,
              color: gradient == null ? color?.withOpacity(0.2) : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: gradient != null ? AppColors.darkBackground : color,
              size: isMobile ? 20 : 24,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: (isMobile 
                    ? Theme.of(context).textTheme.headlineMedium 
                    : Theme.of(context).textTheme.headlineLarge)?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmployeeListTile extends StatelessWidget {
  final EmployeeModel employee;
  final bool isMobile;
  
  const _EmployeeListTile({required this.employee, this.isMobile = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(isMobile ? 10 : 12),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: isMobile ? 36 : 40,
            height: isMobile ? 36 : 40,
            decoration: BoxDecoration(
              gradient: AppColors.gradientPrimary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '${employee.firstName[0]}${employee.lastName[0]}',
                style: TextStyle(
                  color: AppColors.darkBackground,
                  fontWeight: FontWeight.bold,
                  fontSize: isMobile ? 12 : 14,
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
                  style: Theme.of(context).textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  employee.position.title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (!isMobile)
            Text(
              employee.department.code,
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  
  const _StatusRow({
    required this.label,
    required this.value,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = total > 0 ? (value / total) : 0.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textSecondary)),
            Text('$value', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: AppColors.darkCardHover,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Gradient? gradient;
  final Color? color;
  final bool isMobile;
  
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.gradient,
    this.color,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(isMobile ? 14 : 20),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.darkCardHover),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 10 : 12),
                decoration: BoxDecoration(
                  gradient: gradient,
                  color: color?.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: gradient != null ? AppColors.darkBackground : color,
                  size: isMobile ? 20 : 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: isMobile ? 14 : null,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
