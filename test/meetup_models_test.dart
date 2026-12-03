import 'package:flutter_test/flutter_test.dart';
import 'package:petmatee/features/meetups/domain/entities/meetup_entities.dart';

void main() {
  group('MeetupModel parsing & lifecycle helpers', () {
    Map<String, dynamic> buildMeetupJson({
      String status = 'PENDING',
      String myResponse = 'PENDING',
      String otherResponse = 'ACCEPTED',
      String myAttendance = 'PENDING',
      DateTime? scheduledAt,
      String? activeProposalId,
      List<Map<String, dynamic>> proposals = const [],
    }) {
      final dt = scheduledAt ?? DateTime.now().add(const Duration(days: 2));
      return {
        'id': 'meetup-1',
        'matchId': 'match-1',
        'proposerId': 'user-other',
        'type': 'COMPATIBILITY',
        'status': status,
        'scheduledAt': dt.toUtc().toIso8601String(),
        'location': 'Lalitpur Central Park',
        'locationDetails': 'Near east gate',
        'notes': 'Bring water bowl',
        'activeProposalId': activeProposalId,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
        'myParticipant': {
          'id': 'part-1',
          'userId': 'user-me',
          'petId': 'pet-me',
          'role': 'RECIPIENT',
          'responseStatus': myResponse,
          'attendanceStatus': myAttendance,
          'ownerName': 'Samar',
          'pet': {'id': 'pet-me', 'name': 'Buddy', 'breed': 'Golden Retriever'},
        },
        'otherParticipant': {
          'id': 'part-2',
          'userId': 'user-other',
          'petId': 'pet-other',
          'role': 'PROPOSER',
          'responseStatus': otherResponse,
          'attendanceStatus': 'PENDING',
          'ownerName': 'Aarav',
          'pet': {'id': 'pet-other', 'name': 'Max', 'breed': 'Labrador'},
        },
        'proposals': proposals,
      };
    }

    test('incoming PENDING invitation requires my response', () {
      final meetup = MeetupModel.fromJson(buildMeetupJson());

      expect(meetup.type, MeetupType.compatibility);
      expect(meetup.status, MeetupStatus.pending);
      expect(meetup.needsMyResponse, isTrue);
      expect(meetup.isInRequests, isTrue);
      expect(meetup.isUpcoming, isFalse);
      expect(meetup.myParticipant?.pet.name, 'Buddy');
      expect(meetup.otherParticipant?.pet.name, 'Max');
    });

    test('outgoing PENDING invitation does not require my response', () {
      final meetup = MeetupModel.fromJson(
        buildMeetupJson(myResponse: 'ACCEPTED', otherResponse: 'PENDING'),
      );

      expect(meetup.needsMyResponse, isFalse);
      expect(meetup.isInRequests, isTrue);
    });

    test('RESCHEDULE_REQUESTED requires response only from non-proposer', () {
      final incomingProposal = {
        'id': 'prop-1',
        'meetupId': 'meetup-1',
        'proposedById': 'user-other',
        'proposedByName': 'Aarav',
        'proposedScheduledAt': DateTime.now()
            .add(const Duration(days: 3))
            .toUtc()
            .toIso8601String(),
        'proposedLocation': 'New Park',
        'status': 'PENDING',
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };

      final incoming = MeetupModel.fromJson(
        buildMeetupJson(
          status: 'RESCHEDULE_REQUESTED',
          activeProposalId: 'prop-1',
          proposals: [incomingProposal],
        ),
      );
      expect(incoming.needsMyResponse, isTrue);

      final outgoing = MeetupModel.fromJson(
        buildMeetupJson(
          status: 'RESCHEDULE_REQUESTED',
          activeProposalId: 'prop-1',
          proposals: [
            {...incomingProposal, 'proposedById': 'user-me'},
          ],
        ),
      );
      expect(outgoing.needsMyResponse, isFalse);
    });

    test('attendance can only be reported for past CONFIRMED meetups', () {
      final futureConfirmed = MeetupModel.fromJson(
        buildMeetupJson(
          status: 'CONFIRMED',
          myResponse: 'ACCEPTED',
          scheduledAt: DateTime.now().add(const Duration(hours: 5)),
        ),
      );
      expect(futureConfirmed.canReportAttendance, isFalse);
      expect(futureConfirmed.isUpcoming, isTrue);

      final pastConfirmed = MeetupModel.fromJson(
        buildMeetupJson(
          status: 'CONFIRMED',
          myResponse: 'ACCEPTED',
          scheduledAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      );
      expect(pastConfirmed.canReportAttendance, isTrue);

      final alreadyReported = MeetupModel.fromJson(
        buildMeetupJson(
          status: 'CONFIRMED',
          myResponse: 'ACCEPTED',
          myAttendance: 'ATTENDED',
          scheduledAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      );
      expect(alreadyReported.canReportAttendance, isFalse);
    });

    test('COMPLETED and History status helpers classify correctly', () {
      final completed = MeetupModel.fromJson(
        buildMeetupJson(status: 'COMPLETED'),
      );
      expect(completed.isCompleted, isTrue);
      expect(completed.isHistory, isFalse);

      for (final hist in ['DECLINED', 'CANCELLED', 'NO_SHOW']) {
        final m = MeetupModel.fromJson(buildMeetupJson(status: hist));
        expect(m.isHistory, isTrue);
        expect(m.isUpcoming, isFalse);
      }
    });
  });
}
