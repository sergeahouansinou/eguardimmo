export const recoveryPaths = {
  unpaid: '/finances/impayes',
  agedBalance: '/finances/impayes/balance-agee',
  cases: '/finances/recouvrement',
  case: (id: string) => `/finances/recouvrement/${id}`,
};
