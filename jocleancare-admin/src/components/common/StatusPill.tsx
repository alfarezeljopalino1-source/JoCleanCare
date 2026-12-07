import React from 'react';

export type StatusTone = 'pine' | 'emerald' | 'amber' | 'sky' | 'rose' | 'neutral';

const TONE_MAP: Record<StatusTone, { wrap: string; dot: string }> = {
  pine: {
    wrap: 'bg-[#E6F3F1] text-[#0F766E] border-[#BEE3DD]',
    dot: 'bg-[#0F766E]',
  },
  emerald: {
    wrap: 'bg-[#ECFDF3] text-[#15803D] border-[#BBF7D0]',
    dot: 'bg-[#16A34A]',
  },
  amber: {
    wrap: 'bg-[#FEF7EC] text-[#B45309] border-[#FDE68A]',
    dot: 'bg-[#D97706]',
  },
  sky: {
    wrap: 'bg-[#F0F9FF] text-[#0369A1] border-[#BAE6FD]',
    dot: 'bg-[#0284C7]',
  },
  rose: {
    wrap: 'bg-[#FEF2F2] text-[#B91C1C] border-[#FECACA]',
    dot: 'bg-[#DC2626]',
  },
  neutral: {
    wrap: 'bg-[#F1F5F4] text-[#475855] border-[#DCE3E0]',
    dot: 'bg-[#64748B]',
  },
};

interface StatusPillProps {
  label: string;
  tone?: StatusTone;
  className?: string;
}

export const StatusPill: React.FC<StatusPillProps> = ({
  label,
  tone = 'neutral',
  className = '',
}) => {
  const styles = TONE_MAP[tone];
  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded border px-2 py-0.5 text-[11px] font-medium leading-tight whitespace-nowrap ${styles.wrap} ${className}`}
    >
      <span className={`h-1.5 w-1.5 rounded-full shrink-0 ${styles.dot}`} />
      <span>{label}</span>
    </span>
  );
};
