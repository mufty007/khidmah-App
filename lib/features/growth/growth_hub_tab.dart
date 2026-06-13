/// Tabs inside the unified `/growth` hub (mockup: Points · Rewards · Kudos).
enum GrowthHubTab {
  points,
  rewards,
  kudos,
}

extension GrowthHubTabX on GrowthHubTab {
  static const labels = [
    'Points',
    'Rewards',
    'Kudos',
  ];

  String get label => labels[index];

  int get index => GrowthHubTab.values.indexOf(this);

  String get queryParam => switch (this) {
        GrowthHubTab.points => 'points',
        GrowthHubTab.rewards => 'rewards',
        GrowthHubTab.kudos => 'kudos',
      };

  static GrowthHubTab? fromQuery(String? value) {
    if (value == null || value.isEmpty) return null;
    return switch (value) {
      'points' || 'points-history' || 'goals' => GrowthHubTab.points,
      'rewards' => GrowthHubTab.rewards,
      'kudos' => GrowthHubTab.kudos,
      _ => null,
    };
  }

  static GrowthHubTab fromIndex(int index) {
    final values = GrowthHubTab.values;
    if (index < 0 || index >= values.length) return GrowthHubTab.points;
    return values[index];
  }
}
