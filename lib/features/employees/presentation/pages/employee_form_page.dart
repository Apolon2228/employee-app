import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../departments/data/repositories/department_repository.dart';
import '../../data/models/employee_model.dart';
import '../providers/employees_provider.dart';

class EmployeeFormPage extends ConsumerStatefulWidget {
  final String? employeeId;
  
  const EmployeeFormPage({super.key, this.employeeId});

  @override
  ConsumerState<EmployeeFormPage> createState() => _EmployeeFormPageState();
}

class _EmployeeFormPageState extends ConsumerState<EmployeeFormPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _salaryController = TextEditingController();
  final _notesController = TextEditingController();
  
  // New: text controllers for department and position
  final _departmentController = TextEditingController();
  final _positionController = TextEditingController();
  
  String? _departmentId;
  String? _positionId;
  DateTime? _hireDate;
  DateTime? _dateOfBirth;
  EmploymentStatus _status = EmploymentStatus.active;
  EmploymentType _type = EmploymentType.fullTime;

  bool get isEditing => widget.employeeId != null;

  @override
  void initState() {
    super.initState();
    _hireDate = DateTime.now();
    if (isEditing) {
      _loadEmployee();
    }
  }

  Future<void> _loadEmployee() async {
    final employee = await ref.read(employeeProvider(widget.employeeId!).future);
    setState(() {
      _firstNameController.text = employee.firstName;
      _lastNameController.text = employee.lastName;
      _middleNameController.text = employee.middleName ?? '';
      _emailController.text = employee.email;
      _phoneController.text = employee.phone ?? '';
      _addressController.text = employee.address ?? '';
      _salaryController.text = employee.salary?.toString() ?? '';
      _notesController.text = employee.notes ?? '';
      _departmentId = employee.department.id;
      _positionId = employee.position.id;
      _departmentController.text = employee.department.name;
      _positionController.text = employee.position.title;
      _hireDate = employee.hireDate;
      _dateOfBirth = employee.dateOfBirth;
      _status = employee.employmentStatus;
      _type = employee.employmentType;
    });
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _salaryController.dispose();
    _notesController.dispose();
    _departmentController.dispose();
    _positionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_hireDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Выберите дату найма'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      final departmentRepo = ref.read(departmentRepositoryProvider);
      
      // Create or find department
      String deptId = _departmentId ?? '';
      if (_departmentController.text.isNotEmpty && deptId.isEmpty) {
        final dept = await departmentRepo.createDepartment({
          'name': _departmentController.text.trim(),
          'code': _departmentController.text.trim().substring(0, 3).toUpperCase(),
        });
        deptId = dept.id;
      }
      
      // Create or find position
      String posId = _positionId ?? '';
      if (_positionController.text.isNotEmpty && posId.isEmpty) {
        final pos = await departmentRepo.createPosition({
          'title': _positionController.text.trim(),
          'departmentId': deptId,
        });
        posId = pos.id;
      }
      
      final data = {
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'middleName': _middleNameController.text.trim().isEmpty 
            ? null 
            : _middleNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim().isEmpty 
            ? null 
            : _phoneController.text.trim(),
        'address': _addressController.text.trim().isEmpty 
            ? null 
            : _addressController.text.trim(),
        'departmentId': deptId,
        'positionId': posId,
        'hireDate': _hireDate!,
        'dateOfBirth': _dateOfBirth,
        'salary': _salaryController.text.trim().isEmpty 
            ? null 
            : double.parse(_salaryController.text.trim()),
        'employmentStatus': _status.value,
        'employmentType': _type.value,
        'notes': _notesController.text.trim().isEmpty 
            ? null 
            : _notesController.text.trim(),
      };
      
      if (isEditing) {
        await ref.read(employeeActionsProvider.notifier).update(widget.employeeId!, data);
      } else {
        await ref.read(employeeActionsProvider.notifier).create(data);
      }
      
      if (mounted) {
        context.go('/employees');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final departmentsAsync = ref.watch(departmentsProvider);
    final positionsAsync = ref.watch(positionsProvider);
    final isMobile = MediaQuery.of(context).size.width < 800;
    
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    IconButton(
                      onPressed: () => context.go('/employees'),
                      icon: const Icon(Icons.arrow_back),
                      style: IconButton.styleFrom(backgroundColor: AppColors.darkCard),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      isEditing ? 'Редактировать' : 'Новый сотрудник',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                if (isMobile) ...[
                  // Mobile: stacked layout
                  _buildSection(
                    title: 'Личная информация',
                    children: _buildPersonalInfoFields(isMobile),
                  ),
                  const SizedBox(height: 16),
                  _buildSection(
                    title: 'Информация о занятости',
                    children: _buildEmploymentFields(departmentsAsync, positionsAsync, isMobile),
                  ),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildSection(
                          title: 'Личная информация',
                          children: _buildPersonalInfoFields(isMobile),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: _buildSection(
                          title: 'Информация о занятости',
                          children: _buildEmploymentFields(departmentsAsync, positionsAsync, isMobile),
                        ),
                      ),
                    ],
                  ),
                
                const SizedBox(height: 24),
                
                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => context.go('/employees'),
                      child: const Text('Отмена'),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: isMobile ? 140 : 200,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(isEditing ? 'Сохранить' : 'Создать'),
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

  List<Widget> _buildPersonalInfoFields(bool isMobile) {
    if (isMobile) {
      return [
        TextFormField(
          controller: _lastNameController,
          decoration: const InputDecoration(labelText: 'Фамилия *'),
          validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _firstNameController,
          decoration: const InputDecoration(labelText: 'Имя *'),
          validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _middleNameController,
          decoration: const InputDecoration(labelText: 'Отчество'),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _emailController,
          decoration: const InputDecoration(
            labelText: 'Email *',
            prefixIcon: Icon(Icons.email_outlined),
          ),
          keyboardType: TextInputType.emailAddress,
          validator: (v) {
            if (v?.isEmpty == true) return 'Обязательное поле';
            if (!v!.contains('@')) return 'Неверный email';
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _phoneController,
          decoration: const InputDecoration(
            labelText: 'Телефон',
            prefixIcon: Icon(Icons.phone_outlined),
          ),
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _dateOfBirth ?? DateTime(1990),
              firstDate: DateTime(1950),
              lastDate: DateTime.now(),
            );
            if (date != null) setState(() => _dateOfBirth = date);
          },
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Дата рождения',
              prefixIcon: Icon(Icons.cake_outlined),
            ),
            child: Text(
              _dateOfBirth != null
                  ? DateFormat('dd.MM.yyyy').format(_dateOfBirth!)
                  : 'Выберите дату',
              style: TextStyle(
                color: _dateOfBirth != null ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _addressController,
          decoration: const InputDecoration(
            labelText: 'Адрес',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
      ];
    }
    
    return [
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _lastNameController,
              decoration: const InputDecoration(labelText: 'Фамилия *'),
              validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextFormField(
              controller: _firstNameController,
              decoration: const InputDecoration(labelText: 'Имя *'),
              validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextFormField(
              controller: _middleNameController,
              decoration: const InputDecoration(labelText: 'Отчество'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email *',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v?.isEmpty == true) return 'Обязательное поле';
                if (!v!.contains('@')) return 'Неверный email';
                return null;
              },
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Телефон',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              keyboardType: TextInputType.phone,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      InkWell(
        onTap: () async {
          final date = await showDatePicker(
            context: context,
            initialDate: _dateOfBirth ?? DateTime(1990),
            firstDate: DateTime(1950),
            lastDate: DateTime.now(),
          );
          if (date != null) setState(() => _dateOfBirth = date);
        },
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Дата рождения',
            prefixIcon: Icon(Icons.cake_outlined),
          ),
          child: Text(
            _dateOfBirth != null
                ? DateFormat('dd.MM.yyyy').format(_dateOfBirth!)
                : 'Выберите дату',
            style: TextStyle(
              color: _dateOfBirth != null ? AppColors.textPrimary : AppColors.textMuted,
            ),
          ),
        ),
      ),
      const SizedBox(height: 20),
      TextFormField(
        controller: _addressController,
        decoration: const InputDecoration(
          labelText: 'Адрес',
          prefixIcon: Icon(Icons.location_on_outlined),
        ),
        maxLines: 2,
      ),
    ];
  }

  List<Widget> _buildEmploymentFields(
    AsyncValue<dynamic> departmentsAsync,
    AsyncValue<dynamic> positionsAsync,
    bool isMobile,
  ) {
    final departmentField = departmentsAsync.when(
      data: (departments) {
        final deptList = departments as List;
        return Autocomplete<String>(
          optionsBuilder: (value) {
            if (value.text.isEmpty) {
              return deptList.map((d) => d.name as String).toList();
            }
            return deptList
                .where((d) => (d.name as String).toLowerCase().contains(value.text.toLowerCase()))
                .map((d) => d.name as String)
                .toList();
          },
          onSelected: (name) {
            final dept = deptList.firstWhere((d) => d.name == name, orElse: () => null);
            setState(() {
              _departmentController.text = name;
              _departmentId = dept?.id;
            });
          },
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
            if (_departmentController.text.isNotEmpty && controller.text.isEmpty) {
              controller.text = _departmentController.text;
            }
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              decoration: const InputDecoration(
                labelText: 'Отдел *',
                hintText: 'Введите или выберите',
                prefixIcon: Icon(Icons.business_outlined),
              ),
              onChanged: (v) {
                _departmentController.text = v;
                _departmentId = null; // Reset ID when typing new value
              },
              validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
            );
          },
        );
      },
      loading: () => TextFormField(
        controller: _departmentController,
        decoration: const InputDecoration(
          labelText: 'Отдел *',
          hintText: 'Введите название',
          prefixIcon: Icon(Icons.business_outlined),
        ),
        validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
      ),
      error: (_, __) => TextFormField(
        controller: _departmentController,
        decoration: const InputDecoration(
          labelText: 'Отдел *',
          hintText: 'Введите название',
          prefixIcon: Icon(Icons.business_outlined),
        ),
        validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
      ),
    );

    final positionField = positionsAsync.when(
      data: (positions) {
        final posList = positions as List;
        return Autocomplete<String>(
          optionsBuilder: (value) {
            if (value.text.isEmpty) {
              return posList.map((p) => p.title as String).toList();
            }
            return posList
                .where((p) => (p.title as String).toLowerCase().contains(value.text.toLowerCase()))
                .map((p) => p.title as String)
                .toList();
          },
          onSelected: (title) {
            final pos = posList.firstWhere((p) => p.title == title, orElse: () => null);
            setState(() {
              _positionController.text = title;
              _positionId = pos?.id;
            });
          },
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
            if (_positionController.text.isNotEmpty && controller.text.isEmpty) {
              controller.text = _positionController.text;
            }
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              decoration: const InputDecoration(
                labelText: 'Должность *',
                hintText: 'Введите или выберите',
                prefixIcon: Icon(Icons.work_outline),
              ),
              onChanged: (v) {
                _positionController.text = v;
                _positionId = null;
              },
              validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
            );
          },
        );
      },
      loading: () => TextFormField(
        controller: _positionController,
        decoration: const InputDecoration(
          labelText: 'Должность *',
          hintText: 'Введите название',
          prefixIcon: Icon(Icons.work_outline),
        ),
        validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
      ),
      error: (_, __) => TextFormField(
        controller: _positionController,
        decoration: const InputDecoration(
          labelText: 'Должность *',
          hintText: 'Введите название',
          prefixIcon: Icon(Icons.work_outline),
        ),
        validator: (v) => v?.isEmpty == true ? 'Обязательное поле' : null,
      ),
    );

    if (isMobile) {
      return [
        departmentField,
        const SizedBox(height: 16),
        positionField,
        const SizedBox(height: 16),
        InkWell(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _hireDate ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (date != null) setState(() => _hireDate = date);
          },
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Дата найма *',
              prefixIcon: Icon(Icons.calendar_today_outlined),
            ),
            child: Text(
              _hireDate != null
                  ? DateFormat('dd.MM.yyyy').format(_hireDate!)
                  : 'Выберите дату',
              style: TextStyle(
                color: _hireDate != null ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _salaryController,
          decoration: const InputDecoration(
            labelText: 'Зарплата',
            prefixIcon: Icon(Icons.payments_outlined),
            suffixText: '₽',
          ),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<EmploymentStatus>(
          value: _status,
          decoration: const InputDecoration(labelText: 'Статус'),
          items: EmploymentStatus.values.map((s) => DropdownMenuItem(
            value: s,
            child: Text(s.displayName),
          )).toList(),
          onChanged: (v) => setState(() => _status = v!),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<EmploymentType>(
          value: _type,
          decoration: const InputDecoration(labelText: 'Тип занятости'),
          items: EmploymentType.values.map((t) => DropdownMenuItem(
            value: t,
            child: Text(t.displayName),
          )).toList(),
          onChanged: (v) => setState(() => _type = v!),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _notesController,
          decoration: const InputDecoration(labelText: 'Заметки'),
          maxLines: 3,
        ),
      ];
    }
    
    return [
      Row(
        children: [
          Expanded(child: departmentField),
          const SizedBox(width: 16),
          Expanded(child: positionField),
        ],
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _hireDate ?? DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) setState(() => _hireDate = date);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Дата найма *',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(
                  _hireDate != null
                      ? DateFormat('dd.MM.yyyy').format(_hireDate!)
                      : 'Выберите дату',
                  style: TextStyle(
                    color: _hireDate != null ? AppColors.textPrimary : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextFormField(
              controller: _salaryController,
              decoration: const InputDecoration(
                labelText: 'Зарплата',
                prefixIcon: Icon(Icons.payments_outlined),
                suffixText: '₽',
              ),
              keyboardType: TextInputType.number,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<EmploymentStatus>(
              value: _status,
              decoration: const InputDecoration(labelText: 'Статус'),
              items: EmploymentStatus.values.map((s) => DropdownMenuItem(
                value: s,
                child: Text(s.displayName),
              )).toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: DropdownButtonFormField<EmploymentType>(
              value: _type,
              decoration: const InputDecoration(labelText: 'Тип занятости'),
              items: EmploymentType.values.map((t) => DropdownMenuItem(
                value: t,
                child: Text(t.displayName),
              )).toList(),
              onChanged: (v) => setState(() => _type = v!),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      TextFormField(
        controller: _notesController,
        decoration: const InputDecoration(
          labelText: 'Заметки',
          alignLabelWithHint: true,
        ),
        maxLines: 4,
      ),
    ];
  }

  Widget _buildSection({required String title, required List<Widget> children}) {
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
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }
}
