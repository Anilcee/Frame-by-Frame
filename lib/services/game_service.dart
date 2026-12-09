import 'dart:math';

import 'package:firebase_database/firebase_database.dart';

import '../models/quiz_question.dart';
import '../models/room_settings.dart';
import '../utils/game_rules.dart';
import 'firebase_service.dart';
import 'question_service.dart';

class GameService {
  GameService({required this.uid}) : _db = FirebaseService.database;

  final String uid;
  final FirebaseDatabase _db;
  bool _starting = false;
  bool _advancing = false;
  bool _creatingRematch = false;

  String get currentUid => uid;
  DatabaseReference roomRef(String roomId) => _db.ref('rooms/$roomId');

  Stream<Map<String, dynamic>?> watchRoom(String roomId) {
    return roomRef(roomId).onValue.map((event) {
      final value = event.snapshot.value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return null;
    });
  }

  Future<String> createFriendRoom(
    String categoryId, {
    RoomSettings settings = const RoomSettings(),
  }) async {
    final rooms = _db.ref('rooms');
    for (var attempt = 0; attempt < 8; attempt++) {
      final code = _newCode();
      final room = rooms.child(code);
      final result = await room.runTransaction((value) {
        if (value != null) return Transaction.abort();
        return Transaction.success(<String, dynamic>{
          'roomId': code,
          'hostUid': uid,
          'categoryId': categoryId,
          'settings': settings.toMap(),
          'status': 'waiting',
          'createdAt': ServerValue.timestamp,
          'players': <String, dynamic>{
            uid: <String, dynamic>{'ready': true, 'connected': true},
          },
        });
      }, applyLocally: false);
      if (result.committed) {
        await room.child('players/$uid/connected').onDisconnect().set(false);
        return code;
      }
    }
    throw StateError('Benzersiz oda kodu üretilemedi.');
  }

  Future<void> deleteWaitingRoom(String roomId) async {
    final room = roomRef(roomId);
    final snapshot = await room.get();
    final value = snapshot.value;
    if (value is Map &&
        value['hostUid'] == uid &&
        value['status'] == 'waiting') {
      await room.remove();
    }
  }

  Future<void> joinRoom(String rawCode) async {
    final code = GameRules.validateRoomCode(rawCode);
    if (code == null) {
      throw StateError('Geçerli bir 6 haneli oda kodu gir.');
    }

    final room = roomRef(code);
    final snapshot = await room.get();
    final current = snapshot.value;
    if (current is! Map) {
      throw StateError('Oda bulunamadı.');
    }
    if (current['hostUid'] == uid) {
      throw StateError('Kendi kurduğun odaya katılamazsın.');
    }
    if (current['status'] != 'waiting' ||
        (current['opponentUid'] != null && current['opponentUid'] != uid)) {
      throw StateError('Bu oda dolu veya oyun zaten başlamış.');
    }

    final claim = await room.child('opponentUid').runTransaction((value) {
      if (value != null && value != uid) return Transaction.abort();
      return Transaction.success(uid);
    }, applyLocally: false);

    if (!claim.committed) {
      throw StateError('Bu oda dolu veya artık katılıma açık değil.');
    }

    await room.child('players/$uid').set(<String, dynamic>{
      'ready': true,
      'connected': true,
    });
    await room.child('players/$uid/connected').onDisconnect().set(false);
  }

  Future<String?> joinMatchmaking(String categoryId) async {
    final queue = _db.ref('matchmaking/$categoryId');
    await queue.child(uid).remove();

    final entries = await queue.get();
    final value = entries.value;
    if (value is Map) {
      for (final entry in value.entries) {
        final opponentUid = entry.key.toString();
        if (opponentUid == uid) continue;
        final candidateData = entry.value;
        if (candidateData is! Map || candidateData['status'] != 'waiting') {
          continue;
        }

        final roomId = _newCode();
        final room = roomRef(roomId);
        await room.set(<String, dynamic>{
          'roomId': roomId,
          'hostUid': uid,
          'opponentUid': opponentUid,
          'categoryId': categoryId,
          'settings': const RoomSettings().toMap(),
          'status': 'waiting',
          'createdAt': ServerValue.timestamp,
          'players': <String, dynamic>{
            uid: <String, dynamic>{'ready': true, 'connected': true},
            opponentUid: <String, dynamic>{'ready': true, 'connected': false},
          },
        });

        final request = queue.child(opponentUid);
        final claim = await request.runTransaction((current) {
          if (current != null &&
              (current is! Map || current['status'] != 'waiting')) {
            return Transaction.abort();
          }
          final base = current is Map
              ? Map<String, dynamic>.from(current)
              : <String, dynamic>{};
          return Transaction.success(<String, dynamic>{
            ...base,
            'uid': opponentUid,
            'status': 'matched',
            'roomId': roomId,
            'matchedBy': uid,
          });
        }, applyLocally: false);

        if (claim.committed) {
          await room.child('players/$uid/connected').onDisconnect().set(false);
          return roomId;
        }
        await deleteWaitingRoom(roomId);
      }
    }

    final myRequest = queue.child(uid);
    await myRequest.set(<String, dynamic>{
      'uid': uid,
      'status': 'waiting',
      'createdAt': ServerValue.timestamp,
    });
    await myRequest.onDisconnect().remove();
    return null;
  }

