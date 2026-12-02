import React from 'react';
import { spring, useCurrentFrame, useVideoConfig } from 'remotion';
import { ChevronLeft, Moon, ScanLine, School, Printer } from 'lucide-react';
import { SPRING_SNAPPY } from '../theme/motion';
import { TOKENS } from '../theme/tokens';

export const NyHeaderBar: React.FC<{
  title: string;
  subtitle?: React.ReactNode;
  showBack?: boolean;
  trailing?: React.ReactNode;
}> = ({ title, subtitle, showBack = false, trailing }) => {
  return (
    <div
      style={{
        padding: '10px 14px 11px 14px',
        backgroundColor: TOKENS.bg,
        borderBottom: `1px solid ${TOKENS.border}`,
        display: 'flex',
        alignItems: 'center',
        gap: 10,
        flexShrink: 0,
      }}
    >
      {showBack && (
        <div
          style={{
            width: 30,
            height: 30,
            borderRadius: 7,
            border: `1px solid ${TOKENS.border}`,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            color: TOKENS.foreground,
            flexShrink: 0,
          }}
        >
          <ChevronLeft size={16} />
        </div>
      )}
      <div style={{ flex: 1, minWidth: 0 }}>
        <div
          style={{
            fontSize: 16.5,
            fontWeight: 700,
            letterSpacing: '-0.025em',
            color: TOKENS.foreground,
            lineHeight: 1.2,
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {title}
        </div>
        {subtitle && (
          <div
            style={{
              marginTop: 2,
              fontSize: 11,
              color: TOKENS.mutedFg,
              display: 'flex',
              alignItems: 'center',
              gap: 5,
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {subtitle}
          </div>
        )}
      </div>
      {trailing && (
        <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexShrink: 0 }}>
          {trailing}
        </div>
      )}
    </div>
  );
};

export const NyThemeButton: React.FC = () => (
  <div
    style={{
      width: 30,
      height: 30,
      borderRadius: 7,
      border: `1px solid ${TOKENS.border}`,
      backgroundColor: TOKENS.bg,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      color: TOKENS.foreground,
    }}
  >
    <Moon size={14} />
  </div>
);

export const NyPrimaryButton: React.FC<{
  children: React.ReactNode;
  small?: boolean;
  fullWidth?: boolean;
  pressed?: boolean;
  leading?: React.ReactNode;
}> = ({ children, small = false, fullWidth = false, pressed = false, leading }) => (
  <div
    style={{
      display: fullWidth ? 'flex' : 'inline-flex',
      width: fullWidth ? '100%' : 'auto',
      alignItems: 'center',
      justifyContent: 'center',
      gap: 6,
      padding: small ? '6px 10px' : '10px 14px',
      borderRadius: 7,
      backgroundColor: pressed ? '#27272A' : TOKENS.primary,
      color: TOKENS.primaryFg,
      fontSize: small ? 11.5 : 13,
      fontWeight: 600,
      transform: pressed ? 'scale(0.96)' : 'scale(1)',
      boxSizing: 'border-box',
    }}
  >
    {leading}
    <span>{children}</span>
  </div>
);

export const NyOutlineButton: React.FC<{
  children: React.ReactNode;
  small?: boolean;
  fullWidth?: boolean;
  pressed?: boolean;
  leading?: React.ReactNode;
}> = ({ children, small = false, fullWidth = false, pressed = false, leading }) => (
  <div
    style={{
      display: fullWidth ? 'flex' : 'inline-flex',
      width: fullWidth ? '100%' : 'auto',
      alignItems: 'center',
      justifyContent: 'center',
      gap: 6,
      padding: small ? '6px 10px' : '9px 12px',
      borderRadius: 7,
      backgroundColor: pressed ? TOKENS.muted : TOKENS.bg,
      border: `1px solid ${TOKENS.border}`,
      color: TOKENS.foreground,
      fontSize: small ? 11.5 : 12.5,
      fontWeight: 600,
      transform: pressed ? 'scale(0.96)' : 'scale(1)',
      boxSizing: 'border-box',
    }}
  >
    {leading}
    <span>{children}</span>
  </div>
);

export const NyOutlineIconButton: React.FC<{
  icon: React.ReactNode;
  pressed?: boolean;
  highlighted?: boolean;
}> = ({ icon, pressed = false, highlighted = false }) => (
  <div
    style={{
      width: 30,
      height: 30,
      borderRadius: 7,
      backgroundColor: highlighted
        ? TOKENS.primary
        : pressed
          ? TOKENS.muted
          : TOKENS.bg,
      border: `1px solid ${highlighted ? TOKENS.primary : TOKENS.border}`,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      color: highlighted ? TOKENS.primaryFg : TOKENS.foreground,
      flexShrink: 0,
      transform: pressed ? 'scale(0.92)' : 'scale(1)',
    }}
  >
    {icon}
  </div>
);

export const NySlidingSegmentedControl: React.FC<{
  options: string[];
  prevIndex: number;
  activeIndex: number;
  switchFrame: number;
  localFrame?: number;
  compact?: boolean;
}> = ({ options, prevIndex, activeIndex, switchFrame, localFrame, compact = false }) => {
  const hookFrame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const frame = localFrame ?? hookFrame;

  const progress =
    frame < switchFrame
      ? 0
      : spring({
          frame: frame - switchFrame,
          fps,
          config: SPRING_SNAPPY,
        });

  const currentIdx = prevIndex + (activeIndex - prevIndex) * progress;
  const count = Math.max(1, options.length);
  const pillWidthPct = 100 / count;

  return (
    <div
      style={{
        position: 'relative',
        display: 'flex',
        padding: 3,
        borderRadius: 8,
        backgroundColor: TOKENS.muted,
        border: `1px solid ${TOKENS.border}`,
      }}
    >
      {/* Sliding white pill indicator */}
      <div
        style={{
          position: 'absolute',
          top: 3,
          bottom: 3,
          left: `calc(3px + ${(currentIdx * (100 - 0)) / count}% - ${(currentIdx * 6) / count}px)`,
          width: `calc(${pillWidthPct}% - 4px)`,
          borderRadius: 6,
          backgroundColor: TOKENS.bg,
          boxShadow: '0 1px 3px rgba(0,0,0,0.09)',
        }}
      />
      {options.map((label, idx) => {
        const isTarget =
          frame >= switchFrame ? idx === activeIndex : idx === prevIndex;
        return (
          <div
            key={label}
            style={{
              flex: 1,
              position: 'relative',
              zIndex: 1,
              textAlign: 'center',
              padding: compact ? '5px 2px' : '6px 4px',
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: isTarget ? 700 : 600,
              color: isTarget ? TOKENS.foreground : TOKENS.mutedFg,
              whiteSpace: 'nowrap',
            }}
          >
            {label}
          </div>
        );
      })}
    </div>
  );
};

export const NyCard: React.FC<{
  children: React.ReactNode;
  padding?: string;
  highlighted?: boolean;
  style?: React.CSSProperties;
}> = ({ children, padding = '12px', highlighted = false, style }) => (
  <div
    style={{
      backgroundColor: TOKENS.card,
      borderRadius: 8,
      border: `1px solid ${highlighted ? TOKENS.primary : TOKENS.border}`,
      padding,
      boxShadow: '0 1px 2px rgba(0, 0, 0, 0.04)',
      ...style,
    }}
  >
    {children}
  </div>
);

export const NyPill: React.FC<{
  label: string;
  variant?: 'muted' | 'success' | 'warning' | 'danger' | 'dark';
  mono?: boolean;
}> = ({ label, variant = 'muted', mono = false }) => {
  const palette = {
    muted: { bg: TOKENS.muted, fg: TOKENS.foreground, bd: TOKENS.border },
    success: { bg: TOKENS.successSoft, fg: TOKENS.success, bd: TOKENS.successBorder },
    warning: { bg: TOKENS.warningSoft, fg: TOKENS.warning, bd: TOKENS.warningBorder },
    danger: { bg: TOKENS.dangerSoft, fg: TOKENS.danger, bd: TOKENS.dangerBorder },
    dark: { bg: TOKENS.primary, fg: TOKENS.primaryFg, bd: TOKENS.primary },
  }[variant];

  return (
    <span
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        padding: '2.5px 7px',
        borderRadius: 5,
        backgroundColor: palette.bg,
        border: `1px solid ${palette.bd}`,
        color: palette.fg,
        fontSize: 10,
        fontWeight: 700,
        fontFamily: mono ? TOKENS.fontMono : TOKENS.fontSans,
        fontVariantNumeric: 'tabular-nums',
        letterSpacing: mono ? '0.03em' : '0',
      }}
    >
      {label}
    </span>
  );
};

