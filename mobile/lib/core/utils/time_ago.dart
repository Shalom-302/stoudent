/// Temps écoulé en français : « à l’instant », « il y a 3 heures », « hier »,
/// « il y a 2 semaines », « le mois dernier »… (mêmes paliers que le site).
String timeAgo(DateTime date, {DateTime? now}) {
  final seconds = (now ?? DateTime.now()).difference(date).inSeconds.abs();

  const minute = 60;
  const hour = 3600;
  const day = 24 * hour;
  const week = 7 * day;
  const month = 30 * day;
  const year = 365 * day;

  int count(int unit) => (seconds / unit).round();

  if (seconds >= year) {
    final n = count(year);
    return n == 1 ? 'l’année dernière' : 'il y a $n ans';
  }
  if (seconds >= month) {
    final n = count(month);
    return n == 1 ? 'le mois dernier' : 'il y a $n mois';
  }
  if (seconds >= week) {
    final n = count(week);
    return n == 1 ? 'la semaine dernière' : 'il y a $n semaines';
  }
  if (seconds >= day) {
    final n = count(day);
    if (n == 1) return 'hier';
    if (n == 2) return 'avant-hier';
    return 'il y a $n jours';
  }
  if (seconds >= hour) {
    final n = count(hour);
    return 'il y a $n heure${n > 1 ? 's' : ''}';
  }
  if (seconds >= minute) {
    final n = count(minute);
    return 'il y a $n minute${n > 1 ? 's' : ''}';
  }
  return 'à l’instant';
}
