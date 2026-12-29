import 'package:equatable/equatable.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/features/circles/domain/entities/circle_member.dart';

class ContactChoice extends Equatable {
  const ContactChoice({
    required this.name,
    required this.phone,
    this.accountId,
    this.avatarCode,
  });

  ContactChoice.fromMember(CircleMember member)
    : this(
        name: member.name,
        phone: SaudiMobile.national(member.phoneNumber!),
        accountId: member.accountId,
        avatarCode: member.avatarCode,
      );

  final String name;

  final String phone;
  final String? accountId;
  final String? avatarCode;

  @override
  List<Object?> get props => [name, phone, accountId, avatarCode];
}