export const NySectionHeader: React.FC<{ label: string; trailing?: string }> = ({
  label,
  trailing,
}) => (
  <div
    style={{
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'space-between',
      marginBottom: 7,
    }}
  >
    <span
      style={{
        fontSize: 11,
        fontWeight: 700,
        textTransform: 'uppercase',
        letterSpacing: '0.06em',
        color: TOKENS.mutedFg,
      }}
    >
      {label}
    </span>
    {trailing && (
      <span
        style={{
          fontSize: 10.5,
          fontFamily: TOKENS.fontMono,
          color: TOKENS.mutedFg,
        }}
      >
        {trailing}
      </span>
    )}
  </div>
);

export const NyBottomNav: React.FC<{ active: 'classes' | 'scan' | 'templates' }> = ({
  active,
}) => {
  const items: Array<{ id: 'classes' | 'scan' | 'templates'; label: string; icon: React.ReactNode }> = [
    { id: 'classes', label: 'Classes', icon: <School size={17} /> },
    { id: 'scan', label: 'Quick Scan', icon: <ScanLine size={17} /> },
    { id: 'templates', label: 'Templates', icon: <Printer size={17} /> },
  ];

  return (
    <div
      style={{
        height: 58,
        paddingBottom: 10,
        backgroundColor: TOKENS.bg,
        borderTop: `1px solid ${TOKENS.border}`,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-around',
        flexShrink: 0,
      }}
    >
      {items.map((item) => {
        const isActive = item.id === active;
        return (
          <div
            key={item.id}
            style={{
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              gap: 3,
              color: isActive ? TOKENS.foreground : TOKENS.mutedFg,
              fontSize: 10,
              fontWeight: isActive ? 700 : 500,
            }}
          >
            {item.icon}
            <span>{item.label}</span>
          </div>
        );
      })}
    </div>
  );
};
