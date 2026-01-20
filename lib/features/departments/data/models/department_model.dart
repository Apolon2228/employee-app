class DepartmentModel {
  final String id;
  final String name;
  final String code;
  final String? description;
  final String? managerId;
  final DateTime createdAt;

  DepartmentModel({
    required this.id,
    required this.name,
    required this.code,
    this.description,
    this.managerId,
    required this.createdAt,
  });
}

class PositionModel {
  final String id;
  final String title;
  final String? departmentId;
  final String? description;
  final double? minSalary;
  final double? maxSalary;
  final DateTime createdAt;

  PositionModel({
    required this.id,
    required this.title,
    this.departmentId,
    this.description,
    this.minSalary,
    this.maxSalary,
    required this.createdAt,
  });
}