  Stream<String?> watchMatchmakingRoom(String categoryId) {
    return _db
        .ref('matchmaking/$categoryId/$uid/roomId')
        .onValue
        .map((event) => event.snapshot.value as String?);
  }

  Future<void> cancelMatchmaking(String categoryId) async {
    await _db.ref('matchmaking/$categoryId/$uid').remove();
  }

  Future<void> setPresence(String roomId, bool connected) async {
    final player = roomRef(roomId).child('players/$uid/connected');
    if (connected) {
      await player.onDisconnect().set(false);
    }
    await player.set(connected);
  }

  Future<void> startMatch({
    required String roomId,
    required String categoryId,
    required List<QuizQuestion> questions,
  }) async {
    if (_starting) return;
    _starting = true;
    try {
      final room = roomRef(roomId);
      final snapshot = await room.get();
      final value = snapshot.value;
      if (value is! Map ||
          value['hostUid'] != uid ||
          value['status'] != 'waiting' ||
          value['opponentUid'] == null) {
        return;
      }
      final opponentUid = value['opponentUid'].toString();
      final settings = RoomSettings.fromMap(value['settings']);
      final questionIds = QuestionService.selectMatchQuestions(
        questions,
        categoryId,
        count: settings.questionCount,
      ).map((q) => q.id).toList();

      await room.update(<String, dynamic>{
        'questionIds': questionIds,
        'currentQuestionIndex': 0,
        'questionPhase': 'answering',
        'questionStartedAt': ServerValue.timestamp,
        'scores': <String, dynamic>{uid: 0, opponentUid: 0},
        'status': 'playing',
      });
    } finally {
      _starting = false;
    }
  }

  Future<void> submitAnswer({
    required String roomId,
    required int questionIndex,
    required int answerIndex,
    required QuizQuestion question,
  }) async {
    if (answerIndex < 0 || answerIndex >= question.options.length) {
      throw RangeError.index(answerIndex, question.options, 'answerIndex');
    }

    final room = roomRef(roomId);
    final snapshot = await room.get();
    final value = snapshot.value;
    if (value is! Map ||
        value['status'] != 'playing' ||
        value['questionPhase'] != 'answering' ||
        value['currentQuestionIndex'] != questionIndex) {
      throw StateError('Bu soru artık cevap kabul etmiyor.');
    }

    final hostUid = value['hostUid']?.toString();
    final opponentUid = value['opponentUid']?.toString();
    if (uid != hostUid && uid != opponentUid) {
      throw StateError('Bu kullanıcı odanın oyuncusu değil.');
    }

    final ids = (value['questionIds'] as List?)?.cast<String>() ?? const [];
    if (questionIndex < 0 ||
        questionIndex >= ids.length ||
        ids[questionIndex] != question.id) {
      throw StateError('Oda sorusu ile yerel soru eşleşmiyor.');
    }

    final settings = RoomSettings.fromMap(value['settings']);
    final startedAt = (value['questionStartedAt'] as num?)?.toInt();
    final serverNow = FirebaseService.serverNowMs;
    final deadline = startedAt == null
        ? 0
        : startedAt + settings.questionDurationSeconds * 1000 + 1500;
    if (startedAt == null || serverNow >= deadline) {
      throw StateError('Cevap süresi doldu.');
    }

    final remainingSeconds = GameRules.calculateRemainingSeconds(
      startedAtMs: startedAt,
      serverNowMs: serverNow,
      durationSeconds: settings.questionDurationSeconds,
    );

    final answer = room.child('answers/$questionIndex/$uid');
    final result = await answer.runTransaction((current) {
      if (current != null) return Transaction.abort();
      return Transaction.success(<String, dynamic>{
        'answerIndex': answerIndex,
        'correct': answerIndex == question.correctAnswerIndex,
        'remainingSeconds': remainingSeconds,
        'answeredAt': ServerValue.timestamp,
      });
    }, applyLocally: false);

    if (!result.committed) {
      throw StateError('Bu soruya daha önce cevap verildi.');
    }
  }

