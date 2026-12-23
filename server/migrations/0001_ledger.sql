-- A ledger: what is written here stays. A correction is a new version, never a change.
CREATE TABLE publications (
  position INTEGER PRIMARY KEY AUTOINCREMENT,
  id TEXT NOT NULL UNIQUE,
  published_at TEXT NOT NULL,
  published_by TEXT NOT NULL,
  description TEXT NOT NULL,
  reverses TEXT UNIQUE REFERENCES publications (id),
  idempotency_key TEXT NOT NULL,
  fingerprint TEXT NOT NULL,
  UNIQUE (published_by, idempotency_key)
);

CREATE INDEX publications_by_day ON publications (published_by, published_at);

CREATE TABLE versions (
  position INTEGER PRIMARY KEY AUTOINCREMENT,
  publication TEXT NOT NULL REFERENCES publications (id),
  collection TEXT NOT NULL CHECK (collection IN ('exercises', 'blocks', 'workouts')),
  id TEXT NOT NULL,
  version INTEGER NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('active', 'retired')),
  content TEXT NOT NULL CHECK (json_valid(content)),
  UNIQUE (collection, id, version)
);

CREATE INDEX versions_by_publication ON versions (publication);

-- The Worker has no code that would do this. These are for the day it has a bug.
CREATE TRIGGER publications_are_never_changed BEFORE UPDATE ON publications
BEGIN SELECT RAISE(ABORT, 'a publication never changes'); END;

CREATE TRIGGER publications_are_never_deleted BEFORE DELETE ON publications
BEGIN SELECT RAISE(ABORT, 'a publication is never deleted'); END;

CREATE TRIGGER versions_are_never_changed BEFORE UPDATE ON versions
BEGIN SELECT RAISE(ABORT, 'a version never changes'); END;

CREATE TRIGGER versions_are_never_deleted BEFORE DELETE ON versions
BEGIN SELECT RAISE(ABORT, 'a version is never deleted'); END;

-- Also stops INSERT OR REPLACE, which deletes without asking the triggers above.
CREATE TRIGGER versions_follow_each_other BEFORE INSERT ON versions
WHEN NEW.version <> 1 + (
  SELECT COALESCE(MAX(version), 0) FROM versions WHERE collection = NEW.collection AND id = NEW.id
)
BEGIN SELECT RAISE(ABORT, 'not the next version'); END;

-- Only the hash of each key, so that a copy of the database opens nothing.
CREATE TABLE keys (
  name TEXT PRIMARY KEY,
  hash TEXT NOT NULL UNIQUE,
  created_at TEXT NOT NULL,
  revoked_at TEXT
);
