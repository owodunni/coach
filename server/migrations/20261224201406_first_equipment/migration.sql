-- The equipment that the app knew by itself, and what else athletes have.
INSERT INTO `equipment` (`id`, `name`, `group`, `created_at`, `updated_at`) VALUES
  ('barbell', 'Barbell', 'freeWeights', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('dumbbells', 'Dumbbells', 'freeWeights', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('kettlebell', 'Kettlebell', 'freeWeights', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('weighted-ball', 'Weighted ball', 'freeWeights', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('weight-vest', 'Weight vest', 'freeWeights', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('pull-up-bar', 'Pull-up bar', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('gymnastic-rings', 'Gymnastic rings', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('dip-bars', 'Dip bars', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('suspension-trainer', 'Suspension trainer', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('wall', 'Wall', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('plyo-box', 'Plyo box', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('climbing-rope', 'Rope to climb', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('ghd-machine', 'GHD machine', 'barsAndRings', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('rowing-machine', 'Rowing machine', 'machines', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('ski-erg', 'SkiErg', 'machines', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('bike', 'BikeErg or bicycle', 'machines', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('assault-bike', 'Assault Bike', 'machines', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('space-to-run', 'Space to run', 'machines', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('jump-rope', 'Jump rope', 'machines', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('swimming-pool', 'Swimming pool', 'machines', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('sandbag', 'Sandbag', 'oddObjects', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('sled', 'Sled', 'oddObjects', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('tyre', 'Tyre', 'oddObjects', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('sledgehammer', 'Sledgehammer', 'oddObjects', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z'),
  ('battle-rope', 'Battle rope', 'oddObjects', '2026-12-24T00:00:00.000Z', '2026-12-24T00:00:00.000Z');
--> statement-breakpoint
UPDATE `revision` SET `number` = `number` + 1;
