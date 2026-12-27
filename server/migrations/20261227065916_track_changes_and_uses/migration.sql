-- Numbers every change for the app to ask for, and keeps which items each item names.
-- A migration that makes one of these tables again has to make its triggers again too.
--
-- In a prescription, every text could be the id of an exercise, wherever a later version puts it.
UPDATE `revision` SET `series` = lower(hex(randomblob(8)));
--> statement-breakpoint
CREATE TRIGGER `equipment_added` AFTER INSERT ON `equipment` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'equipment' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'equipment', NEW.`id` FROM `revision`;
END;
--> statement-breakpoint
CREATE TRIGGER `equipment_changed` AFTER UPDATE ON `equipment` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'equipment' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'equipment', OLD.`id` FROM `revision`;
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'equipment' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'equipment', NEW.`id` FROM `revision`;
END;
--> statement-breakpoint
CREATE TRIGGER `equipment_deleted` AFTER DELETE ON `equipment` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'equipment' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'equipment', OLD.`id` FROM `revision`;
END;
--> statement-breakpoint
CREATE TRIGGER `exercises_added` AFTER INSERT ON `exercises` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'exercises' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'exercises', NEW.`id` FROM `revision`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`)
  SELECT 'exercises', NEW.`id`, `used_collection`, `used_id`, max(`to_be_read`) FROM (
    SELECT 'equipment' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`equipment`)
    UNION ALL
    SELECT 'exercises' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`skills`)
    UNION ALL
    SELECT 'exercises' AS `used_collection`, `value` AS `used_id`, 0 AS `to_be_read` FROM json_each(NEW.`substitutes`)
  ) GROUP BY `used_collection`, `used_id`;
END;
--> statement-breakpoint
CREATE TRIGGER `exercises_changed` AFTER UPDATE ON `exercises` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'exercises' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'exercises', OLD.`id` FROM `revision`;
  DELETE FROM `uses` WHERE `collection` = 'exercises' AND `id` = OLD.`id`;
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'exercises' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'exercises', NEW.`id` FROM `revision`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`)
  SELECT 'exercises', NEW.`id`, `used_collection`, `used_id`, max(`to_be_read`) FROM (
    SELECT 'equipment' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`equipment`)
    UNION ALL
    SELECT 'exercises' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`skills`)
    UNION ALL
    SELECT 'exercises' AS `used_collection`, `value` AS `used_id`, 0 AS `to_be_read` FROM json_each(NEW.`substitutes`)
  ) GROUP BY `used_collection`, `used_id`;
END;
--> statement-breakpoint
CREATE TRIGGER `exercises_deleted` AFTER DELETE ON `exercises` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'exercises' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'exercises', OLD.`id` FROM `revision`;
  DELETE FROM `uses` WHERE `collection` = 'exercises' AND `id` = OLD.`id`;
END;
--> statement-breakpoint
CREATE TRIGGER `blocks_added` AFTER INSERT ON `blocks` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'blocks' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'blocks', NEW.`id` FROM `revision`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`)
  SELECT 'blocks', NEW.`id`, `used_collection`, `used_id`, max(`to_be_read`) FROM (
    SELECT 'exercises' AS `used_collection`, `atom` AS `used_id`, 1 AS `to_be_read` FROM json_tree(NEW.`prescription`) WHERE `type` = 'text' AND `key` NOT IN ('type', 'note')
    UNION ALL
    SELECT 'blocks' AS `used_collection`, `value` AS `used_id`, 0 AS `to_be_read` FROM json_each(NEW.`pairings`)
  ) GROUP BY `used_collection`, `used_id`;
END;
--> statement-breakpoint
CREATE TRIGGER `blocks_changed` AFTER UPDATE ON `blocks` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'blocks' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'blocks', OLD.`id` FROM `revision`;
  DELETE FROM `uses` WHERE `collection` = 'blocks' AND `id` = OLD.`id`;
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'blocks' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'blocks', NEW.`id` FROM `revision`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`)
  SELECT 'blocks', NEW.`id`, `used_collection`, `used_id`, max(`to_be_read`) FROM (
    SELECT 'exercises' AS `used_collection`, `atom` AS `used_id`, 1 AS `to_be_read` FROM json_tree(NEW.`prescription`) WHERE `type` = 'text' AND `key` NOT IN ('type', 'note')
    UNION ALL
    SELECT 'blocks' AS `used_collection`, `value` AS `used_id`, 0 AS `to_be_read` FROM json_each(NEW.`pairings`)
  ) GROUP BY `used_collection`, `used_id`;
END;
--> statement-breakpoint
CREATE TRIGGER `blocks_deleted` AFTER DELETE ON `blocks` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'blocks' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'blocks', OLD.`id` FROM `revision`;
  DELETE FROM `uses` WHERE `collection` = 'blocks' AND `id` = OLD.`id`;
END;
--> statement-breakpoint
CREATE TRIGGER `workouts_added` AFTER INSERT ON `workouts` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'workouts' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'workouts', NEW.`id` FROM `revision`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`)
  SELECT 'workouts', NEW.`id`, `used_collection`, `used_id`, max(`to_be_read`) FROM (
    SELECT 'blocks' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`blocks`)
  ) GROUP BY `used_collection`, `used_id`;
END;
--> statement-breakpoint
CREATE TRIGGER `workouts_changed` AFTER UPDATE ON `workouts` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'workouts' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'workouts', OLD.`id` FROM `revision`;
  DELETE FROM `uses` WHERE `collection` = 'workouts' AND `id` = OLD.`id`;
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'workouts' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'workouts', NEW.`id` FROM `revision`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`)
  SELECT 'workouts', NEW.`id`, `used_collection`, `used_id`, max(`to_be_read`) FROM (
    SELECT 'blocks' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`blocks`)
  ) GROUP BY `used_collection`, `used_id`;
END;
--> statement-breakpoint
CREATE TRIGGER `workouts_deleted` AFTER DELETE ON `workouts` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'workouts' AND `id` = OLD.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'workouts', OLD.`id` FROM `revision`;
  DELETE FROM `uses` WHERE `collection` = 'workouts' AND `id` = OLD.`id`;
END;
--> statement-breakpoint
-- What is there already counts as changed, so that every phone gets it once.
UPDATE `equipment` SET `id` = `id`;
--> statement-breakpoint
UPDATE `exercises` SET `id` = `id`;
--> statement-breakpoint
UPDATE `blocks` SET `id` = `id`;
--> statement-breakpoint
UPDATE `workouts` SET `id` = `id`;
