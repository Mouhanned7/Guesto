// The logged-in server's profile + the public "CV" data (establishments, reviews, stats).

enum VerificationStatus { pending, verified, rejected }

class ServerProfile {
  final String name;
  final String srvCode; // e.g. SRV-4827, shared with owners for invitations
  final String avatar;
  final String email;
  final String phone;
  final double rating;
  final int reviewCount;
  final int ordersServed;
  final int yearsExperience;
  final VerificationStatus verification;
  final String bio;

  const ServerProfile({
    required this.name,
    required this.srvCode,
    required this.avatar,
    required this.email,
    required this.phone,
    required this.rating,
    required this.reviewCount,
    required this.ordersServed,
    required this.yearsExperience,
    required this.verification,
    required this.bio,
  });
}

/// One line of career history on the CV (an establishment the server worked at).
class CareerEntry {
  final String restaurant;
  final String city;
  final String period; // "2023 — présent"
  final double rating;
  final int orders;
  final int logoColor; // ARGB accent for the establishment chip
  const CareerEntry({
    required this.restaurant,
    required this.city,
    required this.period,
    required this.rating,
    required this.orders,
    required this.logoColor,
  });
}

class Review {
  final String author;
  final String? avatar;
  final double rating;
  final String comment;
  final String restaurant;
  final String timeAgo;
  const Review({
    required this.author,
    this.avatar,
    required this.rating,
    required this.comment,
    required this.restaurant,
    required this.timeAgo,
  });
}
