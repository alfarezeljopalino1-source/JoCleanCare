import React from 'react';

export interface TelemetryCell {
  label: string;
  value: string;
  detail?: string;
  tone?: 'default' | 'pine' | 'amber' | 'rose';
}

interface TelemetryStripProps {
  items: TelemetryCell[];
}

const VALUE_TONE_CLASS: Record<NonNullable<TelemetryCell['tone']>, string> = {
  default: 'text-[#0F1D1B]',
  pine: 'text-[#0F766E]',
  amber: 'text-[#B45309]',
  rose: 'text-[#B91C1C]',
};

export const TelemetryStrip: React.FC<TelemetryStripProps> = ({ items }) => {
  return (
    <section
      aria-label="Ringkasan metrik"
      className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 border border-[#DCE3E0] bg-white rounded-md divide-y sm:divide-y-0 sm:divide-x divide-[#DCE3E0]"
    >
      {items.map((item) => (
        <div key={item.label} className="px-4 py-3.5 flex flex-col justify-between gap-1">
          <span className="text-xs font-medium text-[#526360]">{item.label}</span>
          <div
            className={`text-[22px] font-bold tracking-tight tabular-nums leading-snug ${
              VALUE_TONE_CLASS[item.tone || 'default']
            }`}
          >
            {item.value}
          </div>
          {item.detail && (
            <span className="text-[11px] text-[#647571] leading-tight">{item.detail}</span>
          )}
        </div>
      ))}
    </section>
  );
};
