class DepartmentInfo {
  final String id;
  final String name;
  final String code;
  
  DepartmentInfo({
    required this.id,
    required this.name,
    required this.code,
  });
}

class PositionInfo {
  final String id;
  final String title;
  
  PositionInfo({
    required this.id,
    required this.title,
  });
}

enum EmploymentStatus {
  active,
  onLeave,
  probation,
  terminated;
  
  static EmploymentStatus fromString(String value) {
    switch (value) {
      case 'active': return EmploymentStatus.active;
      case 'on_leave': return EmploymentStatus.onLeave;
      case 'probation': return EmploymentStatus.probation;
      case 'terminated': return EmploymentStatus.terminated;
      default: return EmploymentStatus.active;
    }
  }
  
  String get value {
    switch (this) {
      case EmploymentStatus.active: return 'active';
      case EmploymentStatus.onLeave: return 'on_leave';
      case EmploymentStatus.probation: return 'probation';
      case EmploymentStatus.terminated: return 'terminated';
    }
  }
  
  String get displayName {
    switch (this) {
      case EmploymentStatus.active: return 'Активен';
      case EmploymentStatus.onLeave: return 'В отпуске';
      case EmploymentStatus.probation: return 'Испытательный срок';
      case EmploymentStatus.terminated: return 'Уволен';
    }
  }
}

enum EmploymentType {
  fullTime,
  partTime,
  contract,
  intern;
  
  static EmploymentType fromString(String value) {
    switch (value) {
      case 'full_time': return EmploymentType.fullTime;
      case 'part_time': return EmploymentType.partTime;
      case 'contract': return EmploymentType.contract;
      case 'intern': return EmploymentType.intern;
      default: return EmploymentType.fullTime;
    }
  }
  
  String get value {
    switch (this) {
      case EmploymentType.fullTime: return 'full_time';
      case EmploymentType.partTime: return 'part_time';
      case EmploymentType.contract: return 'contract';
      case EmploymentType.intern: return 'intern';
    }
  }
  
  String get displayName {
    switch (this) {
      case EmploymentType.fullTime: return 'Полная занятость';
      case EmploymentType.partTime: return 'Частичная занятость';
      case EmploymentType.contract: return 'Контракт';
      case EmploymentType.intern: return 'Стажёр';
    }
  }
}

class EmployeeModel {
  final String id;
  final String visibleId;
  final String firstName;
  final String lastName;
  final String? middleName;
  final String fullName;
  final String email;
  final String? phone;
  final DateTime? dateOfBirth;
  final String? address;
  final String? photoUrl;
  final DepartmentInfo department;
  final PositionInfo position;
  final DateTime hireDate;
  final DateTime? terminationDate;
  final double? salary;
  final EmploymentStatus employmentStatus;
  final EmploymentType employmentType;
  final String? managerId;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  EmployeeModel({
    required this.id,
    required this.visibleId,
    required this.firstName,
    required this.lastName,
    this.middleName,
    required this.fullName,
    required this.email,
    this.phone,
    this.dateOfBirth,
    this.address,
    this.photoUrl,
    required this.department,
    required this.position,
    required this.hireDate,
    this.terminationDate,
    this.salary,
    required this.employmentStatus,
    required this.employmentType,
    this.managerId,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });
}

class EmployeeListResponse {
  final List<EmployeeModel> items;
  final int total;
  final int page;
  final int perPage;
  final int pages;
  
  EmployeeListResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.perPage,
    required this.pages,
  });
}

class EmployeeStats {
  final int totalEmployees;
  final int activeEmployees;
  final int onLeave;
  final int onProbation;
  final int terminated;
  final int departmentsCount;
  final int positionsCount;
  final int hiredThisMonth;
  final int hiredThisYear;
  
  EmployeeStats({
    required this.totalEmployees,
    required this.activeEmployees,
    required this.onLeave,
    required this.onProbation,
    required this.terminated,
    required this.departmentsCount,
    required this.positionsCount,
    required this.hiredThisMonth,
    required this.hiredThisYear,
  });
}
