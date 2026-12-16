import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixvalley_vendor_app/data/datasource/remote/dio/dio_client.dart';
import 'package:sixvalley_vendor_app/features/auth/domain/repositories/auth_repository.dart';

class _UnexpectedClient implements DioClient {
  final calls = <Symbol>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation.memberName);
    throw StateError('Unexpected HTTP request');
  }
}

class _UnreadableFile extends XFile {
  _UnreadableFile() : super('unused');

  bool accessed = false;

  @override
  Never readAsBytes() {
    accessed = true;
    throw StateError('Unexpected upload');
  }
}

void main() {
  final client = _UnexpectedClient();
  final repository = AuthRepository(dioClient: client, sharedPreferences: null);

  setUp(client.calls.clear);

  test('retired activation cannot create tickets', () async {
    final result = await repository.openActivationTicket('local');
    expect(client.calls, isEmpty);
    expect(result.error, 'activation_ticket_retired');
    expect(result.response, isNull);
  });

  test('retired messages never read attachments or issue requests', () async {
    final file = _UnreadableFile();
    final result = await repository.sendActivationTicketMessage(
      'local', 'message', ticketId: 1, attachments: [file],
    );
    expect(file.accessed, isFalse);
    expect(client.calls, isEmpty);
    expect(result.error, 'activation_ticket_retired');
    expect(result.response, isNull);
  });
}
