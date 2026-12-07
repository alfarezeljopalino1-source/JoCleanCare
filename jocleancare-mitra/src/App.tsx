import { useCallback, useEffect, useMemo, useState } from 'react';
import {
  PartnerSnapshot,
  SYNC_SERVER_URL,
  parsePartnerSnapshot,
} from './lib/partnerSync';
import { PartnerAuthGate } from './components/PartnerAuthGate';
import { PartnerDashboard } from './components/PartnerDashboard';

const SESSION_KEY = 'jcc_mitra_session_email_v1';

const EMPTY_SNAPSHOT: PartnerSnapshot = {
  version: 0,
  partners: [],
  orders: [],
  payouts: [],
  customerEmails: [],
};

export function App() {
  const [snapshot, setSnapshot] = useState<PartnerSnapshot>(EMPTY_SNAPSHOT);
  const [isSyncConnected, setIsSyncConnected] = useState(false);
  const [loggedInEmail, setLoggedInEmail] = useState<string>(() => {
    try {
      return (localStorage.getItem(SESSION_KEY) || '').trim().toLowerCase();
    } catch {
      return '';
    }
  });

  const applySnapshot = useCallback((next: PartnerSnapshot) => {
    setSnapshot(next);
    setIsSyncConnected(true);
  }, []);

  useEffect(() => {
    let active = true;
    let evtSource: EventSource | null = null;

    const loadInitial = async () => {
      try {
        const res = await fetch(`${SYNC_SERVER_URL}/api/state`);
        if (res.ok && active) {
          const raw = await res.json();
          applySnapshot(parsePartnerSnapshot(raw));
        }
      } catch {
        if (active) setIsSyncConnected(false);
      }
    };
    loadInitial();

    try {
      evtSource = new EventSource(`${SYNC_SERVER_URL}/api/events`);
      evtSource.addEventListener('state', (ev) => {
        if (!active) return;
        try {
          const raw = JSON.parse((ev as MessageEvent).data);
          applySnapshot(parsePartnerSnapshot(raw));
        } catch {
          // ignore invalid JSON
        }
      });
      evtSource.onerror = () => {
        if (active) setIsSyncConnected(false);
      };
    } catch {
      if (active) setIsSyncConnected(false);
    }

    return () => {
      active = false;
      evtSource?.close();
    };
  }, [applySnapshot]);

  const currentPartner = useMemo(() => {
    if (!loggedInEmail) return null;
    return (
      snapshot.partners.find(
        (p) => p.email === loggedInEmail || p.phoneNumber.toLowerCase() === loggedInEmail
      ) || null
    );
  }, [snapshot.partners, loggedInEmail]);

  const handleAuthenticated = (email: string) => {
    const clean = email.trim().toLowerCase();
    setLoggedInEmail(clean);
    try {
      localStorage.setItem(SESSION_KEY, clean);
    } catch {
      // ignore storage failure
    }
  };

  const handleSignOut = () => {
    setLoggedInEmail('');
    try {
      localStorage.removeItem(SESSION_KEY);
    } catch {
      // ignore storage failure
    }
  };

  if (!currentPartner) {
    return (
      <PartnerAuthGate
        partners={snapshot.partners}
        customerEmails={snapshot.customerEmails}
        isSyncConnected={isSyncConnected}
        onAuthenticated={handleAuthenticated}
        onSnapshotUpdated={applySnapshot}
      />
    );
  }

  return (
    <PartnerDashboard
      partner={currentPartner}
      orders={snapshot.orders}
      payouts={snapshot.payouts}
      isSyncConnected={isSyncConnected}
      onSignOut={handleSignOut}
      onSnapshotUpdated={applySnapshot}
    />
  );
}

export default App;
