-- Idempotency guarantee for XP awards.
--
-- The application already deduplicates awards on
-- (userId, reason, referenceId) inside a Serializable transaction, but that
-- check alone races under concurrent retries and is not enforced for every
-- code path. This partial unique index makes the guarantee at the database
-- level: an award with a non-null reference can be inserted exactly once per
-- user/reason/reference. Awards without a reference (e.g. ad-hoc bonuses) are
-- intentionally not constrained.
CREATE UNIQUE INDEX "XPTransaction_idempotency_key"
  ON "XPTransaction" ("userId", "reason", "referenceId")
  WHERE "referenceId" IS NOT NULL;
