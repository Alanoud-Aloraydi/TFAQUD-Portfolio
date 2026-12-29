import 'package:app/features/onboarding/data/datasources/intro_memory.dart';
import 'package:app/features/onboarding/domain/repositories/welcome_memory.dart';
import 'package:app/features/onboarding/domain/usecases/welcome_once.dart';
import 'package:get_it/get_it.dart';

void registerOnboardingDependencies(GetIt getIt) {
  getIt.registerLazySingleton<WelcomeMemory>(IntroMemory.new);
  getIt.registerLazySingleton<WelcomeOnce>(
    () => WelcomeOnce(getIt<WelcomeMemory>()),
  );
}
