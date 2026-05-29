import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/state/idle_timer_controller.dart';

void main() {
  group('IdleTimerController', () {
    test('fires onIdle after the duration elapses with no resets', () {
      fakeAsync((async) {
        var fired = 0;
        final controller =
            IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        async.elapse(const Duration(seconds: 9));
        expect(fired, 0);
        async.elapse(const Duration(seconds: 2));
        expect(fired, 1);
      });
    });

    test('reset() postpones the firing', () {
      fakeAsync((async) {
        var fired = 0;
        final controller =
            IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        async.elapse(const Duration(seconds: 8));
        controller.reset();
        async.elapse(const Duration(seconds: 9));
        expect(fired, 0);
        async.elapse(const Duration(seconds: 2));
        expect(fired, 1);
      });
    });

    test('pause() prevents firing; resume() restarts the timer', () {
      fakeAsync((async) {
        var fired = 0;
        final controller =
            IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        controller.pause();
        async.elapse(const Duration(seconds: 20));
        expect(fired, 0);
        controller.resume();
        async.elapse(const Duration(seconds: 11));
        expect(fired, 1);
      });
    });

    test('updateDuration() applies on next reset', () {
      fakeAsync((async) {
        var fired = 0;
        final controller =
            IdleTimerController(duration: const Duration(seconds: 10));
        controller.addListener(() => fired += 1);
        controller.start();
        controller.updateDuration(const Duration(seconds: 30));
        controller.reset();
        async.elapse(const Duration(seconds: 11));
        expect(fired, 0);
        async.elapse(const Duration(seconds: 20));
        expect(fired, 1);
      });
    });
  });
}
