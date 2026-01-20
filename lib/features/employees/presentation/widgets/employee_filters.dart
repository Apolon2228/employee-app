import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../departments/data/repositories/department_repository.dart';
import '../../data/models/employee_model.dart';
import '../../data/repositories/employee_repository.dart';
import '../providers/employees_provider.dart';

class EmployeeFilters extends ConsumerStatefulWidget {
  const EmployeeFilters({super.key});

  @override
  ConsumerState<EmployeeFilters> createState() => _EmployeeFiltersState();
}

class _EmployeeFiltersState extends ConsumerState<EmployeeFilters> {
  DateTime? _hireDateFrom;
  DateTime? _hireDateTo;

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(employeeFilterProvider);
    final departmentsAsync = ref.watch(departmentsProvider);
    final isMobile = MediaQuery.of(context).size.width < 600;
    
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.darkCardHover),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Фильтры',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SizedBox(height: isMobile ? 12 : 16),
          
          if (isMobile) 
            _buildMobileFilters(filter, departmentsAsync)
          else
            _buildDesktopFilters(filter, departmentsAsync),
          
          SizedBox(height: isMobile ? 12 : 16),
          SizedBox(
            width: isMobile ? double.infinity : null,
            child: OutlinedButton(
              onPressed: () {
                setState(() {
                  _hireDateFrom = null;
                  _hireDateTo = null;
                });
                ref.read(employeeFilterProvider.notifier).state = EmployeeFilter();
                ref.read(employeePageProvider.notifier).state = 1;
              },
              child: const Text('Сбросить'),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMobileFilters(EmployeeFilter filter, AsyncValue<dynamic> departmentsAsync) {
    return Column(
      children: [
        // Department filter
        departmentsAsync.when(
          data: (departments) => DropdownButtonFormField<String?>(
            value: filter.departmentId,
            decoration: const InputDecoration(
              labelText: 'Отдел',
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            isExpanded: true,
            items: [
              const DropdownMenuItem(value: null, child: Text('Все отделы')),
              ...departments.map((d) => DropdownMenuItem(
                value: d.id,
                child: Text(d.name),
              )),
            ],
            onChanged: (value) {
              ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                departmentId: value,
                positionId: filter.positionId,
                employmentStatus: filter.employmentStatus,
                employmentType: filter.employmentType,
                hireDateFrom: filter.hireDateFrom,
                hireDateTo: filter.hireDateTo,
                search: filter.search,
              );
            },
          ),
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Ошибка загрузки'),
        ),
        const SizedBox(height: 12),
        
        // Status and Type in a row
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String?>(
                value: filter.employmentStatus,
                decoration: const InputDecoration(
                  labelText: 'Статус',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: null, child: Text('Все')),
                  ...EmploymentStatus.values.map((s) => DropdownMenuItem(
                    value: s.value,
                    child: Text(s.displayName, style: const TextStyle(fontSize: 13)),
                  )),
                ],
                onChanged: (value) {
                  ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                    departmentId: filter.departmentId,
                    positionId: filter.positionId,
                    employmentStatus: value,
                    employmentType: filter.employmentType,
                    hireDateFrom: filter.hireDateFrom,
                    hireDateTo: filter.hireDateTo,
                    search: filter.search,
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String?>(
                value: filter.employmentType,
                decoration: const InputDecoration(
                  labelText: 'Тип',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: null, child: Text('Все')),
                  ...EmploymentType.values.map((t) => DropdownMenuItem(
                    value: t.value,
                    child: Text(t.displayName, style: const TextStyle(fontSize: 13)),
                  )),
                ],
                onChanged: (value) {
                  ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                    departmentId: filter.departmentId,
                    positionId: filter.positionId,
                    employmentStatus: filter.employmentStatus,
                    employmentType: value,
                    hireDateFrom: filter.hireDateFrom,
                    hireDateTo: filter.hireDateTo,
                    search: filter.search,
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        
        // Date range in a row
        Row(
          children: [
            Expanded(
              child: _buildDatePicker(
                label: 'От',
                date: _hireDateFrom,
                onSelect: (date) {
                  setState(() => _hireDateFrom = date);
                  ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                    departmentId: filter.departmentId,
                    positionId: filter.positionId,
                    employmentStatus: filter.employmentStatus,
                    employmentType: filter.employmentType,
                    hireDateFrom: date,
                    hireDateTo: filter.hireDateTo,
                    search: filter.search,
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildDatePicker(
                label: 'До',
                date: _hireDateTo,
                onSelect: (date) {
                  setState(() => _hireDateTo = date);
                  ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                    departmentId: filter.departmentId,
                    positionId: filter.positionId,
                    employmentStatus: filter.employmentStatus,
                    employmentType: filter.employmentType,
                    hireDateFrom: filter.hireDateFrom,
                    hireDateTo: date,
                    search: filter.search,
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildDesktopFilters(EmployeeFilter filter, AsyncValue<dynamic> departmentsAsync) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        // Department filter
        SizedBox(
          width: 200,
          child: departmentsAsync.when(
            data: (departments) => DropdownButtonFormField<String?>(
              value: filter.departmentId,
              decoration: const InputDecoration(
                labelText: 'Отдел',
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Все')),
                ...departments.map((d) => DropdownMenuItem(
                  value: d.id,
                  child: Text(d.name),
                )),
              ],
              onChanged: (value) {
                ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                  departmentId: value,
                  positionId: filter.positionId,
                  employmentStatus: filter.employmentStatus,
                  employmentType: filter.employmentType,
                  hireDateFrom: filter.hireDateFrom,
                  hireDateTo: filter.hireDateTo,
                  search: filter.search,
                );
              },
            ),
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const Text('Ошибка загрузки'),
          ),
        ),
        
        // Status filter
        SizedBox(
          width: 200,
          child: DropdownButtonFormField<String?>(
            value: filter.employmentStatus,
            decoration: const InputDecoration(
              labelText: 'Статус',
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Все')),
              ...EmploymentStatus.values.map((s) => DropdownMenuItem(
                value: s.value,
                child: Text(s.displayName),
              )),
            ],
            onChanged: (value) {
              ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                departmentId: filter.departmentId,
                positionId: filter.positionId,
                employmentStatus: value,
                employmentType: filter.employmentType,
                hireDateFrom: filter.hireDateFrom,
                hireDateTo: filter.hireDateTo,
                search: filter.search,
              );
            },
          ),
        ),
        
        // Employment type filter
        SizedBox(
          width: 200,
          child: DropdownButtonFormField<String?>(
            value: filter.employmentType,
            decoration: const InputDecoration(
              labelText: 'Тип занятости',
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Все')),
              ...EmploymentType.values.map((t) => DropdownMenuItem(
                value: t.value,
                child: Text(t.displayName),
              )),
            ],
            onChanged: (value) {
              ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                departmentId: filter.departmentId,
                positionId: filter.positionId,
                employmentStatus: filter.employmentStatus,
                employmentType: value,
                hireDateFrom: filter.hireDateFrom,
                hireDateTo: filter.hireDateTo,
                search: filter.search,
              );
            },
          ),
        ),
        
        // Hire date from
        SizedBox(
          width: 180,
          child: _buildDatePicker(
            label: 'Дата найма от',
            date: _hireDateFrom,
            onSelect: (date) {
              setState(() => _hireDateFrom = date);
              ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                departmentId: filter.departmentId,
                positionId: filter.positionId,
                employmentStatus: filter.employmentStatus,
                employmentType: filter.employmentType,
                hireDateFrom: date,
                hireDateTo: filter.hireDateTo,
                search: filter.search,
              );
            },
          ),
        ),
        
        // Hire date to
        SizedBox(
          width: 180,
          child: _buildDatePicker(
            label: 'Дата найма до',
            date: _hireDateTo,
            onSelect: (date) {
              setState(() => _hireDateTo = date);
              ref.read(employeeFilterProvider.notifier).state = EmployeeFilter(
                departmentId: filter.departmentId,
                positionId: filter.positionId,
                employmentStatus: filter.employmentStatus,
                employmentType: filter.employmentType,
                hireDateFrom: filter.hireDateFrom,
                hireDateTo: date,
                search: filter.search,
              );
            },
          ),
        ),
      ],
    );
  }
  
  Widget _buildDatePicker({
    required String label,
    required DateTime? date,
    required Function(DateTime) onSelect,
  }) {
    return InkWell(
      onTap: () async {
        final selectedDate = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now().subtract(const Duration(days: 365)),
          firstDate: DateTime(2000),
          lastDate: DateTime.now(),
        );
        if (selectedDate != null) {
          onSelect(selectedDate);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        child: Text(
          date != null 
              ? DateFormat('dd.MM.yyyy').format(date)
              : 'Выберите',
          style: TextStyle(
            color: date != null 
                ? AppColors.textPrimary 
                : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
