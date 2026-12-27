enum SlotStatus { free, booked, deal, blocked }

class TimeSlot {
  final String label;
  SlotStatus status;
  final int pricePkr;

  TimeSlot({
    required this.label,
    required this.status,
    required this.pricePkr,
  });
}

class Venue {
  final String id;
  final String name;
  final String sport;
  final String area;
  final String city;
  final String address;
  final double distanceKm;
  final double lat;
  final double lng;
  final int hourlyPkr;
  final int noOfCourts;
  final String pitchType;
  final String ownerName;
  final String contactPhone;
  final String whatsappPhone;
  final String? managerName;
  final String? managerPhone;
  final String payoutMethod;
  final String payoutAccount;
  final String payoutTitle;
  final double? lengthFt;
  final double? widthFt;
  final double? heightFt;
  final bool hasFloodlights;
  final bool hasUps;
  final String? loadsheddingHours;
  final bool hasGenerator;
  final int? generatorHourlyPkr;
  final bool hasCamera;
  final Map<String, String> gearSpecs;
  final bool isFeatured;
  final List<TimeSlot> slots;

  Venue({
    required this.id,
    required this.name,
    required this.sport,
    required this.area,
    required this.city,
    required this.address,
    required this.distanceKm,
    required this.lat,
    required this.lng,
    required this.hourlyPkr,
    required this.noOfCourts,
    required this.pitchType,
    required this.ownerName,
    required this.contactPhone,
    required this.whatsappPhone,
    this.managerName,
    this.managerPhone,
    required this.payoutMethod,
    required this.payoutAccount,
    required this.payoutTitle,
    this.lengthFt,
    this.widthFt,
    this.heightFt,
    this.hasFloodlights = true,
    this.hasUps = false,
    this.loadsheddingHours,
    this.hasGenerator = false,
    this.generatorHourlyPkr,
    this.hasCamera = false,
    this.gearSpecs = const {},
    this.isFeatured = false,
    required this.slots,
  });

  int get freeSlotsCount =>
      slots.where((s) => s.status == SlotStatus.free || s.status == SlotStatus.deal).length;
}

class SportLaw {
  final String sport;
  final String title;
  final String summaryEn;
  final String summaryUr;

  const SportLaw({
    required this.sport,
    required this.title,
    required this.summaryEn,
    required this.summaryUr,
  });
}
