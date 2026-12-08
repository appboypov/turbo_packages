import 'dart:async';

import 'package:turbo_mvvm/data/abstracts/t_base_view_model.dart';

/// View model that counts how often [initialise] ran.
class InitialiseRecordingViewModel extends TBaseViewModel<Object?> {
  int initialiseCount = 0;

  @override
  FutureOr<void> initialise({bool doSetInitialised = true}) {
    initialiseCount++;
    return super.initialise(doSetInitialised: doSetInitialised);
  }
}
