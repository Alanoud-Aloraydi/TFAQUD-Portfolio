import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/presentation/cubit/contact_form.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_cubit.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_state.dart';
import 'package:app/features/circles/presentation/widgets/medical_contact_form.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_contact_lines.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_home_focus.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_weather.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

List<Widget> simplifiedFileContacts(
  BuildContext context,
  MedicalFileState state,
  MedicalFile? file,
) {
  final MedicalFileCubit cubit = context.read<MedicalFileCubit>();
  final ContactForm? form = state.form;
  return <Widget>[
    Text(
      context.tr('simplified_mode.file.contacts'),
      style: SimplifiedStyle.head(SimplifiedStyle.title),
    ),
    if (file != null && file.contacts.isEmpty)
      Text(
        context.tr('simplified_mode.file.contacts_empty'),
        style: SimplifiedStyle.text(SimplifiedStyle.body),
      ),
    for (final EmergencyContact contact
        in file?.contacts ?? const <EmergencyContact>[])
      if (form?.contactId == contact.id)
        simplifiedFileContactForm(context, form!, contact.name)
      else
        SimplifiedMedicalFileContactCard(
          contact: contact,
          onEdit: form == null ? () => cubit.startEdit(contact.id) : null,
        ),
    ...simplifiedFileAddContact(context, form, file, cubit),
  ];
}

List<Widget> simplifiedFileAddContact(
  BuildContext context,
  ContactForm? form,
  MedicalFile? file,
  MedicalFileCubit cubit,
) {
  if (form != null && form.isNew) {
    return <Widget>[simplifiedFileContactForm(context, form, null)];
  }
  if (form != null || file == null || !file.canAddContact) {
    return const <Widget>[];
  }
  return <Widget>[
    OutlinedButton(
      onPressed: cubit.startAdd,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(64),
        shape: const StadiumBorder(),
        side: const BorderSide(color: SimplifiedColors.control, width: 1.5),
        foregroundColor: SimplifiedColors.ink,
      ),
      child: Text(
        context.tr('simplified_mode.file.add_contact'),
        style: SimplifiedStyle.label(SimplifiedStyle.body),
      ),
    ),
  ];
}

Widget simplifiedFileContactForm(
  BuildContext context,
  ContactForm form,
  String? savedName,
) => SimplifiedDetailScale(
  child: medicalContactForm(
    context,
    context.read<MedicalFileCubit>(),
    form,
    savedName,
  ),
);

class SimplifiedMedicalFileContactCard extends StatelessWidget {
  const SimplifiedMedicalFileContactCard({
    super.key,
    required this.contact,
    this.onEdit,
  });

  final EmergencyContact contact;

  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => _body(context);

  Widget _body(BuildContext context) {
    return SimplifiedCard(
      padding: const EdgeInsets.all(SimplifiedStyle.gap),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: CircleAvatar(
              radius: 28,
              backgroundColor: SimplifiedColors.accentTint,
              child: Text(
                contact.name.characters.firstOrNull ?? '',
                style: SimplifiedStyle.head(SimplifiedStyle.title),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              label: spoken(
                SimplifiedContactLines.of(context, contact).join('، '),
              ),
              excludeSemantics: true,
              child: SimplifiedContactLines(contact: contact),
            ),
          ),
          if (onEdit case final VoidCallback edit)
            SimplifiedContactEditButton(contact: contact, onEdit: edit),
        ],
      ),
    );
  }
}

class SimplifiedContactEditButton extends StatelessWidget {
  const SimplifiedContactEditButton({
    super.key,
    required this.contact,
    required this.onEdit,
  });

  final EmergencyContact contact;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: spoken(
        '${context.tr('circles.contact_edit_title')}، '
        '${contact.name}',
      ),
      onTap: onEdit,
      excludeSemantics: true,
      child: IconButton(
        onPressed: onEdit,
        constraints: const BoxConstraints(
          minWidth: SimplifiedStyle.touch,
          minHeight: SimplifiedStyle.touch,
        ),
        color: SimplifiedColors.ink,
        icon: const Icon(ActionIcons.pencil, size: 26),
      ),
    );
  }
}
