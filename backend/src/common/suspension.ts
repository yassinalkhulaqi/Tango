export interface SuspensionState {
  suspendedAt?: Date | null;
  suspendedUntil?: Date | null;
}

/// True while a suspension is active. An indefinite suspension has no
/// `suspendedUntil`; a temporary one lapses automatically at its end date.
export function isSuspended(
  user: SuspensionState,
  now: Date = new Date(),
): boolean {
  if (!user.suspendedAt) return false;
  if (!user.suspendedUntil) return true;
  return user.suspendedUntil.getTime() > now.getTime();
}
