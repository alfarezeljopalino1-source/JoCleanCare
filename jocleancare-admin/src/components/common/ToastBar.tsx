import React from 'react';
import { CheckCircle2, AlertTriangle, X } from 'lucide-react';

export interface ToastNotice {
  id: string;
  message: string;
  tone: 'success' | 'warning';
}

interface ToastBarProps {
  notices: ToastNotice[];
  onDismiss: (id: string) => void;
}

export const ToastBar: React.FC<ToastBarProps> = ({ notices, onDismiss }) => {
  if (notices.length === 0) return null;

  return (
    <div className="fixed bottom-4 right-4 z-[60] flex flex-col gap-2 max-w-sm w-full pointer-events-none px-4 sm:px-0">
      {notices.map((n) => (
        <div
          key={n.id}
          role="status"
          className="pointer-events-auto flex items-start gap-2.5 rounded-md border border-[#DCE3E0] bg-white px-3.5 py-2.5 shadow-lg text-xs text-[#0F1D1B]"
        >
          {n.tone === 'success' ? (
            <CheckCircle2 className="h-4 w-4 text-[#0F766E] shrink-0 mt-0.5" />
          ) : (
            <AlertTriangle className="h-4 w-4 text-[#B45309] shrink-0 mt-0.5" />
          )}
          <span className="flex-1 leading-relaxed">{n.message}</span>
          <button
            type="button"
            onClick={() => onDismiss(n.id)}
            aria-label="Tutup notifikasi"
            className="text-[#526360] hover:text-[#0F1D1B]"
          >
            <X className="h-3.5 w-3.5" />
          </button>
        </div>
      ))}
    </div>
  );
};
