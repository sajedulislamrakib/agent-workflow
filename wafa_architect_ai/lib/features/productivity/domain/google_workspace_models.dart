/// Daily digest snapshot from the connected Google Workspace
/// (Portal 1: Personal Productivity).
class DailyDigest {
  const DailyDigest({
    required this.unreadEmailCount,
    required this.recentEmails,
    required this.upcomingEvents,
    required this.recentFiles,
    this.fetchedAt,
  });

  final int unreadEmailCount;
  final List<String> recentEmails;
  final List<String> upcomingEvents;
  final List<String> recentFiles;
  final DateTime? fetchedAt;

  static const empty = DailyDigest(
    unreadEmailCount: 0,
    recentEmails: [],
    upcomingEvents: [],
    recentFiles: [],
  );
}

/// One unread inbox message after rule-based triage (Phase 2).
/// Snippet-level only — full bodies never reach the triage surface.
class TriagedMail {
  const TriagedMail({
    required this.id,
    required this.from,
    required this.subject,
    required this.snippet,
    required this.isStarred,
    required this.reasons,
  });

  final String id;
  final String from;
  final String subject;
  final String snippet;
  final bool isStarred;

  /// Human-readable rule hits, e.g. "starred", "client domain (acme.com)",
  /// "keyword: invoice". Empty for the `other` bucket.
  final List<String> reasons;
}

/// Triage result: important (rule-hit) vs other unread mail.
class InboxTriage {
  const InboxTriage({required this.important, required this.other});

  final List<TriagedMail> important;
  final List<TriagedMail> other;
}

/// One inbox message summary (full-CRUD list/search result).
class MailSummary {
  const MailSummary({
    required this.id,
    required this.from,
    required this.to,
    required this.subject,
    required this.date,
    required this.snippet,
    required this.isStarred,
    required this.isUnread,
  });

  final String id;
  final String from;
  final String to;
  final String subject;
  final String date;
  final String snippet;
  final bool isStarred;
  final bool isUnread;

  MailSummary copyWith({bool? isStarred, bool? isUnread}) => MailSummary(
    id: id,
    from: from,
    to: to,
    subject: subject,
    date: date,
    snippet: snippet,
    isStarred: isStarred ?? this.isStarred,
    isUnread: isUnread ?? this.isUnread,
  );
}

/// Full message with body text (opened message).
class MailDetail extends MailSummary {
  const MailDetail({
    required super.id,
    required super.from,
    required super.to,
    required super.subject,
    required super.date,
    required super.snippet,
    required super.isStarred,
    required super.isUnread,
    required this.body,
  });

  final String body;
}

/// One calendar event (full-CRUD list/detail).
class WorkspaceCalendarEvent {
  const WorkspaceCalendarEvent({
    required this.id,
    required this.summary,
    required this.description,
    required this.startIso,
    required this.endIso,
    this.htmlLink,
  });

  final String id;
  final String summary;
  final String description;
  final String startIso;
  final String endIso;
  final String? htmlLink;
}

/// One Drive file/folder.
class DriveFileItem {
  const DriveFileItem({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.modifiedTime,
    required this.size,
    required this.webViewLink,
    required this.trashed,
  });

  final String id;
  final String name;
  final String mimeType;
  final String? modifiedTime;
  final String? size;
  final String? webViewLink;
  final bool trashed;

  bool get isFolder => mimeType == 'application/vnd.google-apps.folder';
}

/// User-editable triage rules (Phase 6 editor).
class TriageRules {
  const TriageRules({required this.clientDomains, required this.keywords});

  final List<String> clientDomains;
  final List<String> keywords;
}

/// Google Workspace connection UI state for Portal 1.
///
/// Sealed so the screen can switch exhaustively on every state.
sealed class ProductivityState {
  const ProductivityState();
}

/// Google Workspace is not connected yet.
class ProductivityDisconnected extends ProductivityState {
  const ProductivityDisconnected();
}

/// OAuth2 PKCE flow is in flight.
class ProductivityConnecting extends ProductivityState {
  const ProductivityConnecting();
}

/// Connected; daily digest loaded (may still be fetching on first paint).
class ProductivityConnected extends ProductivityState {
  const ProductivityConnected({required this.digest, this.triage});

  final DailyDigest digest;

  /// Rule-triaged inbox (Phase 2). Null until the triage fetch lands.
  final InboxTriage? triage;
}

/// Connection exists but fetching the digest failed.
class ProductivityError extends ProductivityState {
  const ProductivityError({required this.message});

  final String message;
}
