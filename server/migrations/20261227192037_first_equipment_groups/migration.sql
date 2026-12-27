CREATE TRIGGER `groups_added` AFTER INSERT ON `groups` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'groups' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'groups', NEW.`id` FROM `revision`;
END;
--> statement-breakpoint
CREATE TRIGGER `groups_changed` AFTER UPDATE ON `groups` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'groups' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'groups', OLD.`id` FROM `revision`;
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'groups' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'groups', NEW.`id` FROM `revision`;
END;
--> statement-breakpoint
CREATE TRIGGER `groups_deleted` AFTER DELETE ON `groups` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'groups' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'groups', OLD.`id` FROM `revision`;
END;
--> statement-breakpoint
CREATE TRIGGER `equipment_group_added` AFTER INSERT ON `equipment` BEGIN
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`) VALUES ('equipment', NEW.`id`, 'groups', NEW.`group`, 1);
END;
--> statement-breakpoint
CREATE TRIGGER `equipment_group_changed` AFTER UPDATE ON `equipment` BEGIN
  DELETE FROM `uses` WHERE `collection` = 'equipment' AND `id` = OLD.`id`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`) VALUES ('equipment', NEW.`id`, 'groups', NEW.`group`, 1);
END;
--> statement-breakpoint
CREATE TRIGGER `equipment_group_deleted` AFTER DELETE ON `equipment` BEGIN
  DELETE FROM `uses` WHERE `collection` = 'equipment' AND `id` = OLD.`id`;
END;
--> statement-breakpoint
-- Apps from before this know only the first four, and leave out equipment in any other. So the others start empty.
INSERT INTO `groups` (`id`, `name`, `created_at`, `updated_at`) VALUES
  ('freeWeights', 'Free weights', '2026-12-27T00:00:00.000Z', '2026-12-27T00:00:00.000Z'),
  ('barsAndRings', 'Bars, rings and bodyweight', '2026-12-27T00:00:00.000Z', '2026-12-27T00:00:00.000Z'),
  ('machines', 'Machines and cardio', '2026-12-27T00:00:00.000Z', '2026-12-27T00:00:00.000Z'),
  ('oddObjects', 'Sandbags and odd objects', '2026-12-27T00:00:00.000Z', '2026-12-27T00:00:00.000Z'),
  ('clubs-and-maces', 'Clubs and maces', '2026-12-27T00:00:00.000Z', '2026-12-27T00:00:00.000Z'),
  ('small-equipment', 'Small equipment', '2026-12-27T00:00:00.000Z', '2026-12-27T00:00:00.000Z'),
  ('recovery', 'For recovery', '2026-12-27T00:00:00.000Z', '2026-12-27T00:00:00.000Z');
--> statement-breakpoint
-- So that the triggers write down its group.
UPDATE `equipment` SET `id` = `id`;
