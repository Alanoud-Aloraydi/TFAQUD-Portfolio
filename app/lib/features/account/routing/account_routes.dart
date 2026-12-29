import 'package:app/features/circles/domain/usecases/circle_requests_use_case.dart';
import 'package:app/features/account/domain/usecases/delete_account.dart';
import 'package:app/features/account/domain/usecases/save_account_profile.dart';
import 'package:app/features/account/domain/usecases/load_account.dart';
import 'package:get_it/get_it.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/pages/account_edit_screen.dart';
import 'package:app/features/auth/domain/usecases/auth_use_case.dart';
import 'package:app/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app/core/navigation/page_builders.dart';
import 'package:app/core/navigation/routes.dart';

List<RouteBase> accountRoutes() => <RouteBase>[
  GoRoute(
    path: Routes.account,
    pageBuilder: iosModalPage(
      (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (context) => loadedAccountCubit()),
          BlocProvider(create: (context) => AuthCubit(GetIt.I<AuthUseCase>())),
        ],
        child: const AccountScreen(),
      ),
    ),
  ),
  GoRoute(
    path: Routes.accountEdit,
    pageBuilder: iosPage(
      (context, state) => BlocProvider(
        create: (context) => loadedAccountCubit(),
        child: const AccountEditScreen(),
      ),
    ),
  ),
];

AccountCubit loadedAccountCubit() => AccountCubit(
  GetIt.I<CircleRequestsUseCase>(),
  loadAccount: GetIt.I<LoadAccount>(),
  saveProfile: GetIt.I<SaveAccountProfile>(),
  deleteAccount: GetIt.I<DeleteAccount>(),
)..load();
