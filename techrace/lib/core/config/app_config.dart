enum AppFlavor { participant, volunteer }

class AppConfig {
  final AppFlavor flavor;
  final String appTitle;
  
  // Singleton Pattern
  static AppConfig? _instance;
  
  AppConfig._({required this.flavor, required this.appTitle});
  
  static void init({required AppFlavor flavor}) {
    _instance = AppConfig._(
      flavor: flavor,
      appTitle: flavor == AppFlavor.participant ? "TechRace" : "TechAdmin",
    );
  }
  
  static AppConfig get to {
    if (_instance == null) {
      throw Exception("AppConfig not initialized. Call AppConfig.init() first.");
    }
    return _instance!;
  }
  
  // Helper to check mode easily in UI
  bool get isVolunteer => flavor == AppFlavor.volunteer;
}