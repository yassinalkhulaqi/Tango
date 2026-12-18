import { NotificationType } from '@prisma/client';

export interface QuietHours {
  start: number | null;
  end: number | null;
  timezone: string;
}

export interface DeliveryInput {
  type: NotificationType;
  inApp: boolean;
  push: boolean;
  quietHours?: QuietHours | null;
  now?: Date;
}

export interface DeliveryDecision {
  inApp: boolean;
  push: boolean;
  quiet: boolean;
}

/// Notifications every user must receive regardless of preferences.
const CRITICAL_TYPES = new Set<NotificationType>([NotificationType.SYSTEM]);

/// Hour (0-23) of [now] in the given IANA timezone, falling back to UTC for
/// an unknown zone instead of throwing at delivery time.
export function hourInTimezone(now: Date, timezone: string): number {
  try {
    const parts = new Intl.DateTimeFormat('en-US', {
      timeZone: timezone,
      hour: 'numeric',
      hour12: false,
    }).formatToParts(now);
    const hour = Number(parts.find((part) => part.type === 'hour')?.value);
    return Number.isFinite(hour) ? hour % 24 : now.getUTCHours();
  } catch {
    return now.getUTCHours();
  }
}

/// True inside the quiet window. Windows may wrap midnight (22 → 7).
export function inQuietHours(
  quiet: QuietHours | null | undefined,
  now: Date = new Date(),
): boolean {
  if (!quiet || quiet.start == null || quiet.end == null) return false;
  if (quiet.start === quiet.end) return false;
  const hour = hourInTimezone(now, quiet.timezone || 'UTC');
  return quiet.start < quiet.end
    ? hour >= quiet.start && hour < quiet.end
    : hour >= quiet.start || hour < quiet.end;
}

/// Decide per-channel delivery. Quiet hours silence push only: the in-app
/// inbox always keeps what the user is allowed to see.
export function deliveryDecision(input: DeliveryInput): DeliveryDecision {
  const quiet = inQuietHours(input.quietHours, input.now);
  if (CRITICAL_TYPES.has(input.type)) {
    return { inApp: true, push: true, quiet };
  }
  return { inApp: input.inApp, push: input.push && !quiet, quiet };
}
