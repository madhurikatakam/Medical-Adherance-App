class EmergencyContact {
  final String id;
  final String elderId;
  final String name;
  final String phoneNumber;
  final String relation;

  EmergencyContact({
    required this.id,
    required this.elderId,
    required this.name,
    required this.phoneNumber,
    required this.relation,
  });

  factory EmergencyContact.fromMap(Map<String, dynamic> data, String documentId) {
    return EmergencyContact(
      id: documentId,
      elderId: data['elderId'] ?? '',
      name: data['name'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      relation: data['relation'] ?? 'Other',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'elderId': elderId,
      'name': name,
      'phoneNumber': phoneNumber,
      'relation': relation,
    };
  }
}
