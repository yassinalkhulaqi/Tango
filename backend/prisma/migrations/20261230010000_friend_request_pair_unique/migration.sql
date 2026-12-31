-- Prevent duplicate pending friend requests between the same two users.
--
-- The service checks for an existing pending request in either direction,
-- but two concurrent requests (A->B and B->A, or a double tap) can both
-- pass that check. A partial unique index on the unordered pair makes the
-- invariant true at the database level. Only PENDING rows are constrained;
-- accepted/rejected/cancelled history is unaffected.
CREATE UNIQUE INDEX "FriendRequest_pending_pair_key"
  ON "FriendRequest" (
    LEAST("senderId", "receiverId"),
    GREATEST("senderId", "receiverId")
  )
  WHERE status = 'PENDING';
