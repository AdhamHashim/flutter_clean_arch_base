import 'package:dartz/dartz.dart';
import 'package:flutter_base/src/core/network/error/failures.dart';
import 'package:flutter_base/src/core/storage/cache_first.dart';
import 'package:flutter_base/src/core/storage/cached.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> saved;
  late int requests;
  var revision = 0;

  setUp(() {
    saved = [];
    requests = 0;
    revision = 0;
  });

  Future<List<Either<Failure, String>>> read({
    Cached<String>? stored,
    Either<Failure, String> server = const Right('server'),
    bool forceRemote = false,
    void Function()? duringRequest,
  }) => cacheFirst<String>(
    readLocal: () async => stored,
    fetchRemote: () async {
      requests++;
      duringRequest?.call();
      return server;
    },
    saveLocal: (data) async => saved.add(data),
    revision: () => revision,
    forceRemote: forceRemote,
  ).toList();

  Cached<String> aged(Duration age) =>
      Cached('local', DateTime.now().subtract(age));

  test('a fresh local copy costs no request', () async {
    final results = await read(stored: aged(Duration.zero));

    expect(results, [const Right<Failure, String>('local')]);
    expect(requests, 0);
  });

  test('a stale copy shows first, then the server answer is stored', () async {
    final results = await read(stored: aged(const Duration(hours: 1)));

    expect(results, const [
      Right<Failure, String>('local'),
      Right<Failure, String>('server'),
    ]);
    expect(saved, ['server']);
  });

  test(
    'offline keeps the local copy and reports the failure after it',
    () async {
      final results = await read(
        stored: aged(const Duration(hours: 1)),
        server: const Left(NetworkFailure()),
      );

      expect(results, const [
        Right<Failure, String>('local'),
        Left<Failure, String>(NetworkFailure()),
      ]);
      expect(saved, isEmpty);
    },
  );

  test('forceRemote asks the server even with a fresh copy', () async {
    final results = await read(stored: aged(Duration.zero), forceRemote: true);

    expect(results, [const Right<Failure, String>('server')]);
    expect(requests, 1);
  });

  test('an answer older than a local edit or wipe is not stored', () async {
    await read(duringRequest: () => revision++);

    expect(saved, isEmpty);
  });
}
