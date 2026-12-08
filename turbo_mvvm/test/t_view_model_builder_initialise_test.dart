import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:turbo_mvvm/turbo_mvvm.dart';

import 'models/initialise_recording_view_model.dart';

typedef _Build = ({int initialiseCount, bool isInitialised});

void main() {
  late InitialiseRecordingViewModel viewModel;
  late List<_Build> builds;

  setUp(() {
    viewModel = InitialiseRecordingViewModel();
    builds = [];
  });

  Widget gatedScreen({
    bool? initialiseBeforeFirstFrame,
    Duration? minBusyDuration,
    Duration contentFadeDuration = TurboMvvmDefaults.animation,
  }) {
    Widget builder(
      BuildContext context,
      InitialiseRecordingViewModel model,
      bool isInitialised,
      Widget? child,
    ) {
      builds.add(
        (
          initialiseCount: model.initialiseCount,
          isInitialised: isInitialised,
        ),
      );
      return isInitialised ? const Text('content') : const SizedBox.shrink();
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: initialiseBeforeFirstFrame == null
          ? TViewModelBuilder<InitialiseRecordingViewModel>(
              viewModelBuilder: () => viewModel,
              minBusyDuration: minBusyDuration,
              contentFadeDuration: contentFadeDuration,
              builder: builder,
            )
          : TViewModelBuilder<InitialiseRecordingViewModel>(
              viewModelBuilder: () => viewModel,
              initialiseBeforeFirstFrame: initialiseBeforeFirstFrame,
              minBusyDuration: minBusyDuration,
              contentFadeDuration: contentFadeDuration,
              builder: builder,
            ),
    );
  }

  testWidgets(
    'by default initialise runs after the first frame, so a gated screen is empty in frame 1',
    (tester) async {
      await tester.pumpWidget(gatedScreen());

      expect(builds.first, (initialiseCount: 0, isInitialised: false));
      expect(find.text('content'), findsNothing);
      expect(viewModel.initialiseCount, 1);

      await tester.pump();

      expect(find.text('content'), findsOneWidget);
    },
  );

  testWidgets(
    'with initialiseBeforeFirstFrame a gated screen shows its content in frame 1',
    (tester) async {
      await tester.pumpWidget(gatedScreen(initialiseBeforeFirstFrame: true));

      expect(builds.first, (initialiseCount: 1, isInitialised: true));
      expect(find.text('content'), findsOneWidget);
      expect(viewModel.initialiseCount, 1);
    },
  );

  testWidgets(
    'with initialiseBeforeFirstFrame and minBusyDuration the busy overlay goes on and off '
    'and the content shows only after the content fade',
    (tester) async {
      const minBusyDuration = Duration(milliseconds: 100);
      const contentFadeDuration = Duration(milliseconds: 50);
      final busyService = TBusyService.instance();
      final busyStates = <bool>[];
      void recordBusy() => busyStates.add(busyService.isBusy);
      busyService.isBusyListenable.addListener(recordBusy);
      addTearDown(
        () => busyService.isBusyListenable.removeListener(recordBusy),
      );

      await tester.pumpWidget(
        gatedScreen(
          initialiseBeforeFirstFrame: true,
          minBusyDuration: minBusyDuration,
          contentFadeDuration: contentFadeDuration,
        ),
      );

      expect(builds.first, (initialiseCount: 1, isInitialised: false));
      expect(busyStates, [true]);

      await tester.pump(minBusyDuration);
      // TBusyService clears the overlay in a post-frame callback. An app keeps
      // drawing frames while its overlay animates, so draw one here.
      tester.binding.scheduleFrame();
      await tester.pump();

      expect(busyStates, [true, false]);
      expect(viewModel.isInitialised.value, false);
      expect(find.text('content'), findsNothing);

      await tester.pump(contentFadeDuration - const Duration(milliseconds: 1));

      expect(viewModel.isInitialised.value, false);
      expect(find.text('content'), findsNothing);

      await tester.pump(const Duration(milliseconds: 1));

      expect(viewModel.isInitialised.value, true);
      expect(find.text('content'), findsOneWidget);
      expect(viewModel.initialiseCount, 1);
    },
  );
}
