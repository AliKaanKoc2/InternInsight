// Safe readers for Firestore fields. A field that is missing or has the wrong
// type becomes a default value, so one bad record cannot break a whole list.

String readText(Object? value) => value is String ? value : '';

double readDouble(Object? value) => value is num ? value.toDouble() : 0;

int readInt(Object? value) =>
    value is num && value.isFinite ? value.toInt() : 0;

bool readBool(Object? value) => value == true;

List<String> readTextList(Object? value) =>
    value is List ? value.whereType<String>().toList() : [];
