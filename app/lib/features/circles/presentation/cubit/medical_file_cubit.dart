import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/features/circles/presentation/cubit/contact_choice.dart';

import 'dart:async';

import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/errors/network_failures.dart';
import 'package:app/features/circles/domain/entities/circle_failures.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/emergency_contacts.dart';
import 'package:app/features/circles/presentation/cubit/contact_form.dart';
import 'package:app/features/circles/presentation/cubit/medical_file_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MedicalFileCubit extends Cubit<MedicalFileState> {
  MedicalFileCubit(this._medicalFiles, this._circles, this.circleId)
    : _contacts = EmergencyContacts(_medicalFiles),
      super(const MedicalFileState()) {
    _saves = _medicalFiles.medicalFileSaves(circleId).listen(_takeSaved);
  }

  final MedicalFileUseCase _medicalFiles;
  final CirclesUseCase _circles;

  final String circleId;

  final EmergencyContacts _contacts;

  late final StreamSubscription<MedicalFile> _saves;

  int _revision = 0;

  bool _endedSession(Failure failure) =>
      failure is UnauthorizedFailure || failure is SessionExpiredFailure;

  void _takeSaved(MedicalFile file) {
    if (isClosed || state.status != MedicalFileStatus.ready) return;
    _revision++;
    emit(state.copyWith(file: file));
  }

  Future<void> load() async {
    final int current = ++_revision;
    if (state.status != MedicalFileStatus.ready) {
      emit(const MedicalFileState());
    }
    final result = await _medicalFiles.getMedicalFile(circleId);
    if (isClosed || current != _revision) return;
    result.when(
      (MedicalFile file) =>
          emit(state.copyWith(status: MedicalFileStatus.ready, file: file)),
      (Failure failure) {
        if (state.status == MedicalFileStatus.ready) {
          if (_endedSession(failure)) {
            emit(state.copyWith(sessionEnded: true));
          }
          return;
        }
        emit(
          MedicalFileState(
            status: MedicalFileStatus.failure,
            messageKey: failure.messageKey,
            sessionEnded: _endedSession(failure),
          ),
        );
      },
    );
  }

  void startAdd() {
    final MedicalFile? file = state.file;
    if (file == null || !file.canAddContact || state.form != null) return;
    emit(state.copyWith(form: const ContactForm()));
    _loadChoices();
  }

  Future<void> _loadChoices() async {
    if (state.choices != null) return;
    final result = await _circles.getCircleOverview(circleId);
    if (isClosed) return;
    final CircleOverview? overview = result.tryGetSuccess();
    if (overview == null) return;
    emit(
      state.copyWith(
        choices: <ContactChoice>[
          for (final CircleMember member in _contacts.candidates(overview))
            ContactChoice.fromMember(member),
        ],
      ),
    );
  }

  void startEdit(String contactId) {
    final MedicalFile? file = state.file;
    if (file == null || state.form != null) return;
    for (final EmergencyContact contact in file.contacts) {
      if (contact.id == contactId) {
        emit(
          state.copyWith(
            form: ContactForm(
              contactId: contact.id,
              relation: contact.relation,
              relationOther: contact.relationOther ?? '',
              name: contact.name,
              phone: contact.nationalNumber,
            ),
          ),
        );
        return;
      }
    }
  }

  void cancelForm() {
    if (state.form?.saving ?? false) return;
    emit(state.copyWith(clearForm: true));
  }

  void memberChosen(ContactChoice choice) => _editForm(
    (ContactForm form) =>
        form.copyWith(name: choice.name, phone: choice.phone, clearError: true),
  );

  void relationChosen(String code) => _editForm(
    (ContactForm form) => form.copyWith(relation: code, clearError: true),
  );

  void relationOtherChanged(String value) => _editForm(
    (ContactForm form) => form.copyWith(relationOther: value, clearError: true),
  );

  void nameChanged(String value) => _editForm(
    (ContactForm form) => form.copyWith(name: value, clearError: true),
  );

  void phoneChanged(String digits) => _editForm(
    (ContactForm form) => form.copyWith(phone: digits, clearError: true),
  );

  void _editForm(ContactForm Function(ContactForm form) change) {
    final ContactForm? form = state.form;
    if (form == null || form.saving) return;
    emit(state.copyWith(form: change(form)));
  }

  Future<bool> saveContact() async {
    final ContactForm? form = state.form;
    final MedicalFile? file = state.file;
    if (form == null || file == null || form.saving) return false;
    final String name = form.name.trim();
    if (!form.relationAnswered || name.isEmpty || !form.phoneValid) {
      emit(state.copyWith(form: form.copyWith(showErrors: true)));
      return false;
    }
    emit(
      state.copyWith(
        form: form.copyWith(saving: true, showErrors: false, clearError: true),
      ),
    );
    final result = await _contacts.save(
      circleId,
      contactId: form.contactId,
      name: name,
      relation: form.relation!,
      relationOther: form.relationOther,
      nationalNumber: form.phone,
    );
    if (isClosed) return false;
    return result.when(
      (EmergencyContact saved) {
        _keepContact(saved, isNew: form.isNew, file: file);
        return true;
      },
      (Failure failure) {
        emit(
          state.copyWith(
            form: (state.form ?? form).copyWith(
              saving: false,
              errorKey: failure.messageKey,
            ),
            sessionEnded: _endedSession(failure),
          ),
        );
        if (failure is NotFoundFailure || failure is TooManyContactsFailure) {
          unawaited(load());
        }
        return false;
      },
    );
  }

  void _keepContact(
    EmergencyContact saved, {
    required bool isNew,
    required MedicalFile file,
  }) {
    final MedicalFile updated = _contacts.kept(
      circleId,
      state.file ?? file,
      saved,
      isNew: isNew,
    );
    emit(state.copyWith(file: updated, clearForm: true));
  }

  Future<bool> deleteContact() async {
    final ContactForm? form = state.form;
    final MedicalFile? file = state.file;
    final String? contactId = form?.contactId;
    if (form == null || file == null || contactId == null || form.saving) {
      return false;
    }
    emit(state.copyWith(form: form.copyWith(saving: true, clearError: true)));
    final result = await _contacts.delete(circleId, contactId);
    if (isClosed) return false;
    return result.when(
      (_) {
        emit(
          state.copyWith(
            file: _contacts.removed(circleId, state.file!, contactId),
            clearForm: true,
          ),
        );
        return true;
      },
      (Failure failure) {
        emit(
          state.copyWith(
            form: (state.form ?? form).copyWith(
              saving: false,
              errorKey: failure.messageKey,
            ),
            sessionEnded: _endedSession(failure),
          ),
        );
        return false;
      },
    );
  }

  @override
  Future<void> close() async {
    await _saves.cancel();
    return super.close();
  }
}
