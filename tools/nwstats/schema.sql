CREATE TABLE IF NOT EXISTS installs (
  day     TEXT NOT NULL,   -- UTC date
  version TEXT NOT NULL,   -- nwcommands version, such as 3.58.1
  kind    TEXT NOT NULL,   -- all, everything, models, update, parts
  state   TEXT NOT NULL,   -- new (first installation), update (the core was there already), other
  os      TEXT NOT NULL,   -- Windows, MacOSX, Unix
  stata   TEXT NOT NULL,   -- Stata version, such as 18
  n       INTEGER NOT NULL,
  PRIMARY KEY (day, version, kind, state, os, stata)
);
