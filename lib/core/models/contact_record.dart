class ContactRecord {
  const ContactRecord({
    required this.fullName,
    required this.company,
    required this.jobTitle,
    required this.primaryEmail,
    required this.primaryPhone,
    required this.website,
    required this.address,
    this.linkedInUrl = '',
  });

  const ContactRecord.empty()
    : fullName = '',
      company = '',
      jobTitle = '',
      primaryEmail = '',
      primaryPhone = '',
      website = '',
      address = '',
      linkedInUrl = '';

  final String fullName;
  final String company;
  final String jobTitle;
  final String primaryEmail;
  final String primaryPhone;
  final String website;
  final String address;
  final String linkedInUrl;

  bool get isEmpty =>
      fullName.trim().isEmpty &&
      company.trim().isEmpty &&
      jobTitle.trim().isEmpty &&
      primaryEmail.trim().isEmpty &&
      primaryPhone.trim().isEmpty &&
      website.trim().isEmpty &&
      address.trim().isEmpty &&
      linkedInUrl.trim().isEmpty;

  int get completenessScore {
    var score = 0;

    if (fullName.trim().isNotEmpty) score++;
    if (company.trim().isNotEmpty) score++;
    if (jobTitle.trim().isNotEmpty) score++;
    if (primaryEmail.trim().isNotEmpty) score++;
    if (primaryPhone.trim().isNotEmpty) score++;
    if (website.trim().isNotEmpty) score++;
    if (address.trim().isNotEmpty) score++;
    if (linkedInUrl.trim().isNotEmpty) score++;

    return score;
  }

  ContactRecord copyWith({
    String? fullName,
    String? company,
    String? jobTitle,
    String? primaryEmail,
    String? primaryPhone,
    String? website,
    String? address,
    String? linkedInUrl,
  }) {
    return ContactRecord(
      fullName: fullName ?? this.fullName,
      company: company ?? this.company,
      jobTitle: jobTitle ?? this.jobTitle,
      primaryEmail: primaryEmail ?? this.primaryEmail,
      primaryPhone: primaryPhone ?? this.primaryPhone,
      website: website ?? this.website,
      address: address ?? this.address,
      linkedInUrl: linkedInUrl ?? this.linkedInUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'company': company,
      'jobTitle': jobTitle,
      'primaryEmail': primaryEmail,
      'primaryPhone': primaryPhone,
      'website': website,
      'address': address,
      'linkedInUrl': linkedInUrl,
    };
  }

  factory ContactRecord.fromJson(Map<String, dynamic> json) {
    return ContactRecord(
      fullName: json['fullName'] as String? ?? '',
      company: json['company'] as String? ?? '',
      jobTitle: json['jobTitle'] as String? ?? '',
      primaryEmail: json['primaryEmail'] as String? ?? '',
      primaryPhone: json['primaryPhone'] as String? ?? '',
      website: json['website'] as String? ?? '',
      address: json['address'] as String? ?? '',
      linkedInUrl: json['linkedInUrl'] as String? ?? '',
    );
  }
}
