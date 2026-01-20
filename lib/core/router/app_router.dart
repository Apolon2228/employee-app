import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/employees/presentation/pages/employees_page.dart';
import '../../features/employees/presentation/pages/employee_detail_page.dart';
import '../../features/employees/presentation/pages/employee_form_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/departments/presentation/pages/departments_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../providers/auth_provider.dart';
import '../widgets/main_scaffold.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  
  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isLoggedIn = authState.valueOrNull != null;
      final isAuthRoute = state.matchedLocation == '/login' || 
                          state.matchedLocation == '/register';
      
      if (!isLoggedIn && !isAuthRoute) {
        return '/login';
      }
      
      if (isLoggedIn && isAuthRoute) {
        return '/dashboard';
      }
      
      return null;
    },
    routes: [
      // Auth routes
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
      
      // Main app routes with shell
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            name: 'dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/employees',
            name: 'employees',
            builder: (context, state) => const EmployeesPage(),
            routes: [
              GoRoute(
                path: 'new',
                name: 'employee-new',
                builder: (context, state) => const EmployeeFormPage(),
              ),
              GoRoute(
                path: ':id',
                name: 'employee-detail',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return EmployeeDetailPage(employeeId: id);
                },
                routes: [
                  GoRoute(
                    path: 'edit',
                    name: 'employee-edit',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return EmployeeFormPage(employeeId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/departments',
            name: 'departments',
            builder: (context, state) => const DepartmentsPage(),
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
    ],
  );
});
