-- The app now shows a scaling by itself, so "as twice as many" read wrong.
UPDATE `exercises` SET `scalings` = '["twice as many single-unders"]' WHERE `id` = 'double-under' AND `scalings` = '["as twice as many single-unders"]';
--> statement-breakpoint
UPDATE `revision` SET `number` = `number` + 1;
