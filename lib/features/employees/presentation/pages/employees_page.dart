import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/organization_provider.dart';
import '../../data/repositories/employee_repository.dart';
import '../providers/employees_provider.dart';
import '../widgets/employee_card.dart';
import '../widgets/employee_filters.dart';

class EmployeesPage extends ConsumerStatefulWidget {
  const EmployeesPage({super.key});

  @override
  ConsumerState<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends ConsumerState<EmployeesPage> {
  final _searchController = TextEditingController();
  bool _showFilters = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final employeesAsync = ref.watch(employeesProvider);
    final permissions = ref.watch(currentUserPermissionsProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      floatingActionButton: (isMobile && permissions.canManageEmployees)
          ? FloatingActionButton(
              onPressed: () => context.go('/employees/new'),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add, color: AppColors.darkBackground),
            )
          : null,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Сотрудники',
                                style: (isMobile 
                                    ? Theme.of(context).textTheme.headlineMedium 
                                    : Theme.of(context).textTheme.displayMedium)?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              employeesAsync.when(
                                data: (data) => Text(
                                  'Всего: ${data.total}',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                loading: () => const SizedBox.shrink(),
                                error: (_, __) => const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                        if (!isMobile && permissions.canManageEmployees)
                          ElevatedButton.icon(
                            onPressed: () => context.go('/employees/new'),
                            icon: const Icon(Icons.add),
                            label: const Text('Добавить'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: isMobile ? 16 : 24),
                    
                    // Search and filters
                    if (isMobile)
                      Column(
                        children: [
                          TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Поиск...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _searchController.clear();
                                        ref.read(employeeFilterProvider.notifier).state = 
                                            ref.read(employeeFilterProvider).copyWith(search: null);
                                      },
                                    )
                                  : null,
                            ),
                            onSubmitted: (value) {
                              final currentFilter = ref.read(employeeFilterProvider);
                              ref.read(employeeFilterProvider.notifier).state = 
                                  currentFilter.copyWith(search: value.isEmpty ? null : value);
                            },
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                setState(() => _showFilters = !_showFilters);
                              },
                              icon: Icon(
                                _showFilters ? Icons.filter_alt : Icons.filter_alt_outlined,
                              ),
                              label: const Text('Фильтры'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor: _showFilters 
                                    ? AppColors.primary.withOpacity(0.1)
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: 'Поиск по имени, email, ID...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          _searchController.clear();
                                          ref.read(employeeFilterProvider.notifier).state = 
                                              ref.read(employeeFilterProvider).copyWith(search: null);
                                        },
                                      )
                                    : null,
                              ),
                              onSubmitted: (value) {
                                final currentFilter = ref.read(employeeFilterProvider);
                                ref.read(employeeFilterProvider.notifier).state = 
                                    currentFilter.copyWith(search: value.isEmpty ? null : value);
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          OutlinedButton.icon(
                            onPressed: () {
                              setState(() => _showFilters = !_showFilters);
                            },
                            icon: Icon(
                              _showFilters ? Icons.filter_alt : Icons.filter_alt_outlined,
                            ),
                            label: const Text('Фильтры'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 16,
                              ),
                              backgroundColor: _showFilters 
                                  ? AppColors.primary.withOpacity(0.1)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    
                    // Filters panel
                    if (_showFilters) ...[
                      const SizedBox(height: 16),
                      const EmployeeFilters(),
                    ],
                  ],
                ),
              ),
            ),
            
            // Employee list
            employeesAsync.when(
              data: (data) {
                if (data.items.isEmpty) {
                  return SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: isMobile ? 60 : 80,
                            color: AppColors.textMuted.withOpacity(0.5),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Сотрудники не найдены',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Попробуйте изменить параметры',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                
                // Mobile: simple list, Desktop: grid
                if (isMobile) {
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final employee = data.items[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: EmployeeCard(employee: employee),
                          );
                        },
                        childCount: data.items.length,
                      ),
                    ),
                  );
                }
                
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 400,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.5,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final employee = data.items[index];
                        return EmployeeCard(employee: employee);
                      },
                      childCount: data.items.length,
                    ),
                  ),
                );
              },
              loading: () => const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              ),
              error: (error, _) => SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 60,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Ошибка загрузки',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => ref.invalidate(employeesProvider),
                        child: const Text('Попробовать снова'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // Pagination
            employeesAsync.when(
              data: (data) {
                if (data.pages <= 1) return const SliverToBoxAdapter(child: SizedBox.shrink());
                
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 16 : 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: data.page > 1
                              ? () => ref.read(employeePageProvider.notifier).state--
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '${data.page} / ${data.pages}',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          onPressed: data.page < data.pages
                              ? () => ref.read(employeePageProvider.notifier).state++
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
            ),
            
            // Bottom padding for FAB
            SliverToBoxAdapter(child: SizedBox(height: isMobile ? 80 : 24)),
          ],
        ),
      ),
    );
  }
}

extension on EmployeeFilter {
  EmployeeFilter copyWith({
    String? departmentId,
    String? positionId,
    String? employmentStatus,
    String? employmentType,
    DateTime? hireDateFrom,
    DateTime? hireDateTo,
    String? search,
  }) {
    return EmployeeFilter(
      departmentId: departmentId ?? this.departmentId,
      positionId: positionId ?? this.positionId,
      employmentStatus: employmentStatus ?? this.employmentStatus,
      employmentType: employmentType ?? this.employmentType,
      hireDateFrom: hireDateFrom ?? this.hireDateFrom,
      hireDateTo: hireDateTo ?? this.hireDateTo,
      search: search ?? this.search,
    );
  }
}
