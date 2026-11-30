/// Whole calendar days from [today] to [exam] (local dates); null when the exam is past.
int? daysLeft(DateTime exam, DateTime today) {
  final days = DateTime.utc(
    exam.year,
    exam.month,
    exam.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  return days < 0 ? null : days;
}
