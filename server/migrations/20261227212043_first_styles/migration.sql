-- A follow-along names its video and its equipment in its format, and neither is an exercise.
DROP TRIGGER `blocks_added`;
--> statement-breakpoint
DROP TRIGGER `blocks_changed`;
--> statement-breakpoint
CREATE TRIGGER `blocks_added` AFTER INSERT ON `blocks` BEGIN
  UPDATE `revision` SET `number` = `number` + 1;
  DELETE FROM `changes` WHERE `collection` = 'blocks' AND `id` = NEW.`id`;
  INSERT INTO `changes` (`number`, `collection`, `id`) SELECT `number`, 'blocks', NEW.`id` FROM `revision`;
  INSERT INTO `uses` (`collection`, `id`, `used_collection`, `used_id`, `to_be_read`)
  SELECT 'blocks', NEW.`id`, `used_collection`, `used_id`, max(`to_be_read`) FROM (
    SELECT 'exercises' AS `used_collection`, `atom` AS `used_id`, 1 AS `to_be_read` FROM json_tree(NEW.`prescription`) WHERE `type` = 'text' AND `key` NOT IN ('type', 'note', 'video') AND `path` <> '$.format.equipment'
    UNION ALL
    SELECT 'equipment' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`prescription`, '$.format.equipment')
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
    SELECT 'exercises' AS `used_collection`, `atom` AS `used_id`, 1 AS `to_be_read` FROM json_tree(NEW.`prescription`) WHERE `type` = 'text' AND `key` NOT IN ('type', 'note', 'video') AND `path` <> '$.format.equipment'
    UNION ALL
    SELECT 'equipment' AS `used_collection`, `value` AS `used_id`, 1 AS `to_be_read` FROM json_each(NEW.`prescription`, '$.format.equipment')
    UNION ALL
    SELECT 'blocks' AS `used_collection`, `value` AS `used_id`, 0 AS `to_be_read` FROM json_each(NEW.`pairings`)
  ) GROUP BY `used_collection`, `used_id`;
END;
--> statement-breakpoint
UPDATE `blocks` SET `style` = 'tabata' WHERE `id` = 'squat-tabata';
--> statement-breakpoint
UPDATE `blocks` SET `style` = 'hiit' WHERE `id` IN (
  'core-forty',
  'quick-pair',
  'bike-intervals',
  'shuttles-and-squats'
);
