import 'package:app/features/circles/presentation/cubit/contact_choice.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/utils/saudi_mobile.dart';
import 'package:app/core/widgets/status/status_badge.dart';
import 'package:app/features/circles/presentation/cubit/contact_form.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class ContactFormProps {
  const ContactFormProps({
    required this.form,
    required this.onRelation,
    required this.onRelationOther,
    required this.onName,
    required this.onPhone,
    required this.onSave,
    required this.onCancel,
    this.onDelete,
    this.choices = const <ContactChoice>[],
    this.onChoose,
    this.circleId = '',
  });

  final ContactForm form;
  final ValueChanged<String> onRelation;

  final ValueChanged<String> onRelationOther;
  final ValueChanged<String> onName;

  final ValueChanged<String> onPhone;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  final VoidCallback? onDelete;

  final List<ContactChoice> choices;
  final ValueChanged<ContactChoice>? onChoose;

  final String circleId;
}

class ContactFormText {
  ContactFormText(ContactForm form)
    : name = TextEditingController(text: form.name),
      phone = TextEditingController(text: SaudiMobile.group(form.phone)),
      relationOther = TextEditingController(text: form.relationOther);

  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController relationOther;

  void fillFrom(ContactChoice choice) {
    name.text = choice.name;
    phone.text = SaudiMobile.group(choice.phone);
  }

  void dispose() {
    name.dispose();
    phone.dispose();
    relationOther.dispose();
  }
}

class ContactVerifiedBadge extends StatelessWidget {
  const ContactVerifiedBadge({super.key, required this.verified});

  final bool verified;

  @override
  Widget build(BuildContext context) => StatusBadge(
    text: context.tr(
      verified ? 'circles.contact_verified' : 'circles.contact_unverified',
    ),
    tone: verified ? StatusTone.success : StatusTone.muted,
    icon: verified ? ActionIcons.checkCircle : NoticeIcons.warningCircle,
  );
}
