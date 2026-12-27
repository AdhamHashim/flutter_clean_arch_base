// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

import '../../network/auth/token_storage.dart' as _i235;
import '../../state/paginated/lookup_remote_source.dart' as _i934;
import '../../storage/local_cache.dart' as _i971;
import '../cubits/user_cubit/user_cubit.dart' as _i996;
import 'setup_service_locators.dart' as _i1071;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final coreInfrastructureModule = _$CoreInfrastructureModule();
    gh.lazySingleton<_i235.TokenStorage>(
      () => coreInfrastructureModule.tokenStorage,
    );
    gh.lazySingleton<_i971.LocalCache>(
      () => coreInfrastructureModule.localCache,
    );
    gh.lazySingleton<_i934.LookupRemoteSource>(
      () => _i934.LookupRemoteSource(gh<_i971.LocalCache>()),
    );
    gh.lazySingleton<_i996.UserCubit>(
      () => _i996.UserCubit(gh<_i235.TokenStorage>()),
    );
    return this;
  }
}

class _$CoreInfrastructureModule extends _i1071.CoreInfrastructureModule {}
