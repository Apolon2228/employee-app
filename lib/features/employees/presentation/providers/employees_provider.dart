import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/employee_model.dart';
import '../../data/repositories/employee_repository.dart';
export '../../data/repositories/employee_repository.dart' show EmployeeFilter;

// Filter state
final employeeFilterProvider = StateProvider<EmployeeFilter>((ref) {
  return EmployeeFilter();
});

// Current page
final employeePageProvider = StateProvider<int>((ref) => 1);

// Employees list
final employeesProvider = FutureProvider.autoDispose<EmployeeListResponse>((ref) async {
  final repository = ref.watch(employeeRepositoryProvider);
  final filter = ref.watch(employeeFilterProvider);
  final page = ref.watch(employeePageProvider);
  
  return await repository.getEmployees(
    page: page,
    perPage: 20,
    filter: filter,
  );
});

// Single employee
final employeeProvider = FutureProvider.autoDispose.family<EmployeeModel, String>((ref, id) async {
  final repository = ref.watch(employeeRepositoryProvider);
  return await repository.getEmployee(id);
});

// Stats
final employeeStatsProvider = FutureProvider.autoDispose<EmployeeStats>((ref) async {
  final repository = ref.watch(employeeRepositoryProvider);
  return await repository.getStats();
});

// Actions notifier for mutations
class EmployeeActionsNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref ref;
  
  EmployeeActionsNotifier(this.ref) : super(const AsyncValue.data(null));
  
  Future<EmployeeModel> create(Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(employeeRepositoryProvider);
      final employee = await repo.createEmployee(data);
      state = const AsyncValue.data(null);
      ref.invalidate(employeesProvider);
      ref.invalidate(employeeStatsProvider);
      return employee;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
  
  Future<EmployeeModel> update(String id, Map<String, dynamic> data) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(employeeRepositoryProvider);
      final employee = await repo.updateEmployee(id, data);
      state = const AsyncValue.data(null);
      ref.invalidate(employeesProvider);
      ref.invalidate(employeeProvider(id));
      return employee;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
  
  Future<void> delete(String id) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(employeeRepositoryProvider);
      await repo.deleteEmployee(id);
      state = const AsyncValue.data(null);
      ref.invalidate(employeesProvider);
      ref.invalidate(employeeStatsProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final employeeActionsProvider = StateNotifierProvider<EmployeeActionsNotifier, AsyncValue<void>>((ref) {
  return EmployeeActionsNotifier(ref);
});
