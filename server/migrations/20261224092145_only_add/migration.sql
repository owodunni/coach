-- The Worker has no code that would do this. These are for the day it has a bug.
CREATE TRIGGER publications_are_never_changed BEFORE UPDATE ON publications
BEGIN SELECT RAISE(ABORT, 'a publication never changes'); END;
--> statement-breakpoint
CREATE TRIGGER publications_are_never_deleted BEFORE DELETE ON publications
BEGIN SELECT RAISE(ABORT, 'a publication is never deleted'); END;
--> statement-breakpoint
CREATE TRIGGER versions_are_never_changed BEFORE UPDATE ON versions
BEGIN SELECT RAISE(ABORT, 'a version never changes'); END;
--> statement-breakpoint
CREATE TRIGGER versions_are_never_deleted BEFORE DELETE ON versions
BEGIN SELECT RAISE(ABORT, 'a version is never deleted'); END;
--> statement-breakpoint
-- Also stops INSERT OR REPLACE, which deletes without asking the triggers above.
CREATE TRIGGER versions_follow_each_other BEFORE INSERT ON versions
WHEN NEW.version <> 1 + (
  SELECT COALESCE(MAX(version), 0) FROM versions WHERE collection = NEW.collection AND id = NEW.id
)
BEGIN SELECT RAISE(ABORT, 'not the next version'); END;
