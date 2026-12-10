import { type Address } from "viem";
import { demoAddress, mockContacts } from "./mock";

/**
 * Contract surface of `contracts/src/AevumNames.sol`.
 * Handles are ERC-721s; `resolve` is one storage read.
 */
export const namesAbi = [
  { type: "function", name: "resolve", stateMutability: "view", inputs: [{ name: "name", type: "string" }], outputs: [{ type: "address" }] },
  { type: "function", name: "reverse", stateMutability: "view", inputs: [{ name: "owner", type: "address" }], outputs: [{ type: "string" }] },
  { type: "function", name: "claim", stateMutability: "nonpayable", inputs: [{ name: "name", type: "string" }], outputs: [{ type: "uint256" }] },
  { type: "function", name: "release", stateMutability: "nonpayable", inputs: [{ name: "name", type: "string" }], outputs: [] },
  { type: "function", name: "setPrimary", stateMutability: "nonpayable", inputs: [{ name: "name", type: "string" }], outputs: [] },
  { type: "function", name: "isValidName", stateMutability: "pure", inputs: [{ name: "name", type: "string" }], outputs: [{ type: "bool" }] },
  { type: "function", name: "isReserved", stateMutability: "view", inputs: [{ name: "name", type: "string" }], outputs: [{ type: "bool" }] },
  { type: "function", name: "idOf", stateMutability: "pure", inputs: [{ name: "name", type: "string" }], outputs: [{ type: "uint256" }] },
] as const;

/** `@Ada` and `ada` are the same handle. */
export function normalizeHandle(raw: string) {
  return raw.trim().toLowerCase().replace(/^@+/, "");
}

/** Mirrors AevumNames.isValidName: 3–20 chars, a-z/0-9/hyphen, no leading/trailing/doubled hyphen. */
export function isHandleName(raw: string) {
  const name = normalizeHandle(raw);
  if (name.length < 3 || name.length > 20) return false;
  if (!/^[a-z0-9-]+$/.test(name)) return false;
  if (name.startsWith("-") || name.endsWith("-") || name.includes("--")) return false;
  return true;
}

/**
 * Until the registry is deployed, the seeded contacts keep their handles working
 * so the send flow and the activity feed can be judged end to end. `@ada` is the
 * demo user in the walkthroughs.
 */
const demoHandles: Record<string, Address> = Object.fromEntries(
  mockContacts
    .filter((contact) => contact.handle)
    .map((contact) => [normalizeHandle(contact.handle!), contact.address as Address]),
);
demoHandles.ada = demoAddress as Address;

export function resolveDemoHandle(name: string): Address | undefined {
  return demoHandles[normalizeHandle(name)];
}

export function isDemoHandle(name: string) {
  return Boolean(resolveDemoHandle(name));
}
