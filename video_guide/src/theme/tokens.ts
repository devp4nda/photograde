export const TOKENS = {
  // Studio canvas (dark New York Zinc framing)
  studioBg: '#09090B',
  studioSurface: '#18181B',
  studioBorder: '#27272A',
  studioBorderStrong: '#3F3F46',
  studioText: '#FAFAFA',
  studioMuted: '#A1A1AA',

  // PhotoGrade Light New York (Zinc) theme from lib/core/theme/app_theme.dart
  bg: '#FFFFFF',
  canvas: '#FAFAFA',
  card: '#FFFFFF',
  muted: '#F4F4F5',
  border: '#E4E4E7',
  borderStrong: '#D4D4D8',
  foreground: '#09090B',
  primary: '#18181B',
  primaryFg: '#FAFAFA',
  mutedFg: '#71717A',

  // Semantic statuses (AppTheme light)
  success: '#15803D',
  successSoft: '#F0FDF4',
  successBorder: '#BBF7D0',
  successBright: '#4ADE80',

  warning: '#B45309',
  warningSoft: '#FFFBEB',
  warningBorder: '#FDE68A',
  warningBright: '#FBBF24',

  danger: '#DC2626',
  dangerSoft: '#FEF2F2',
  dangerBorder: '#FECACA',

  fontSans: "'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif",
  fontMono: "ui-monospace, 'Cascadia Mono', 'Consolas', monospace",
} as const;

export const PHONE_LOGICAL_W = 390;
export const PHONE_LOGICAL_H = 806;
export const PHONE_DISPLAY_W = 556;
export const PHONE_SCALE = PHONE_DISPLAY_W / PHONE_LOGICAL_W;
export const PHONE_DISPLAY_H = Math.round(PHONE_LOGICAL_H * PHONE_SCALE);