  Future<void> syncHostProgress(
    String roomId,
    Map<dynamic, dynamic> roomSnapshot,
  ) async {
    if (_advancing) return;
    if (roomSnapshot['hostUid'] != uid || roomSnapshot['status'] != 'playing') {
      return;
    }

    _advancing = true;
    try {
      final phase = roomSnapshot['questionPhase'] as String? ?? 'answering';
      final index = (roomSnapshot['currentQuestionIndex'] as num?)?.toInt() ?? 0;
      final ids =
          (roomSnapshot['questionIds'] as List?)?.cast<String>() ?? const [];
      if (ids.isEmpty || index >= ids.length) return;

      final hostUid = roomSnapshot['hostUid'].toString();
      final opponentUid = roomSnapshot['opponentUid']?.toString();
      if (opponentUid == null) return;

      final settings = RoomSettings.fromMap(roomSnapshot['settings']);
      final rawAnswers = roomSnapshot['answers'];

      if (phase == 'answering') {
        final startedAt = (roomSnapshot['questionStartedAt'] as num?)?.toInt();
        if (startedAt == null) return;

        final currentAnswers = GameRules.answersForQuestion(rawAnswers, index);
        final bothAnswered = currentAnswers.containsKey(hostUid) &&
            currentAnswers.containsKey(opponentUid);
        final timedOut = FirebaseService.serverNowMs >=
            startedAt + settings.questionDurationSeconds * 1000;
        if (!bothAnswered && !timedOut) return;

        final scores = GameRules.computeScores(
          hostUid: hostUid,
          opponentUid: opponentUid,
          answers: rawAnswers,
          throughQuestionIndex: index,
          speedBonusEnabled: settings.speedBonus,
        );
        await roomRef(roomId).update(<String, dynamic>{
          'scores': scores,
          'questionPhase': 'reveal',
          'revealStartedAt': ServerValue.timestamp,
        });
      } else if (phase == 'reveal') {
        final revealStartedAt =
            (roomSnapshot['revealStartedAt'] as num?)?.toInt();
        if (revealStartedAt == null) return;
        if (FirebaseService.serverNowMs <
            revealStartedAt + GameRules.revealDurationSeconds * 1000) {
          return;
        }

        final nextIndex = index + 1;
        if (nextIndex >= ids.length) {
          final scores = GameRules.computeScores(
            hostUid: hostUid,
            opponentUid: opponentUid,
            answers: rawAnswers,
            throughQuestionIndex: index,
            speedBonusEnabled: settings.speedBonus,
          );
          final hostScore = scores[hostUid] ?? 0;
          final opponentScore = scores[opponentUid] ?? 0;
          final winnerUid = hostScore == opponentScore
              ? null
              : (hostScore > opponentScore ? hostUid : opponentUid);

          await roomRef(roomId).update(<String, dynamic>{
            'scores': scores,
            'status': 'finished',
            'result': <String, dynamic>{
              'winnerUid': winnerUid,
              'finishedAt': ServerValue.timestamp,
            },
          });
        } else {
          await roomRef(roomId).update(<String, dynamic>{
            'currentQuestionIndex': nextIndex,
            'questionPhase': 'answering',
            'questionStartedAt': ServerValue.timestamp,
          });
        }
      }
    } finally {
      _advancing = false;
    }
  }

  Future<void> voteRematch(String roomId) async {
    await roomRef(roomId).child('rematchVotes/$uid').set(true);
  }

  Future<void> createRematchIfHostReady(
    String roomId,
    Map<dynamic, dynamic> roomSnapshot,
  ) async {
    if (_creatingRematch) return;
    if (roomSnapshot['hostUid'] != uid ||
        roomSnapshot['status'] != 'finished' ||
        roomSnapshot['rematchRoomId'] != null) {
      return;
    }

    final opponentUid = roomSnapshot['opponentUid']?.toString();
    if (opponentUid == null) return;

    final votes = roomSnapshot['rematchVotes'];
    if (votes is! Map || votes[uid] != true || votes[opponentUid] != true) {
      return;
    }

    _creatingRematch = true;
    try {
      final categoryId = roomSnapshot['categoryId']?.toString() ?? 'general';
      final settings = RoomSettings.fromMap(roomSnapshot['settings']);

      for (var attempt = 0; attempt < 8; attempt++) {
        final newCode = _newCode();
        final nextRoom = roomRef(newCode);
        final tx = await nextRoom.runTransaction((value) {
          if (value != null) return Transaction.abort();
          return Transaction.success(<String, dynamic>{
            'roomId': newCode,
            'hostUid': uid,
            'opponentUid': opponentUid,
            'categoryId': categoryId,
            'settings': settings.toMap(),
            'status': 'waiting',
            'createdAt': ServerValue.timestamp,
            'players': <String, dynamic>{
              uid: <String, dynamic>{'ready': true, 'connected': true},
              opponentUid: <String, dynamic>{'ready': true, 'connected': true},
            },
          });
        }, applyLocally: false);

        if (tx.committed) {
          await roomRef(roomId).child('rematchRoomId').set(newCode);
          return;
        }
      }
    } finally {
      _creatingRematch = false;
    }
  }

  Future<void> abandonOnDisconnect(
    String roomId,
    String disconnectedUid,
  ) async {
    await roomRef(roomId).update(<String, dynamic>{
      'status': 'abandoned',
      'result': <String, dynamic>{
        'reason': 'disconnected',
        'disconnectedUid': disconnectedUid,
        'finishedAt': ServerValue.timestamp,
      },
    });
  }

  String _newCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(6, (_) => alphabet[random.nextInt(alphabet.length)])
        .join();
  }
}
