import 'dart:math';

/// All tuning data. Units: metres, seconds, damage points.

enum Up { engine, tyres, tank, armor, gun, nitro }

const maxUp = 5;

const upName = {
  Up.engine: 'Engine',
  Up.tyres: 'Tyres',
  Up.tank: 'Fuel tank',
  Up.armor: 'Armor',
  Up.gun: 'Roof gun',
  Up.nitro: 'Nitro',
};
const upHelp = {
  Up.engine: 'More pull and top speed',
  Up.tyres: 'Better grip and climbing',
  Up.tank: 'Drive further on one tank',
  Up.armor: 'Stronger hull, harder ram',
  Up.gun: 'Fires by itself at zombies ahead',
  Up.nitro: 'Bigger and stronger boost',
};

class CarSpec {
  const CarSpec(this.id, this.name, this.blurb, this.price, this.upBase,
      {required this.mass, required this.accel, required this.top, required this.grip,
      required this.fuel, required this.hull, required this.len, required this.h,
      required this.base, required this.r, this.clear = .3});
  final String id, name, blurb;
  final int price, upBase;

  /// [fuel] is seconds of full throttle, [base] the wheelbase, [r] the wheel radius,
  /// [clear] the suspension travel below the body.
  final double mass, accel, top, grip, fuel, hull, len, h, base, r, clear;
}

const cars = [
  CarSpec('rustbucket', 'Rustbucket', 'Held together by tape and hope.', 0, 110,
      mass: 900, accel: 6.2, top: 17, grip: .85, fuel: 14, hull: 70, len: 3.7, h: 1.25, base: 2.3, r: .36),
  CarSpec('dustkite', 'Dust Kite', 'Feather-light buggy. Lives in the air.', 3000, 260,
      mass: 800, accel: 8.8, top: 22, grip: 1.0, fuel: 19, hull: 110, len: 3.5, h: 1.2, base: 2.5, r: .5, clear: .42),
  CarSpec('muleback', 'Muleback', 'Farm pickup with a bad temper.', 11000, 620,
      mass: 1700, accel: 8.4, top: 22, grip: 1.05, fuel: 21, hull: 185, len: 4.9, h: 1.45, base: 3.1, r: .52, clear: .38),
  CarSpec('nightshift', 'Night Shift', 'Ambulance. Now it causes the emergencies.', 26000, 1200,
      mass: 2600, accel: 8.8, top: 23.5, grip: 1.1, fuel: 22, hull: 290, len: 5.3, h: 2.0, base: 3.3, r: .52, clear: .34),
  CarSpec('schoolsout', "School's Out", 'Nine tonnes of yellow revenge.', 52000, 2100,
      mass: 4600, accel: 8.6, top: 24, grip: 1.12, fuel: 24, hull: 420, len: 7.6, h: 2.2, base: 4.7, r: .58, clear: .36),
  CarSpec('lastword', 'The Last Word', 'War rig. The road moves for it.', 95000, 3600,
      mass: 7000, accel: 9.4, top: 26, grip: 1.2, fuel: 26, hull: 600, len: 7.4, h: 2.4, base: 4.8, r: .68, clear: .4),
];

/// A car's real numbers with its upgrades applied.
class CarStats {
  CarStats(this.spec, this.lv)
      : accel = spec.accel * (1 + .13 * lv[0]),
        top = spec.top * (1 + .055 * lv[0]),
        grip = spec.grip + .07 * lv[1],
        fuel = spec.fuel * (1 + .26 * lv[2]),
        hull = spec.hull * (1 + .28 * lv[3]),
        ram = 1 + .16 * lv[3],
        gunDps = lv[4] == 0 ? 0 : (2.5 + 2.6 * lv[4]) * (1 + cars.indexOf(spec) * .45),
        nitro = 1.4 + .75 * lv[5],
        nitroAccel = 9.0 + 1.3 * lv[5];
  final CarSpec spec;
  final List<int> lv;
  final double accel, top, grip, fuel, hull, ram, gunDps, nitro, nitroAccel;
}

int upgradeCost(CarSpec c, int level) => ((c.upBase * pow(1.62, level)) / 10).round() * 10;

enum Foe { walker, runner, bloater, spitter, brute, boss }

class FoeSpec {
  const FoeSpec(this.mass, this.hp, this.speed, this.w, this.h, this.cash);
  final double mass, hp, speed, w, h;
  final int cash;
}

const foes = {
  Foe.walker: FoeSpec(70, 3, .7, .6, 1.8, 3),
  Foe.runner: FoeSpec(60, 2.5, 4.2, .6, 1.7, 5),
  Foe.bloater: FoeSpec(130, 4, .5, 1.1, 1.9, 6),
  Foe.spitter: FoeSpec(70, 3, .4, .7, 1.8, 7),
  Foe.brute: FoeSpec(650, 15, 1.0, 1.4, 2.7, 26),
  Foe.boss: FoeSpec(5000, 120, .9, 2.8, 4.6, 400),
};

class Region {
  const Region(this.name, this.blurb, this.bossName, this.amp, this.rough, this.mu, this.drag,
      this.len, this.density, this.cash, this.mix);
  final String name, blurb, bossName;

  /// Hill height, bumpiness, surface grip, rolling drag, first stage length, crowd size, cash factor.
  final double amp, rough, mu, drag, len, density, cash;

  /// Spawn weights: walker, runner, bloater, spitter, brute.
  final List<int> mix;
}

const regions = [
  Region('Dustbowl', 'Dry hills and dead petrol stations', 'Old Ironjaw', 4.5, .16, 1.0, .3, 520, .8, 1.0, [10, 2, 1, 0, 0]),
  Region('Hollow City', 'Broken flyovers above packed streets', 'The Landlord', 3.6, .10, 1.0, .25, 760, 1.05, 1.15, [10, 4, 2, 1, 1]),
  Region('Whiteout Pass', 'Ice on the road, teeth in the snow', 'Mother Frost', 6.4, .14, .72, .25, 940, 1.0, 1.35, [8, 5, 1, 2, 2]),
  Region('Sour Marsh', 'Sticky mud and glowing fog', 'Gutrot', 5.0, .26, .9, .75, 1080, 1.1, 1.6, [7, 4, 5, 3, 2]),
  Region('Last Harbour', 'Storm, steel and one ship out', 'The Harbourmaster', 5.0, .18, .92, .35, 1250, 1.2, 1.9, [7, 6, 3, 3, 4]),
];

const stagesPerRegion = 4;
const stageCount = 20;

class Stage {
  Stage(this.index)
      : region = index ~/ stagesPerRegion,
        step = index % stagesPerRegion;

  /// Endless Road: regions change as you drive.
  Stage.endless()
      : index = -1,
        region = 0,
        step = 0;
  final int index, region, step;
  bool get endless => index < 0;
  bool get hasBoss => step == 3;
  Region get r => regions[region];
  double get length => endless ? double.infinity : r.len * (1 + step * .17);
  double get bossHp => const [75.0, 210.0, 450.0, 850.0, 1500.0][region];
  int get finishBonus => (260 * r.cash * (1 + step * .25)).round();
  int get seed => 7919 * (index + 3);
  String get title => endless ? 'Endless Road' : '${r.name} ${step + 1}';
}
