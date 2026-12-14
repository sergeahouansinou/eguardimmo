import { fireEvent, screen } from "@testing-library/react";
import type { ReactElement } from "react";
import { renderOrg } from "@/features/org/testRender";
import { ORG_ID, ORG_ROOT, fakeClient } from "@/features/org/testing";
import type { RecordedCall } from "@/features/org/testing";
import * as fixtures from "./fixtures";
import { LedgerApiProvider } from "./hooks";
import { createLedgerApi } from "./source";

export type Replies = Record<string, (call: RecordedCall) => unknown>;

const at = (path: string): string => `GET ${ORG_ROOT}${path}`;

export function renderLedger(ui: ReactElement, replies: Replies = {}) {
  const routes: Replies = {
    [at("/accounting/lines")]: () => fixtures.linesPage([fixtures.callLine, fixtures.paymentLine, fixtures.otherLine]),
    [at("/accounting/accounts")]: (call) => (call.query?.from === undefined ? fixtures.balances : fixtures.trialBalances),
    [at("/accounting/ledger/summary")]: () => fixtures.summary,
    [at(`/accounting/accounts/${fixtures.IDS.tenant}/parties`)]: () => fixtures.parties,
    [at(`/accounting/leases/${fixtures.IDS.lease}/movements`)]: () => fixtures.movements,
    [at("/leases")]: () => fixtures.leases,
    [at("/reporting/funds/payouts")]: () => fixtures.payouts,
    [at("/banking/overview")]: () => fixtures.overview,
    ...replies,
  };
  const client = fakeClient((call) => {
    const reply = routes[`${call.method} ${call.path}`];
    if (reply === undefined) throw new Error(`Route non prévue : ${call.method} ${call.path}`);
    return reply(call);
  });
  const view = renderOrg(
    <LedgerApiProvider source={createLedgerApi({ client, organizationId: ORG_ID })}>{ui}</LedgerApiProvider>,
  );
  const callsTo = (method: string, path: string) => client.calls.filter((call) => call.method === method && call.path === `${ORG_ROOT}${path}`);
  return { ...view, client, callsTo };
}

export const route = (method: string, path: string): string => `${method} ${ORG_ROOT}${path}`;

export const plain = (text: string | null | undefined): string => (text ?? "").replace(/[\u00a0\u202f]/g, " ");

export const openFilter = (name: RegExp): void => {
  fireEvent.click(screen.getByRole("button", { name }));
};
