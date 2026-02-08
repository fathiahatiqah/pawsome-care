class CareTask {
  final int id;
  final String catName;
  final int catId;
  final int ownerId;
  final int sitterId;

  final List<String> tasks;
  final Map<String, bool> progress;
  final List<String> evidence;

  final String? sitterNote;
  final String? ownerNote; // ✅ from DB column "note"

  final String date;
  final String? time;
  final String address;

  final String status; // pending, in_progress, completed
  final String? approvalStatus;

  CareTask({
    required this.id,
    required this.catName,
    required this.catId,
    required this.ownerId,
    required this.sitterId,
    required this.tasks,
    required this.progress,
    required this.evidence,
    required this.sitterNote,
    required this.ownerNote,
    required this.date,
    required this.time,
    required this.address,
    required this.status,
    required this.approvalStatus,
  });

  factory CareTask.fromJson(Map<String, dynamic> json) {
    // tasks
    final rawTasks = json["tasks"];
    final List<String> tasksList = (rawTasks is List)
        ? rawTasks.map((e) => e.toString()).toList()
        : <String>[];

    // progress (can be {} or [])
    Map<String, bool> progressMap = {};
    final rawProgress = json["progress"];
    if (rawProgress is Map) {
      progressMap = rawProgress.map((key, value) => MapEntry(
            key.toString(),
            value == true,
          ));
    } else {
      progressMap = {};
    }

    // evidence
    final rawEvidence = json["evidence"];
    final List<String> evidenceList = (rawEvidence is List)
        ? rawEvidence.map((e) => e.toString()).toList()
        : <String>[];

    return CareTask(
      id: int.parse(json["id"].toString()),
      catName: (json["cat_name"] ?? "").toString(),
      catId: int.parse(json["cat_id"].toString()),
      ownerId: int.parse(json["owner_id"].toString()),
      sitterId: int.parse(json["sitter_id"].toString()),
      tasks: tasksList,
      progress: progressMap,
      evidence: evidenceList,
      sitterNote: json["sitter_note"]?.toString(),
      ownerNote: json["note"]?.toString(), // ✅
      date: (json["task_date_only"] ?? "").toString(),
      time: json["task_time"]?.toString(),
      address: (json["address"] ?? "").toString(),
      status: (json["status"] ?? "pending").toString(),
      approvalStatus: json["approval_status"]?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "cat_name": catName,
        "cat_id": catId,
        "owner_id": ownerId,
        "sitter_id": sitterId,
        "tasks": tasks,
        "progress": progress,
        "evidence": evidence,
        "sitter_note": sitterNote,
        "note": ownerNote,
        "task_date_only": date,
        "task_time": time,
        "address": address,
        "status": status,
        "approval_status": approvalStatus,
      };
}
