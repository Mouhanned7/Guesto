import { IMG } from "./images";

export const owner = {
  name: "Karim B.",
  firstName: "Karim",
  role: "Propriétaire",
  avatar: IMG.avatarMan,
} as const;

export interface AdminServer {
  id: string;
  name: string;
  code: string;
  rating: number;
  orders: number;
  avatar: string;
  tables: string[];
  status: "actif" | "pause";
}

export const adminServers: AdminServer[] = [
  { id: "sofiane", name: "Sofiane", code: "SRV-4827", rating: 4.9, orders: 18, avatar: IMG.avatarMan, tables: ["T1", "T4", "T9"], status: "actif" },
  { id: "nadia", name: "Nadia", code: "SRV-3391", rating: 4.8, orders: 13, avatar: IMG.avatarWoman, tables: ["T2", "T5"], status: "actif" },
  { id: "yasmine", name: "Yasmine", code: "SRV-7712", rating: 4.7, orders: 10, avatar: IMG.avatarAlt, tables: ["T3", "T7"], status: "actif" },
  { id: "mehdi", name: "Mehdi", code: "SRV-5028", rating: 4.6, orders: 7, avatar: IMG.avatarMan, tables: ["T6"], status: "pause" },
  { id: "ines", name: "Inès", code: "SRV-8890", rating: 4.9, orders: 12, avatar: IMG.avatarWoman, tables: ["T8", "T10"], status: "actif" },
];

export type OrderStatus = "confirmée" | "en préparation" | "servie" | "payée";
export type PaymentStatus = "payée" | "partielle" | "non payée";

export interface AdminOrder {
  table: string;
  customer: string;
  number: number;
  ago: string;
  total: number;
  status: OrderStatus;
  server: string;
  payment: PaymentStatus;
  hot?: boolean;
}

export const liveOrders: AdminOrder[] = [
  { table: "T4", customer: "Omar", number: 2208, ago: "il y a 2 min", total: 34.5, status: "en préparation", server: "Sofiane", payment: "non payée", hot: true },
  { table: "T2", customer: "Leïla", number: 2207, ago: "il y a 9 min", total: 21.0, status: "confirmée", server: "Nadia", payment: "partielle" },
  { table: "T7", customer: "Yanis", number: 2206, ago: "il y a 15 min", total: 48.2, status: "servie", server: "Yasmine", payment: "payée" },
  { table: "T1", customer: "Rami", number: 2205, ago: "il y a 22 min", total: 17.5, status: "payée", server: "Sofiane", payment: "payée" },
  { table: "T5", customer: "Sarra", number: 2204, ago: "il y a 28 min", total: 29.0, status: "en préparation", server: "Nadia", payment: "non payée" },
  { table: "T9", customer: "Mehdi", number: 2203, ago: "il y a 34 min", total: 52.4, status: "servie", server: "Mehdi", payment: "partielle" },
];

export const salesWeek = [
  { day: "Lun", h: 96 },
  { day: "Mar", h: 128 },
  { day: "Mer", h: 110 },
  { day: "Jeu", h: 160, hot: true },
  { day: "Ven", h: 138 },
  { day: "Sam", h: 180, hot: true },
  { day: "Dim", h: 150 },
];

export const perServer = [
  { name: "Sofiane", orders: 18, pct: 100, avatar: IMG.avatarMan, warn: false },
  { name: "Nadia", orders: 13, pct: 72, avatar: IMG.avatarWoman, warn: false },
  { name: "Yasmine", orders: 10, pct: 55, avatar: IMG.avatarAlt, warn: true },
  { name: "Mehdi", orders: 7, pct: 39, avatar: IMG.avatarMan, warn: true },
];

export type TableStatus = "free" | "occupied" | "awaiting";
export interface AdminTable {
  label: string;
  status: TableStatus;
  seats: number;
  server?: string;
}

export const adminTables: AdminTable[] = [
  { label: "T1", status: "occupied", seats: 4, server: "Sofiane" },
  { label: "T2", status: "occupied", seats: 2, server: "Nadia" },
  { label: "T3", status: "free", seats: 4 },
  { label: "T4", status: "occupied", seats: 4, server: "Sofiane" },
  { label: "T5", status: "awaiting", seats: 6, server: "Nadia" },
  { label: "T6", status: "free", seats: 2 },
  { label: "T7", status: "occupied", seats: 4, server: "Yasmine" },
  { label: "T8", status: "free", seats: 8 },
  { label: "T9", status: "awaiting", seats: 4, server: "Sofiane" },
  { label: "T10", status: "free", seats: 2 },
  { label: "T11", status: "occupied", seats: 4, server: "Inès" },
  { label: "T12", status: "free", seats: 4 },
];

export const plans = [
  { name: "Starter", price: 79, features: ["1 restaurant", "Menu illimité", "Commandes temps réel", "3 serveurs"], current: false },
  { name: "Pro", price: 149, features: ["Tout Starter", "Serveurs illimités", "Analytics avancés", "Personnalisation du thème"], current: true },
  { name: "Premium", price: 299, features: ["Tout Pro", "Multi-restaurants", "API & intégrations", "Support prioritaire"], current: false },
];

export const invoices = [
  { number: "INV-2026-07", date: "01 juil. 2026", amount: 149, status: "Payée" },
  { number: "INV-2026-06", date: "01 juin 2026", amount: 149, status: "Payée" },
  { number: "INV-2026-05", date: "01 mai 2026", amount: 149, status: "Payée" },
  { number: "INV-2026-04", date: "01 avr. 2026", amount: 79, status: "Payée" },
];
