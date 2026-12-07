import {
  ActiveBooking,
  AqiBannerConfig,
  AuditLog,
  CleanerProfile,
  CustomerAccount,
  KosBulkBooking,
  KosIncidentReport,
  PayoutRequest,
  PromoVoucher,
  RewardCatalogItem,
  ServicePricing,
  SupportTicket,
} from '../types/admin';

export const initialCleaners: CleanerProfile[] = [];

export const initialBookings: ActiveBooking[] = [];

export const initialServices: ServicePricing[] = [];

export const initialVouchers: PromoVoucher[] = [];

export const initialRewards: RewardCatalogItem[] = [];

export const initialAqiConfig: AqiBannerConfig = {
  isEnabled: false,
  zoneLabel: '',
  aqiScore: 0,
  humidityPct: 0,
  recommendedService: '',
  headline: '',
};

export const initialPayouts: PayoutRequest[] = [];

export const initialKosBulkOrders: KosBulkBooking[] = [];

export const initialKosIncidents: KosIncidentReport[] = [];

export const initialCustomers: CustomerAccount[] = [];

export const initialSupportTickets: SupportTicket[] = [];

export const initialAuditLogs: AuditLog[] = [];
