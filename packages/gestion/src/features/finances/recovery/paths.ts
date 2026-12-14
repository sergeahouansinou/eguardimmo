export const recoveryPaths = {
  unpaid: '/finances/impayes',
  receivables: '/finances/impayes?vue=creances',
  agedBalance: '/finances/impayes/balance-agee',
  cases: '/finances/recouvrement',
  case: (id: string) => `/finances/recouvrement/${id}`,
  debt: (partyId: string, leaseId: string) => `/finances/impayes/${leaseId}?locataire=${partyId}`,
};
